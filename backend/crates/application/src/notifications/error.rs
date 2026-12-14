//! Typed notification failures, mapped to RFC 7807 at the HTTP edge.

use lifeos_domain::notifications::TimeWindowError;

/// Failures raised by the notification orchestrator.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum NotificationError {
    /// Persistence failure.
    #[error("notification store failure: {0}")]
    Store(String),
    /// Device-token lookup failure.
    #[error("device token lookup failure: {0}")]
    Tokens(String),
    /// Laser-state lookup failure.
    #[error("laser state lookup failure: {0}")]
    LaserState(String),
    /// Push dispatch failure.
    #[error("push dispatch failure: {0}")]
    Push(String),
    /// Stream transport failure.
    #[error("event stream failure: {0}")]
    Stream(String),
    /// The user's timezone cannot be resolved.
    #[error("timezone failure: {0}")]
    TimeZone(String),
    /// The event payload does not match its event name.
    #[error("invalid event: {0}")]
    InvalidEvent(String),
}

impl From<TimeWindowError> for NotificationError {
    fn from(error: TimeWindowError) -> Self {
        Self::TimeZone(error.to_string())
    }
}
