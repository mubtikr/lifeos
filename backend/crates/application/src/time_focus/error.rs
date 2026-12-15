//! Typed time/focus failures mapped to RFC 7807 at the HTTP edge (Doc 07 §3.1-2).

use super::ports::HighlightRecord;

/// Every failure mode of the Module 2 time/focus use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum TimeFocusError {
    /// Invalid input at the use-case boundary.
    #[error("invalid request: {0}")]
    Validation(String),
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// The write carried an older optimistic version than the stored row.
    #[error("the Highlight was changed by a newer version")]
    VersionConflict {
        /// The latest server-side row the client must reconcile against.
        latest: Box<HighlightRecord>,
    },
    /// A Laser session is already active for this user (409).
    #[error("a Laser session is already active")]
    LaserAlreadyActive,
    /// The user has no locked Highlight to start a Laser session for (409).
    #[error("no active Highlight is locked for today")]
    NoActiveHighlight,
    /// There is no active Laser session to pause or complete (409).
    #[error("no active Laser session")]
    NoActiveLaserSession,
    /// Prayer Auto-Pause is disabled in the user's settings (409).
    #[error("Prayer Auto-Pause is not enabled")]
    PrayerAutoPauseDisabled,
    /// This instance has no photo-upload signer configured.
    #[error("{0} is not configured on this instance")]
    Unavailable(&'static str),
    /// Persistence failure; the driver text is logged, never returned.
    #[error("time/focus persistence failure: {0}")]
    Store(String),
}

impl TimeFocusError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
