//! Typed identity failures mapped to RFC 7807 at the HTTP edge (Doc 07 §3.1-2).

use lifeos_domain::identity::WeeklyHours;

/// Every failure mode of the identity use cases.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum IdentityError {
    /// Invalid input at the use-case boundary.
    #[error("invalid request: {0}")]
    Validation(String),
    /// The Over-Constraint rule rejected the pillar floors (TASK-101 AC1).
    #[error(
        "weekly pillar floors of {requested} hours exceed the audited discretionary capacity of {available} hours by {deficit} hours"
    )]
    OverConstraint {
        /// Total weekly hours the floors ask for.
        requested: WeeklyHours,
        /// Audited discretionary hours available.
        available: WeeklyHours,
        /// `requested − available`, exact to four decimal places.
        deficit: WeeklyHours,
    },
    /// A named entity does not exist for this user (tenancy-safe 404).
    #[error("{0} was not found")]
    NotFound(&'static str),
    /// The three wizard stages are not all persisted yet, so the account
    /// cannot be stamped complete (TASK-013, 409).
    #[error("onboarding cannot be marked complete yet: {0} is missing")]
    OnboardingIncomplete(&'static str),
    /// Persistence failure; the driver text is logged, never returned.
    #[error("identity persistence failure: {0}")]
    Store(String),
}

impl IdentityError {
    /// Convenience constructor for store failures.
    #[must_use]
    pub fn store(error: impl std::fmt::Display) -> Self {
        Self::Store(error.to_string())
    }
}
