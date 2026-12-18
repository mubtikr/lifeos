//! Typed calendar use-case failures (Doc 06 §2.3-3; mapped to RFC 7807 at
//! the interface edge).

use lifeos_domain::connectors::calendar::{CalendarError, OwnershipViolation};
use lifeos_domain::connectors::{AuthError, NetError};

/// Failure of a calendar use-case call.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum CalendarServiceError {
    /// Input failed validation.
    #[error("{0}")]
    Validation(String),
    /// The requested proposal or event does not exist for this user.
    #[error("{0}")]
    NotFound(String),
    /// No Google Calendar registration/credentials exist for this user.
    #[error("google calendar is not connected for this user")]
    NotConnected,
    /// The user denied the Google consent screen (`access_denied`).
    #[error("the google consent screen was denied")]
    AccessDenied,
    /// The OAuth state is unknown, mismatched or already consumed.
    #[error("the oauth state is invalid or has already been used")]
    InvalidState,
    /// The OAuth state TTL elapsed before the callback arrived.
    #[error("the oauth state has expired")]
    StateExpired,
    /// Google OAuth client configuration is missing on this instance.
    #[error("google oauth client configuration is missing")]
    ConfigMissing,
    /// The authorization-code exchange failed at the provider.
    #[error("google oauth exchange failed: {0}")]
    OAuthExchangeFailed(String),
    /// The Ownership Guardrail refused a mutation of an external event
    /// (TASK-205B AC-1 → HTTP 403).
    #[error(transparent)]
    Guardrail(#[from] OwnershipViolation),
    /// Domain value-object failure.
    #[error(transparent)]
    Domain(#[from] CalendarError),
    /// Connector authentication / vault failure.
    #[error(transparent)]
    Auth(#[from] AuthError),
    /// Provider transport failure.
    #[error(transparent)]
    Net(#[from] NetError),
    /// Persistence failure in a calendar repository.
    #[error("calendar store failure: {0}")]
    Store(String),
}

impl CalendarServiceError {
    /// Builds a store failure from a persistence error message.
    pub fn store(message: impl Into<String>) -> Self {
        Self::Store(message.into())
    }
}
