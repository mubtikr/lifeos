//! Passive telemetry use cases (TASK-106): idempotent batch ingest of
//! 1-minute activity blocks and today's live focus breakdown.

use std::sync::Arc;

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::time_focus::{validate_batch_len, validate_block, TelemetryBlockInput};
use uuid::Uuid;

use super::error::TimeFocusError;
use super::ports::{
    FocusSummary, HighlightRecord, LaserSessionRecord, TelemetryBlockRecord,
    TelemetryInsertOutcome, TelemetryStore,
};

/// The popover's live focus breakdown for one day.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SummaryView {
    /// The resolved calendar day in the user's timezone.
    pub date: NaiveDate,
    /// Aggregated focus seconds per bucket.
    pub summary: FocusSummary,
    /// The currently active Laser session, when one exists.
    pub laser: Option<LaserSessionRecord>,
    /// The day's Highlight, when one is locked.
    pub highlight: Option<HighlightRecord>,
}

/// Module 2 passive-telemetry use-case service.
pub struct TelemetryService {
    store: Arc<dyn TelemetryStore>,
}

impl TelemetryService {
    /// Builds the service from its tenanted store.
    #[must_use]
    pub fn new(store: Arc<dyn TelemetryStore>) -> Self {
        Self { store }
    }

    /// Validates and ingests one flush batch idempotently. A replayed batch
    /// (same `client_event_id` + `started_at`) persists nothing and reports
    /// every block as a duplicate, so retries never create duplicates (AC1).
    pub async fn ingest_batch(
        &self,
        user_id: Uuid,
        blocks: Vec<TelemetryBlockInput>,
        now: DateTime<Utc>,
    ) -> Result<TelemetryInsertOutcome, TimeFocusError> {
        validate_batch_len(blocks.len())
            .map_err(|error| TimeFocusError::Validation(error.to_string()))?;
        let mut records = Vec::with_capacity(blocks.len());
        for block in blocks {
            let draft = validate_block(&block, now)
                .map_err(|error| TimeFocusError::Validation(error.to_string()))?;
            records.push(TelemetryBlockRecord {
                client_event_id: draft.client_event_id,
                started_at: draft.started_at,
                duration_sec: draft.duration_sec,
                device_id: draft.device_id,
                app_bundle_id: draft.app_bundle_id,
                sanitized_domain: draft.sanitized_domain,
                focus_class: draft.focus_class.as_str().to_owned(),
            });
        }
        self.store.insert_telemetry_blocks(user_id, &records).await
    }

    /// Today's (or `date`'s) focus breakdown plus the active Laser session.
    pub async fn summary(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
    ) -> Result<SummaryView, TimeFocusError> {
        let today = self.store.today_in_user_timezone(user_id).await?;
        let resolved = match date {
            Some(requested) if requested > today => {
                return Err(TimeFocusError::Validation(
                    "the date cannot be in the future".to_owned(),
                ));
            }
            Some(requested) => requested,
            None => today,
        };
        let summary = self.store.focus_summary(user_id, resolved).await?;
        let laser = self.store.active_laser_session(user_id).await?;
        let highlight = self.store.highlight_for_day(user_id, resolved).await?;
        Ok(SummaryView {
            date: resolved,
            summary,
            laser,
            highlight,
        })
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::Duration;
    use lifeos_domain::time_focus::FocusClass;

    use super::*;

    #[derive(Default)]
    struct FakeTelemetryStore {
        inserted: Mutex<Vec<TelemetryBlockRecord>>,
        today: Option<NaiveDate>,
    }

    #[async_trait]
    impl TelemetryStore for FakeTelemetryStore {
        async fn today_in_user_timezone(
            &self,
            _user_id: Uuid,
        ) -> Result<NaiveDate, TimeFocusError> {
            Ok(self
                .today
                .unwrap_or_else(|| NaiveDate::from_ymd_opt(2026, 12, 14).unwrap()))
        }

        async fn insert_telemetry_blocks(
            &self,
            _user_id: Uuid,
            blocks: &[TelemetryBlockRecord],
        ) -> Result<TelemetryInsertOutcome, TimeFocusError> {
            let mut stored = self.inserted.lock().unwrap();
            let mut persisted = 0_u32;
            for block in blocks {
                let exists = stored.iter().any(|row| {
                    row.client_event_id == block.client_event_id
                        && row.started_at == block.started_at
                });
                if !exists {
                    stored.push(block.clone());
                    persisted += 1;
                }
            }
            let total = u32::try_from(blocks.len()).unwrap_or(u32::MAX);
            Ok(TelemetryInsertOutcome {
                persisted,
                duplicates: total.saturating_sub(persisted),
            })
        }

        async fn highlight_for_day(
            &self,
            _user_id: Uuid,
            _date: NaiveDate,
        ) -> Result<Option<HighlightRecord>, TimeFocusError> {
            Ok(None)
        }

        async fn focus_summary(
            &self,
            _user_id: Uuid,
            _date: NaiveDate,
        ) -> Result<FocusSummary, TimeFocusError> {
            Ok(FocusSummary::default())
        }

        async fn active_laser_session(
            &self,
            _user_id: Uuid,
        ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
            Ok(None)
        }
    }

    fn now() -> DateTime<Utc> {
        DateTime::parse_from_rfc3339("2026-12-14T12:00:00Z")
            .unwrap()
            .with_timezone(&Utc)
    }

    fn block(id: &str) -> TelemetryBlockInput {
        TelemetryBlockInput {
            client_event_id: id.to_owned(),
            started_at: now() - Duration::minutes(2),
            duration_sec: 60,
            device_id: None,
            app_bundle_id: Some("com.tinyspeck.slackmacgap".to_owned()),
            sanitized_domain: None,
            focus_class: FocusClass::WorkMaintenance,
        }
    }

    #[tokio::test]
    async fn replaying_a_batch_persists_nothing_new_and_reports_duplicates() {
        let store = Arc::new(FakeTelemetryStore::default());
        let service = TelemetryService::new(store.clone());
        let user = Uuid::new_v4();

        let first = service
            .ingest_batch(user, vec![block("a"), block("b")], now())
            .await
            .unwrap();
        assert_eq!(
            first,
            TelemetryInsertOutcome {
                persisted: 2,
                duplicates: 0
            }
        );

        let replay = service
            .ingest_batch(user, vec![block("a"), block("b")], now())
            .await
            .unwrap();
        assert_eq!(
            replay,
            TelemetryInsertOutcome {
                persisted: 0,
                duplicates: 2
            }
        );
        assert_eq!(store.inserted.lock().unwrap().len(), 2);
    }

    #[tokio::test]
    async fn invalid_blocks_are_rejected_before_persistence() {
        let store = Arc::new(FakeTelemetryStore::default());
        let service = TelemetryService::new(store.clone());
        let user = Uuid::new_v4();
        assert!(service.ingest_batch(user, vec![], now()).await.is_err());
        let mut bad = block("a");
        bad.duration_sec = 0;
        assert!(service.ingest_batch(user, vec![bad], now()).await.is_err());
        assert!(store.inserted.lock().unwrap().is_empty());
    }

    #[tokio::test]
    async fn future_summary_date_is_rejected() {
        let service = TelemetryService::new(Arc::new(FakeTelemetryStore::default()));
        let user = Uuid::new_v4();
        let future = NaiveDate::from_ymd_opt(2026, 12, 15).unwrap();
        assert!(service.summary(user, Some(future)).await.is_err());
        let view = service.summary(user, None).await.unwrap();
        assert_eq!(view.date, NaiveDate::from_ymd_opt(2026, 12, 14).unwrap());
    }
}
