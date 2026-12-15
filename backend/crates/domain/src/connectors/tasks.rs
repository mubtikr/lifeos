//! Synced external task state (Doc 03 §2; `external_tasks` in Doc 07 §2).

use std::fmt;
use std::str::FromStr;

/// Closed lifecycle state stored in `external_tasks.status`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum ExternalTaskStatus {
    /// Not started.
    Open,
    /// Actively worked on.
    InProgress,
    /// Completed.
    Complete,
    /// Cancelled / closed without completion.
    Cancelled,
}

impl ExternalTaskStatus {
    /// Stable wire string persisted in `external_tasks.status`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Open => "open",
            Self::InProgress => "in_progress",
            Self::Complete => "complete",
            Self::Cancelled => "cancelled",
        }
    }

    /// Parses a persisted status string.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim() {
            "open" => Some(Self::Open),
            "in_progress" => Some(Self::InProgress),
            "complete" => Some(Self::Complete),
            "cancelled" => Some(Self::Cancelled),
            _ => None,
        }
    }

    /// Whether the task is finished.
    #[must_use]
    pub const fn is_complete(self) -> bool {
        matches!(self, Self::Complete)
    }
}

impl fmt::Display for ExternalTaskStatus {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_str())
    }
}

impl FromStr for ExternalTaskStatus {
    type Err = UnknownStatus;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Self::parse(value).ok_or_else(|| UnknownStatus(value.trim().to_owned()))
    }
}

/// A status string outside the closed connector vocabulary.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("unknown external task status: {0}")]
pub struct UnknownStatus(pub String);

/// Priority hint carried from the external platform (ClickUp priority 1–4).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum TaskPriorityHint {
    /// Urgent.
    Urgent,
    /// High.
    High,
    /// Normal.
    Normal,
    /// Low.
    Low,
}

impl TaskPriorityHint {
    /// Stable wire string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Urgent => "urgent",
            Self::High => "high",
            Self::Normal => "normal",
            Self::Low => "low",
        }
    }

    /// Parses a wire string.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim() {
            "urgent" => Some(Self::Urgent),
            "high" => Some(Self::High),
            "normal" => Some(Self::Normal),
            "low" => Some(Self::Low),
            _ => None,
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn statuses_roundtrip_through_their_wire_form() {
        for status in [
            ExternalTaskStatus::Open,
            ExternalTaskStatus::InProgress,
            ExternalTaskStatus::Complete,
            ExternalTaskStatus::Cancelled,
        ] {
            assert_eq!(ExternalTaskStatus::parse(status.as_str()), Some(status));
            assert_eq!(status.to_string(), status.as_str());
            assert_eq!(
                status.as_str().parse::<ExternalTaskStatus>().unwrap(),
                status
            );
        }
        assert!(ExternalTaskStatus::Complete.is_complete());
        assert!(!ExternalTaskStatus::Open.is_complete());
        assert!("done".parse::<ExternalTaskStatus>().is_err());
    }

    #[test]
    fn priority_hints_roundtrip() {
        for hint in [
            TaskPriorityHint::Urgent,
            TaskPriorityHint::High,
            TaskPriorityHint::Normal,
            TaskPriorityHint::Low,
        ] {
            assert_eq!(TaskPriorityHint::parse(hint.as_str()), Some(hint));
        }
        assert!(TaskPriorityHint::parse("p0").is_none());
    }
}
