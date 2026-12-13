//! Typed finance failures mapped to RFC 7807 at the HTTP edge (Doc 07 §3.1-2).

use lifeos_domain::finance::money::Currency;

/// Every failure mode of the finance use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum FinanceError {
    /// The SMS did not match any bank / InstaPay / wallet grammar.
    #[error("the message is not a recognisable Egyptian financial SMS")]
    UnparseableSms(String),
    /// No account could be resolved for the capture.
    #[error("no account could be resolved for this capture: {0}")]
    AccountUnresolved(String),
    /// The amount currency does not match the target account currency.
    #[error("amount is {amount}, account is {account}; supply fx_rate to convert")]
    CurrencyMismatch {
        /// Currency of the captured amount.
        amount: Currency,
        /// Currency of the target account.
        account: Currency,
    },
    /// Invalid input at the use-case boundary.
    #[error("invalid request: {0}")]
    Validation(String),
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// Persistence failure; the driver text is logged, never returned.
    #[error("finance persistence failure: {0}")]
    Store(String),
}

impl FinanceError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
