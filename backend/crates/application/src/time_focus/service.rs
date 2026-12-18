//! Module 2 time/focus use cases (TASK-103A): the day's single Daily
//! Highlight, the Evening Memory Anchor, the life filmstrip and optional
//! Memory Strip photo uploads.

use std::collections::HashMap;
use std::sync::Arc;
use std::time::Duration;

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::time_focus::{
    validate_anchor, validate_highlight, window, FilmstripRange, HighlightCategory, HighlightStatus,
};
use uuid::Uuid;

use super::error::TimeFocusError;
use super::event::TimeFocusEvent;
use super::ports::{
    HighlightRecord, HighlightUpdate, MemoryAnchorRecord, PhotoUploadSigner, SignedDownload,
    TimeFocusEventPublisher, TimeFocusStore,
};

/// Largest Memory Strip photo accepted (15 MiB, Doc 02 §2.2).
pub const MAX_PHOTO_BYTES: u64 = 15 * 1024 * 1024;
/// How long a presigned photo upload URL stays valid.
pub const PHOTO_URL_TTL: Duration = Duration::from_secs(15 * 60);

/// Accepted Memory Strip photo content types and their key extensions.
const ALLOWED_PHOTO_TYPES: &[(&str, &str)] = &[
    ("image/jpeg", "jpg"),
    ("image/png", "png"),
    ("image/webp", "webp"),
    ("image/heic", "heic"),
];

/// One `PATCH /api/v1/memory-anchors/{id}` command (full content replace).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpdateAnchorCommand {
    /// The single distinguishing sentence.
    pub sentence: String,
    /// Optional object-storage key of the day's photo.
    pub photo_r2_key: Option<String>,
    /// Energy Level, 1–5.
    pub energy_rating: Option<i16>,
    /// Focus Integrity, 1–5.
    pub focus_rating: Option<i16>,
}

/// One `POST /api/v1/highlights/today` command.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LockHighlightCommand {
    /// Explicit day (offline clients replay their own date); defaults to today.
    pub date: Option<NaiveDate>,
    /// The non-negotiable itself.
    pub title: String,
    /// Why it matters.
    pub category: HighlightCategory,
    /// Optional scheduled window start.
    pub scheduled_start: Option<DateTime<Utc>>,
    /// Optional scheduled window end.
    pub scheduled_end: Option<DateTime<Utc>>,
    /// Optional blocker tag.
    pub blocker_tag: Option<String>,
}

/// One `PATCH /api/v1/highlights/today` command.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpdateHighlightCommand {
    /// Explicit day; defaults to today.
    pub date: Option<NaiveDate>,
    /// The optimistic version the client last read.
    pub version: i64,
    /// The non-negotiable itself.
    pub title: String,
    /// Why it matters.
    pub category: HighlightCategory,
    /// Optional scheduled window start (replaces the stored one).
    pub scheduled_start: Option<DateTime<Utc>>,
    /// Optional scheduled window end (replaces the stored one).
    pub scheduled_end: Option<DateTime<Utc>>,
    /// Optional blocker tag (replaces the stored one).
    pub blocker_tag: Option<String>,
    /// Optional lifecycle transition.
    pub status: Option<HighlightStatus>,
}

/// One `POST /api/v1/memory-anchors` command.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpsertAnchorCommand {
    /// Explicit day; defaults to today.
    pub date: Option<NaiveDate>,
    /// The single distinguishing sentence.
    pub sentence: String,
    /// Optional object-storage key of the day's photo.
    pub photo_r2_key: Option<String>,
    /// Energy Level, 1–5.
    pub energy_rating: Option<i16>,
    /// Focus Integrity, 1–5.
    pub focus_rating: Option<i16>,
}

/// One `POST /api/v1/memory-anchors/photo-upload` command.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PhotoUploadCommand {
    /// The day the photo belongs to.
    pub date: Option<NaiveDate>,
    /// The photo's MIME type.
    pub content_type: String,
    /// The photo's exact byte length.
    pub byte_length: u64,
}

/// One signed Memory Strip photo upload instruction.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PhotoUpload {
    /// Presigned HTTP `PUT` URL.
    pub upload_url: String,
    /// Storage key the anchor must reference.
    pub photo_r2_key: String,
    /// When the URL stops working.
    pub expires_at: DateTime<Utc>,
}

/// One filmstrip day slot; `anchor` stays `None` for days without one.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmstripSlot {
    /// The calendar day.
    pub date: NaiveDate,
    /// That day's anchor, when captured.
    pub anchor: Option<MemoryAnchorRecord>,
}

/// The ordered filmstrip for one window.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Filmstrip {
    /// The requested window.
    pub range: FilmstripRange,
    /// First slot day.
    pub from: NaiveDate,
    /// Last slot day.
    pub to: NaiveDate,
    /// The ordered slots, oldest first.
    pub slots: Vec<FilmstripSlot>,
}

/// Module 2 use-case service shared by the HTTP handlers.
pub struct TimeFocusService {
    store: Arc<dyn TimeFocusStore>,
    events: Arc<dyn TimeFocusEventPublisher>,
    signer: Option<Arc<dyn PhotoUploadSigner>>,
}

