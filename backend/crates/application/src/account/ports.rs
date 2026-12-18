//! Ports for the account/settings/quick-capture/today use cases (T-API-01).

use std::collections::BTreeMap;

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use serde_json::Value;
use thiserror::Error;
use uuid::Uuid;

/// Typed account failures mapped to RFC 7807 Problem Details at the HTTP edge.
#[derive(Debug, Error)]
pub enum AccountError {
    /// Body/field validation failed (422 `validation_error` with `fields`).
    #[error("{message}")]
    Validation {
        /// Human-readable summary (clients render structured `fields` instead).
        message: String,
        /// Field name to machine-readable reason.
        fields: BTreeMap<String, String>,
    },
    /// Requested resource does not exist for this user (tenancy-safe 404).
    #[error("not found")]
    NotFound,
    /// Device referenced by the request is not active under this account.
    #[error("device not found")]
    DeviceNotFound,
    /// Persistence failure; driver text never reaches clients.
    #[error("persistence failure")]
    Store(String),
}

impl AccountError {
    /// Builds a validation error for one field.
    pub fn field(field: &str, message: impl Into<String>) -> Self {
        let mut fields = BTreeMap::new();
        fields.insert(field.to_owned(), message.into());
        Self::Validation {
            message: format!("{field} is invalid"),
            fields,
        }
    }

    /// Builds a validation error from multiple fields.
    pub fn fields(fields: BTreeMap<String, String>) -> Self {
        Self::Validation {
            message: "one or more fields are invalid".to_owned(),
            fields,
        }
    }
}

/// Synced account preferences (offline-first clients push/pull this row).
#[derive(Debug, Clone)]
pub struct Preferences {
    /// `system`, `light` or `dark`.
    pub theme_mode: String,
    /// BCP-47-ish locale tag (falls back to the account locale).
    pub locale: Option<String>,
    /// Notification preferences blob.
    pub notifications: Value,
    /// Optional client grace-mode sync payload.
    pub grace_mode: Option<Value>,
}

impl Default for Preferences {
    fn default() -> Self {
        Self {
            theme_mode: "system".to_owned(),
            locale: None,
            notifications: serde_json::json!({}),
            grace_mode: None,
        }
    }
}

/// Account summary row (no secrets).
#[derive(Debug, Clone)]
pub struct SummaryRecord {
    /// Login email.
    pub email: String,
    /// Optional display name.
    pub display_name: Option<String>,
    /// IANA timezone.
    pub timezone: String,
    /// UI locale.
    pub locale: String,
    /// Account creation timestamp.
    pub created_at: DateTime<Utc>,
}

/// Latest completed export job metadata shown on the account screen.
#[derive(Debug, Clone)]
pub struct LatestExport {
    /// Export job id.
    pub job_id: Uuid,
    /// `json`.
    pub format: String,
    /// Export schema version.
    pub schema_version: i32,
    /// Serialized payload size in bytes.
    pub size_bytes: i64,
    /// When the payload was generated.
    pub generated_at: DateTime<Utc>,
}

/// Export job row returned by the job endpoints.
#[derive(Debug, Clone)]
pub struct ExportJob {
    /// Job id.
    pub id: Uuid,
    /// `ready` (all small exports complete synchronously) or `failed`.
    pub status: String,
    /// `json`.
    pub format: String,
    /// Export schema version.
    pub schema_version: i32,
    /// Serialized export payload (only on `GET /account/export/{id}`).
    pub payload: Option<Value>,
    /// Serialized payload size in bytes.
    pub size_bytes: Option<i64>,
    /// When the payload was generated.
    pub generated_at: Option<DateTime<Utc>>,
    /// Machine-readable failure code, when failed.
    pub error_code: Option<String>,
    /// Creation timestamp.
    pub created_at: DateTime<Utc>,
}

