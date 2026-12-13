//! Laya circuit breaker: Closed → Open → HalfOpen with exponential backoff.

use std::time::Duration;

use lifeos_application::laya::LayaError;
use tokio::{sync::Mutex, time::Instant};

/// Breaker tuning (Doc 06 §2.3 rule 6).
#[derive(Debug, Clone)]
pub struct BreakerConfig {
    /// Consecutive failures that open the circuit.
    pub failure_threshold: u32,
    /// First cooldown.
    pub initial_cooldown: Duration,
    /// Reopen multiplier.
    pub backoff_factor: f64,
    /// Cooldown ceiling.
    pub max_cooldown: Duration,
}

impl Default for BreakerConfig {
    fn default() -> Self {
        Self {
            failure_threshold: 5,
            initial_cooldown: Duration::from_secs(30),
            backoff_factor: 2.0,
            max_cooldown: Duration::from_secs(300),
        }
    }
}

enum State {
    Closed { failures: u32 },
    Open { until: Instant, cooldown: Duration },
    HalfOpen { cooldown: Duration },
}

/// Concurrency-safe breaker shared by every call.
pub struct CircuitBreaker {
    config: BreakerConfig,
    state: Mutex<State>,
}

impl CircuitBreaker {
    /// Builds a closed breaker.
    #[must_use]
    pub const fn new(config: BreakerConfig) -> Self {
        Self {
            config,
            state: Mutex::const_new(State::Closed { failures: 0 }),
        }
    }

    /// Allows a call, or sheds it while the cooldown runs.
    pub async fn allow(&self) -> Result<(), LayaError> {
        let mut state = self.state.lock().await;
        match &*state {
            State::Closed { .. } => Ok(()),
            State::Open { until, cooldown } => {
                if Instant::now() >= *until {
                    *state = State::HalfOpen {
                        cooldown: *cooldown,
                    };
                    Ok(())
                } else {
                    Err(LayaError::CircuitOpen)
                }
            }
            State::HalfOpen { .. } => Err(LayaError::CircuitOpen),
        }
    }

    /// Records one outcome.
    pub async fn record(&self, success: bool) {
        let mut state = self.state.lock().await;
        match (&*state, success) {
            (State::Closed { failures }, false) => {
                let failures = failures + 1;
                if failures >= self.config.failure_threshold {
                    let cooldown = self.config.initial_cooldown;
                    *state = State::Open {
                        until: Instant::now() + cooldown,
                        cooldown,
                    };
                } else {
                    *state = State::Closed { failures };
                }
            }
            (State::Closed { .. } | State::HalfOpen { .. }, true) => {
                *state = State::Closed { failures: 0 };
            }
            (State::HalfOpen { cooldown }, false) => {
                let cooldown = cooldown
                    .mul_f64(self.config.backoff_factor)
                    .min(self.config.max_cooldown);
                *state = State::Open {
                    until: Instant::now() + cooldown,
                    cooldown,
                };
            }
            (State::Open { .. }, _) => {}
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::time::Duration;

    use super::{BreakerConfig, CircuitBreaker};

    fn breaker(threshold: u32, cooldown_ms: u64) -> CircuitBreaker {
        CircuitBreaker::new(BreakerConfig {
            failure_threshold: threshold,
            initial_cooldown: Duration::from_millis(cooldown_ms),
            backoff_factor: 2.0,
            max_cooldown: Duration::from_millis(200),
        })
    }

    #[tokio::test]
    async fn opens_sheds_then_half_open_success_closes() {
        let circuit = breaker(2, 10);
        for _ in 0..2 {
            assert!(circuit.allow().await.is_ok());
            circuit.record(false).await;
        }
        assert!(
            circuit.allow().await.is_err(),
            "open circuit must shed calls"
        );
        tokio::time::sleep(Duration::from_millis(20)).await;
        assert!(
            circuit.allow().await.is_ok(),
            "cooldown elapsed -> probe allowed"
        );
        circuit.record(true).await;
        assert!(
            circuit.allow().await.is_ok(),
            "successful probe closes the circuit"
        );
    }

    #[tokio::test]
    async fn failed_probe_reopens() {
        let circuit = breaker(1, 10);
        assert!(circuit.allow().await.is_ok());
        circuit.record(false).await;
        tokio::time::sleep(Duration::from_millis(20)).await;
        assert!(circuit.allow().await.is_ok());
        circuit.record(false).await;
        assert!(circuit.allow().await.is_err());
    }
}
