//! Typed Module 6 (Spiritual & Relations) failures mapped to RFC 7807 at the
//! HTTP edge (Doc 07 §3.1-2).

/// Every failure mode of the spiritual_relations use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum SpiritualError {
    /// Invalid input at the use-case boundary.
    #[error("invalid request: {0}")]
    Validation(String),
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// Stored care notes failed AES-256-GCM authentication / decoding.
    #[error("relationship care notes could not be decrypted")]
    NotesCorrupt,
    /// A backing service needed for this feature is not configured.
    #[error("unavailable: {0}")]
    Unavailable(&'static str),
    /// Persistence failure; the driver text is logged, never returned.
    #[error("spiritual relations persistence failure: {0}")]
    Store(String),
}

impl SpiritualError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
