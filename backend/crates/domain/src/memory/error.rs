//! Typed memory engine failures mapped to RFC 7807 at the HTTP edge
//! (Doc 07 §3.1-2, Doc 06 §2.3).

/// Every failure mode of the 3-tier memory engine (TASK-406, Doc 04 §5).
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum MemoryError {
    /// Invalid fact content at the use-case boundary.
    #[error("invalid memory fact: {0}")]
    InvalidFact(String),
    /// Importance outside the `0..=1` band.
    #[error("invalid importance: {0}")]
    InvalidImportance(String),
    /// A context budget is inconsistent with the 5,500-token split.
    #[error("invalid token budget: {0}")]
    InvalidBudget(String),
    /// Unknown `source_modality` wire value.
    #[error("unknown source modality: {0}")]
    UnknownModality(String),
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// Pinning/editing would push the Tier-1 core block past its 800-token budget.
    #[error("core persona block budget exceeded: {message}")]
    CoreBudgetExceeded {
        /// Token count the attempted change would have used.
        used_tokens: i64,
        /// Hard Tier-1 token budget.
        limit_tokens: i64,
        /// Human-readable explanation (never the only error signal).
        message: String,
    },
    /// The local embedding worker is unreachable or returned a bad vector.
    #[error("memory embedding unavailable: {0}")]
    Embedder(String),
    /// Persistence failure; the driver text is logged, never returned.
    #[error("memory persistence failure: {0}")]
    Store(String),
}

impl MemoryError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
