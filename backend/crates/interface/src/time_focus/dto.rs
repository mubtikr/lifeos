//! Request/response bodies for `/api/v1/highlights/*` and
//! `/api/v1/memory-anchors*` (TASK-103A).

use chrono::{DateTime, NaiveDate, Utc};
use std::collections::BTreeMap;

use lifeos_application::time_focus::ports::{
    BypassEventRecord, DriftEventRecord, DriftSettings, HighlightRecord, LaserSessionRecord,
    MemoryAnchorRecord, SignedDownload, TelemetryBlockRecord,
};
use lifeos_application::time_focus::service::{
    Filmstrip, FilmstripSlot, LockHighlightCommand, PhotoUpload, PhotoUploadCommand,
    UpdateAnchorCommand, UpdateHighlightCommand, UpsertAnchorCommand,
};
use lifeos_application::time_focus::{
    LaserSessionsView, SummaryView, TimeFocusError, TimelineView,
};
use lifeos_domain::time_focus::{
    FocusClass, HighlightCategory, HighlightStatus, TelemetryBlockInput,
};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// One stored Daily Highlight.
#[derive(Debug, Serialize, ToSchema)]
pub struct HighlightDto {
    /// Primary key.
    pub id: Uuid,
    /// The calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
    /// The non-negotiable itself.
    pub title: String,
    /// `urgency`, `satisfaction` or `joy`.
    pub category: String,
    /// Optional scheduled window start (RFC 3339).
    pub scheduled_start: Option<String>,
    /// Optional scheduled window end (RFC 3339).
    pub scheduled_end: Option<String>,
    /// `locked` or `completed`.
    pub status: String,
    /// Optional blocker tag.
    pub blocker_tag: Option<String>,
    /// Optimistic version (send it back on PATCH).
    pub version: i64,
    /// When the Evening Shutdown closed it (RFC 3339).
    pub completed_at: Option<String>,
    /// Last write time (RFC 3339).
    pub updated_at: String,
}

impl From<HighlightRecord> for HighlightDto {
    fn from(record: HighlightRecord) -> Self {
        Self {
            id: record.id,
            date: record.date,
            title: record.title,
            category: record.category.as_str().to_owned(),
            scheduled_start: record.scheduled_start.map(|value| value.to_rfc3339()),
            scheduled_end: record.scheduled_end.map(|value| value.to_rfc3339()),
            status: record.status.as_str().to_owned(),
            blocker_tag: record.blocker_tag,
            version: record.version,
            completed_at: record.completed_at.map(|value| value.to_rfc3339()),
            updated_at: record.updated_at.to_rfc3339(),
        }
    }
}

/// `GET /api/v1/highlights/today` response (the day's Highlight, if locked).
#[derive(Debug, Serialize, ToSchema)]
pub struct TodayHighlightResponse {
    /// The day's Highlight, or `null` when none exists yet.
    pub highlight: Option<HighlightDto>,
}

/// `GET /api/v1/highlights/range` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct HighlightRangeResponse {
    /// First calendar day of the requested range (inclusive).
    pub from: NaiveDate,
    /// Last calendar day of the requested range (inclusive).
    pub to: NaiveDate,
    /// Highlights in the range, ordered by date.
    pub highlights: Vec<HighlightDto>,
}

/// One stored Evening Memory Anchor.
#[derive(Debug, Serialize, ToSchema)]
pub struct MemoryAnchorDto {
    /// Primary key.
    pub id: Uuid,
    /// The calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
    /// The single distinguishing sentence.
    pub sentence: String,
    /// Object-storage key of the day's photo, when uploaded.
    pub photo_r2_key: Option<String>,
    /// Energy Level, 1–5.
    pub energy_rating: Option<i16>,
    /// Focus Integrity, 1–5.
    pub focus_rating: Option<i16>,
    /// Optimistic version.
    pub version: i64,
    /// Last write time (RFC 3339).
    pub updated_at: String,
}