/// Grace/focus settings persisted on the account row.
#[derive(Debug, Clone, Copy)]
pub struct FocusSettings {
    /// Whether grace mode is enabled.
    pub grace_mode: bool,
    /// Inclusive last day of grace mode.
    pub until: Option<NaiveDate>,
    /// True while grace mode is enabled and not past `until`.
    pub active: bool,
}

/// Parameters of one idempotent quick capture write.
#[derive(Debug, Clone)]
pub struct NewQuickCapture {
    /// Generated capture id (used only when the insert wins).
    pub id: Uuid,
    /// `expense`, `task`, `idea` or `book_quote`.
    pub kind: String,
    /// Validated payload blob.
    pub payload: Value,
    /// Client-generated event id (dedupe key fallback).
    pub client_event_id: String,
    /// Idempotency key (header or client event id).
    pub idempotency_key: String,
    /// When the capture happened on the client.
    pub captured_at: DateTime<Utc>,
    /// Optional source surface (`today`, `widget`, ...).
    pub source: Option<String>,
}

/// Stored quick capture (deduped replay returns the original row).
#[derive(Debug, Clone)]
pub struct QuickCapture {
    /// Capture id.
    pub id: Uuid,
    /// Capture kind.
    pub kind: String,
    /// `queued` until a module worker promotes it.
    pub status: String,
    /// Optional promoted target type.
    pub target_type: Option<String>,
    /// Optional promoted target id.
    pub target_id: Option<Uuid>,
    /// Client event id echoed back.
    pub client_event_id: String,
    /// Capture timestamp.
    pub captured_at: DateTime<Utc>,
}

/// Today's Highlight projection.
#[derive(Debug, Clone)]
pub struct HighlightSnapshot {
    /// Highlight id.
    pub id: Uuid,
    /// Title.
    pub title: String,
    /// `urgency`, `satisfaction` or `joy`.
    pub category: String,
    /// Planned start.
    pub scheduled_start: Option<DateTime<Utc>>,
    /// Planned end.
    pub scheduled_end: Option<DateTime<Utc>>,
    /// `locked` or `completed`.
    pub status: String,
}

/// Today's Evening Memory Anchor projection.
#[derive(Debug, Clone)]
pub struct AnchorSnapshot {
    /// Anchor id.
    pub id: Uuid,
    /// One-sentence memory.
    pub sentence: String,
    /// Optional 1..=5 energy rating.
    pub energy_rating: Option<i16>,
    /// Optional 1..=5 focus rating.
    pub focus_rating: Option<i16>,
}

/// One upcoming calendar/external item.
#[derive(Debug, Clone)]
pub struct NextUpItem {
    /// Source row id.
    pub id: Uuid,
    /// Title.
    pub title: String,
    /// Start time (or due time for tasks).
    pub starts_at: DateTime<Utc>,
    /// Optional end time.
    pub ends_at: Option<DateTime<Utc>>,
    /// `clickup` or `calendar`.
    pub source: String,
}

/// One habit row with today's completion and momentum.
#[derive(Debug, Clone)]
pub struct HabitSnapshot {
    /// Habit id.
    pub habit_id: Uuid,
    /// Habit title.
    pub title: String,
    /// Owning pillar key.
    pub pillar_key: String,
    /// True when a `done` log exists for the requested date.
    pub done_today: bool,
    /// Momentum score rounded to two decimals (decimal string).
    pub momentum_score: String,
}

/// The raw aggregate behind `GET /today`.
#[derive(Debug, Clone)]
pub struct TodaySnapshot {
    /// Highlight for the date, when set.
    pub highlight: Option<HighlightSnapshot>,
    /// Memory anchor for the date, when set.
    pub memory_anchor: Option<AnchorSnapshot>,
    /// Transactions awaiting triage.
    pub pending_transactions: i64,
    /// Calendar proposals awaiting a decision.
    pub pending_proposals: i64,
    /// Upcoming items across sources, soonest first (max 10).
    pub next_up: Vec<NextUpItem>,
    /// Habits with today's completion state.
    pub habits: Vec<HabitSnapshot>,
}

