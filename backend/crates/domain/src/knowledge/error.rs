//! Typed Module 5 (knowledge) failures mapped to RFC 7807 at the HTTP edge
//! (Doc 07 §3.1-2, Doc 06 §2.3).

/// Every failure mode of the Module 5 knowledge use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum KnowledgeError {
    /// Invalid input at the use-case boundary.
    #[error("invalid request: {0}")]
    Validation(String),
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// No web search provider is configured or its breaker is open.
    #[error("web search is unavailable: {0}")]
    SearchUnavailable(String),
    /// ClickUp private-task creation is not available on the connector SDK yet.
    #[error(
        "private ClickUp task creation is unavailable until the connector SDK exposes a CreateTask mutation"
    )]
    ClickUpExportUnavailable,
    /// Persistence failure; the driver text is logged, never returned.
    #[error("knowledge persistence failure: {0}")]
    Store(String),
}

impl KnowledgeError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
