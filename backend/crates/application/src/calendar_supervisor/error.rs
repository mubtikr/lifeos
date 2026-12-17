//! Typed calendar-supervisor use-case failures (Doc 06 §2.3-3; mapped to
//! RFC 7807 at the interface edge).

use lifeos_domain::calendar_supervisor::SupervisorDomainError;

use crate::connectors::calendar::CalendarServiceError;

/// Failure of a calendar-supervisor use-case call.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum SupervisorServiceError {
    /// Input failed validation.
    #[error("{0}")]
    Validation(String),
    /// The requested proposal does not exist for this user.
    #[error("{0}")]
    NotFound(String),
    /// The proposal lifecycle does not allow this action (HTTP 409).
    #[error("{detail}")]
    Conflict {
        /// Stable RFC 7807 `code` member.
        code: &'static str,
        /// Human-readable detail.
        detail: String,
    },
    /// Every 15-minute slot in the 7-day horizon is hard-excluded.
    #[error("no open 15-minute slot in the next 7 days avoids prayer, sleep and busy windows")]
    NoAvailableSlot,
    /// Domain value-object failure.
    #[error(transparent)]
    Domain(#[from] SupervisorDomainError),
    /// Calendar provider / two-way sync failure.
    #[error(transparent)]
    Calendar(#[from] CalendarServiceError),
    /// Persistence or dependency failure.
    #[error("calendar supervisor store failure: {0}")]
    Store(String),
}
