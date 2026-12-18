//! Typed asset failures mapped to RFC 7807 at the HTTP edge (TASK-503A).

use lifeos_domain::assets::AssetDomainError;

/// Every failure mode of the asset registry use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum AssetError {
    /// Invalid request or domain-rule violation.
    #[error("invalid request: {0}")]
    Validation(String),
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// Manual re-valuation is limited to once per week per asset.
    #[error("valuation refresh is limited to once every 7 days per asset")]
    ValuationCooldown {
        /// Seconds until the next allowed manual refresh.
        retry_after_secs: i64,
    },
    /// Market valuation provider failed or returned no usable listings.
    #[error("market valuation unavailable: {0}")]
    ValuationUnavailable(String),
    /// Persistence failure; driver text is logged, never returned.
    #[error("asset persistence failure: {0}")]
    Store(String),
}

impl AssetError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }

    /// Stable RFC 7807 `code`.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        match self {
            Self::Validation(_) => "invalid_request",
            Self::NotFound(_) => "not_found",
            Self::ValuationCooldown { .. } => "valuation_cooldown",
            Self::ValuationUnavailable(_) => "valuation_unavailable",
            Self::Store(_) => "store_failure",
        }
    }
}

impl From<AssetDomainError> for AssetError {
    fn from(error: AssetDomainError) -> Self {
        match error {
            AssetDomainError::NoValidListings => {
                Self::ValuationUnavailable("no valid listings survived sanitization".to_owned())
            }
            AssetDomainError::InvalidInput(message) => Self::Validation(message),
        }
    }
}
