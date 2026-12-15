//! Deterministic per-connector rate-limit budget (Doc 03 §1 "rate-limiting
//! budgets"). Pure fixed-window arithmetic — no clock, no IO.

use chrono::{DateTime, Duration, Utc};

/// A fixed-window request budget for one connector registration.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RateBudget {
    /// Maximum requests allowed per window.
    pub limit: u32,
    /// Window length in seconds.
    pub window_secs: i64,
}

impl RateBudget {
    /// Builds a budget (a non-positive window is clamped to one second at
    /// evaluation time).
    #[must_use]
    pub const fn new(limit: u32, window_secs: i64) -> Self {
        Self { limit, window_secs }
    }

    /// Evaluates one request at `now` against the previous `state`.
    /// Returns the next state on `Allow`, or the instant the window reopens on
    /// `Exhausted`.
    #[must_use]
    pub fn evaluate(&self, now: DateTime<Utc>, state: &BudgetState) -> BudgetDecision {
        let window = Duration::seconds(self.window_secs.max(1));
        let open_window = state
            .window_started_at
            .filter(|started| now >= *started && now < *started + window);
        let Some(started) = open_window else {
            if self.limit == 0 {
                return BudgetDecision::Exhausted {
                    retry_at: now + window,
                };
            }
            return BudgetDecision::Allow {
                state: BudgetState {
                    window_started_at: Some(now),
                    used: 1,
                },
            };
        };
        if state.used < self.limit {
            BudgetDecision::Allow {
                state: BudgetState {
                    window_started_at: Some(started),
                    used: state.used + 1,
                },
            }
        } else {
            BudgetDecision::Exhausted {
                retry_at: started + window,
            }
        }
    }
}

/// State of a connector's current window.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct BudgetState {
    /// When the current window opened.
    pub window_started_at: Option<DateTime<Utc>>,
    /// Requests consumed in the current window.
    pub used: u32,
}

/// Outcome of one budget evaluation.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum BudgetDecision {
    /// Request allowed; carries the updated window state.
    Allow {
        /// State after consuming one request.
        state: BudgetState,
    },
    /// Budget exhausted; the window reopens at `retry_at`.
    Exhausted {
        /// Instant the next request will be allowed.
        retry_at: DateTime<Utc>,
    },
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;

    #[test]
    fn allows_up_to_limit_then_exhausts_until_window_rolls() {
        let budget = RateBudget::new(2, 60);
        let start = Utc.with_ymd_and_hms(2026, 12, 15, 10, 0, 0).unwrap();
        let mut state = BudgetState::default();

        let decision = budget.evaluate(start, &state);
        let BudgetDecision::Allow { state: next } = decision else {
            panic!("first request must be allowed");
        };
        assert_eq!(next.used, 1);
        state = next;

        let decision = budget.evaluate(start + Duration::seconds(10), &state);
        let BudgetDecision::Allow { state: next } = decision else {
            panic!("second request must be allowed");
        };
        assert_eq!(next.used, 2);
        state = next;

        let decision = budget.evaluate(start + Duration::seconds(20), &state);
        assert_eq!(
            decision,
            BudgetDecision::Exhausted {
                retry_at: start + Duration::seconds(60)
            }
        );

        // Once the window has rolled the next request starts a fresh window.
        let fresh = budget.evaluate(start + Duration::seconds(60), &state);
        let BudgetDecision::Allow { state: next } = fresh else {
            panic!("a rolled window must allow a request");
        };
        assert_eq!(next.used, 1);
        assert_eq!(next.window_started_at, Some(start + Duration::seconds(60)));
    }

    #[test]
    fn zero_limit_is_always_exhausted() {
        let budget = RateBudget::new(0, 30);
        let now = Utc.with_ymd_and_hms(2026, 12, 15, 10, 0, 0).unwrap();
        assert!(matches!(
            budget.evaluate(now, &BudgetState::default()),
            BudgetDecision::Exhausted { .. }
        ));
    }

    #[test]
    fn evaluation_is_pure_and_deterministic() {
        let budget = RateBudget::new(1, 60);
        let now = Utc.with_ymd_and_hms(2026, 12, 15, 10, 0, 0).unwrap();
        let state = BudgetState::default();
        let first = budget.evaluate(now, &state);
        let second = budget.evaluate(now, &state);
        assert_eq!(first, second);
    }
}