impl From<MemoryAnchorRecord> for MemoryAnchorDto {
    fn from(record: MemoryAnchorRecord) -> Self {
        Self {
            id: record.id,
            date: record.date,
            sentence: record.sentence,
            photo_r2_key: record.photo_r2_key,
            energy_rating: record.energy_rating,
            focus_rating: record.focus_rating,
            version: record.version,
            updated_at: record.updated_at.to_rfc3339(),
        }
    }
}

/// `POST /api/v1/highlights/today` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct LockHighlightRequest {
    /// The day (`YYYY-MM-DD`); defaults to today in the user's timezone.
    pub date: Option<NaiveDate>,
    /// The non-negotiable itself.
    pub title: String,
    /// `urgency`, `satisfaction` or `joy`.
    pub category: String,
    /// Optional scheduled window start (RFC 3339).
    pub scheduled_start: Option<DateTime<Utc>>,
    /// Optional scheduled window end (RFC 3339).
    pub scheduled_end: Option<DateTime<Utc>>,
    /// Optional blocker tag.
    pub blocker_tag: Option<String>,
}

impl LockHighlightRequest {
    /// Converts the wire body into the use-case command.
    pub fn into_command(self) -> Result<LockHighlightCommand, TimeFocusError> {
        Ok(LockHighlightCommand {
            date: self.date,
            title: self.title,
            category: parse_category(&self.category)?,
            scheduled_start: self.scheduled_start,
            scheduled_end: self.scheduled_end,
            blocker_tag: self.blocker_tag,
        })
    }
}

/// `PATCH /api/v1/highlights/today` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateHighlightRequest {
    /// The day (`YYYY-MM-DD`); defaults to today in the user's timezone.
    pub date: Option<NaiveDate>,
    /// The optimistic version the client last read.
    pub version: i64,
    /// The non-negotiable itself.
    pub title: String,
    /// `urgency`, `satisfaction` or `joy`.
    pub category: String,
    /// Optional scheduled window start (replaces the stored one).
    pub scheduled_start: Option<DateTime<Utc>>,
    /// Optional scheduled window end (replaces the stored one).
    pub scheduled_end: Option<DateTime<Utc>>,
    /// Optional blocker tag (replaces the stored one).
    pub blocker_tag: Option<String>,
    /// Optional lifecycle transition (`completed`).
    pub status: Option<String>,
}

impl UpdateHighlightRequest {
    /// Converts the wire body into the use-case command.
    pub fn into_command(self) -> Result<UpdateHighlightCommand, TimeFocusError> {
        let status = self
            .status
            .as_deref()
            .map(|raw| {
                HighlightStatus::parse(raw).ok_or_else(|| {
                    TimeFocusError::Validation(format!("unknown Highlight status: {raw}"))
                })
            })
            .transpose()?;
        Ok(UpdateHighlightCommand {
            date: self.date,
            version: self.version,
            title: self.title,
            category: parse_category(&self.category)?,
            scheduled_start: self.scheduled_start,
            scheduled_end: self.scheduled_end,
            blocker_tag: self.blocker_tag,
            status,
        })
    }
}

/// `POST /api/v1/highlights/today` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct HighlightResponse {
    /// The stored Highlight.
    pub highlight: HighlightDto,
    /// True when the `Idempotency-Key` had already been used.
    pub replayed: bool,
}

/// `POST /api/v1/memory-anchors` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpsertAnchorRequest {
    /// The day (`YYYY-MM-DD`); defaults to today in the user's timezone.
    pub date: Option<NaiveDate>,
    /// The single distinguishing sentence.
    pub sentence: String,
    /// Object-storage key from `/memory-anchors/photo-upload`.
    pub photo_r2_key: Option<String>,
    /// Energy Level, 1–5.
    pub energy_rating: Option<i16>,
    /// Focus Integrity, 1–5.
    pub focus_rating: Option<i16>,
}

