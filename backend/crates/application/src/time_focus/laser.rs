//! Laser Mode use case (TASK-106): one 1-click toggle that starts a Laser
//! session for today's Highlight or pauses the active one, emitting
//! `laser.state_changed` (Doc 07 §3.3).

use std::sync::Arc;

use lifeos_domain::time_focus::{next_action, HighlightStatus, LaserAction, LaserMode};
use uuid::Uuid;

use super::error::TimeFocusError;
use super::event::TimeFocusEvent;
use super::ports::{LaserSessionRecord, LaserStore, TimeFocusEventPublisher, TimeFocusStore};

/// The outcome of one Laser toggle.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LaserToggleView {
    /// True when a session is now active.
    pub active: bool,
    /// True when this `Idempotency-Key` had already been applied.
    pub replayed: bool,
    /// The session started, paused, or previously written.
    pub session: LaserSessionRecord,
}

/// Module 2 Laser Mode use-case service.
pub struct LaserService {
    store: Arc<dyn LaserStore>,
    time_focus: Arc<dyn TimeFocusStore>,
    events: Arc<dyn TimeFocusEventPublisher>,
}

impl LaserService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(
        store: Arc<dyn LaserStore>,
        time_focus: Arc<dyn TimeFocusStore>,
        events: Arc<dyn TimeFocusEventPublisher>,
    ) -> Self {
        Self {
            store,
            time_focus,
            events,
        }
    }

    /// Toggles Laser Mode for today's Highlight. A replayed `Idempotency-Key`
    /// returns the stored row unchanged and emits nothing.
    pub async fn toggle(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<LaserToggleView, TimeFocusError> {
        let key = required_key(idempotency_key)?;
        if let Some(existing) = self.store.find_laser_by_client_event(user_id, key).await? {
            let active = existing.ended_at.is_none();
            return Ok(LaserToggleView {
                active,
                replayed: true,
                session: existing,
            });
        }
        let active = self.store.active_laser_session(user_id).await?;
        match next_action(active.is_some()) {
            LaserAction::Pause => {
                let Some(current) = active else {
                    return Err(TimeFocusError::NotFound("active Laser session"));
                };
                let Some(paused) = self.store.pause_laser(user_id, current.id, key).await? else {
                    return Err(TimeFocusError::NotFound("active Laser session"));
                };
                self.events
                    .publish(
                        user_id,
                        TimeFocusEvent::LaserStateChanged {
                            session_id: paused.id,
                            active: false,
                            mode: paused.mode.clone(),
                        },
                    )
                    .await;
                Ok(LaserToggleView {
                    active: false,
                    replayed: false,
                    session: paused,
                })
            }
            LaserAction::Start => {
                let today = self.time_focus.today_in_user_timezone(user_id).await?;
                let highlight = self
                    .time_focus
                    .find_highlight(user_id, today)
                    .await?
                    .filter(|record| record.status == HighlightStatus::Locked)
                    .ok_or(TimeFocusError::NoActiveHighlight)?;
                let Some(session) = self
                    .store
                    .start_laser(user_id, highlight.id, LaserMode::Standard.as_str(), key)
                    .await?
                else {
                    return Err(TimeFocusError::LaserAlreadyActive);
                };
                self.events
                    .publish(
                        user_id,
                        TimeFocusEvent::LaserStateChanged {
                            session_id: session.id,
                            active: true,
                            mode: session.mode.clone(),
                        },
                    )
                    .await;
                Ok(LaserToggleView {
                    active: true,
                    replayed: false,
                    session,
                })
            }
        }
    }
}