impl TimeFocusService {
    /// Builds the service from its required ports.
    #[must_use]
    pub fn new(store: Arc<dyn TimeFocusStore>, events: Arc<dyn TimeFocusEventPublisher>) -> Self {
        Self {
            store,
            events,
            signer: None,
        }
    }

    /// Attaches the optional photo-upload presigner (R2/Garage).
    #[must_use]
    pub fn with_photo_signer(mut self, signer: Arc<dyn PhotoUploadSigner>) -> Self {
        self.signer = Some(signer);
        self
    }

    /// Locks (creates or edits) the day's single Highlight and emits
    /// `highlight.locked`. A replayed `Idempotency-Key` returns the stored row
    /// unchanged and emits nothing.
    pub async fn lock_highlight(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
        command: LockHighlightCommand,
    ) -> Result<(HighlightRecord, bool), TimeFocusError> {
        let key = required_key(idempotency_key)?;
        if let Some(existing) = self
            .store
            .find_highlight_by_client_event(user_id, key)
            .await?
        {
            return Ok((existing, true));
        }
        let date = self.resolve_date(user_id, command.date).await?;
        let draft = validate_highlight(
            &command.title,
            command.category,
            command.scheduled_start,
            command.scheduled_end,
            command.blocker_tag.as_deref(),
        )
        .map_err(|error| TimeFocusError::Validation(error.to_string()))?;
        let stored = self
            .store
            .lock_highlight(user_id, date, key, &draft)
            .await?;
        self.events
            .publish(
                user_id,
                TimeFocusEvent::Locked {
                    highlight_id: stored.id,
                    date: stored.date,
                    category: stored.category.as_str().to_owned(),
                },
            )
            .await;
        Ok((stored, false))
    }

    /// Applies one optimistic-version Highlight edit. A stale version is a
    /// `409 Conflict` carrying the latest server row; completing the Highlight
    /// emits `highlight.completed`.
    pub async fn update_highlight(
        &self,
        user_id: Uuid,
        command: UpdateHighlightCommand,
    ) -> Result<HighlightRecord, TimeFocusError> {
        if command.version < 1 {
            return Err(TimeFocusError::Validation(
                "version must be at least 1".to_owned(),
            ));
        }
        let date = self.resolve_date(user_id, command.date).await?;
        let latest = self
            .store
            .find_highlight(user_id, date)
            .await?
            .ok_or(TimeFocusError::NotFound("today's Highlight"))?;
        if lifeos_domain::time_focus::stale_write(command.version, latest.version) {
            return Err(TimeFocusError::VersionConflict {
                latest: Box::new(latest),
            });
        }
        let draft = validate_highlight(
            &command.title,
            command.category,
            command.scheduled_start,
            command.scheduled_end,
            command.blocker_tag.as_deref(),
        )
        .map_err(|error| TimeFocusError::Validation(error.to_string()))?;
        let status = command.status.unwrap_or(latest.status);
        if latest.status == HighlightStatus::Completed && status == HighlightStatus::Locked {
            return Err(TimeFocusError::Validation(
                "a completed Highlight cannot be re-locked".to_owned(),
            ));
        }
        let updated = match self
            .store
            .update_highlight(user_id, date, command.version, &draft, status)
            .await?
        {
            HighlightUpdate::Updated(record) => record,
            HighlightUpdate::Stale(record) => {
                return Err(TimeFocusError::VersionConflict {
                    latest: Box::new(record),
                });
            }
        };
        if latest.status != HighlightStatus::Completed
            && updated.status == HighlightStatus::Completed
        {
            self.events
                .publish(
                    user_id,
                    TimeFocusEvent::Completed {
                        highlight_id: updated.id,
                        date: updated.date,
                    },
                )
                .await;
        }
        Ok(updated)
    }

    /// The day's Highlight, when one exists.
    pub async fn highlight(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
    ) -> Result<Option<HighlightRecord>, TimeFocusError> {
        let date = self.resolve_date(user_id, date).await?;
        self.store.find_highlight(user_id, date).await
    }

    /// `GET /api/v1/highlights/today?date=`: resolves the requested/local day
    /// and returns the day's Highlight when one exists.
    pub async fn highlight_day(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
    ) -> Result<(NaiveDate, Option<HighlightRecord>), TimeFocusError> {
        let date = self.resolve_date(user_id, date).await?;
        let highlight = self.store.find_highlight(user_id, date).await?;
        Ok((date, highlight))
    }

    /// `GET /api/v1/highlights/range?from&to`: Highlights in `[from, to]`,
    /// ordered by date, bounded to 366 days. The span is bounded to one year so
    /// a malformed query cannot scan unbounded rows.
    pub async fn highlights_in_range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<HighlightRecord>, TimeFocusError> {
        if from > to {
            return Err(TimeFocusError::Validation(
                "from must not be after to".to_owned(),
            ));
        }
        if (to - from).num_days() > 366 {
            return Err(TimeFocusError::Validation(
                "date range may span at most 366 days".to_owned(),
            ));
        }
        self.store.highlights_in_range(user_id, from, to).await
    }

