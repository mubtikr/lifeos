//! Ports for the Module 2 time/focus use cases: a tenanted store, the
//! domain-event publisher and the optional presigned-upload signer
//! (the finance/health seam pattern; transport is a follow-up).

use std::collections::BTreeMap;

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::time_focus::{
    HighlightCategory, HighlightDraft, HighlightStatus, MemoryAnchorDraft, PauseKind,
};
use uuid::Uuid;

use super::error::TimeFocusError;
use super::event::{LaserSyncEnvelope, TimeFocusEvent};

/// One stored Daily Highlight (`daily_highlights`, Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HighlightRecord {
    /// Primary key.
    pub id: Uuid,
    /// The calendar day the Highlight belongs to.
    pub date: NaiveDate,
    /// The non-negotiable itself.
    pub title: String,
    /// Why it matters.
    pub category: HighlightCategory,
    /// Optional scheduled window start.
    pub scheduled_start: Option<DateTime<Utc>>,
    /// Optional scheduled window end.
    pub scheduled_end: Option<DateTime<Utc>>,
    /// Lifecycle status.
    pub status: HighlightStatus,
    /// Optional blocker tag.
    pub blocker_tag: Option<String>,
    /// Optimistic version (LWW).
    pub version: i64,
    /// When the Evening Shutdown closed it.
    pub completed_at: Option<DateTime<Utc>>,
    /// Last write time.
    pub updated_at: DateTime<Utc>,
}

/// One stored Evening Memory Anchor (`memory_anchors`, Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemoryAnchorRecord {
    /// Primary key.
    pub id: Uuid,
    /// The calendar day the anchor belongs to.
    pub date: NaiveDate,
    /// The single distinguishing sentence.
    pub sentence: String,
    /// Optional object-storage key of the day's photo.
    pub photo_r2_key: Option<String>,
    /// Energy Level, 1–5.
    pub energy_rating: Option<i16>,
    /// Focus Integrity, 1–5.
    pub focus_rating: Option<i16>,
    /// Optimistic version (LWW).
    pub version: i64,
    /// Last write time.
    pub updated_at: DateTime<Utc>,
}

/// The outcome of one optimistic-version update.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum HighlightUpdate {
    /// The write won and produced the new row.
    Updated(HighlightRecord),
    /// The stored row moved ahead; the latest row must be returned as 409.
    Stale(HighlightRecord),
}

/// A signed direct-upload instruction for one Memory Strip photo.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SignedUpload {
    /// Presigned HTTP `PUT` URL.
    pub upload_url: String,
    /// When the URL stops working.
    pub expires_at: DateTime<Utc>,
}

/// A signed direct-download instruction for one stored Memory Strip photo.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SignedDownload {
    /// Presigned HTTP `GET` URL.
    pub download_url: String,
    /// When the URL stops working.
    pub expires_at: DateTime<Utc>,
}

/// Tenanted persistence port for Module 2 time/focus.
#[async_trait]
pub trait TimeFocusStore: Send + Sync {
    /// Today's date in the user's stored timezone (`users.timezone`).
    async fn today_in_user_timezone(&self, user_id: Uuid) -> Result<NaiveDate, TimeFocusError>;

