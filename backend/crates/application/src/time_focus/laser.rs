//! Laser Mode use case (TASK-106, extended by TASK-107): one 1-click toggle
//! plus explicit start/complete/prayer-pause verbs. Every transition emits
//! `laser.state_changed` (Doc 07 §3.3), which the sync publisher fans out as
//! a `laser.sync` WS envelope + APNs silent push (Doc 02 §2.2).

use std::sync::Arc;

use chrono::{Duration, NaiveDate};
use lifeos_domain::time_focus::{next_action, HighlightStatus, LaserAction, LaserMode, PauseKind};
use uuid::Uuid;

use super::error::TimeFocusError;
use super::event::TimeFocusEvent;
use super::ports::{
    DriftContext, LaserSessionRecord, LaserStore, LaserSyncStore, TimeFocusEventPublisher,
    TimeFocusStore,
};

/// Adhan auto-pause window (Doc 02 §6.2: "paused for up to 20 minutes").
pub const PRAYER_AUTO_PAUSE_MAX_MINUTES: i64 = 20;
/// Largest session-history range accepted by `GET /laser/sessions`.
pub const MAX_SESSION_RANGE_DAYS: i64 = 366;
/// Default history look-back when `from` is omitted (days ending today).
pub const DEFAULT_SESSION_HISTORY_DAYS: i64 = 6;

/// The outcome of one Laser transition.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LaserToggleView {
    /// True when a session is now active.
    pub active: bool,
    /// True when this `Idempotency-Key` had already been applied.
    pub replayed: bool,
    /// The session started, paused, completed, or previously written.
    pub session: LaserSessionRecord,
}

/// One page of Laser session history plus the live active session.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LaserSessionsView {
    /// First local calendar day of the range (inclusive).
    pub from: NaiveDate,
    /// Last local calendar day of the range (inclusive).
    pub to: NaiveDate,
    /// The currently active session, when one exists.
    pub active: Option<LaserSessionRecord>,
    /// Completed and active sessions started inside the range, newest first.
    pub sessions: Vec<LaserSessionRecord>,
}