    /// Alias for [`Self::highlights_in_range`] kept for existing callers.
    pub async fn highlight_range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<HighlightRecord>, TimeFocusError> {
        self.highlights_in_range(user_id, from, to).await
    }

    /// `GET /api/v1/memory-anchors/today?date=`: resolves the day and returns
    /// that day's Memory Anchor when one exists.
    pub async fn anchor_day(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
    ) -> Result<(NaiveDate, Option<MemoryAnchorRecord>), TimeFocusError> {
        let date = self.resolve_date(user_id, date).await?;
        let anchor = self.store.find_anchor_by_date(user_id, date).await?;
        Ok((date, anchor))
    }

    /// One owned Memory Anchor by id (tenancy-safe 404).
    pub async fn get_anchor(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
    ) -> Result<MemoryAnchorRecord, TimeFocusError> {
        self.store
            .find_anchor(user_id, anchor_id)
            .await?
            .ok_or(TimeFocusError::NotFound("memory anchor"))
    }

    /// Replaces the content of one owned anchor after domain validation.
    pub async fn update_anchor(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
        command: UpdateAnchorCommand,
    ) -> Result<MemoryAnchorRecord, TimeFocusError> {
        let draft = validate_anchor(
            &command.sentence,
            command.photo_r2_key.as_deref(),
            command.energy_rating,
            command.focus_rating,
        )
        .map_err(|error| TimeFocusError::Validation(error.to_string()))?;
        self.store
            .update_anchor(user_id, anchor_id, &draft)
            .await?
            .ok_or(TimeFocusError::NotFound("memory anchor"))
    }

    /// Deletes one owned anchor (tenancy-safe 404).
    pub async fn delete_anchor(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
    ) -> Result<(), TimeFocusError> {
        if self.store.delete_anchor(user_id, anchor_id).await? {
            Ok(())
        } else {
            Err(TimeFocusError::NotFound("memory anchor"))
        }
    }

    /// Signs a short-lived GET URL for the anchor's stored photo.
    pub async fn anchor_photo_download(
        &self,
        user_id: Uuid,
        anchor_id: Uuid,
    ) -> Result<SignedDownload, TimeFocusError> {
        let anchor = self.get_anchor(user_id, anchor_id).await?;
        let Some(photo_key) = anchor.photo_r2_key else {
            return Err(TimeFocusError::NotFound("memory anchor photo"));
        };
        let signer = self
            .signer
            .as_ref()
            .ok_or(TimeFocusError::Unavailable("photo downloads"))?;
        signer.sign_get(&photo_key, PHOTO_URL_TTL)
    }

    /// Upserts the Evening Memory Anchor. A replayed `Idempotency-Key` returns
    /// the stored row and creates no duplicate (task AC2).
    pub async fn upsert_anchor(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
        command: UpsertAnchorCommand,
    ) -> Result<(MemoryAnchorRecord, bool), TimeFocusError> {
        let key = required_key(idempotency_key)?;
        if let Some(existing) = self.store.find_anchor_by_client_event(user_id, key).await? {
            return Ok((existing, true));
        }
        let date = self.resolve_date(user_id, command.date).await?;
        let draft = validate_anchor(
            &command.sentence,
            command.photo_r2_key.as_deref(),
            command.energy_rating,
            command.focus_rating,
        )
        .map_err(|error| TimeFocusError::Validation(error.to_string()))?;
        let (stored, created) = self.store.upsert_anchor(user_id, date, key, &draft).await?;
        Ok((stored, !created))
    }

    /// The ordered filmstrip for `range`, ending on `date` (defaults to today).
    pub async fn filmstrip(
        &self,
        user_id: Uuid,
        range: FilmstripRange,
        date: Option<NaiveDate>,
    ) -> Result<Filmstrip, TimeFocusError> {
        let today = self.store.today_in_user_timezone(user_id).await?;
        let ending = date.unwrap_or(today);
        if ending > today {
            return Err(TimeFocusError::Validation(
                "the filmstrip cannot look into the future".to_owned(),
            ));
        }
        let dates = window(range, ending);
        let (Some(from), Some(to)) = (dates.first().copied(), dates.last().copied()) else {
            return Err(TimeFocusError::store("the filmstrip window is empty"));
        };
        let anchors = self.store.list_anchors(user_id, from, to).await?;
        let mut by_date: HashMap<NaiveDate, MemoryAnchorRecord> = anchors
            .into_iter()
            .map(|anchor| (anchor.date, anchor))
            .collect();
        let slots = dates
            .into_iter()
            .map(|slot_date| FilmstripSlot {
                date: slot_date,
                anchor: by_date.remove(&slot_date),
            })
            .collect();
        Ok(Filmstrip {
            range,
            from,
            to,
            slots,
        })
    }

