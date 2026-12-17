//! Environment-resolved settings for the weekly Laya CPU calibration runtime
//! (TASK-405, Doc 04 §2.1(4-5)). Mirrors `ai_orchestrator::config`.

use std::time::Duration;

/// Default UTC hour for the weekly local fine-tuning pass (off-peak 03:00 UTC,
/// same window as the weekly life review and memory consolidation).
pub const DEFAULT_CALIBRATION_HOUR_UTC: u32 = 3;
/// Default scheduler tick interval (one hour).
pub const DEFAULT_CALIBRATION_TICK_INTERVAL_SECS: u64 = 3_600;
/// Default apalis retry attempts for calibration jobs.
pub const DEFAULT_CALIBRATION_RETRY_ATTEMPTS: u32 = 3;
/// Default Valkey queue name.
pub const DEFAULT_CALIBRATION_QUEUE_NAME: &str = "laya-weekly-calibration";

/// Raw env slots (isolated for pure tests).
#[derive(Debug, Default)]
pub struct LayaCalibrationEnv {
    /// `LAYA_CALIBRATION_HOUR_UTC` (default 03:00 UTC).
    pub hour_utc: Option<String>,
}

impl LayaCalibrationEnv {
    /// Reads the calibration env vars from the process environment.
    #[must_use]
    pub fn from_env() -> Self {
        Self {
            hour_utc: std::env::var("LAYA_CALIBRATION_HOUR_UTC").ok(),
        }
    }
}

/// Settings for the weekly Laya calibration runtime.
#[derive(Debug, Clone)]
pub struct LayaCalibrationSettings {
    /// UTC hour of the weekly calibration pass.
    pub hour_utc: u32,
    /// Scheduler tick interval.
    pub tick_interval: Duration,
    /// apalis retry attempts.
    pub retry_attempts: u32,
    /// Valkey queue name.
    pub queue_name: String,
}

impl Default for LayaCalibrationSettings {
    fn default() -> Self {
        Self::from_values(&LayaCalibrationEnv::default())
    }
}

impl LayaCalibrationSettings {
    /// Resolves the settings from the process environment.
    #[must_use]
    pub fn from_env() -> Self {
        Self::from_values(&LayaCalibrationEnv::from_env())
    }

    /// Pure constructor used by tests and [`Self::from_env`].
    #[must_use]
    pub fn from_values(env: &LayaCalibrationEnv) -> Self {
        let hour_utc = env
            .hour_utc
            .as_deref()
            .and_then(|raw| raw.trim().parse::<u32>().ok())
            .filter(|hour| *hour < 24)
            .unwrap_or(DEFAULT_CALIBRATION_HOUR_UTC);
        Self {
            hour_utc,
            tick_interval: Duration::from_secs(DEFAULT_CALIBRATION_TICK_INTERVAL_SECS),
            retry_attempts: DEFAULT_CALIBRATION_RETRY_ATTEMPTS,
            queue_name: DEFAULT_CALIBRATION_QUEUE_NAME.to_owned(),
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn parses_hour_with_safe_defaults() {
        let defaults = LayaCalibrationSettings::from_values(&LayaCalibrationEnv::default());
        assert_eq!(defaults.hour_utc, 3);
        assert_eq!(defaults.queue_name, "laya-weekly-calibration");
        assert_eq!(defaults.retry_attempts, 3);

        let custom = LayaCalibrationSettings::from_values(&LayaCalibrationEnv {
            hour_utc: Some(" 5 ".to_owned()),
        });
        assert_eq!(custom.hour_utc, 5);

        let invalid = LayaCalibrationSettings::from_values(&LayaCalibrationEnv {
            hour_utc: Some("99".to_owned()),
        });
        assert_eq!(invalid.hour_utc, DEFAULT_CALIBRATION_HOUR_UTC);
    }
}