impl UpsertAnchorRequest {
    /// Converts the wire body into the use-case command.
    #[must_use]
    pub fn into_command(self) -> UpsertAnchorCommand {
        UpsertAnchorCommand {
            date: self.date,
            sentence: self.sentence,
            photo_r2_key: self.photo_r2_key,
            energy_rating: self.energy_rating,
            focus_rating: self.focus_rating,
        }
    }
}

/// `POST /api/v1/memory-anchors` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct AnchorResponse {
    /// The stored anchor.
    pub anchor: MemoryAnchorDto,
    /// True when the `Idempotency-Key` had already been used.
    pub replayed: bool,
}

/// One filmstrip day slot.
#[derive(Debug, Serialize, ToSchema)]
pub struct FilmstripSlotDto {
    /// The calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
    /// That day's anchor, `null` when the day has none.
    pub anchor: Option<MemoryAnchorDto>,
}

impl From<FilmstripSlot> for FilmstripSlotDto {
    fn from(slot: FilmstripSlot) -> Self {
        Self {
            date: slot.date,
            anchor: slot.anchor.map(MemoryAnchorDto::from),
        }
    }
}

/// `GET /api/v1/memory-anchors?range=week|month` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct FilmstripResponse {
    /// `week` or `month`.
    pub range: String,
    /// First slot day (`YYYY-MM-DD`).
    pub from: NaiveDate,
    /// Last slot day (`YYYY-MM-DD`).
    pub to: NaiveDate,
    /// The ordered slots, oldest first.
    pub slots: Vec<FilmstripSlotDto>,
}

impl From<Filmstrip> for FilmstripResponse {
    fn from(strip: Filmstrip) -> Self {
        Self {
            range: strip.range.as_str().to_owned(),
            from: strip.from,
            to: strip.to,
            slots: strip
                .slots
                .into_iter()
                .map(FilmstripSlotDto::from)
                .collect(),
        }
    }
}

/// `POST /api/v1/memory-anchors/photo-upload` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PhotoUploadRequest {
    /// The day the photo belongs to (`YYYY-MM-DD`); defaults to today.
    pub date: Option<NaiveDate>,
    /// The photo's MIME type (`image/jpeg`, `image/png`, `image/webp`, `image/heic`).
    pub content_type: String,
    /// The photo's exact byte length.
    pub byte_length: u64,
}

impl PhotoUploadRequest {
    /// Converts the wire body into the use-case command.
    #[must_use]
    pub fn into_command(self) -> PhotoUploadCommand {
        PhotoUploadCommand {
            date: self.date,
            content_type: self.content_type,
            byte_length: self.byte_length,
        }
    }
}

/// `POST /api/v1/memory-anchors/photo-upload` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PhotoUploadResponse {
    /// Presigned HTTP `PUT` URL.
    pub upload_url: String,
    /// Object-storage key the anchor must reference.
    pub photo_r2_key: String,
    /// When the URL stops working (RFC 3339).
    pub expires_at: String,
}

impl From<PhotoUpload> for PhotoUploadResponse {
    fn from(upload: PhotoUpload) -> Self {
        Self {
            upload_url: upload.upload_url,
            photo_r2_key: upload.photo_r2_key,
            expires_at: upload.expires_at.to_rfc3339(),
        }
    }
}

fn parse_category(raw: &str) -> Result<HighlightCategory, TimeFocusError> {
    HighlightCategory::parse(raw).ok_or_else(|| {
        TimeFocusError::Validation(format!(
            "unknown Highlight category: {raw} (expected urgency, satisfaction or joy)"
        ))
    })
}