    /// Signs one Memory Strip photo upload into the user's own key space.
    pub async fn photo_upload(
        &self,
        user_id: Uuid,
        command: PhotoUploadCommand,
    ) -> Result<PhotoUpload, TimeFocusError> {
        let signer = self
            .signer
            .as_ref()
            .ok_or(TimeFocusError::Unavailable("photo uploads"))?;
        let today = self.store.today_in_user_timezone(user_id).await?;
        if let Some(date) = command.date {
            if date > today {
                return Err(TimeFocusError::Validation(
                    "a photo cannot belong to a future day".to_owned(),
                ));
            }
        }
        let date = command.date.unwrap_or(today);
        let content_type = command.content_type.trim().to_ascii_lowercase();
        let extension = ALLOWED_PHOTO_TYPES
            .iter()
            .find(|(mime, _)| *mime == content_type)
            .map(|(_, extension)| *extension)
            .ok_or_else(|| {
                TimeFocusError::Validation(format!(
                    "unsupported photo content type: {}",
                    command.content_type
                ))
            })?;
        if command.byte_length == 0 || command.byte_length > MAX_PHOTO_BYTES {
            return Err(TimeFocusError::Validation(format!(
                "a Memory Strip photo must be 1–{MAX_PHOTO_BYTES} bytes"
            )));
        }
        let photo_r2_key = format!(
            "memory-anchors/{user_id}/{date}/{}.{extension}",
            Uuid::new_v4()
        );
        let instruction = signer.sign_put(&photo_r2_key, &content_type, PHOTO_URL_TTL)?;
        Ok(PhotoUpload {
            upload_url: instruction.upload_url,
            photo_r2_key,
            expires_at: instruction.expires_at,
        })
    }

    /// Resolves the explicit day or the user's today, rejecting future days.
    async fn resolve_date(
        &self,
        user_id: Uuid,
        requested: Option<NaiveDate>,
    ) -> Result<NaiveDate, TimeFocusError> {
        let today = self.store.today_in_user_timezone(user_id).await?;
        match requested {
            Some(date) if date > today => Err(TimeFocusError::Validation(
                "the date cannot be in the future".to_owned(),
            )),
            Some(date) => Ok(date),
            None => Ok(today),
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
    use lifeos_domain::time_focus::{HighlightDraft, MemoryAnchorDraft};

    use super::*;
    use crate::time_focus::ports::{SignedDownload, SignedUpload};

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).expect("valid date")
    }

    #[derive(Default)]
    struct FakeStore {
        today: Mutex<Option<NaiveDate>>,
        highlights: Mutex<HashMap<(Uuid, NaiveDate), HighlightRecord>>,
        anchors: Mutex<HashMap<(Uuid, NaiveDate), MemoryAnchorRecord>>,
        highlight_keys: Mutex<HashMap<(Uuid, String), NaiveDate>>,
        anchor_keys: Mutex<HashMap<(Uuid, String), NaiveDate>>,
        anchor_writes: Mutex<usize>,
    }

    impl FakeStore {
        fn with_today(today: NaiveDate) -> Self {
            let store = Self::default();
            *store.today.lock().unwrap() = Some(today);
            store
        }
    }

    #[async_trait]
    impl TimeFocusStore for FakeStore {
        async fn today_in_user_timezone(
            &self,
            _user_id: Uuid,
        ) -> Result<NaiveDate, TimeFocusError> {
            Ok(self
                .today
                .lock()
                .unwrap()
                .unwrap_or_else(|| date(2026, 12, 14)))
        }

        async fn find_highlight(
            &self,
            user_id: Uuid,
            date: NaiveDate,
        ) -> Result<Option<HighlightRecord>, TimeFocusError> {
            Ok(self
                .highlights
                .lock()
                .unwrap()
                .get(&(user_id, date))
                .cloned())
        }

        async fn find_highlight_by_client_event(
            &self,
            user_id: Uuid,
            client_event_id: &str,
        ) -> Result<Option<HighlightRecord>, TimeFocusError> {
            let keys = self.highlight_keys.lock().unwrap();
            Ok(keys
                .get(&(user_id, client_event_id.to_owned()))
                .and_then(|date| {
                    self.highlights
                        .lock()
                        .unwrap()
                        .get(&(user_id, *date))
                        .cloned()
                }))
        }

        async fn lock_highlight(
            &self,
            user_id: Uuid,
            date: NaiveDate,
            client_event_id: &str,
            draft: &HighlightDraft,
        ) -> Result<HighlightRecord, TimeFocusError> {
            let mut highlights = self.highlights.lock().unwrap();
            let existing = highlights.get(&(user_id, date)).cloned();
            let record = HighlightRecord {
                id: existing.as_ref().map_or_else(Uuid::new_v4, |row| row.id),
                date,
                title: draft.title.clone(),
                category: draft.category,
                scheduled_start: draft.scheduled_start,
                scheduled_end: draft.scheduled_end,
                status: existing
                    .as_ref()
                    .map_or(HighlightStatus::Locked, |row| row.status),
                blocker_tag: draft.blocker_tag.clone(),
                version: existing.as_ref().map_or(1, |row| row.version + 1),
                completed_at: existing.as_ref().and_then(|row| row.completed_at),
                updated_at: Utc::now(),
            };
            highlights.insert((user_id, date), record.clone());
            self.highlight_keys
                .lock()
                .unwrap()
                .insert((user_id, client_event_id.to_owned()), date);
            Ok(record)
        }

