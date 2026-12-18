//! Ambient Sensory Ingestion Bus domain (TASK-505A; Doc 03 §5, Doc 04 §5).
//!
//! Pure logic for Laya Schema #5 utterance gating, sanctuary privacy policy
//! evaluation, commitment/person extraction and voice command detection.

use thiserror::Error;

/// Typed sensory failures mapped to RFC 7807 problem details by the interface.
#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum SensoryError {
    /// Invalid command or payload.
    #[error("invalid sensory request: {0}")]
    Validation(String),
    /// Requested sensory entity does not exist for this tenant.
    #[error("{0} not found")]
    NotFound(String),
    /// Listening was paused by the user or a voice command.
    #[error("listening is paused")]
    ListeningPaused,
    /// The device is paused or offline.
    #[error("device is {0}")]
    DeviceUnavailable(String),
    /// An active sanctuary zone blocks capture.
    #[error("capture is muted by sanctuary zone: {0}")]
    SanctuaryMuted(String),
    /// A voice command requires immediate purge/stop.
    #[error("voice command handled: {0}")]
    VoiceCommand(String),
    /// Persistence failure.
    #[error("sensory persistence failure: {0}")]
    Store(String),
    /// Optional dependency is not configured on this instance.
    #[error("{0}")]
    Unavailable(String),
}

impl SensoryError {
    /// Stable machine-readable problem code.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        match self {
            Self::Validation(_) => "sensory_validation_error",
            Self::NotFound(_) => "sensory_not_found",
            Self::ListeningPaused => "sensory_listening_paused",
            Self::DeviceUnavailable(_) => "sensory_device_unavailable",
            Self::SanctuaryMuted(_) => "sensory_sanctuary_muted",
            Self::VoiceCommand(_) => "sensory_voice_command",
            Self::Store(_) => "sensory_store_error",
            Self::Unavailable(_) => "sensory_unavailable",
        }
    }
}