/// The raw counters behind `GET /modules/summary`.
#[derive(Debug, Clone)]
pub struct ModulesRecord {
    /// Transactions awaiting triage.
    pub pending_transactions: i64,
    /// Prayer logs recorded for the local date.
    pub prayer_logs_today: i64,
    /// Total habits.
    pub habits_total: i64,
    /// Habits completed for the local date.
    pub habits_done_today: i64,
    /// Mean momentum score across habits (2dp decimal string), if any.
    pub average_momentum: Option<String>,
    /// Knowledge items currently in progress.
    pub reading_now_count: i64,
    /// Title of the most recently touched in-progress item.
    pub reading_now_title: Option<String>,
    /// Active subscriptions renewing within 30 days.
    pub renewal_count: i64,
    /// Calendar proposals awaiting a decision.
    pub pending_proposals: i64,
}

/// Persistence port for account/settings/quick-capture/today reads and writes.
#[async_trait]
pub trait AccountStore: Send + Sync {
    /// Loads account summary fields.
    async fn summary(&self, user_id: Uuid) -> Result<Option<SummaryRecord>, AccountError>;
    /// Loads metadata of the latest ready export job.
    async fn latest_export(&self, user_id: Uuid) -> Result<Option<LatestExport>, AccountError>;
    /// Loads synced preferences (with account-locale fallback).
    async fn preferences(&self, user_id: Uuid) -> Result<Preferences, AccountError>;
    /// Upserts synced preferences and mirrors the locale onto the account row.
    async fn save_preferences(
        &self,
        user_id: Uuid,
        preferences: &Preferences,
    ) -> Result<Preferences, AccountError>;
    /// Reads the grace/focus settings.
    async fn focus_settings(
        &self,
        user_id: Uuid,
    ) -> Result<(bool, Option<NaiveDate>), AccountError>;
    /// Writes the grace-mode end date (`None` clears it).
    async fn set_grace_until(
        &self,
        user_id: Uuid,
        until: Option<NaiveDate>,
    ) -> Result<(bool, Option<NaiveDate>), AccountError>;
    /// Reads the distraction-blocker flag.
    async fn distraction_blocker(&self, user_id: Uuid) -> Result<bool, AccountError>;
    /// Writes the distraction-blocker flag.
    async fn set_distraction_blocker(
        &self,
        user_id: Uuid,
        enabled: bool,
    ) -> Result<bool, AccountError>;
    /// Inserts a completed export job.
    async fn insert_export_job(
        &self,
        user_id: Uuid,
        format: &str,
        schema_version: i32,
        payload: &Value,
        size_bytes: i64,
        generated_at: DateTime<Utc>,
    ) -> Result<ExportJob, AccountError>;
    /// Loads one export job owned by the account.
    async fn find_export_job(
        &self,
        user_id: Uuid,
        job_id: Uuid,
    ) -> Result<Option<ExportJob>, AccountError>;
    /// Returns whether `device_id` is a live, owned device.
    async fn is_active_device(&self, user_id: Uuid, device_id: Uuid) -> Result<bool, AccountError>;
    /// Inserts a quick capture unless an idempotent row exists; returns the
    /// stored row and whether the insert won.
    async fn create_quick_capture(
        &self,
        user_id: Uuid,
        capture: &NewQuickCapture,
    ) -> Result<(QuickCapture, bool), AccountError>;
    /// Aggregates today's cockpit data for one local date.
    async fn today(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        now: DateTime<Utc>,
    ) -> Result<TodaySnapshot, AccountError>;
    /// Resolves "today" in the account's IANA timezone.
    async fn resolve_local_date(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<NaiveDate, AccountError>;
    /// Aggregates module counters for one local date.
    async fn modules_summary(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        now: DateTime<Utc>,
    ) -> Result<ModulesRecord, AccountError>;
}
