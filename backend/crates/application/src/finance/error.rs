//! Typed finance failures mapped to RFC 7807 at the HTTP edge (Doc 07 §3.1-2).

use lifeos_domain::finance::money::Currency;

/// Every failure mode of the finance use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum FinanceError {
    /// The SMS did not match any bank / InstaPay / wallet grammar.
    #[error("the message is not a recognisable Egyptian financial SMS: {0}")]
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
    /// A state conflict (HTTP 409) with a stable machine code.
    #[error("{detail}")]
    Conflict {
        /// Stable RFC 7807 code.
        code: &'static str,
        /// Human-readable explanation.
        detail: String,
    },
    /// A semantically invalid state transition (HTTP 422) with a stable code.
    #[error("{detail}")]
    Unprocessable {
        /// Stable RFC 7807 code.
        code: &'static str,
        /// Human-readable explanation.
        detail: String,
    },
    /// The dry-run preview rate limit was exceeded.
    #[error("too many capture previews; retry shortly")]
    RateLimited,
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

    /// Stable RFC 7807 `code` for this failure.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        match self {
            Self::UnparseableSms(_) => "unparseable_sms",
            Self::AccountUnresolved(_) => "account_unresolved",
            Self::CurrencyMismatch { .. } => "currency_mismatch",
            Self::Validation(_) => "invalid_request",
            Self::NotFound(_) => "not_found",
            Self::Conflict { code, .. } => code,
            Self::Unprocessable { code, .. } => code,
            Self::RateLimited => "rate_limited",
            Self::Store(_) => "store_failure",
        }
    }

    /// 409 when an account still owns ledger rows.
    #[must_use]
    pub fn account_has_transactions() -> Self {
        Self::Conflict {
            code: "account_has_transactions",
            detail: "account still has transactions; it cannot be deleted".to_owned(),
        }
    }

    /// 422 when a currency change would rewrite historical ledger math.
    #[must_use]
    pub fn currency_immutable() -> Self {
        Self::Unprocessable {
            code: "currency_immutable",
            detail: "currency cannot change while the account has transactions".to_owned(),
        }
    }

    /// 422 when a paired transfer leg is edited into a non-transfer.
    #[must_use]
    pub fn transfer_leg_immutable() -> Self {
        Self::Unprocessable {
            code: "transfer_leg_immutable",
            detail: "a paired transfer leg must stay an internal transfer".to_owned(),
        }
    }

    /// 409 when an Idempotency-Key is reused for a different money movement.
    #[must_use]
    pub fn idempotency_conflict() -> Self {
        Self::Conflict {
            code: "idempotency_conflict",
            detail: "Idempotency-Key was already used for a different request".to_owned(),
        }
    }
}
