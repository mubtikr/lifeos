//! Typed domain errors for the MCP hub (Doc 06 §2.3-3).

use thiserror::Error;

/// Every failure mode of the Universal MCP Hub maps to one variant; the
/// interface layer converts each into an RFC 7807 Problem Details envelope.
#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum McpHubError {
    /// No server row matches the id for this tenant.
    #[error("MCP server not found")]
    ServerNotFound,
    /// No cached tool matches the server + name for this tenant.
    #[error("MCP tool '{tool}' not found on server '{server}'")]
    ToolNotFound {
        /// Server name.
        server: String,
        /// Tool name.
        tool: String,
    },
    /// No approval row matches the id for this tenant.
    #[error("MCP approval not found")]
    ApprovalNotFound,
    /// No goal binding matches the id for this tenant.
    #[error("MCP goal binding not found")]
    BindingNotFound,
    /// The approval exists but is no longer pending.
    #[error("MCP approval is not pending (current status: {status})")]
    ApprovalNotPending {
        /// Current stored status.
        status: String,
    },
    /// The endpoint resolves to (or redirects into) a forbidden address
    /// (Doc 03 §4.4-12). `host` is the offending host only — never a secret.
    #[error("endpoint host '{host}' is blocked by the SSRF guard")]
    SsrfBlocked {
        /// Blocked host.
        host: String,
    },
    /// The registration payload is invalid.
    #[error("invalid MCP configuration: {0}")]
    InvalidConfig(String),
    /// The remote transport failed (timeout, HTTP error, malformed reply).
    #[error("MCP transport failure: {0}")]
    Transport(String),
    /// The per-server circuit breaker is open.
    #[error("MCP server circuit is open; retry after {retry_after_secs}s")]
    CircuitOpen {
        /// Seconds until the breaker permits a probe.
        retry_after_secs: u64,
    },
    /// The macOS companion is offline (no socket / no response in time).
    #[error("the macOS MCP companion is offline")]
    MacOffline,
    /// The metric extractor found nothing (or a non-numeric value) at the path.
    #[error("extraction at '{path}' failed: {detail}")]
    ExtractionFailed {
        /// The JSONPath expression that failed.
        path: String,
        /// Human-readable reason.
        detail: String,
    },
    /// Persistence failure.
    #[error("MCP store failure: {0}")]
    Store(String),
    /// OAuth 2.1 token exchange or refresh failed.
    #[error("MCP OAuth failure: {0}")]
    OAuth(String),
}

impl McpHubError {
    /// Stable machine-readable problem code for the interface mapper.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        match self {
            Self::ServerNotFound => "mcp_server_not_found",
            Self::ToolNotFound { .. } => "mcp_tool_not_found",
            Self::ApprovalNotFound => "mcp_approval_not_found",
            Self::BindingNotFound => "mcp_binding_not_found",
            Self::ApprovalNotPending { .. } => "mcp_approval_not_pending",
            Self::SsrfBlocked { .. } => "mcp_ssrf_blocked",
            Self::InvalidConfig(_) => "mcp_invalid_request",
            Self::Transport(_) => "mcp_transport_failure",
            Self::CircuitOpen { .. } => "mcp_circuit_open",
            Self::MacOffline => "mcp_mac_offline",
            Self::ExtractionFailed { .. } => "mcp_extraction_failed",
            Self::Store(_) => "mcp_store_failure",
            Self::OAuth(_) => "mcp_oauth_failure",
        }
    }
}
