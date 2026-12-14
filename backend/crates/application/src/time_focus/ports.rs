//! Ports for the Module 2 time/focus use cases: a tenanted store, the
//! domain-event publisher and the optional presigned-upload signer
//! (the finance/health seam pattern; transport is a follow-up).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::time_focus::{
    HighlightCategory, HighlightDraft, HighlightStatus, MemoryAnchorDraft,
};
use uuid::Uuid;

use super::error::TimeFocusError;
use super::event::TimeFocusEvent;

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
}

/// Domain-event port for Module 2 time/focus.
#[async_trait]
pub trait TimeFocusEventPublisher: Send + Sync {
    /// Publishes one event for the given user.
    async fn publish(&self, user_id: Uuid, event: TimeFocusEvent);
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
}