/// Module 2 Laser Mode use-case service.
pub struct LaserService {
    store: Arc<dyn LaserStore>,
    time_focus: Arc<dyn TimeFocusStore>,
    events: Arc<dyn TimeFocusEventPublisher>,
    sync_store: Option<Arc<dyn LaserSyncStore>>,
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
            sync_store: None,
        }
    }

    /// Attaches the settings/drift/push-token store (TASK-107).
    #[must_use]
    pub fn with_sync_store(mut self, sync_store: Arc<dyn LaserSyncStore>) -> Self {
        self.sync_store = Some(sync_store);
        self
    }

    /// Toggles Laser Mode for today's Highlight. A replayed `Idempotency-Key`
    /// returns the stored row unchanged and emits nothing.
    pub async fn toggle(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<LaserToggleView, TimeFocusError> {
        let key = required_key(idempotency_key)?;
        if let Some(replay) = self.replay(user_id, key).await? {
            return Ok(replay);
        }
        let active = self.store.active_laser_session(user_id).await?;
        match next_action(active.is_some()) {
            LaserAction::Pause => {
                let Some(current) = active else {
                    return Err(TimeFocusError::NoActiveLaserSession);
                };
                let paused = self
                    .pause_session(user_id, current.id, key, PauseKind::User)
                    .await?;
                Ok(LaserToggleView {
                    active: false,
                    replayed: false,
                    session: paused,
                })
            }
            LaserAction::Start => self.start_session(user_id, key, LaserMode::Standard).await,
        }
    }

    /// `POST /api/v1/laser/start`: explicitly starts a session for today's
    /// locked Highlight in `mode`. Replays return the stored row; an active
    /// session is a 409 `laser_already_active`.
    pub async fn start(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
        mode: LaserMode,
    ) -> Result<LaserToggleView, TimeFocusError> {
        let key = required_key(idempotency_key)?;
        if let Some(replay) = self.replay(user_id, key).await? {
            return Ok(replay);
        }
        self.start_session(user_id, key, mode).await
    }

    /// `POST /api/v1/laser/complete`: ends the active session cleanly
    /// (`active: false`, no pause provenance, no bypass penalty).
    pub async fn complete(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<LaserToggleView, TimeFocusError> {
        let key = required_key(idempotency_key)?;
        if let Some(replay) = self.replay(user_id, key).await? {
            return Ok(replay);
        }
        let current = self
            .store
            .active_laser_session(user_id)
            .await?
            .ok_or(TimeFocusError::NoActiveLaserSession)?;
        let completed = self
            .store
            .complete_laser(user_id, current.id, key)
            .await?
            .ok_or(TimeFocusError::NoActiveLaserSession)?;
        self.emit_transition(user_id, &completed, false, None).await;
        Ok(LaserToggleView {
            active: false,
            replayed: false,
            session: completed,
        })
    }

    /// `POST /api/v1/laser/prayer-pause`: clean Adhan pause with no bypass
    /// penalty, only when the user opted into Prayer Auto-Pause.
    pub async fn prayer_pause(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<LaserToggleView, TimeFocusError> {
        let key = required_key(idempotency_key)?;
        if let Some(replay) = self.replay(user_id, key).await? {
            return Ok(replay);
        }
        if !self.prayer_auto_pause_enabled(user_id).await? {
            return Err(TimeFocusError::PrayerAutoPauseDisabled);
        }
        let current = self
            .store
            .active_laser_session(user_id)
            .await?
            .ok_or(TimeFocusError::NoActiveLaserSession)?;
        let paused = self
            .pause_session(user_id, current.id, key, PauseKind::Prayer)
            .await?;
        Ok(LaserToggleView {
            active: false,
            replayed: false,
            session: paused,
        })
    }

    /// Whether the user enabled Prayer Auto-Pause (default `false`).
    pub async fn prayer_auto_pause_enabled(&self, user_id: Uuid) -> Result<bool, TimeFocusError> {
        let store = self
            .sync_store
            .as_ref()
            .ok_or(TimeFocusError::Unavailable("laser sync settings"))?;
        store.prayer_auto_pause_enabled(user_id).await
    }

    /// Upserts the opt-in Prayer Auto-Pause rule.
    pub async fn set_prayer_auto_pause(
        &self,
        user_id: Uuid,
        enabled: bool,
    ) -> Result<bool, TimeFocusError> {
        let store = self
            .sync_store
            .as_ref()
            .ok_or(TimeFocusError::Unavailable("laser sync settings"))?;
        store.set_prayer_auto_pause(user_id, enabled).await
    }

    /// Stores the prayer coordinates the background Adhan job computes from
    /// (review fix: Prayer Auto-Pause must work while the phone is locked).
    pub async fn set_prayer_location(
        &self,
        user_id: Uuid,
        latitude: f64,
        longitude: f64,
        utc_offset_seconds: i32,
    ) -> Result<(), TimeFocusError> {
        if !latitude.is_finite() || !(-90.0..=90.0).contains(&latitude) {
            return Err(TimeFocusError::Validation(
                "latitude must be in [-90, 90]".to_owned(),
            ));
        }
        if !longitude.is_finite() || !(-180.0..=180.0).contains(&longitude) {
            return Err(TimeFocusError::Validation(
                "longitude must be in [-180, 180]".to_owned(),
            ));
        }
        if !(-93_600..=93_600).contains(&utc_offset_seconds) {
            return Err(TimeFocusError::Validation(
                "utc_offset_seconds must be in [-93600, 93600]".to_owned(),
            ));
        }
        let store = self
            .sync_store
            .as_ref()
            .ok_or(TimeFocusError::Unavailable("laser sync settings"))?;
        store
            .set_prayer_location(user_id, latitude, longitude, utc_offset_seconds)
            .await
    }

    /// Laser session history in `[from, to]` plus the live active session.
    /// Defaults to the last seven local days ending today.
    pub async fn sessions(
        &self,
        user_id: Uuid,
        from: Option<NaiveDate>,
        to: Option<NaiveDate>,
    ) -> Result<LaserSessionsView, TimeFocusError> {
        let today = self.time_focus.today_in_user_timezone(user_id).await?;
        let to = to.unwrap_or(today);
        let from = from.unwrap_or_else(|| to - Duration::days(DEFAULT_SESSION_HISTORY_DAYS));
        if from > to {
            return Err(TimeFocusError::Validation(
                "from must not be after to".to_owned(),
            ));
        }
        if (to - from).num_days() > MAX_SESSION_RANGE_DAYS {
            return Err(TimeFocusError::Validation(
                "date range may span at most 366 days".to_owned(),
            ));
        }
        let active = self.store.active_laser_session(user_id).await?;
        let sessions = self.store.laser_sessions_between(user_id, from, to).await?;
        Ok(LaserSessionsView {
            from,
            to,
            active,
            sessions,
        })
    }

    /// Today's Highlight + Anti-Vision excerpt for the macOS drift banner.
    pub async fn drift_context(&self, user_id: Uuid) -> Result<DriftContext, TimeFocusError> {
        let store = self
            .sync_store
            .as_ref()
            .ok_or(TimeFocusError::Unavailable("laser sync settings"))?;
        let today = self.time_focus.today_in_user_timezone(user_id).await?;
        store.drift_context(user_id, today).await
    }

    async fn replay(
        &self,
        user_id: Uuid,
        key: &str,
    ) -> Result<Option<LaserToggleView>, TimeFocusError> {
        let Some(existing) = self.store.find_laser_by_client_event(user_id, key).await? else {
            return Ok(None);
        };
        let active = existing.ended_at.is_none();
        Ok(Some(LaserToggleView {
            active,
            replayed: true,
            session: existing,
        }))
    }

    async fn start_session(
        &self,
        user_id: Uuid,
        key: &str,
        mode: LaserMode,
    ) -> Result<LaserToggleView, TimeFocusError> {
        let today = self.time_focus.today_in_user_timezone(user_id).await?;
        let highlight = self
            .time_focus
            .find_highlight(user_id, today)
            .await?
            .filter(|record| record.status == HighlightStatus::Locked)
            .ok_or(TimeFocusError::NoActiveHighlight)?;
        let Some(session) = self
            .store
            .start_laser(user_id, highlight.id, mode.as_str(), key)
            .await?
        else {
            return Err(TimeFocusError::LaserAlreadyActive);
        };
        self.emit_transition(user_id, &session, true, None).await;
        Ok(LaserToggleView {
            active: true,
            replayed: false,
            session,
        })
    }

    async fn pause_session(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        key: &str,
        kind: PauseKind,
    ) -> Result<LaserSessionRecord, TimeFocusError> {
        let Some(paused) = self
            .store
            .pause_laser(user_id, session_id, key, kind)
            .await?
        else {
            return Err(TimeFocusError::NoActiveLaserSession);
        };
        self.emit_transition(user_id, &paused, false, Some(kind))
            .await;
        Ok(paused)
    }

    async fn emit_transition(
        &self,
        user_id: Uuid,
        session: &LaserSessionRecord,
        active: bool,
        pause_kind: Option<PauseKind>,
    ) {
        self.events
            .publish(
                user_id,
                TimeFocusEvent::LaserStateChanged {
                    session_id: session.id,
                    active,
                    mode: session.mode.clone(),
                    pause_kind,
                },
            )
            .await;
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
                pause_kind: None,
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
            pause_kind: PauseKind,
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
                pause_kind: Some(pause_kind),
                ..record.clone()
            };
            *record = paused.clone();
            self.keys
                .lock()
                .unwrap()
                .insert((user_id, client_event_id.to_owned()), session_id);
            Ok(Some(paused))
        }

        async fn complete_laser(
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
            let completed = LaserSessionRecord {
                ended_at: Some(Utc::now()),
                pause_kind: None,
                ..record.clone()
            };
            *record = completed.clone();
            self.keys
                .lock()
                .unwrap()
                .insert((user_id, client_event_id.to_owned()), session_id);
            Ok(Some(completed))
        }

        async fn laser_sessions_between(
            &self,
            user_id: Uuid,
            from: NaiveDate,
            to: NaiveDate,
        ) -> Result<Vec<LaserSessionRecord>, TimeFocusError> {
            let sessions = self.sessions.lock().unwrap();
            let keys = self.keys.lock().unwrap();
            let mut rows: Vec<LaserSessionRecord> = keys
                .iter()
                .filter(|((owner, _), _)| *owner == user_id)
                .filter_map(|(_, id)| sessions.get(id))
                .filter(|record| {
                    let day = record.started_at.date_naive();
                    day >= from && day <= to
                })
                .cloned()
                .collect();
            rows.sort_by(|left, right| {
                right
                    .started_at
                    .cmp(&left.started_at)
                    .then_with(|| right.id.cmp(&left.id))
            });
            Ok(rows)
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

        async fn list_highlights(
            &self,
            _user_id: Uuid,
            _from: NaiveDate,
            _to: NaiveDate,
        ) -> Result<Vec<HighlightRecord>, TimeFocusError> {
            Ok(self.highlight.clone().into_iter().collect())
        }
    }

    #[derive(Default)]
    struct FakeSyncStore {
        prayer_enabled: Mutex<bool>,
        tokens: Mutex<Vec<String>>,
        excerpt: Mutex<Option<String>>,
    }

    #[async_trait]
    impl LaserSyncStore for FakeSyncStore {
        async fn prayer_auto_pause_enabled(&self, _user_id: Uuid) -> Result<bool, TimeFocusError> {
            Ok(*self.prayer_enabled.lock().unwrap())
        }

        async fn set_prayer_auto_pause(
            &self,
            _user_id: Uuid,
            enabled: bool,
        ) -> Result<bool, TimeFocusError> {
            *self.prayer_enabled.lock().unwrap() = enabled;
            Ok(enabled)
        }

        async fn drift_context(
            &self,
            _user_id: Uuid,
            _today: NaiveDate,
        ) -> Result<DriftContext, TimeFocusError> {
            Ok(DriftContext {
                highlight_title: Some("Ship the banner".to_owned()),
                highlight_incomplete: true,
                anti_vision_excerpt: self.excerpt.lock().unwrap().clone(),
            })
        }

        async fn apns_tokens(&self, _user_id: Uuid) -> Result<Vec<String>, TimeFocusError> {
            Ok(self.tokens.lock().unwrap().clone())
        }

        async fn prayer_pauses_due(
            &self,
            _now: chrono::DateTime<Utc>,
            _max_pause_minutes: i64,
        ) -> Result<Vec<super::super::ports::DuePrayerPause>, TimeFocusError> {
            Ok(vec![])
        }

        async fn set_prayer_location(
            &self,
            _user_id: Uuid,
            _latitude: f64,
            _longitude: f64,
            _utc_offset_seconds: i32,
        ) -> Result<(), TimeFocusError> {
            Ok(())
        }

        async fn prayer_pause_candidates(
            &self,
        ) -> Result<Vec<super::super::ports::PrayerPauseCandidate>, TimeFocusError> {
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

    fn service_with_sync(
        highlight: Option<HighlightRecord>,
        prayer_enabled: bool,
    ) -> (LaserService, Arc<RecordingPublisher>, Arc<FakeSyncStore>) {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let events = Arc::new(RecordingPublisher::default());
        let sync = Arc::new(FakeSyncStore::default());
        *sync.prayer_enabled.lock().unwrap() = prayer_enabled;
        let service = LaserService::new(
            Arc::new(FakeLaserStore::default()),
            Arc::new(FakeTimeFocusStore { today, highlight }),
            events.clone(),
        )
        .with_sync_store(sync.clone());
        (service, events, sync)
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
        assert_eq!(started.session.pause_kind, None);

        let paused = service.toggle(user, "key-pause").await.unwrap();
        assert!(!paused.active);
        assert!(!paused.replayed);
        assert_eq!(paused.session.id, started.session.id);
        assert!(paused.session.ended_at.is_some());
        assert_eq!(paused.session.pause_kind, Some(PauseKind::User));

        let recorded = events.events.lock().unwrap();
        assert_eq!(recorded.len(), 2, "one event per transition");
        assert!(matches!(
            recorded[0].1,
            TimeFocusEvent::LaserStateChanged {
                active: true,
                pause_kind: None,
                ..
            }
        ));
        assert!(matches!(
            recorded[1].1,
            TimeFocusEvent::LaserStateChanged {
                active: false,
                pause_kind: Some(PauseKind::User),
                ..
            }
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

    #[tokio::test]
    async fn start_and_complete_emit_active_transitions_with_requested_mode() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, events, _) = service(Some(locked_highlight(today)));
        let user = Uuid::new_v4();

        let started = service
            .start(user, "verb-start", LaserMode::DeepLock)
            .await
            .unwrap();
        assert!(started.active);
        assert_eq!(started.session.mode, "deep_lock");
        let conflict = service
            .start(user, "verb-start-2", LaserMode::Standard)
            .await
            .unwrap_err();
        assert!(matches!(conflict, TimeFocusError::LaserAlreadyActive));

        let completed = service.complete(user, "verb-complete").await.unwrap();
        assert!(!completed.active);
        assert!(completed.session.ended_at.is_some());
        assert_eq!(completed.session.pause_kind, None);
        let none_left = service.complete(user, "verb-complete-2").await.unwrap_err();
        assert!(matches!(none_left, TimeFocusError::NoActiveLaserSession));
        assert!(
            service
                .start(user, "verb-start", LaserMode::Standard)
                .await
                .unwrap()
                .replayed
        );

        let recorded = events.events.lock().unwrap();
        assert_eq!(recorded.len(), 2);
        assert!(matches!(
            recorded[1].1,
            TimeFocusEvent::LaserStateChanged {
                active: false,
                pause_kind: None,
                ..
            }
        ));
    }

    #[tokio::test]
    async fn prayer_pause_requires_enabled_rule() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, events, _) = service_with_sync(Some(locked_highlight(today)), false);
        let user = Uuid::new_v4();
        service
            .start(user, "start-1", LaserMode::Standard)
            .await
            .unwrap();
        let error = service.prayer_pause(user, "prayer-1").await.unwrap_err();
        assert!(matches!(error, TimeFocusError::PrayerAutoPauseDisabled));
        assert_eq!(
            events.events.lock().unwrap().len(),
            1,
            "only the start transition was emitted"
        );
    }

    #[tokio::test]
    async fn prayer_pause_ends_session_with_prayer_kind_and_no_bypass_entry() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, events, _) = service_with_sync(Some(locked_highlight(today)), true);
        let user = Uuid::new_v4();
        let started = service
            .start(user, "start-1", LaserMode::Standard)
            .await
            .unwrap();

        let paused = service.prayer_pause(user, "prayer-pause-1").await.unwrap();
        assert!(!paused.active);
        assert_eq!(paused.session.id, started.session.id);
        assert_eq!(paused.session.pause_kind, Some(PauseKind::Prayer));
        assert!(paused.session.ended_at.is_some());
        let replay = service.prayer_pause(user, "prayer-pause-1").await.unwrap();
        assert!(replay.replayed);

        let recorded = events.events.lock().unwrap();
        assert_eq!(recorded.len(), 2);
        assert!(matches!(
            recorded[1].1,
            TimeFocusEvent::LaserStateChanged {
                active: false,
                pause_kind: Some(PauseKind::Prayer),
                ..
            }
        ));
    }

    #[tokio::test]
    async fn sessions_returns_active_and_range_with_validation() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, _events, _) = service_with_sync(Some(locked_highlight(today)), false);
        let user = Uuid::new_v4();
        let started = service
            .start(user, "sess-start", LaserMode::Standard)
            .await
            .unwrap();
        let actual_today = Utc::now().date_naive();
        let Some(from) = actual_today.checked_sub_days(chrono::Days::new(1)) else {
            return;
        };
        let Some(to) = actual_today.checked_add_days(chrono::Days::new(1)) else {
            return;
        };
        let view = service.sessions(user, Some(from), Some(to)).await.unwrap();
        assert_eq!(view.from, from);
        assert_eq!(view.to, to);
        assert_eq!(view.sessions.len(), 1);
        assert_eq!(view.sessions[0].id, started.session.id);
        assert_eq!(
            view.active.as_ref().map(|session| session.id),
            Some(started.session.id)
        );
        assert!(service.sessions(user, Some(to), Some(from)).await.is_err());
        let too_wide = to + Duration::days(400);
        assert!(service
            .sessions(user, Some(from), Some(too_wide))
            .await
            .is_err());
    }

    #[tokio::test]
    async fn settings_toggle_and_drift_context_round_trip() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, _, sync) = service_with_sync(Some(locked_highlight(today)), false);
        let user = Uuid::new_v4();
        assert!(!service.prayer_auto_pause_enabled(user).await.unwrap());
        assert!(service.set_prayer_auto_pause(user, true).await.unwrap());
        assert!(service.prayer_auto_pause_enabled(user).await.unwrap());
        *sync.excerpt.lock().unwrap() = Some("Doomed Tuesday".to_owned());
        let context = service.drift_context(user).await.unwrap();
        assert_eq!(context.highlight_title.as_deref(), Some("Ship the banner"));
        assert!(context.highlight_incomplete);
        assert_eq!(
            context.anti_vision_excerpt.as_deref(),
            Some("Doomed Tuesday")
        );
    }

    #[tokio::test]
    async fn settings_require_the_sync_store() {
        let (service, _, _) = service(None);
        let error = service
            .prayer_auto_pause_enabled(Uuid::new_v4())
            .await
            .unwrap_err();
        assert!(matches!(error, TimeFocusError::Unavailable(_)));
    }

    #[tokio::test]
    async fn prayer_location_validates_coordinates() {
        let today = NaiveDate::from_ymd_opt(2026, 12, 14).unwrap();
        let (service, _, _) = service_with_sync(Some(locked_highlight(today)), false);
        let user = Uuid::new_v4();
        service
            .set_prayer_location(user, 30.0444, 31.2357, 7200)
            .await
            .unwrap();
        let bad_lat = service
            .set_prayer_location(user, 120.0, 31.0, 7200)
            .await
            .unwrap_err();
        assert!(matches!(bad_lat, TimeFocusError::Validation(_)));
        let bad_lon = service
            .set_prayer_location(user, 30.0, 200.0, 7200)
            .await
            .unwrap_err();
        assert!(matches!(bad_lon, TimeFocusError::Validation(_)));
        let bad_offset = service
            .set_prayer_location(user, 30.0, 31.0, 200_000)
            .await
            .unwrap_err();
        assert!(matches!(bad_offset, TimeFocusError::Validation(_)));
    }
}