fn required_key(raw: &str) -> Result<&str, TimeFocusError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(TimeFocusError::Validation(
            "Idempotency-Key is required".to_owned(),
        ));
    }
    Ok(trimmed)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::collections::HashMap;
    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::{NaiveDate, Utc};
    use lifeos_domain::time_focus::{HighlightCategory, HighlightDraft};

    use super::*;
    use crate::time_focus::ports::{HighlightRecord, HighlightUpdate, MemoryAnchorRecord};

    #[derive(Default)]
    struct FakeLaserStore {
        sessions: Mutex<HashMap<Uuid, LaserSessionRecord>>,
        keys: Mutex<HashMap<(Uuid, String), Uuid>>,
    }

    #[async_trait]
    impl LaserStore for FakeLaserStore {
        async fn active_laser_session(
            &self,
            user_id: Uuid,
        ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
            let sessions = self.sessions.lock().unwrap();
            let keys = self.keys.lock().unwrap();
            let owned: Vec<&LaserSessionRecord> = keys
                .iter()
                .filter(|((owner, _), _)| *owner == user_id)
                .filter_map(|(_, id)| sessions.get(id))
                .collect();
            Ok(owned
                .into_iter()
                .find(|record| record.ended_at.is_none())
                .cloned())
        }

        async fn find_laser_by_client_event(
            &self,
            user_id: Uuid,
            client_event_id: &str,
        ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
            let keys = self.keys.lock().unwrap();
            Ok(keys
                .get(&(user_id, client_event_id.to_owned()))
                .and_then(|id| self.sessions.lock().unwrap().get(id).cloned()))
        }

        async fn start_laser(
            &self,
            user_id: Uuid,
            highlight_id: Uuid,
            mode: &str,
            client_event_id: &str,
        ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
            let has_active = {
                let sessions = self.sessions.lock().unwrap();
                let keys = self.keys.lock().unwrap();
                keys.iter()
                    .filter(|((owner, _), _)| *owner == user_id)
                    .filter_map(|(_, id)| sessions.get(id))
                    .any(|record| record.ended_at.is_none())
            };
            if has_active {
                return Ok(None);
            }
            let record = LaserSessionRecord {
                id: Uuid::new_v4(),
                highlight_id: Some(highlight_id),
                started_at: Utc::now(),
                ended_at: None,
                mode: mode.to_owned(),
                client_event_id: Some(client_event_id.to_owned()),
            };
            self.sessions
                .lock()
                .unwrap()
                .insert(record.id, record.clone());
            self.keys
                .lock()
                .unwrap()
                .insert((user_id, client_event_id.to_owned()), record.id);
            Ok(Some(record))
        }

        async fn pause_laser(
            &self,
            user_id: Uuid,
            session_id: Uuid,
            client_event_id: &str,
        ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
            let mut sessions = self.sessions.lock().unwrap();
            let Some(record) = sessions.get_mut(&session_id) else {
                return Ok(None);
            };
            if record.ended_at.is_some() {
                return Ok(None);
            }
            let paused = LaserSessionRecord {
                ended_at: Some(Utc::now()),
                ..record.clone()
            };
            *record = paused.clone();
            self.keys
                .lock()
                .unwrap()
                .insert((user_id, client_event_id.to_owned()), session_id);
            Ok(Some(paused))
        }
    }

    struct FakeTimeFocusStore {
        today: NaiveDate,
        highlight: Option<HighlightRecord>,
    }

    #[async_trait]
    impl TimeFocusStore for FakeTimeFocusStore {
        async fn today_in_user_timezone(
            &self,
            _user_id: Uuid,
        ) -> Result<NaiveDate, TimeFocusError> {
            Ok(self.today)
        }

        async fn find_highlight(
            &self,
            _user_id: Uuid,
            _date: NaiveDate,
        ) -> Result<Option<HighlightRecord>, TimeFocusError> {
            Ok(self.highlight.clone())
        }

        async fn find_highlight_by_client_event(
            &self,
            _user_id: Uuid,
            _client_event_id: &str,
        ) -> Result<Option<HighlightRecord>, TimeFocusError> {
            Ok(None)
        }

        async fn lock_highlight(
            &self,
            _user_id: Uuid,
            _date: NaiveDate,
            _client_event_id: &str,
            _draft: &HighlightDraft,
        ) -> Result<HighlightRecord, TimeFocusError> {
            Err(TimeFocusError::store("unused"))
        }

        async fn update_highlight(
            &self,
            _user_id: Uuid,
            _date: NaiveDate,
            _expected_version: i64,
            _draft: &HighlightDraft,
            _status: HighlightStatus,
        ) -> Result<HighlightUpdate, TimeFocusError> {
            Err(TimeFocusError::store("unused"))
        }

        async fn find_anchor_by_client_event(
            &self,
            _user_id: Uuid,
            _client_event_id: &str,
        ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
            Ok(None)
        }

        async fn upsert_anchor(
            &self,
            _user_id: Uuid,
            _date: NaiveDate,
            _client_event_id: &str,
            _draft: &lifeos_domain::time_focus::MemoryAnchorDraft,
        ) -> Result<(MemoryAnchorRecord, bool), TimeFocusError> {
            Err(TimeFocusError::store("unused"))
        }

        async fn list_anchors(
            &self,
            _user_id: Uuid,
            _from: NaiveDate,
            _to: NaiveDate,
        ) -> Result<Vec<MemoryAnchorRecord>, TimeFocusError> {
            Ok(vec![])
        }
    }

    #[derive(Default)]
    struct RecordingPublisher {
        events: Mutex<Vec<(Uuid, TimeFocusEvent)>>,
    }

    #[async_trait]
    impl TimeFocusEventPublisher for RecordingPublisher {
        async fn publish(&self, user_id: Uuid, event: TimeFocusEvent) {
            self.events.lock().unwrap().push((user_id, event));
        }
    }

    fn locked_highlight(date: NaiveDate) -> HighlightRecord {
        HighlightRecord {
            id: Uuid::new_v4(),
            date,
            title: "Ship the menu bar".to_owned(),
            category: HighlightCategory::Satisfaction,
            scheduled_start: None,
            scheduled_end: None,
            status: HighlightStatus::Locked,
            blocker_tag: None,
            version: 1,
            completed_at: None,
            updated_at: Utc::now(),
        }
    }

    fn service(
        highlight: Option<HighlightRecord>,
    ) -> (LaserService, Arc<RecordingPublisher>, NaiveDate) {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let events = Arc::new(RecordingPublisher::default());
        let service = LaserService::new(
            Arc::new(FakeLaserStore::default()),
            Arc::new(FakeTimeFocusStore { today, highlight }),
            events.clone(),
        );
        (service, events, today)
    }

    #[tokio::test]
    async fn toggle_starts_then_pauses_and_emits_state_changed_once_per_transition() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, events, _) = service(Some(locked_highlight(today)));
        let user = Uuid::new_v4();

        let started = service.toggle(user, "key-start").await.unwrap();
        assert!(started.active);
        assert!(!started.replayed);
        assert!(started.session.ended_at.is_none());

        let paused = service.toggle(user, "key-pause").await.unwrap();
        assert!(!paused.active);
        assert!(!paused.replayed);
        assert_eq!(paused.session.id, started.session.id);
        assert!(paused.session.ended_at.is_some());

        let recorded = events.events.lock().unwrap();
        assert_eq!(recorded.len(), 2, "one event per transition");
        assert!(matches!(
            recorded[0].1,
            TimeFocusEvent::LaserStateChanged { active: true, .. }
        ));
        assert!(matches!(
            recorded[1].1,
            TimeFocusEvent::LaserStateChanged { active: false, .. }
        ));
    }

    #[tokio::test]
    async fn replayed_idempotency_key_returns_the_same_session_and_emits_nothing() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, events, _) = service(Some(locked_highlight(today)));
        let user = Uuid::new_v4();

        let first = service.toggle(user, "key-start").await.unwrap();
        let replay = service.toggle(user, "key-start").await.unwrap();
        assert!(replay.replayed);
        assert_eq!(replay.session.id, first.session.id);
        assert!(replay.active);
        assert_eq!(events.events.lock().unwrap().len(), 1);
    }

    #[tokio::test]
    async fn toggle_without_a_locked_highlight_is_a_conflict() {
        let (service, events, _) = service(None);
        let user = Uuid::new_v4();
        let error = service.toggle(user, "key-start").await.unwrap_err();
        assert!(matches!(error, TimeFocusError::NoActiveHighlight));
        assert!(events.events.lock().unwrap().is_empty());
    }
}
