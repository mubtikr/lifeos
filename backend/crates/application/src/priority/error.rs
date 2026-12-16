//! Typed priority use-case failures (mirrors `identity/error.rs`; RFC 7807
//! mapping belongs to the HTTP edge, which this scope does not touch).

/// Every failure mode of the priority use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum PriorityError {
    /// Invalid action input at the use-case boundary.
    #[error("invalid action: {0}")]
    Validation(String),
    /// Persistence failure reading the ranking context; the driver text is
    /// logged, never leaked to callers in a different shape.
    #[error("priority persistence failure: {0}")]
    Store(String),
}

impl PriorityError {
    /// Convenience constructor for port failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