/// One telemetry session block in a flush batch (TASK-106).
#[derive(Debug, Deserialize, ToSchema)]
pub struct TelemetrySessionRequest {
    /// Client-generated deduplication key (unique per user + `started_at`).
    pub client_event_id: String,
    /// Block start (RFC 3339).
    pub started_at: DateTime<Utc>,
    /// Block length in seconds (1–3600).
    pub duration_sec: i32,
    /// Frontmost application bundle id.
    pub app_bundle_id: Option<String>,
    /// Active browser domain/URL sample; query strings are stripped server-side.
    pub sanitized_domain: Option<String>,
    /// `deep_work`, `work_maintenance`, `drift` or `other`.
    pub focus_class: String,
}

/// `POST /api/v1/telemetry/sessions/batch` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct TelemetryBatchRequest {
    /// The buffered 1-minute activity blocks being flushed.
    pub sessions: Vec<TelemetrySessionRequest>,
}

impl TelemetryBatchRequest {
    /// Converts the wire body into validated domain inputs.
    pub fn into_blocks(self) -> Result<Vec<TelemetryBlockInput>, TimeFocusError> {
        let mut blocks = Vec::with_capacity(self.sessions.len());
        for session in self.sessions {
            let focus_class = FocusClass::parse(&session.focus_class).ok_or_else(|| {
                TimeFocusError::Validation(format!(
                    "unknown focus_class: {} (expected deep_work, work_maintenance, drift or other)",
                    session.focus_class
                ))
            })?;
            blocks.push(TelemetryBlockInput {
                client_event_id: session.client_event_id,
                started_at: session.started_at,
                duration_sec: session.duration_sec,
                // Device linkage is a follow-up; the mandatory X-Device-Id
                // header proves provenance without trusting a body UUID.
                device_id: None,
                app_bundle_id: session.app_bundle_id,
                sanitized_domain: session.sanitized_domain,
                focus_class,
            });
        }
        Ok(blocks)
    }
}

/// `POST /api/v1/telemetry/sessions/batch` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct TelemetryBatchResponse {
    /// Blocks newly persisted.
    pub persisted: u32,
    /// Blocks already stored (same `client_event_id` + `started_at`).
    pub duplicates: u32,
}

/// One stored Laser session.
#[derive(Debug, Serialize, ToSchema)]
pub struct LaserSessionDto {
    /// Primary key.
    pub id: Uuid,
    /// The Highlight the session serves, when linked.
    pub highlight_id: Option<Uuid>,
    /// Session start (RFC 3339).
    pub started_at: String,
    /// Session end (RFC 3339); `null` while active.
    pub ended_at: Option<String>,
    /// `standard`, `deep_lock` or `research`.
    pub mode: String,
}

impl From<LaserSessionRecord> for LaserSessionDto {
    fn from(record: LaserSessionRecord) -> Self {
        Self {
            id: record.id,
            highlight_id: record.highlight_id,
            started_at: record.started_at.to_rfc3339(),
            ended_at: record.ended_at.map(|value| value.to_rfc3339()),
            mode: record.mode,
        }
    }
}

/// `GET /api/v1/telemetry/sessions/summary` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct TelemetrySummaryResponse {
    /// The resolved calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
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
    /// Weighted focus score `0..=100` (Deep Work 100%, Work Maintenance
    /// 50%); `null` when nothing was tracked for the day.
    pub focus_score: Option<u8>,
    /// Planned start of today's Highlight window, when scheduled.
    pub highlight_planned_start: Option<String>,
    /// Planned end of today's Highlight window, when scheduled.
    pub highlight_ends_at: Option<String>,
    /// The active Laser session, when one exists.
    pub laser: Option<LaserSessionDto>,
    /// Today's locked Highlight, when one exists (popover status + CTA).
    pub highlight: Option<HighlightDto>,
}