    /// The day's Highlight, when one exists.
    async fn find_highlight(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<HighlightRecord>, TimeFocusError>;

    /// The Highlight written with `client_event_id`, for replay detection.
    async fn find_highlight_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<HighlightRecord>, TimeFocusError>;

    /// Locks (creates or edits) the day's single Highlight.
    async fn lock_highlight(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        client_event_id: &str,
        draft: &HighlightDraft,
    ) -> Result<HighlightRecord, TimeFocusError>;

    /// Applies one optimistic-version update; a stale version changes nothing.
    async fn update_highlight(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        expected_version: i64,
        draft: &HighlightDraft,
        status: HighlightStatus,
    ) -> Result<HighlightUpdate, TimeFocusError>;

    /// The anchor written with `client_event_id`, for replay detection.
    async fn find_anchor_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError>;

    /// Upserts the day's single Memory Anchor; `true` when the row was created.
    async fn upsert_anchor(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        client_event_id: &str,
        draft: &MemoryAnchorDraft,
    ) -> Result<(MemoryAnchorRecord, bool), TimeFocusError>;

    /// The user's anchors within `from..=to`, ordered by date.
    async fn list_anchors(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<MemoryAnchorRecord>, TimeFocusError>;

    /// The user's Highlights within `from..=to`, ordered by date.
    async fn highlights_in_range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<HighlightRecord>, TimeFocusError>;
    /// One anchor by id (tenancy-safe `None`).
    async fn find_anchor(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError>;

    /// The anchor stored for `date`, when one exists.
    async fn find_anchor_by_date(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError>;

    /// Replaces the content of one owned anchor; `None` when not owned.
    async fn update_anchor(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
        draft: &MemoryAnchorDraft,
    ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError>;

    /// Deletes one owned anchor; `false` when it did not exist.
    async fn delete_anchor(&self, user_id: Uuid, anchor_id: Uuid) -> Result<bool, TimeFocusError>;
}

/// Domain-event port for Module 2 time/focus.
#[async_trait]
pub trait TimeFocusEventPublisher: Send + Sync {
    /// Publishes one event for the given user.
    async fn publish(&self, user_id: Uuid, event: TimeFocusEvent);
}

/// One validated telemetry block ready for persistence.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TelemetryBlockRecord {
    /// Client-generated deduplication key.
    pub client_event_id: String,
    /// Block start.
    pub started_at: DateTime<Utc>,
    /// Block length in seconds.
    pub duration_sec: i32,
    /// Originating device id, when known.
    pub device_id: Option<Uuid>,
    /// Frontmost application bundle id.
    pub app_bundle_id: Option<String>,
    /// Browser domain with query params stripped.
    pub sanitized_domain: Option<String>,
    /// Focus bucket (`deep_work|work_maintenance|drift|other`).
    pub focus_class: String,
}

/// The outcome of one idempotent batch ingest.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TelemetryInsertOutcome {
    /// Blocks newly persisted.
    pub persisted: u32,
    /// Blocks already stored (same `client_event_id` + `started_at`).
    pub duplicates: u32,
}

/// Aggregated seconds per focus bucket for one user-day.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct FocusSummary {
    /// Deep Work seconds.
    pub deep_work_sec: i64,
    /// Work Maintenance seconds.
    pub work_maintenance_sec: i64,
    /// Drift seconds.
    pub drift_sec: i64,
    /// Unclassified seconds.
    pub other_sec: i64,
    /// Total tracked seconds.
    pub total_sec: i64,
}

/// One stored Laser session (`laser_sessions`, Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LaserSessionRecord {
    /// Primary key.
    pub id: Uuid,
    /// The Highlight the session serves, when still linked.
    pub highlight_id: Option<Uuid>,
    /// Session start.
    pub started_at: DateTime<Utc>,
    /// Session end; `None` while active.
    pub ended_at: Option<DateTime<Utc>>,
    /// `standard|deep_lock|research`.
    pub mode: String,
    /// Deduplication key of the toggle that produced this row.
    pub client_event_id: Option<String>,
    /// Provenance of the pause (`user|prayer|system`); `None` while active.
    pub pause_kind: Option<PauseKind>,
}

/// Context the macOS Drift Interceptor banner renders (TASK-107,
/// extended by T-API-04 with drift telemetry and active Laser state).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DriftContext {
    /// Today's Highlight title, when one exists.
    pub highlight_title: Option<String>,
    /// True only while today's Highlight is locked and not completed.
    pub highlight_incomplete: bool,
    /// Sanitized excerpt (≤280 chars) of the Anti-Vision narrative.
    pub anti_vision_excerpt: Option<String>,
    /// Scheduled Highlight window end (RFC 3339), when planned.
    pub highlight_scheduled_end: Option<DateTime<Utc>>,
    /// Drift seconds tracked today converted to whole minutes.
    pub drift_minutes: i64,
    /// Most recent sanitized drift domain today, when any.
    pub sanitized_domain: Option<String>,
    /// True while a Laser session is active.
    pub laser_active: bool,
    /// Active Laser mode (`standard|deep_lock|research`), when active.
    pub mode: Option<String>,
    /// Instant the context was generated.
    pub generated_at: DateTime<Utc>,
}