        async fn update_highlight(
            &self,
            user_id: Uuid,
            date: NaiveDate,
            expected_version: i64,
            draft: &HighlightDraft,
            status: HighlightStatus,
        ) -> Result<HighlightUpdate, TimeFocusError> {
            let mut highlights = self.highlights.lock().unwrap();
            let stored = highlights.get(&(user_id, date)).cloned();
            let Some(stored) = stored else {
                return Err(TimeFocusError::NotFound("today's Highlight"));
            };
            if stored.version != expected_version {
                return Ok(HighlightUpdate::Stale(stored));
            }
            let record = HighlightRecord {
                title: draft.title.clone(),
                category: draft.category,
                scheduled_start: draft.scheduled_start,
                scheduled_end: draft.scheduled_end,
                status,
                blocker_tag: draft.blocker_tag.clone(),
                version: stored.version + 1,
                completed_at: if status == HighlightStatus::Completed {
                    Some(Utc::now())
                } else {
                    stored.completed_at
                },
                updated_at: Utc::now(),
                ..stored
            };
            highlights.insert((user_id, date), record.clone());
            Ok(HighlightUpdate::Updated(record))
        }

        async fn find_anchor_by_client_event(
            &self,
            user_id: Uuid,
            client_event_id: &str,
        ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
            let keys = self.anchor_keys.lock().unwrap();
            Ok(keys
                .get(&(user_id, client_event_id.to_owned()))
                .and_then(|date| self.anchors.lock().unwrap().get(&(user_id, *date)).cloned()))
        }

        async fn upsert_anchor(
            &self,
            user_id: Uuid,
            date: NaiveDate,
            client_event_id: &str,
            draft: &MemoryAnchorDraft,
        ) -> Result<(MemoryAnchorRecord, bool), TimeFocusError> {
            *self.anchor_writes.lock().unwrap() += 1;
            let mut anchors = self.anchors.lock().unwrap();
            let existing = anchors.get(&(user_id, date)).cloned();
            let created = existing.is_none();
            let record = MemoryAnchorRecord {
                id: existing.as_ref().map_or_else(Uuid::new_v4, |row| row.id),
                date,
                sentence: draft.sentence.clone(),
                photo_r2_key: draft.photo_r2_key.clone(),
                energy_rating: draft.energy_rating,
                focus_rating: draft.focus_rating,
                version: existing.as_ref().map_or(1, |row| row.version + 1),
                updated_at: Utc::now(),
            };
            anchors.insert((user_id, date), record.clone());
            self.anchor_keys
                .lock()
                .unwrap()
                .insert((user_id, client_event_id.to_owned()), date);
            Ok((record, created))
        }

        async fn list_anchors(
            &self,
            user_id: Uuid,
            from: NaiveDate,
            to: NaiveDate,
        ) -> Result<Vec<MemoryAnchorRecord>, TimeFocusError> {
            let mut rows: Vec<MemoryAnchorRecord> = self
                .anchors
                .lock()
                .unwrap()
                .iter()
                .filter(|((owner, day), _)| *owner == user_id && *day >= from && *day <= to)
                .map(|(_, anchor)| anchor.clone())
                .collect();
            rows.sort_by_key(|anchor| anchor.date);
            Ok(rows)
        }

        async fn highlights_in_range(
            &self,
            user_id: Uuid,
            from: NaiveDate,
            to: NaiveDate,
        ) -> Result<Vec<HighlightRecord>, TimeFocusError> {
            let mut rows: Vec<HighlightRecord> = self
                .highlights
                .lock()
                .unwrap()
                .iter()
                .filter(|((owner, day), _)| *owner == user_id && *day >= from && *day <= to)
                .map(|(_, highlight)| highlight.clone())
                .collect();
            rows.sort_by_key(|highlight| highlight.date);
            Ok(rows)
        }

        async fn find_anchor(
            &self,
            user_id: Uuid,
            anchor_id: Uuid,
        ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
            Ok(self
                .anchors
                .lock()
                .unwrap()
                .iter()
                .find(|((owner, _), anchor)| *owner == user_id && anchor.id == anchor_id)
                .map(|(_, anchor)| anchor.clone()))
        }

        async fn find_anchor_by_date(
            &self,
            user_id: Uuid,
            date: NaiveDate,
        ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
            Ok(self.anchors.lock().unwrap().get(&(user_id, date)).cloned())
        }

        async fn update_anchor(
            &self,
            user_id: Uuid,
            anchor_id: Uuid,
            draft: &lifeos_domain::time_focus::MemoryAnchorDraft,
        ) -> Result<Option<MemoryAnchorRecord>, TimeFocusError> {
            let mut anchors = self.anchors.lock().unwrap();
            let Some((_, anchor)) = anchors
                .iter_mut()
                .find(|(key, anchor)| key.0 == user_id && anchor.id == anchor_id)
            else {
                return Ok(None);
            };
            anchor.sentence = draft.sentence.clone();
            anchor.photo_r2_key = draft.photo_r2_key.clone();
            anchor.energy_rating = draft.energy_rating;
            anchor.focus_rating = draft.focus_rating;
            anchor.version += 1;
            anchor.updated_at = Utc::now();
            Ok(Some(anchor.clone()))
        }

