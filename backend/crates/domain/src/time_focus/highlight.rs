//! Daily Highlight rules (Doc 02 §2.2): exactly one 60–90 minute Highlight per
//! calendar day, categorised under Urgency, Satisfaction or Joy, locked then
//! completed. Also hosts the optimistic-version (LWW) comparison.

use chrono::{DateTime, Utc};

/// Maximum characters in `daily_highlights.title`.
pub const MAX_HIGHLIGHT_TITLE_CHARS: usize = 200;
/// Maximum characters in `daily_highlights.blocker_tag`.
pub const MAX_BLOCKER_TAG_CHARS: usize = 120;

/// The three motivational primitives a Highlight can serve (Doc 02 §2.2).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum HighlightCategory {
    /// High-consequence operational debt.
    Urgency,
    /// Active Season Boss Fight milestone.
    Satisfaction,
    /// Deliberately planned leisure or relational presence.
    Joy,
}

impl HighlightCategory {
    /// Stable database/wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Urgency => "urgency",
            Self::Satisfaction => "satisfaction",
            Self::Joy => "joy",
        }
    }

    /// Parses a wire value.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "urgency" => Some(Self::Urgency),
            "satisfaction" => Some(Self::Satisfaction),
            "joy" => Some(Self::Joy),
            _ => None,
        }
    }
}

/// The Highlight lifecycle (`daily_highlights.status`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum HighlightStatus {
    /// Declared for the day and projected on ambient surfaces.
    Locked,
    /// Closed by the Evening Shutdown.
    Completed,
}

impl HighlightStatus {
    /// Stable database/wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Locked => "locked",
            Self::Completed => "completed",
        }
    }

    /// Parses a wire value.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "locked" => Some(Self::Locked),
            "completed" => Some(Self::Completed),
            _ => None,
        }
    }
}

/// A validated Highlight write.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HighlightDraft {
    /// The non-negotiable itself.
    pub title: String,
    /// Why it matters.
    pub category: HighlightCategory,
    /// Optional scheduled window start.
    pub scheduled_start: Option<DateTime<Utc>>,
    /// Optional scheduled window end.
    pub scheduled_end: Option<DateTime<Utc>>,
    /// Optional blocker tag (what would prevent it).
    pub blocker_tag: Option<String>,
}

/// An invalid Highlight write.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("{0}")]
pub struct HighlightError(pub String);

/// Validates and normalises a Highlight write (Doc 06 §2.1-4).
pub fn validate_highlight(
    title: &str,
    category: HighlightCategory,
    scheduled_start: Option<DateTime<Utc>>,
    scheduled_end: Option<DateTime<Utc>>,
    blocker_tag: Option<&str>,
) -> Result<HighlightDraft, HighlightError> {
    let trimmed = title.trim();
    if trimmed.is_empty() {
        return Err(HighlightError("a Highlight needs a title".to_owned()));
    }
    if trimmed.chars().count() > MAX_HIGHLIGHT_TITLE_CHARS {
        return Err(HighlightError(format!(
            "a Highlight title must be at most {MAX_HIGHLIGHT_TITLE_CHARS} characters"
        )));
    }
    if let (Some(start), Some(end)) = (scheduled_start, scheduled_end) {
        if end <= start {
            return Err(HighlightError(
                "the Highlight window must end after it starts".to_owned(),
            ));
        }
    }
    let blocker = blocker_tag.map(str::trim).filter(|tag| !tag.is_empty());
    if let Some(tag) = blocker {
        if tag.chars().count() > MAX_BLOCKER_TAG_CHARS {
            return Err(HighlightError(format!(
                "a blocker tag must be at most {MAX_BLOCKER_TAG_CHARS} characters"
            )));
        }
    }
    Ok(HighlightDraft {
        title: trimmed.to_owned(),
        category,
        scheduled_start,
        scheduled_end,
        blocker_tag: blocker.map(str::to_owned),
    })
}

/// True when the client's optimistic version is behind the stored one — the
/// write must be rejected with `409 Conflict` and the latest server payload
/// (task: "optimistic version LWW conflict handling").
///
/// A client at or ahead of the stored version wins: it is the later write.
#[must_use]
pub const fn stale_write(client_version: i64, stored_version: i64) -> bool {
    client_version < stored_version
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;

    #[test]
    fn categories_round_trip_and_reject_unknown_values() {
        for category in [
            HighlightCategory::Urgency,
            HighlightCategory::Satisfaction,
            HighlightCategory::Joy,
        ] {
            assert_eq!(HighlightCategory::parse(category.as_str()), Some(category));
        }
        assert_eq!(HighlightCategory::parse("rest"), None);
        assert_eq!(HighlightCategory::parse(""), None);
    }

    #[test]
    fn statuses_round_trip_and_reject_unknown_values() {
        for status in [HighlightStatus::Locked, HighlightStatus::Completed] {
            assert_eq!(HighlightStatus::parse(status.as_str()), Some(status));
        }
        assert_eq!(HighlightStatus::parse("missed"), None);
    }

    #[test]
    fn blank_and_overlong_titles_are_rejected() {
        assert!(
            validate_highlight("   ", HighlightCategory::Joy, None, None, None).is_err(),
            "blank titles cannot be Highlights"
        );
        let overlong = "x".repeat(MAX_HIGHLIGHT_TITLE_CHARS + 1);
        assert!(validate_highlight(&overlong, HighlightCategory::Joy, None, None, None).is_err());
    }

    #[test]
    fn titles_and_blocker_tags_are_trimmed() {
        let draft = validate_highlight(
            "  Ship the Memory Strip API  ",
            HighlightCategory::Satisfaction,
            None,
            None,
            Some("  late meeting  "),
        )
        .expect("valid highlight");
        assert_eq!(draft.title, "Ship the Memory Strip API");
        assert_eq!(draft.blocker_tag.as_deref(), Some("late meeting"));
    }

    #[test]
    fn a_backwards_scheduled_window_is_rejected() {
        let start = Utc.with_ymd_and_hms(2026, 12, 14, 9, 0, 0).unwrap();
        let end = Utc.with_ymd_and_hms(2026, 12, 14, 8, 0, 0).unwrap();
        assert!(validate_highlight(
            "Deep work",
            HighlightCategory::Satisfaction,
            Some(start),
            Some(end),
            None
        )
        .is_err());
    }

    #[test]
    fn stale_versions_lose_and_current_versions_win() {
        assert!(stale_write(1, 2), "an older client version is stale");
        assert!(
            !stale_write(2, 2),
            "the later write at the same version wins"
        );
        assert!(!stale_write(3, 2), "a newer version wins");
    }
}