impl Default for DriftContext {
    fn default() -> Self {
        Self {
            highlight_title: None,
            highlight_incomplete: false,
            anti_vision_excerpt: None,
            highlight_scheduled_end: None,
            drift_minutes: 0,
            sanitized_domain: None,
            laser_active: false,
            mode: None,
            generated_at: Utc::now(),
        }
    }
}

/// One persisted bypass event (`laser_bypass_events`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BypassEventRecord {
    /// Primary key.
    pub id: Uuid,
    /// Active Laser session at capture time, when one existed.
    pub session_id: Option<Uuid>,
    /// Producer-generated dedup key.
    pub client_event_id: String,
    /// Bypass channel (`notification`, `banner`, `lock_screen`, ...).
    pub channel: String,
    /// Sanitized destination domain, when applicable.
    pub domain: Option<String>,
    /// Short user statement recorded with the bypass.
    pub statement: Option<String>,
    /// Emergency reason, when the bypass override was used.
    pub emergency_reason: Option<String>,
    /// When the bypass happened.
    pub occurred_at: DateTime<Utc>,
    /// Persistence instant.
    pub created_at: DateTime<Utc>,
}

/// One new bypass event from a client outbox.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewBypassEvent {
    /// Producer-generated dedup key.
    pub client_event_id: String,
    /// Bypass channel.
    pub channel: String,
    /// Sanitized destination domain.
    pub domain: Option<String>,
    /// Short user statement.
    pub statement: Option<String>,
    /// Emergency reason.
    pub emergency_reason: Option<String>,
    /// When the bypass happened.
    pub occurred_at: DateTime<Utc>,
}

/// Outcome of one idempotent bypass-event insert.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BypassEventOutcome {
    /// The stored row (newly inserted or replayed).
    pub event: BypassEventRecord,
    /// True only for the call that inserted the row.
    pub persisted: bool,
}

/// Aggregated bypass summary for a date range.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BypassSummary {
    /// Range start instant.
    pub from: DateTime<Utc>,
    /// Range end instant.
    pub to: DateTime<Utc>,
    /// Total bypass events in the range.
    pub total: u32,
    /// Counts keyed by channel.
    pub by_channel: BTreeMap<String, u32>,
    /// Counts keyed by sanitized domain (only events with a domain).
    pub by_domain: BTreeMap<String, u32>,
}

/// One persisted drift event (`laser_drift_events`).
#[derive(Debug, Clone, PartialEq)]
pub struct DriftEventRecord {
    /// Primary key.
    pub id: Uuid,
    /// Producer-generated dedup key.
    pub client_event_id: String,
    /// `ack|dismiss|closed_tab|returned`.
    pub event_type: String,
    /// Sanitized destination domain, when applicable.
    pub domain: Option<String>,
    /// Drift minutes reported with the event.
    pub drift_minutes: Option<f64>,
    /// When the event happened.
    pub occurred_at: DateTime<Utc>,
    /// Persistence instant.
    pub created_at: DateTime<Utc>,
}

/// One new drift event from a client outbox.
#[derive(Debug, Clone, PartialEq)]
pub struct NewDriftEvent {
    /// Producer-generated dedup key.
    pub client_event_id: String,
    /// `ack|dismiss|closed_tab|returned`.
    pub event_type: String,
    /// Sanitized destination domain.
    pub domain: Option<String>,
    /// Drift minutes reported with the event.
    pub drift_minutes: Option<f64>,
    /// When the event happened.
    pub occurred_at: DateTime<Utc>,
}

/// Outcome of one idempotent drift-event insert.
#[derive(Debug, Clone, PartialEq)]
pub struct DriftEventOutcome {
    /// The stored row (newly inserted or replayed).
    pub event: DriftEventRecord,
    /// True only for the call that inserted the row.
    pub persisted: bool,
}