impl From<SummaryView> for TelemetrySummaryResponse {
    fn from(view: SummaryView) -> Self {
        let highlight_planned_start = view
            .highlight
            .as_ref()
            .and_then(|highlight| highlight.scheduled_start)
            .map(|value| value.to_rfc3339());
        let highlight_ends_at = view
            .highlight
            .as_ref()
            .and_then(|highlight| highlight.scheduled_end)
            .map(|value| value.to_rfc3339());
        Self {
            date: view.date,
            deep_work_sec: view.summary.deep_work_sec,
            work_maintenance_sec: view.summary.work_maintenance_sec,
            drift_sec: view.summary.drift_sec,
            other_sec: view.summary.other_sec,
            total_sec: view.summary.total_sec,
            focus_score: view.focus_score,
            highlight_planned_start,
            highlight_ends_at,
            laser: view.laser.map(LaserSessionDto::from),
            highlight: view.highlight.map(HighlightDto::from),
        }
    }
}

/// One stored 1-minute activity block.
#[derive(Debug, Serialize, ToSchema)]
pub struct TelemetryBlockDto {
    /// Client-generated deduplication key.
    pub client_event_id: String,
    /// Block start (RFC 3339).
    pub started_at: String,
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

impl From<TelemetryBlockRecord> for TelemetryBlockDto {
    fn from(record: TelemetryBlockRecord) -> Self {
        Self {
            client_event_id: record.client_event_id,
            started_at: record.started_at.to_rfc3339(),
            duration_sec: record.duration_sec,
            device_id: record.device_id,
            app_bundle_id: record.app_bundle_id,
            sanitized_domain: record.sanitized_domain,
            focus_class: record.focus_class,
        }
    }
}

/// `GET /api/v1/telemetry/sessions/timeline` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct TelemetryTimelineResponse {
    /// The resolved calendar day (`YYYY-MM-DD`).
    pub date: NaiveDate,
    /// Sum of block durations in seconds.
    pub total_sec: i64,
    /// Stored activity blocks ordered by start.
    pub blocks: Vec<TelemetryBlockDto>,
}

impl From<TimelineView> for TelemetryTimelineResponse {
    fn from(view: TimelineView) -> Self {
        Self {
            date: view.date,
            total_sec: view.total_sec,
            blocks: view
                .blocks
                .into_iter()
                .map(TelemetryBlockDto::from)
                .collect(),
        }
    }
}

/// `GET /api/v1/laser/sessions` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct LaserSessionsResponse {
    /// First local calendar day of the range.
    pub from: NaiveDate,
    /// Last local calendar day of the range.
    pub to: NaiveDate,
    /// The currently active session, when one exists.
    pub active: Option<LaserSessionDto>,
    /// Sessions started inside the range, newest first.
    pub sessions: Vec<LaserSessionDto>,
}

impl From<LaserSessionsView> for LaserSessionsResponse {
    fn from(view: LaserSessionsView) -> Self {
        Self {
            from: view.from,
            to: view.to,
            active: view.active.map(LaserSessionDto::from),
            sessions: view
                .sessions
                .into_iter()
                .map(LaserSessionDto::from)
                .collect(),
        }
    }
}

/// `POST /api/v1/laser/sessions/toggle` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct LaserToggleResponse {
    /// True when a session is now active.
    pub active: bool,
    /// True when the `Idempotency-Key` had already been applied.
    pub replayed: bool,
    /// The session started, paused, or previously written.
    pub session: LaserSessionDto,
}

/// `POST /api/v1/laser/start` body (TASK-107).
#[derive(Debug, Deserialize, ToSchema, Default)]
pub struct LaserStartRequest {
    /// `standard` (default), `deep_lock` or `research`.
    pub mode: Option<String>,
}

impl LaserStartRequest {
    /// Parses the requested mode, defaulting to `standard`.
    pub fn mode(&self) -> Result<lifeos_domain::time_focus::LaserMode, TimeFocusError> {
        match self.mode.as_deref() {
            None => Ok(lifeos_domain::time_focus::LaserMode::Standard),
            Some(raw) => lifeos_domain::time_focus::LaserMode::parse(raw).ok_or_else(|| {
                TimeFocusError::Validation(format!(
                    "unknown mode: {raw} (expected standard, deep_lock or research)"
                ))
            }),
        }
    }
}