        async fn delete_anchor(
            &self,
            user_id: Uuid,
            anchor_id: Uuid,
        ) -> Result<bool, TimeFocusError> {
            let mut anchors = self.anchors.lock().unwrap();
            let before = anchors.len();
            anchors.retain(|(owner, _), anchor| !(*owner == user_id && anchor.id == anchor_id));
            Ok(anchors.len() < before)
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

    struct FakeSigner;

    impl PhotoUploadSigner for FakeSigner {
        fn sign_put(
            &self,
            photo_key: &str,
            content_type: &str,
            expires_in: Duration,
        ) -> Result<SignedUpload, TimeFocusError> {
            Ok(SignedUpload {
                upload_url: format!("https://s3.example/{photo_key}?content-type={content_type}"),
                expires_at: Utc::now() + chrono::Duration::from_std(expires_in).unwrap(),
            })
        }

        fn sign_get(
            &self,
            photo_key: &str,
            expires_in: Duration,
        ) -> Result<SignedDownload, TimeFocusError> {
            Ok(SignedDownload {
                download_url: format!("https://s3.example/{photo_key}?signed=get"),
                expires_at: Utc::now() + chrono::Duration::from_std(expires_in).unwrap(),
            })
        }
    }

    fn service(today: NaiveDate) -> (TimeFocusService, Arc<FakeStore>, Arc<RecordingPublisher>) {
        let store = Arc::new(FakeStore::with_today(today));
        let publisher = Arc::new(RecordingPublisher::default());
        let service = TimeFocusService::new(store.clone(), publisher.clone())
            .with_photo_signer(Arc::new(FakeSigner));
        (service, store, publisher)
    }

    fn lock_command() -> LockHighlightCommand {
        LockHighlightCommand {
            date: None,
            title: "Ship the Memory Strip API".to_owned(),
            category: HighlightCategory::Satisfaction,
            scheduled_start: None,
            scheduled_end: None,
            blocker_tag: None,
        }
    }

    fn anchor_command() -> UpsertAnchorCommand {
        UpsertAnchorCommand {
            date: None,
            sentence: "Walked the corniche at Maghrib with baba.".to_owned(),
            photo_r2_key: None,
            energy_rating: Some(4),
            focus_rating: Some(5),
        }
    }

    #[tokio::test]
    async fn locking_a_highlight_persists_once_and_emits_locked() {
        let (service, store, publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let (record, replayed) = service
            .lock_highlight(user, "lock-1", lock_command())
            .await
            .expect("valid highlight");
        assert!(!replayed);
        assert_eq!(record.category, HighlightCategory::Satisfaction);
        assert_eq!(record.status, HighlightStatus::Locked);
        assert!(store
            .find_highlight(user, record.date)
            .await
            .unwrap()
            .is_some());
        assert_eq!(
            publisher.events.lock().unwrap().as_slice(),
            &[(
                user,
                TimeFocusEvent::Locked {
                    highlight_id: record.id,
                    date: record.date,
                    category: "satisfaction".to_owned(),
                }
            )]
        );
    }

    #[tokio::test]
    async fn a_replayed_lock_returns_the_row_and_emits_nothing() {
        let (service, _store, publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let (first, _) = service
            .lock_highlight(user, "lock-1", lock_command())
            .await
            .expect("first lock");
        let (second, replayed) = service
            .lock_highlight(user, "lock-1", lock_command())
            .await
            .expect("replay");
        assert!(replayed);
        assert_eq!(first.id, second.id);
        assert_eq!(publisher.events.lock().unwrap().len(), 1);
    }

    #[tokio::test]
    async fn a_blank_idempotency_key_is_rejected() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let error = service
            .lock_highlight(Uuid::new_v4(), "   ", lock_command())
            .await
            .expect_err("blank key");
        assert!(matches!(error, TimeFocusError::Validation(_)));
    }

    #[tokio::test]
    async fn a_stale_version_is_a_conflict_with_the_latest_row() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let (locked, _) = service
            .lock_highlight(user, "lock-1", lock_command())
            .await
            .expect("lock");
        // Move the server row ahead.
        service
            .update_highlight(
                user,
                UpdateHighlightCommand {
                    date: None,
                    version: locked.version,
                    title: "Renamed".to_owned(),
                    category: HighlightCategory::Joy,
                    scheduled_start: None,
                    scheduled_end: None,
                    blocker_tag: None,
                    status: None,
                },
            )
            .await
            .expect("fresh update");
        let error = service
            .update_highlight(
                user,
                UpdateHighlightCommand {
                    date: None,
                    version: locked.version,
                    title: "Stale edit".to_owned(),
                    category: HighlightCategory::Joy,
                    scheduled_start: None,
                    scheduled_end: None,
                    blocker_tag: None,
                    status: None,
                },
            )
            .await
            .expect_err("stale version");
        match error {
            TimeFocusError::VersionConflict { latest } => {
                assert_eq!(latest.title, "Renamed");
                assert_eq!(latest.version, locked.version + 1);
            }
            other => panic!("expected a version conflict, got {other:?}"),
        }
    }

    #[tokio::test]
    async fn completing_the_highlight_emits_completed_exactly_once() {
        let (service, _store, publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let (locked, _) = service
            .lock_highlight(user, "lock-1", lock_command())
            .await
            .expect("lock");
        let completed = service
            .update_highlight(
                user,
                UpdateHighlightCommand {
                    date: None,
                    version: locked.version,
                    title: locked.title.clone(),
                    category: locked.category,
                    scheduled_start: None,
                    scheduled_end: None,
                    blocker_tag: None,
                    status: Some(HighlightStatus::Completed),
                },
            )
            .await
            .expect("complete");
        assert_eq!(completed.status, HighlightStatus::Completed);
        assert!(completed.completed_at.is_some());
        assert_eq!(
            publisher
                .events
                .lock()
                .unwrap()
                .iter()
                .filter(|(_, event)| matches!(event, TimeFocusEvent::Completed { .. }))
                .count(),
            1
        );
        let again = service
            .update_highlight(
                user,
                UpdateHighlightCommand {
                    date: None,
                    version: completed.version,
                    title: completed.title.clone(),
                    category: completed.category,
                    scheduled_start: None,
                    scheduled_end: None,
                    blocker_tag: None,
                    status: Some(HighlightStatus::Completed),
                },
            )
            .await
            .expect("idempotent completion");
        assert_eq!(again.status, HighlightStatus::Completed);
        assert_eq!(
            publisher
                .events
                .lock()
                .unwrap()
                .iter()
                .filter(|(_, event)| matches!(event, TimeFocusEvent::Completed { .. }))
                .count(),
            1,
            "a no-op completion must not emit again"
        );
    }

    #[tokio::test]
    async fn a_completed_highlight_cannot_be_reopened() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let (locked, _) = service
            .lock_highlight(user, "lock-1", lock_command())
            .await
            .expect("lock");
        let completed = service
            .update_highlight(
                user,
                UpdateHighlightCommand {
                    date: None,
                    version: locked.version,
                    title: locked.title.clone(),
                    category: locked.category,
                    scheduled_start: None,
                    scheduled_end: None,
                    blocker_tag: None,
                    status: Some(HighlightStatus::Completed),
                },
            )
            .await
            .expect("complete");
        let error = service
            .update_highlight(
                user,
                UpdateHighlightCommand {
                    date: None,
                    version: completed.version,
                    title: locked.title,
                    category: locked.category,
                    scheduled_start: None,
                    scheduled_end: None,
                    blocker_tag: None,
                    status: Some(HighlightStatus::Locked),
                },
            )
            .await
            .expect_err("cannot reopen");
        assert!(matches!(error, TimeFocusError::Validation(_)));
    }

    #[tokio::test]
    async fn updating_a_missing_highlight_is_a_not_found() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let error = service
            .update_highlight(
                Uuid::new_v4(),
                UpdateHighlightCommand {
                    date: None,
                    version: 1,
                    title: "Fresh".to_owned(),
                    category: HighlightCategory::Joy,
                    scheduled_start: None,
                    scheduled_end: None,
                    blocker_tag: None,
                    status: None,
                },
            )
            .await
            .expect_err("no highlight yet");
        assert!(matches!(error, TimeFocusError::NotFound(_)));
    }