/// Persisted Focus Shield drift settings (`laser_drift_settings`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DriftSettings {
    /// Whether drift interceptors are enabled.
    pub enabled: bool,
    /// `low|medium|high`.
    pub sensitivity: String,
    /// Grace period in minutes before an intervention.
    pub grace_minutes: i32,
    /// Last write instant.
    pub updated_at: DateTime<Utc>,
}

/// Tenanted persistence port for passive telemetry (TASK-106).
#[async_trait]
pub trait TelemetryStore: Send + Sync {
    /// Today's date in the user's stored timezone (`users.timezone`).
    async fn today_in_user_timezone(&self, user_id: Uuid) -> Result<NaiveDate, TimeFocusError>;

    /// Inserts blocks idempotently on `(user_id, client_event_id, started_at)`.
    async fn insert_telemetry_blocks(
        &self,
        user_id: Uuid,
        blocks: &[TelemetryBlockRecord],
    ) -> Result<TelemetryInsertOutcome, TimeFocusError>;

    /// The Highlight locked for `date`, when one exists (popover status).
    async fn highlight_for_day(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<HighlightRecord>, TimeFocusError>;

    /// Aggregated focus seconds for `date` in the user's timezone.
    async fn focus_summary(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<FocusSummary, TimeFocusError>;

    /// The user's currently active Laser session, when one exists.
    async fn active_laser_session(
        &self,
        user_id: Uuid,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError>;

    /// Block-level telemetry stored for `date` in the user's timezone,
    /// ordered by block start.
    async fn list_telemetry_blocks(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<TelemetryBlockRecord>, TimeFocusError>;
}

/// Tenanted persistence port for Laser Mode sessions (TASK-106).
#[async_trait]
pub trait LaserStore: Send + Sync {
    /// The user's currently active Laser session, when one exists.
    async fn active_laser_session(
        &self,
        user_id: Uuid,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError>;

    /// The session written with `client_event_id`, for replay detection.
    async fn find_laser_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError>;

    /// Starts a new active session for `highlight_id`; `None` when another
    /// session is already active (single-active invariant).
    async fn start_laser(
        &self,
        user_id: Uuid,
        highlight_id: Uuid,
        mode: &str,
        client_event_id: &str,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError>;

    /// Pauses the active session with a pause provenance; `None` when it was
    /// already paused.
    async fn pause_laser(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        client_event_id: &str,
        pause_kind: PauseKind,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError>;

    /// Completes (ends) the active session with no pause provenance.
    async fn complete_laser(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError>;

    /// Sessions whose `started_at` falls inside the user-local day range
    /// `[from, to]`, newest first.
    async fn laser_sessions_between(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<LaserSessionRecord>, TimeFocusError>;
}

/// Fan-out port for `laser.sync` envelopes to paired user devices (TASK-107).
#[async_trait]
pub trait LaserSyncBroadcaster: Send + Sync {
    /// Publishes one envelope to every live socket of `user_id`.
    async fn broadcast(&self, user_id: Uuid, envelope: &LaserSyncEnvelope);
}

/// Tenanted settings, drift context and push-token port for Laser sync
/// (TASK-107).
#[async_trait]
pub trait LaserSyncStore: Send + Sync {
    /// Whether `prayer_auto_pause` is enabled for the user (default `false`).
    async fn prayer_auto_pause_enabled(&self, user_id: Uuid) -> Result<bool, TimeFocusError>;

    /// Upserts the `prayer_auto_pause` rule and returns the stored value.
    async fn set_prayer_auto_pause(
        &self,
        user_id: Uuid,
        enabled: bool,
    ) -> Result<bool, TimeFocusError>;

    /// Today's Highlight + Anti-Vision excerpt for the drift banner.
    async fn drift_context(
        &self,
        user_id: Uuid,
        today: NaiveDate,
    ) -> Result<DriftContext, TimeFocusError>;

    /// APNs tokens of the user's push-capable devices.
    async fn apns_tokens(&self, user_id: Uuid) -> Result<Vec<String>, TimeFocusError>;

    /// Prayer-paused sessions whose 20-minute resume window has elapsed and
    /// that have no later session (candidates for auto-resume).
    async fn prayer_pauses_due(
        &self,
        now: DateTime<Utc>,
        max_pause_minutes: i64,
    ) -> Result<Vec<DuePrayerPause>, TimeFocusError>;

    /// Stores the user's prayer coordinates on the `prayer_auto_pause` rule
    /// so the background Adhan job can run without a foreground client.
    async fn set_prayer_location(
        &self,
        user_id: Uuid,
        latitude: f64,
        longitude: f64,
        utc_offset_seconds: i32,
    ) -> Result<(), TimeFocusError>;

    /// Every active Laser session of a user with an enabled
    /// `prayer_auto_pause` rule and stored prayer coordinates.
    async fn prayer_pause_candidates(&self) -> Result<Vec<PrayerPauseCandidate>, TimeFocusError>;

    /// Whether the user consented to storing location (`prayer_settings`);
    /// `None` when the user never saved prayer settings.
    async fn prayer_location_consent(&self, user_id: Uuid) -> Result<Option<bool>, TimeFocusError>;

    /// Stored Focus Shield drift settings, creating defaults when absent.
    async fn drift_settings(&self, user_id: Uuid) -> Result<DriftSettings, TimeFocusError>;

    /// Upserts the Focus Shield drift settings and returns the stored row.
    async fn set_drift_settings(
        &self,
        user_id: Uuid,
        enabled: bool,
        sensitivity: &str,
        grace_minutes: i32,
    ) -> Result<DriftSettings, TimeFocusError>;

    /// Persists one bypass event idempotently on `(user_id, client_event_id)`,
    /// linking the user's active Laser session when present.
    async fn record_bypass_event(
        &self,
        user_id: Uuid,
        new: &NewBypassEvent,
    ) -> Result<BypassEventOutcome, TimeFocusError>;

    /// Lists bypass events within `[from, to]`, newest first.
    async fn list_bypass_events(
        &self,
        user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<BypassEventRecord>, TimeFocusError>;

    /// Persists one drift event idempotently on `(user_id, client_event_id)`.
    async fn record_drift_event(
        &self,
        user_id: Uuid,
        new: &NewDriftEvent,
    ) -> Result<DriftEventOutcome, TimeFocusError>;
}

/// One active Laser session eligible for the background Adhan check.
#[derive(Debug, Clone, PartialEq)]
pub struct PrayerPauseCandidate {
    /// Tenant owning the session and rule.
    pub user_id: Uuid,
    /// Prayer latitude in decimal degrees.
    pub latitude: f64,
    /// Prayer longitude in decimal degrees.
    pub longitude: f64,
    /// Fixed civil UTC offset in seconds.
    pub utc_offset_seconds: i32,
    /// `users.timezone` (IANA name) for the local calendar day.
    pub timezone: String,
    /// The active `laser_sessions` row.
    pub session_id: Uuid,
    /// `standard|deep_lock|research`.
    pub mode: String,
    /// Most recent prayer pause end, for once-per-Adhan deduplication.
    pub last_prayer_pause_at: Option<DateTime<Utc>>,
}

/// One prayer-paused session eligible for auto-resume (TASK-107).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DuePrayerPause {
    /// Owner of the paused session.
    pub user_id: Uuid,
    /// The paused `laser_sessions` row.
    pub session_id: Uuid,
    /// The Highlight the resumed session continues serving.
    pub highlight_id: Option<Uuid>,
    /// `standard|deep_lock|research`.
    pub mode: String,
}

/// Direct-to-storage presigner for Memory Strip photos (R2/Garage, S3 SigV4).
pub trait PhotoUploadSigner: Send + Sync {
    /// Signs one HTTP `PUT` for `photo_key`, valid for `expires_in`.
    fn sign_put(
        &self,
        photo_key: &str,
        content_type: &str,
        expires_in: std::time::Duration,
    ) -> Result<SignedUpload, TimeFocusError>;

    /// Signs one HTTP `GET` for a stored `photo_key`, valid for `expires_in`.
    fn sign_get(
        &self,
        photo_key: &str,
        expires_in: std::time::Duration,
    ) -> Result<SignedDownload, TimeFocusError>;
}
