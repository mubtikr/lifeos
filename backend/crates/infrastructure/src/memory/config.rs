//! Memory engine settings resolved from the environment (`MEMORY_*`,
//! `LAYA_EMBED_*`). Nightly off-peak hour defaults to 03:00 UTC (plan D13).

use std::time::Duration;

use lifeos_domain::memory::MemoryError;

use crate::laya::circuit_breaker::BreakerConfig;

/// Default nightly consolidation hour (UTC).
pub const DEFAULT_CONSOLIDATION_HOUR: u32 = 3;
/// Default scheduler tick cadence.
pub const DEFAULT_TICK_SECS: u64 = 60;
/// Default apalis retry attempts for one consolidation job.
pub const DEFAULT_RETRY_ATTEMPTS: usize = 5;
/// Queue name separating consolidation jobs from notification/connector jobs.
pub const CONSOLIDATION_QUEUE: &str = "memory-consolidation";
/// Default local embed worker URL (laya-service listens on `:8000`).
pub const DEFAULT_EMBED_BASE_URL: &str = "http://127.0.0.1:8000";
/// Embedding worker timeout budget (local ONNX batch).
pub const DEFAULT_EMBED_TIMEOUT: Duration = Duration::from_secs(5);

/// Background consolidation runtime tuning.
#[derive(Debug, Clone)]
pub struct MemorySettings {
    /// UTC hour when the off-peak job fan-out runs (`0..=23`).
    pub consolidation_hour: u32,
    /// Scheduler loop cadence.
    pub tick_interval: Duration,
    /// apalis retry attempts per job.
    pub retry_attempts: usize,
    /// Dedicated apalis queue name.
    pub queue_name: String,
}

impl Default for MemorySettings {
    fn default() -> Self {
        Self {
            consolidation_hour: DEFAULT_CONSOLIDATION_HOUR,
            tick_interval: Duration::from_secs(DEFAULT_TICK_SECS),
            retry_attempts: DEFAULT_RETRY_ATTEMPTS,
            queue_name: CONSOLIDATION_QUEUE.to_owned(),
        }
    }
}

impl MemorySettings {
    /// Resolves settings from `MEMORY_CONSOLIDATION_HOUR` and
    /// `MEMORY_CONSOLIDATION_TICK_SECS`.
    ///
    /// # Errors
    ///
    /// [`MemoryError::InvalidFact`] when an env value is malformed or the hour
    /// is outside `0..=23`.
    pub fn from_env() -> Result<Self, MemoryError> {
        let mut settings = Self::default();
        if let Some(raw) = non_empty_env("MEMORY_CONSOLIDATION_HOUR") {
            let hour: u32 = raw.parse().map_err(|_| {
                MemoryError::InvalidFact(format!(
                    "MEMORY_CONSOLIDATION_HOUR must be 0..=23 (got {raw})"
                ))
            })?;
            if hour > 23 {
                return Err(MemoryError::InvalidFact(format!(
                    "MEMORY_CONSOLIDATION_HOUR must be 0..=23 (got {hour})"
                )));
            }
            settings.consolidation_hour = hour;
        }
        if let Some(raw) = non_empty_env("MEMORY_CONSOLIDATION_TICK_SECS") {
            let secs: u64 = raw.parse().map_err(|_| {
                MemoryError::InvalidFact(format!(
                    "MEMORY_CONSOLIDATION_TICK_SECS must be a positive integer (got {raw})"
                ))
            })?;
            if secs == 0 {
                return Err(MemoryError::InvalidFact(
                    "MEMORY_CONSOLIDATION_TICK_SECS must be >= 1".to_owned(),
                ));
            }
            settings.tick_interval = Duration::from_secs(secs);
        }
        Ok(settings)
    }
}

/// Local embedding worker client settings.
#[derive(Debug, Clone)]
pub struct EmbedderSettings {
    /// Base URL of laya-service (`LAYA_SERVICE_URL`).
    pub base_url: String,
    /// Shared service key (`LAYA_API_KEY`).
    pub api_key: String,
    /// Per-request timeout.
    pub timeout: Duration,
    /// Circuit breaker tuning.
    pub breaker: BreakerConfig,
}

impl EmbedderSettings {
    /// Resolves the embedder endpoint from `LAYA_SERVICE_URL` (defaults to
    /// the compose service) and `LAYA_API_KEY`.
    #[must_use]
    pub fn from_env() -> Self {
        let base_url =
            non_empty_env("LAYA_SERVICE_URL").unwrap_or_else(|| DEFAULT_EMBED_BASE_URL.to_owned());
        let api_key = non_empty_env("LAYA_API_KEY").unwrap_or_default();
        Self {
            base_url,
            api_key,
            timeout: DEFAULT_EMBED_TIMEOUT,
            breaker: BreakerConfig::default(),
        }
    }
}

fn non_empty_env(name: &str) -> Option<String> {
    std::env::var(name)
        .ok()
        .map(|value| value.trim().to_owned())
        .filter(|value| !value.is_empty())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn blank_env_values_fall_back_to_defaults() {
        std::env::set_var("MEMORY_CONSOLIDATION_HOUR", "  ");
        std::env::set_var("MEMORY_CONSOLIDATION_TICK_SECS", "");
        std::env::set_var("LAYA_SERVICE_URL", " ");
        std::env::set_var("LAYA_API_KEY", "");
        let settings = MemorySettings::from_env().unwrap();
        assert_eq!(settings.consolidation_hour, DEFAULT_CONSOLIDATION_HOUR);
        assert_eq!(
            settings.tick_interval,
            Duration::from_secs(DEFAULT_TICK_SECS)
        );
        let embedder = EmbedderSettings::from_env();
        assert_eq!(embedder.base_url, DEFAULT_EMBED_BASE_URL);
        assert!(embedder.api_key.is_empty());
        std::env::remove_var("MEMORY_CONSOLIDATION_HOUR");
        std::env::remove_var("MEMORY_CONSOLIDATION_TICK_SECS");
        std::env::remove_var("LAYA_SERVICE_URL");
        std::env::remove_var("LAYA_API_KEY");
    }
}
