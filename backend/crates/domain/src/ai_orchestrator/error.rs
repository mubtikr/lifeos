//! Typed System 2 orchestrator errors (Doc 06 §2.3-3).

/// Everything that can go wrong on the System 2 orchestration path.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum AiOrchestratorError {
    /// A caller asked for a model outside the 0-Day ZDR allowlist (Doc 04 §3.1-23).
    #[error("model not allowed: {0}")]
    ModelNotAllowed(String),
    /// The prompt or command was empty or malformed.
    #[error("invalid request: {0}")]
    InvalidRequest(String),
    /// A rolling quota window is exhausted for the given purpose.
    #[error("quota exhausted for {0}")]
    QuotaExhausted(&'static str),
    /// The outbound gateway (LiteLLM proxy) failed or is shedding load.
    #[error("gateway error: {0}")]
    Gateway(String),
    /// A requested resource does not exist or is not owned by the caller.
    #[error("not found: {0}")]
    NotFound(String),
    /// Persistence failure (quota ledger / weekly review store).
    #[error("store error: {0}")]
    Store(String),
}
