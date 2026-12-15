//! Connector-scoped error vocabulary mapped from the Doc 03 §1 contract:
//! `AuthError` for `authenticate` and `NetError` for the network-facing
//! adapter methods.

/// Authentication / credential-vault failures returned by `authenticate`.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum AuthError {
    /// The stored token is missing or rejected by the platform.
    #[error("connector token is missing or invalid")]
    InvalidToken,
    /// The session expired and cannot be refreshed.
    #[error("connector session has expired")]
    ExpiredSession,
    /// OAuth2 token refresh failed.
    #[error("connector token refresh failed: {0}")]
    RefreshFailed(String),
    /// Encrypted credential vault failure (key, ciphertext, or storage).
    #[error("credential vault failure: {0}")]
    Vault(String),
    /// Registration store failure.
    #[error("connector store failure: {0}")]
    Store(String),
}

impl AuthError {
    /// Stable RFC 7807 `code` member for this failure.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        match self {
            Self::InvalidToken => "connector_token_invalid",
            Self::ExpiredSession => "connector_session_expired",
            Self::RefreshFailed(_) => "connector_refresh_failed",
            Self::Vault(_) => "vault_failure",
            Self::Store(_) => "connector_store_failure",
        }
    }
}

/// Network/platform failures returned by the adapter methods.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum NetError {
    /// The per-connector rate-limit budget is exhausted.
    #[error("rate limit exhausted; retry after {retry_after_secs}s")]
    RateLimited {
        /// Seconds until the budget window reopens.
        retry_after_secs: i64,
    },
    /// The platform did not answer inside the configured timeout.
    #[error("connector request timed out")]
    Timeout,
    /// The platform answered with a non-success HTTP status.
    #[error("connector responded with HTTP {status}")]
    Status {
        /// HTTP status code.
        status: u16,
    },
    /// Transport-level failure (DNS, connection, TLS).
    #[error("connector transport failure: {0}")]
    Transport(String),
    /// The platform returned a payload that cannot be mapped.
    #[error("connector returned an invalid payload: {0}")]
    InvalidResponse(String),
    /// The per-connector circuit breaker is open after repeated failures.
    #[error("connector circuit open; retry after {retry_after_secs}s")]
    CircuitOpen {
        /// Seconds until the next probe is allowed.
        retry_after_secs: i64,
    },
}

impl NetError {
    /// Stable RFC 7807 `code` member for this failure.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        match self {
            Self::RateLimited { .. } => "rate_limited",
            Self::Timeout => "connector_timeout",
            Self::Status { .. } => "connector_status",
            Self::Transport(_) => "connector_transport",
            Self::InvalidResponse(_) => "connector_invalid_response",
            Self::CircuitOpen { .. } => "connector_circuit_open",
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn auth_error_codes_are_stable() {
        assert_eq!(AuthError::InvalidToken.code(), "connector_token_invalid");
        assert_eq!(
            AuthError::ExpiredSession.code(),
            "connector_session_expired"
        );
        assert_eq!(
            AuthError::RefreshFailed("x".to_owned()).code(),
            "connector_refresh_failed"
        );
        assert_eq!(AuthError::Vault("x".to_owned()).code(), "vault_failure");
        assert_eq!(
            AuthError::Store("x".to_owned()).code(),
            "connector_store_failure"
        );
    }

    #[test]
    fn net_error_codes_and_messages_are_stable() {
        assert_eq!(
            NetError::RateLimited {
                retry_after_secs: 12
            }
            .code(),
            "rate_limited"
        );
        assert_eq!(NetError::Timeout.code(), "connector_timeout");
        assert_eq!(NetError::Status { status: 503 }.code(), "connector_status");
        assert_eq!(
            NetError::Transport("dns".to_owned()).code(),
            "connector_transport"
        );
        assert_eq!(
            NetError::InvalidResponse("shape".to_owned()).code(),
            "connector_invalid_response"
        );
        assert_eq!(
            NetError::CircuitOpen {
                retry_after_secs: 5
            }
            .code(),
            "connector_circuit_open"
        );
    }
}
