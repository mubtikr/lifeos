//! Sync cursor and delta set value objects (Doc 03 §1 `pull_deltas`).

use chrono::{DateTime, SecondsFormat, Utc};

use super::tasks::{ExternalTaskStatus, TaskPriorityHint};

/// Opaque, deterministic cursor returned by a delta pull.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SyncCursor {
    /// Only tasks updated after this instant (ClickUp `date_updated_gt`).
    pub updated_since: Option<DateTime<Utc>>,
    /// Zero-based result page.
    pub page: u32,
}

impl SyncCursor {
    /// The first page with no lower date bound.
    #[must_use]
    pub fn initial() -> Self {
        Self {
            updated_since: None,
            page: 0,
        }
    }

    /// Encodes the cursor as the opaque token persisted between syncs.
    #[must_use]
    pub fn encode(&self) -> String {
        let since = self.updated_since.map_or_else(
            || "-".to_owned(),
            |instant| instant.to_rfc3339_opts(SecondsFormat::Secs, true),
        );
        format!("v1.{since}.{}", self.page)
    }

    /// Decodes a token produced by [`SyncCursor::encode`].
    #[must_use]
    pub fn decode(value: &str) -> Option<Self> {
        let rest = value.trim().strip_prefix("v1.")?;
        let (since, page) = rest.rsplit_once('.')?;
        let updated_since = if since == "-" {
            None
        } else {
            Some(
                DateTime::parse_from_rfc3339(since)
                    .ok()?
                    .with_timezone(&Utc),
            )
        };
        let page = page.parse::<u32>().ok()?;
        Some(Self {
            updated_since,
            page,
        })
    }
}

/// One external task delta returned by `pull_deltas`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExternalTaskDelta {
    /// Platform task id (ClickUp `id`).
    pub external_id: String,
    /// Task title.
    pub title: String,
    /// Deadline boundary, when present.
    pub due_at: Option<DateTime<Utc>>,
    /// Lifecycle state.
    pub status: ExternalTaskStatus,
    /// Priority hint, when the platform provides one.
    pub priority_hint: Option<TaskPriorityHint>,
    /// When the platform last updated the task (drives the sync cursor).
    pub updated_at: Option<DateTime<Utc>>,
    /// Platform list the task belongs to, when the payload provides one.
    pub list_id: Option<String>,
    /// Human-readable platform list name, when provided.
    pub list_name: Option<String>,
    /// Deep link to the task on the source platform, when provided.
    pub url: Option<String>,
    /// Task description/notes, when provided.
    pub description: Option<String>,
    /// Assignee display name, when provided.
    pub assignee_name: Option<String>,
    /// Completion instant reported by the platform, when completed.
    pub completed_at: Option<DateTime<Utc>>,
    /// Parent task id for subtasks, when provided.
    pub parent_id: Option<String>,
}

/// The result of one `pull_deltas` page.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct DeltaSet {
    /// Tasks changed since the requested cursor.
    pub tasks: Vec<ExternalTaskDelta>,
    /// Cursor for the next page, or `None` when this was the last page.
    pub next_cursor: Option<SyncCursor>,
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;

    #[test]
    fn cursor_roundtrips_with_and_without_timestamp() {
        let initial = SyncCursor::initial();
        assert_eq!(SyncCursor::decode(&initial.encode()), Some(initial));

        let paged = SyncCursor {
            updated_since: Some(Utc.with_ymd_and_hms(2026, 12, 15, 9, 30, 0).unwrap()),
            page: 7,
        };
        assert_eq!(SyncCursor::decode(&paged.encode()), Some(paged));
    }

    #[test]
    fn foreign_or_corrupted_tokens_decode_to_none() {
        assert!(SyncCursor::decode("").is_none());
        assert!(SyncCursor::decode("v1.").is_none());
        assert!(SyncCursor::decode("v1.not-a-date.0").is_none());
        assert!(SyncCursor::decode("v1.-.not-a-page").is_none());
        assert!(SyncCursor::decode("v9.-.0").is_none());
    }
}
