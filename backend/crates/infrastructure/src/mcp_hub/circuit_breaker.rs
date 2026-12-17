//! Per-server circuit breaker for MCP transports (Doc 06 §2.3-6; Doc 03 §4.4-13).
//!
//! State machine: Closed → Open after `failure_threshold` consecutive failures;
//! after `open_for` the next call is a single Half-Open probe (a failed probe
//! re-opens immediately, a successful one resets the counter).

use std::sync::Mutex;
use std::time::{Duration, Instant};

#[derive(Default)]
struct BreakerState {
    consecutive_failures: u32,
    open_until: Option<Instant>,
}

/// Per-server circuit breaker.
pub struct McpCircuitBreaker {
    failure_threshold: u32,
    open_for: Duration,
    state: Mutex<BreakerState>,
}

impl McpCircuitBreaker {
    /// Opens after `failure_threshold` consecutive failures for `open_for`.
    #[must_use]
    pub fn new(failure_threshold: u32, open_for: Duration) -> Self {
        Self {
            failure_threshold: failure_threshold.max(1),
            open_for,
            state: Mutex::new(BreakerState::default()),
        }
    }

    /// Default MCP breaker: 3 failures, 30 s open window.
    #[must_use]
    pub fn standard() -> Self {
        Self::new(3, Duration::from_secs(30))
    }

    /// Checks whether a request may proceed. Returns `retry_after_secs` when open.
    ///
    /// # Errors
    ///
    /// `Err(retry_after_secs)` while the breaker is open.
    pub fn allow(&self) -> Result<(), u64> {
        let mut state = self
            .state
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        if let Some(until) = state.open_until {
            let now = Instant::now();
            if now < until {
                let wait = until.saturating_duration_since(now);
                let mut secs = wait.as_secs();
                if wait.subsec_millis() > 0 {
                    secs = secs.saturating_add(1);
                }
                return Err(secs.max(1));
            }
            state.open_until = None;
        }
        Ok(())
    }

    /// Records the outcome of one request (success resets the failure streak).
    pub fn record(&self, success: bool) {
        let mut state = self
            .state
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        if success {
            state.consecutive_failures = 0;
            state.open_until = None;
            return;
        }
        state.consecutive_failures = state.consecutive_failures.saturating_add(1);
        if state.consecutive_failures >= self.failure_threshold {
            state.open_until = Some(Instant::now() + self.open_for);
        }
    }
}
