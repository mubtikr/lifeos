//! Two-way calendar gateway for the Calendar Supervisor (TASK-501).
//!
//! Busy blocks come straight from the provider's `freebusy.query` (without
//! the extra `list_events` read of `CalendarService::window`), while the
//! approved-proposal write delegates to the TASK-205B idempotent
//! `CalendarService::schedule_proposal` path.

use std::sync::Arc;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::calendar_supervisor::{ApprovedProposalWriter, CalendarGateway};
use lifeos_application::connectors::calendar::{
    CalendarProvider, CalendarServiceError, ScheduledEvent,
};
use lifeos_domain::connectors::calendar::BusyInterval;
use uuid::Uuid;

/// Composes provider freebusy reads with the idempotent approved write.
pub struct CalendarSupervisorCalendarGateway {
    provider: Arc<dyn CalendarProvider>,
    writer: Arc<dyn ApprovedProposalWriter>,
}

impl CalendarSupervisorCalendarGateway {
    /// Wraps the provider adapter and the approved-proposal writer.
    #[must_use]
    pub fn new(
        provider: Arc<dyn CalendarProvider>,
        writer: Arc<dyn ApprovedProposalWriter>,
    ) -> Self {
        Self { provider, writer }
    }
}

#[async_trait]
impl CalendarGateway for CalendarSupervisorCalendarGateway {
    async fn busy(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<BusyInterval>, CalendarServiceError> {
        self.provider.freebusy_query(user_id, start, end).await
    }

    async fn write_approved(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<ScheduledEvent, CalendarServiceError> {
        self.writer.write_approved(user_id, proposal_id).await
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::sync::atomic::{AtomicU32, Ordering};

    use chrono::TimeZone;
    use lifeos_application::connectors::calendar::CalendarServiceError;
    use lifeos_domain::connectors::calendar::{
        CalendarEvent, EventPatch, LifeOsEventId, NewCalendarEvent,
    };

    use super::*;

    #[derive(Default)]
    struct FakeProvider {
        freebusy_calls: AtomicU32,
        list_calls: AtomicU32,
    }

    #[async_trait]
    impl CalendarProvider for FakeProvider {
        async fn list_events(
            &self,
            _user_id: Uuid,
            _start: DateTime<Utc>,
            _end: DateTime<Utc>,
        ) -> Result<Vec<CalendarEvent>, CalendarServiceError> {
            self.list_calls.fetch_add(1, Ordering::SeqCst);
            Ok(Vec::new())
        }

        async fn get_event(
            &self,
            _user_id: Uuid,
            _event_id: &str,
        ) -> Result<CalendarEvent, CalendarServiceError> {
            Err(CalendarServiceError::NotFound("none".to_owned()))
        }

        async fn freebusy_query(
            &self,
            _user_id: Uuid,
            _start: DateTime<Utc>,
            _end: DateTime<Utc>,
        ) -> Result<Vec<BusyInterval>, CalendarServiceError> {
            self.freebusy_calls.fetch_add(1, Ordering::SeqCst);
            Ok(vec![BusyInterval {
                start: Utc.with_ymd_and_hms(2026, 12, 15, 9, 0, 0).unwrap(),
                end: Utc.with_ymd_and_hms(2026, 12, 15, 10, 0, 0).unwrap(),
                calendar_id: Some("primary".to_owned()),
            }])
        }

        async fn insert_event(
            &self,
            _user_id: Uuid,
            _draft: &NewCalendarEvent,
        ) -> Result<CalendarEvent, CalendarServiceError> {
            Err(CalendarServiceError::NotConnected)
        }

        async fn patch_event(
            &self,
            _user_id: Uuid,
            _event_id: &str,
            _patch: &EventPatch,
        ) -> Result<CalendarEvent, CalendarServiceError> {
            Err(CalendarServiceError::NotConnected)
        }

        async fn delete_event(
            &self,
            _user_id: Uuid,
            _event_id: &str,
        ) -> Result<(), CalendarServiceError> {
            Err(CalendarServiceError::NotConnected)
        }
    }

    #[derive(Default)]
    struct FakeWriter {
        writes: AtomicU32,
    }

    #[async_trait]
    impl ApprovedProposalWriter for FakeWriter {
        async fn write_approved(
            &self,
            _user_id: Uuid,
            proposal_id: Uuid,
        ) -> Result<ScheduledEvent, CalendarServiceError> {
            self.writes.fetch_add(1, Ordering::SeqCst);
            let start = Utc.with_ymd_and_hms(2026, 12, 16, 8, 0, 0).unwrap();
            Ok(ScheduledEvent {
                event: CalendarEvent {
                    provider_event_id: Some("google-evt-1".to_owned()),
                    calendar_id: Some("primary".to_owned()),
                    lifeos_event_id: Some(LifeOsEventId::from_proposal(proposal_id)),
                    title: "Deep work".to_owned(),
                    start,
                    end: start + chrono::Duration::minutes(60),
                    notes: None,
                    location: None,
                    all_day: false,
                },
                proposal_id,
            })
        }
    }

    #[tokio::test]
    async fn busy_reads_freebusy_only_and_write_delegates() {
        let provider = Arc::new(FakeProvider::default());
        let writer = Arc::new(FakeWriter::default());
        let gateway = CalendarSupervisorCalendarGateway::new(provider.clone(), writer.clone());
        let user = Uuid::from_u128(9);
        let start = Utc.with_ymd_and_hms(2026, 12, 15, 0, 0, 0).unwrap();
        let end = Utc.with_ymd_and_hms(2026, 12, 22, 0, 0, 0).unwrap();

        let busy = gateway.busy(user, start, end).await.unwrap();
        assert_eq!(busy.len(), 1);
        assert_eq!(provider.freebusy_calls.load(Ordering::SeqCst), 1);
        assert_eq!(
            provider.list_calls.load(Ordering::SeqCst),
            0,
            "busy reads must not trigger an event listing"
        );

        let proposal_id = Uuid::from_u128(42);
        let scheduled = gateway.write_approved(user, proposal_id).await.unwrap();
        assert_eq!(scheduled.proposal_id, proposal_id);
        assert_eq!(
            scheduled.event.lifeos_event_id,
            Some(LifeOsEventId::from_proposal(proposal_id))
        );
        assert_eq!(writer.writes.load(Ordering::SeqCst), 1);
    }
}