    #[tokio::test]
    async fn a_future_date_is_rejected() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let mut command = lock_command();
        command.date = Some(date(2026, 12, 15));
        let error = service
            .lock_highlight(Uuid::new_v4(), "lock-future", command)
            .await
            .expect_err("future day");
        assert!(matches!(error, TimeFocusError::Validation(_)));
    }

    #[tokio::test]
    async fn a_replayed_anchor_creates_no_duplicate_row() {
        let (service, store, _publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let (first, replayed) = service
            .upsert_anchor(user, "anchor-1", anchor_command())
            .await
            .expect("first anchor");
        assert!(!replayed);
        let (second, replayed) = service
            .upsert_anchor(user, "anchor-1", anchor_command())
            .await
            .expect("replay");
        assert!(replayed);
        assert_eq!(first.id, second.id);
        assert_eq!(*store.anchor_writes.lock().unwrap(), 1, "one row write");
        let rows = store
            .list_anchors(user, date(2026, 12, 1), date(2026, 12, 31))
            .await
            .unwrap();
        assert_eq!(rows.len(), 1, "AC2: no duplicate row is created");
    }

    #[tokio::test]
    async fn invalid_ratings_are_rejected_at_the_use_case_boundary() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let mut command = anchor_command();
        command.energy_rating = Some(6);
        let error = service
            .upsert_anchor(Uuid::new_v4(), "anchor-bad", command)
            .await
            .expect_err("rating 6");
        assert!(matches!(error, TimeFocusError::Validation(_)));
    }