/// `GET/PUT /api/v1/laser/settings/prayer-auto-pause` body + response.
#[derive(Debug, Serialize, Deserialize, ToSchema)]
pub struct PrayerAutoPauseSettingsDto {
    /// Whether Adhan auto-pauses an active Laser session cleanly.
    pub enabled: bool,
}

/// `PUT /api/v1/laser/settings/prayer-auto-pause/location` body (TASK-107
/// review fix: lets the server Adhan job run while phones are locked).
#[derive(Debug, Deserialize, ToSchema)]
pub struct PrayerLocationRequest {
    /// Latitude in decimal degrees (`[-90, 90]`).
    pub latitude: f64,
    /// Longitude in decimal degrees (`[-180, 180]`).
    pub longitude: f64,
    /// Fixed civil UTC offset in seconds (Egypt = 7200).
    pub utc_offset_seconds: i32,
}

/// `PUT /api/v1/laser/settings/prayer-auto-pause/location` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PrayerLocationResponse {
    /// True once the coordinates are stored on the rule.
    pub stored: bool,
}

/// `GET /api/v1/laser/drift-context` response (macOS Drift Interceptor).
#[derive(Debug, Serialize, ToSchema)]
pub struct DriftContextDto {
    /// Today's Highlight title, when one exists.
    pub highlight_title: Option<String>,
    /// True only while today's Highlight is locked and incomplete.
    pub highlight_incomplete: bool,
    /// Today's Highlight scheduled end, when one is set (RFC 3339).
    pub highlight_scheduled_end: Option<String>,
    /// Sanitized excerpt (≤280 chars) of the Anti-Vision narrative.
    pub anti_vision_excerpt: Option<String>,
    /// Today's accumulated drift minutes (drift-classified telemetry).
    pub drift_minutes: i64,
    /// Most recent sanitized destination domain, when any.
    pub sanitized_domain: Option<String>,
    /// True while a Laser session is currently active.
    pub laser_active: bool,
    /// Active Laser session mode (`standard|deep_lock|research`), when active.
    pub mode: Option<String>,
    /// Instant this context was generated (RFC 3339).
    pub generated_at: String,
}

impl From<lifeos_application::time_focus::DriftContext> for DriftContextDto {
    fn from(context: lifeos_application::time_focus::DriftContext) -> Self {
        Self {
            highlight_title: context.highlight_title,
            highlight_incomplete: context.highlight_incomplete,
            highlight_scheduled_end: context
                .highlight_scheduled_end
                .map(|value| value.to_rfc3339()),
            anti_vision_excerpt: context.anti_vision_excerpt,
            drift_minutes: context.drift_minutes,
            sanitized_domain: context.sanitized_domain,
            laser_active: context.laser_active,
            mode: context.mode,
            generated_at: context.generated_at.to_rfc3339(),
        }
    }
}

/// `GET/PUT /api/v1/laser/settings/distraction-blocker` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct DistractionBlockerSettingsDto {
    /// Whether the server accepts the toggle (always true when configured).
    pub available: bool,
    /// Persisted opt-in value; enforcement happens on the client's Focus Shield.
    pub enabled: bool,
    /// Optional machine reason when unavailable.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub reason: Option<String>,
}

/// `PUT /api/v1/laser/settings/distraction-blocker` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct DistractionBlockerRequest {
    /// Desired opt-in value.
    pub enabled: bool,
}

// ---------------------------------------------- highlights/anchors (T-API-04)

/// `GET /api/v1/highlights/today?date=` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct HighlightDayResponse {
    /// The resolved calendar day.
    pub date: NaiveDate,
    /// The day's Highlight, when locked.
    pub highlight: Option<HighlightDto>,
}

