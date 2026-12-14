//! Typed health-module failures mapped to RFC 7807 at the HTTP edge
//! (Doc 07 §3.1-2).

/// Every failure mode of the health use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum HealthError {
    /// Invalid input at the use-case boundary.
    #[error("invalid request: {0}")]
    Validation(String),
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// Persistence failure; the driver text is logged, never returned.
    #[error("health persistence failure: {0}")]
    Store(String),
}

impl HealthError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