    #[tokio::test]
    async fn the_week_filmstrip_returns_seven_ordered_slots_with_gaps() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let mut command = anchor_command();
        command.date = Some(date(2026, 12, 12));
        service
            .upsert_anchor(user, "anchor-12", command)
            .await
            .expect("anchor on the 12th");
        let strip = service
            .filmstrip(user, FilmstripRange::Week, None)
            .await
            .expect("week filmstrip");
        assert_eq!(strip.slots.len(), 7, "AC1: 7 ordered day slots");
        assert_eq!(strip.from, date(2026, 12, 8));
        assert_eq!(strip.to, date(2026, 12, 14));
        assert_eq!(
            strip
                .slots
                .iter()
                .filter(|slot| slot.anchor.is_some())
                .count(),
            1
        );
        assert!(strip
            .slots
            .iter()
            .map(|slot| slot.date)
            .collect::<Vec<_>>()
            .windows(2)
            .all(|pair| pair[0] < pair[1]));
        assert!(strip.slots[4].anchor.is_some(), "the 12th is a filled slot");
        assert!(
            strip.slots[0].anchor.is_none(),
            "empty days stay null slots"
        );
    }

    #[tokio::test]
    async fn the_month_filmstrip_covers_the_calendar_month() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let strip = service
            .filmstrip(
                Uuid::new_v4(),
                FilmstripRange::Month,
                Some(date(2026, 11, 30)),
            )
            .await
            .expect("month filmstrip");
        assert_eq!(strip.slots.len(), 30);
        assert_eq!(strip.from, date(2026, 11, 1));
        assert_eq!(strip.to, date(2026, 11, 30));
    }

    #[tokio::test]
    async fn the_filmstrip_cannot_look_into_the_future() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let error = service
            .filmstrip(
                Uuid::new_v4(),
                FilmstripRange::Week,
                Some(date(2026, 12, 20)),
            )
            .await
            .expect_err("future window");
        assert!(matches!(error, TimeFocusError::Validation(_)));
    }

    #[tokio::test]
    async fn photo_uploads_are_scoped_to_the_user_and_expire() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let upload = service
            .photo_upload(
                user,
                PhotoUploadCommand {
                    date: None,
                    content_type: " IMAGE/JPEG ".to_owned(),
                    byte_length: 1024,
                },
            )
            .await
            .expect("signed upload");
        assert!(
            upload
                .photo_r2_key
                .starts_with(&format!("memory-anchors/{user}/2026-12-14/")),
            "the key is scoped to the tenant and day"
        );
        assert_eq!(
            upload
                .photo_r2_key
                .rsplit_once('.')
                .map(|(_, extension)| extension),
            Some("jpg")
        );
        assert!(upload.upload_url.contains(&upload.photo_r2_key));
        assert!(upload.expires_at > Utc::now());
    }

    #[tokio::test]
    async fn photo_uploads_reject_other_types_and_oversize_files() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        let bad_type = service
            .photo_upload(
                user,
                PhotoUploadCommand {
                    date: None,
                    content_type: "application/pdf".to_owned(),
                    byte_length: 1024,
                },
            )
            .await
            .expect_err("pdf is not a photo");
        assert!(matches!(bad_type, TimeFocusError::Validation(_)));
        let oversize = service
            .photo_upload(
                user,
                PhotoUploadCommand {
                    date: None,
                    content_type: "image/png".to_owned(),
                    byte_length: MAX_PHOTO_BYTES + 1,
                },
            )
            .await
            .expect_err("oversize photo");
        assert!(matches!(oversize, TimeFocusError::Validation(_)));
    }

    #[tokio::test]
    async fn photo_uploads_are_unavailable_without_a_signer() {
        let store = Arc::new(FakeStore::with_today(date(2026, 12, 14)));
        let events = Arc::new(RecordingPublisher::default());
        let service = TimeFocusService::new(store, events);
        let error = service
            .photo_upload(
                Uuid::new_v4(),
                PhotoUploadCommand {
                    date: None,
                    content_type: "image/jpeg".to_owned(),
                    byte_length: 1024,
                },
            )
            .await
            .expect_err("no signer");
        assert!(matches!(error, TimeFocusError::Unavailable(_)));
    }

    #[tokio::test]
    async fn highlight_range_returns_sorted_rows_within_bounds() {
        let (service, _store, _publisher) = service(date(2026, 12, 14));
        let user = Uuid::new_v4();
        for (key, day) in [("lock-12", 12), ("lock-14", 14)] {
            let mut command = lock_command();
            command.date = Some(date(2026, 12, day));
            service.lock_highlight(user, key, command).await.unwrap();
        }
        let rows = service
            .highlight_range(user, date(2026, 12, 10), date(2026, 12, 14))
            .await
            .unwrap();
        assert_eq!(rows.len(), 2);
        assert_eq!(rows[0].date, date(2026, 12, 12));
        assert_eq!(rows[1].date, date(2026, 12, 14));
        assert!(service
            .highlight_range(user, date(2026, 12, 14), date(2026, 12, 10))
            .await
            .is_err());
        assert!(service
            .highlight_range(user, date(2025, 1, 1), date(2026, 12, 14))
            .await
            .is_err());
    }
}