/// `GET /api/v1/memory-anchors/today?date=` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct AnchorDayResponse {
    /// The resolved calendar day.
    pub date: NaiveDate,
    /// That day's Memory Anchor, when saved.
    pub anchor: Option<MemoryAnchorDto>,
}

/// `PATCH /api/v1/memory-anchors/{anchor_id}` body (full content replace).
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateAnchorRequest {
    /// The single distinguishing sentence.
    pub sentence: String,
    /// Object-storage key of the day's photo.
    pub photo_r2_key: Option<String>,
    /// Energy Level, 1–5.
    pub energy_rating: Option<i16>,
    /// Focus Integrity, 1–5.
    pub focus_rating: Option<i16>,
}

impl UpdateAnchorRequest {
    /// Converts the wire body into the use-case command.
    #[must_use]
    pub fn into_command(self) -> UpdateAnchorCommand {
        UpdateAnchorCommand {
            sentence: self.sentence,
            photo_r2_key: self.photo_r2_key,
            energy_rating: self.energy_rating,
            focus_rating: self.focus_rating,
        }
    }
}

/// `GET /api/v1/memory-anchors/{anchor_id}/photo` response: short-lived
/// signed `GET` URL for the stored photo.
#[derive(Debug, Serialize, ToSchema)]
pub struct PhotoDownloadResponse {
    /// Signed `GET` URL valid until `expires_at`.
    pub download_url: String,
    /// URL expiry instant (RFC 3339).
    pub expires_at: String,
}

impl From<SignedDownload> for PhotoDownloadResponse {
    fn from(download: SignedDownload) -> Self {
        Self {
            download_url: download.download_url,
            expires_at: download.expires_at.to_rfc3339(),
        }
    }
}

// ------------------------------------------------- bypass / drift (T-API-04)

/// `POST /api/v1/laser/bypass-events` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct BypassEventRequest {
    /// Producer-generated dedup key (unique per user).
    pub client_event_id: String,
    /// Bypass channel (`notification`, `banner`, `lock_screen`, ...).
    pub channel: String,
    /// Sanitized destination domain.
    pub domain: Option<String>,
    /// Short user statement.
    pub statement: Option<String>,
    /// Emergency reason, when the override was used.
    pub emergency_reason: Option<String>,
    /// When the bypass happened (RFC 3339); defaults to now.
    pub occurred_at: Option<DateTime<Utc>>,
}

/// One stored bypass event.
#[derive(Debug, Serialize, ToSchema)]
pub struct BypassEventDto {
    /// Primary key.
    pub id: Uuid,
    /// Active Laser session at capture time, when one existed.
    pub session_id: Option<Uuid>,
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
    /// When the bypass happened (RFC 3339).
    pub occurred_at: String,
    /// Persistence instant (RFC 3339).
    pub created_at: String,
}

impl From<&BypassEventRecord> for BypassEventDto {
    fn from(record: &BypassEventRecord) -> Self {
        Self {
            id: record.id,
            session_id: record.session_id,
            client_event_id: record.client_event_id.clone(),
            channel: record.channel.clone(),
            domain: record.domain.clone(),
            statement: record.statement.clone(),
            emergency_reason: record.emergency_reason.clone(),
            occurred_at: record.occurred_at.to_rfc3339(),
            created_at: record.created_at.to_rfc3339(),
        }
    }
}

/// `POST /api/v1/laser/bypass-events` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct BypassEventResponse {
    /// The stored (or replayed) bypass event.
    pub event: BypassEventDto,
    /// True only for the call that inserted the row.
    pub persisted: bool,
}

/// `GET /api/v1/laser/bypass-events` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct BypassEventListResponse {
    /// Events newest first.
    pub events: Vec<BypassEventDto>,
}

