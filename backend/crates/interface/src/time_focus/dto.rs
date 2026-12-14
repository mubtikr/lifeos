//! Request/response bodies for `/api/v1/highlights/*` and
//! `/api/v1/memory-anchors*` (TASK-103A).

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::time_focus::ports::{HighlightRecord, MemoryAnchorRecord};
use lifeos_application::time_focus::service::{
    Filmstrip, FilmstripSlot, LockHighlightCommand, PhotoUpload, PhotoUploadCommand,
    UpdateHighlightCommand, UpsertAnchorCommand,
};
use lifeos_application::time_focus::TimeFocusError;
use lifeos_domain::time_focus::{HighlightCategory, HighlightStatus};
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
