//! Typed connector use-case failures (Doc 06 §2.3-3; mapped to RFC 7807 at
//! the interface edge).

use lifeos_domain::connectors::{AuthError, NetError};

/// Failure of a connector use-case call.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum ConnectorServiceError {
    /// Input failed validation.
    #[error("{0}")]
    Validation(String),
    /// The requested registration or external task does not exist for this
    /// user.
    #[error("{0}")]
    NotFound(String),
    /// The inbound webhook signature did not verify against the
    /// registration's encrypted secret.
    #[error("webhook signature is invalid")]
    InvalidSignature,
    /// The external platform refused a pushed mutation.
    #[error("connector rejected mutation: {0}")]
    Rejected(String),
    /// Connector authentication or vault failure.
    #[error(transparent)]
    Auth(#[from] AuthError),
    /// Connector transport failure.
    #[error(transparent)]
    Net(#[from] NetError),
    /// Persistence failure in a connector repository or cursor store.
    #[error("connector store failure: {0}")]
    Store(String),
    /// The requested connector capability is not configured on this instance.
    #[error("{0}")]
    Unavailable(String),
}

impl ConnectorServiceError {
    /// Builds a store failure from a persistence error message.
    pub fn store(message: impl Into<String>) -> Self {
        Self::Store(message.into())
    }
}