/// `GET /api/v1/laser/bypass-events/summary` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct BypassSummaryDto {
    /// Range start instant (RFC 3339).
    pub from: String,
    /// Range end instant (RFC 3339).
    pub to: String,
    /// Total bypass events in the range.
    pub total: u32,
    /// Counts keyed by channel.
    pub by_channel: BTreeMap<String, u32>,
    /// Counts keyed by sanitized domain (events with a domain only).
    pub by_domain: BTreeMap<String, u32>,
}

/// `POST /api/v1/laser/drift-events` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct DriftEventRequest {
    /// Producer-generated dedup key (unique per user).
    pub client_event_id: String,
    /// `ack|dismiss|closed_tab|returned`.
    pub event_type: String,
    /// Sanitized destination domain.
    pub domain: Option<String>,
    /// Drift minutes reported with the event.
    pub drift_minutes: Option<f64>,
    /// When the event happened (RFC 3339); defaults to now.
    pub occurred_at: Option<DateTime<Utc>>,
}

/// One stored drift event.
#[derive(Debug, Serialize, ToSchema)]
pub struct DriftEventDto {
    /// Primary key.
    pub id: Uuid,
    /// Producer-generated dedup key.
    pub client_event_id: String,
    /// `ack|dismiss|closed_tab|returned`.
    pub event_type: String,
    /// Sanitized destination domain.
    pub domain: Option<String>,
    /// Drift minutes reported with the event.
    pub drift_minutes: Option<f64>,
    /// When the event happened (RFC 3339).
    pub occurred_at: String,
    /// Persistence instant (RFC 3339).
    pub created_at: String,
}

impl From<&DriftEventRecord> for DriftEventDto {
    fn from(record: &DriftEventRecord) -> Self {
        Self {
            id: record.id,
            client_event_id: record.client_event_id.clone(),
            event_type: record.event_type.clone(),
            domain: record.domain.clone(),
            drift_minutes: record.drift_minutes,
            occurred_at: record.occurred_at.to_rfc3339(),
            created_at: record.created_at.to_rfc3339(),
        }
    }
}

/// `POST /api/v1/laser/drift-events` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct DriftEventResponse {
    /// The stored (or replayed) drift event.
    pub event: DriftEventDto,
    /// True only for the call that inserted the row.
    pub persisted: bool,
}

/// `GET/PUT /api/v1/laser/settings/drift` body.
#[derive(Debug, Serialize, Deserialize, ToSchema)]
pub struct DriftSettingsDto {
    /// Whether drift interceptors are enabled.
    pub enabled: bool,
    /// `low|medium|high`.
    pub sensitivity: String,
    /// Grace period in minutes (0–120).
    pub grace_minutes: i32,
    /// Last write instant (RFC 3339); omitted on PUT.
    #[serde(default)]
    pub updated_at: Option<String>,
}

impl From<&DriftSettings> for DriftSettingsDto {
    fn from(settings: &DriftSettings) -> Self {
        Self {
            enabled: settings.enabled,
            sensitivity: settings.sensitivity.clone(),
            grace_minutes: settings.grace_minutes,
            updated_at: Some(settings.updated_at.to_rfc3339()),
        }
    }
}

/// `PUT /api/v1/laser/settings/drift` body (no `updated_at`).
#[derive(Debug, Deserialize, ToSchema)]
pub struct DriftSettingsUpdateRequest {
    /// Whether drift interceptors are enabled.
    pub enabled: bool,
    /// `low|medium|high`.
    pub sensitivity: String,
    /// Grace period in minutes (0–120).
    pub grace_minutes: i32,
}

/// Query for bypass list/summary: RFC 3339 `from` / `to` bounds.
#[derive(Debug, Deserialize, Default, utoipa::IntoParams)]
#[into_params(parameter_in = Query)]
pub struct BypassRangeQuery {
    /// Range start instant (RFC 3339); defaults to 30 days before `to`.
    pub from: Option<String>,
    /// Range end instant (RFC 3339); defaults to now.
    pub to: Option<String>,
}
