//! In-memory per-connector rate-limit budget adapter (Doc 03 §1).

use std::collections::HashMap;
use std::sync::Mutex;

use chrono::{DateTime, Utc};
use lifeos_application::connectors::ConnectorRateLimiter;
use lifeos_domain::connectors::{BudgetDecision, BudgetState, RateBudget};
use uuid::Uuid;

/// Fixed-window per-connector limiter backed by the pure [`RateBudget`] math.
pub struct InMemoryRateLimiter {
    budget: RateBudget,
    states: Mutex<HashMap<Uuid, BudgetState>>,
}

impl InMemoryRateLimiter {
    /// Builds a limiter enforcing `budget` per connector id.
    #[must_use]
    pub fn new(budget: RateBudget) -> Self {
        Self {
            budget,
            states: Mutex::new(HashMap::new()),
        }
    }

    /// Builds a limiter allowing `requests_per_minute` per connector id.
    #[must_use]
    pub fn per_minute(requests_per_minute: u32) -> Self {
        Self::new(RateBudget::new(requests_per_minute, 60))
    }
}

impl ConnectorRateLimiter for InMemoryRateLimiter {
    fn check(&self, connector_id: Uuid, now: DateTime<Utc>) -> BudgetDecision {
        let mut states = self
            .states
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        let state = states.get(&connector_id).copied().unwrap_or_default();
        let decision = self.budget.evaluate(now, &state);
        if let BudgetDecision::Allow { state } = &decision {
            states.insert(connector_id, *state);
        }
        decision
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn budgets_are_isolated_per_connector() {
        let limiter = InMemoryRateLimiter::new(RateBudget::new(1, 60));
        let now = Utc::now();
        let first = Uuid::from_u128(1);
        let second = Uuid::from_u128(2);
        assert!(matches!(
            limiter.check(first, now),
            BudgetDecision::Allow { .. }
        ));
        assert!(matches!(
            limiter.check(first, now),
            BudgetDecision::Exhausted { .. }
        ));
        assert!(matches!(
            limiter.check(second, now),
            BudgetDecision::Allow { .. }
        ));
    }
}
