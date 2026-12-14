//! Environment-driven notification settings (pure, unit-tested).
//!
//! Mirrors the `AuthSettings` / `PhotoSignerConfig` precedent: resolve env in
//! `from_env`, validate in a pure `from_values` constructor.

use std::time::Duration;

use lifeos_application::notifications::NotificationError;

/// Default stream key carrying typed domain events.
pub const DEFAULT_STREAM_KEY: &str = "lifeos:events";
/// Default consumer group for the orchestrator.
pub const DEFAULT_CONSUMER_GROUP: &str = "notifications-orchestrator";
/// Default consumer name (one per process).
pub const DEFAULT_CONSUMER_NAME: &str = "notifications-1";
/// Default apalis retry attempts before a job is marked failed.
pub const DEFAULT_RETRY_ATTEMPTS: usize = 5;
/// Default maintenance ticker interval.
pub const DEFAULT_MAINTENANCE_INTERVAL_SECS: u64 = 300;

/// Runtime settings for the notification orchestrator.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NotificationSettings {
    /// Stream key carrying `NotificationEvent` JSON entries.
    pub stream_key: String,
    /// Redis consumer group.
    pub consumer_group: String,
    /// This process's consumer name.
    pub consumer_name: String,
    /// apalis retry attempts per job.
    pub retry_attempts: usize,
    /// Maintenance ticker interval.
    pub maintenance_interval: Duration,
}

impl Default for NotificationSettings {
    fn default() -> Self {
        Self {
            stream_key: DEFAULT_STREAM_KEY.to_owned(),
            consumer_group: DEFAULT_CONSUMER_GROUP.to_owned(),
            consumer_name: DEFAULT_CONSUMER_NAME.to_owned(),
            retry_attempts: DEFAULT_RETRY_ATTEMPTS,
            maintenance_interval: Duration::from_secs(DEFAULT_MAINTENANCE_INTERVAL_SECS),
        }
    }
}

impl NotificationSettings {
    /// Reads the process environment.
    #[must_use]
    pub fn from_env() -> Self {
        Self::from_values(
            std::env::var("NOTIFICATIONS_STREAM_KEY").ok(),
            std::env::var("NOTIFICATIONS_CONSUMER_GROUP").ok(),
            std::env::var("NOTIFICATIONS_CONSUMER_NAME").ok(),
        )
    }

    /// Pure resolution with documented defaults.
    #[must_use]
    pub fn from_values(
        stream_key: Option<String>,
        consumer_group: Option<String>,
        consumer_name: Option<String>,
    ) -> Self {
        let default = Self::default();
        Self {
            stream_key: non_empty(stream_key).unwrap_or(default.stream_key),
            consumer_group: non_empty(consumer_group).unwrap_or(default.consumer_group),
            consumer_name: non_empty(consumer_name).unwrap_or(default.consumer_name),
            ..default
        }
    }
}

fn non_empty(value: Option<String>) -> Option<String> {
    value.filter(|item| !item.trim().is_empty())
}

/// APNs configuration, resolved from the reserved `APNS_*` env block.
#[derive(Clone)]
pub struct PushConfig {
    /// APNs key id (`APNS_KEY_ID`).
    pub key_id: String,
    /// Apple team id (`APNS_TEAM_ID`).
    pub team_id: String,
    /// Base64-encoded `.p8` private key (`APNS_KEY_P8_B64`).
    pub key_p8_b64: String,
    /// `production` or `sandbox` (`APNS_ENVIRONMENT`).
    pub environment: String,
}

impl std::fmt::Debug for PushConfig {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter
            .debug_struct("PushConfig")
            .field("key_id", &self.key_id)
            .field("team_id", &self.team_id)
            .field("key_p8_b64", &"[redacted]")
            .field("environment", &self.environment)
            .finish()
    }
}

impl PushConfig {
    /// Reads the process environment; `Ok(None)` means APNs is not configured.
    pub fn from_env() -> Result<Option<Self>, NotificationError> {
        Self::from_values(
            std::env::var("APNS_KEY_ID").ok(),
            std::env::var("APNS_TEAM_ID").ok(),
            std::env::var("APNS_KEY_P8_B64").ok(),
            std::env::var("APNS_ENVIRONMENT").ok(),
        )
    }

    /// Pure resolution: unset block ⇒ `Ok(None)`, partial block ⇒ typed error.
    pub fn from_values(
        key_id: Option<String>,
        team_id: Option<String>,
        key_p8_b64: Option<String>,
        environment: Option<String>,
    ) -> Result<Option<Self>, NotificationError> {
        let key_id = non_empty(key_id);
        let team_id = non_empty(team_id);
        let key = non_empty(key_p8_b64);
        if key_id.is_none() && team_id.is_none() && key.is_none() {
            return Ok(None);
        }
        let (Some(key_id), Some(team_id), Some(key_p8_b64)) = (key_id, team_id, key) else {
            return Err(NotificationError::Push(
                "APNS_KEY_ID, APNS_TEAM_ID and APNS_KEY_P8_B64 must be set together".to_owned(),
            ));
        };
        let environment = non_empty(environment).unwrap_or_else(|| "sandbox".to_owned());
        if environment != "production" && environment != "sandbox" {
            return Err(NotificationError::Push(
                "APNS_ENVIRONMENT must be production or sandbox".to_owned(),
            ));
        }
        Ok(Some(Self {
            key_id,
            team_id,
            key_p8_b64,
            environment,
        }))
    }

    /// Whether the client talks to the production APNs endpoint.
    #[must_use]
    pub fn is_production(&self) -> bool {
        self.environment == "production"
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::{
        NotificationSettings, PushConfig, DEFAULT_CONSUMER_GROUP,
        DEFAULT_MAINTENANCE_INTERVAL_SECS, DEFAULT_RETRY_ATTEMPTS, DEFAULT_STREAM_KEY,
    };

    #[test]
    fn settings_default_when_env_is_absent() {
        let settings = NotificationSettings::from_values(None, None, None);
        assert_eq!(settings.stream_key, DEFAULT_STREAM_KEY);
        assert_eq!(settings.consumer_group, DEFAULT_CONSUMER_GROUP);
        assert_eq!(settings.retry_attempts, DEFAULT_RETRY_ATTEMPTS);
        assert_eq!(
            settings.maintenance_interval.as_secs(),
            DEFAULT_MAINTENANCE_INTERVAL_SECS
        );
        let blank = NotificationSettings::from_values(Some(" ".to_owned()), None, None);
        assert_eq!(blank.stream_key, DEFAULT_STREAM_KEY);
    }

    #[test]
    fn push_config_is_optional_and_validates_partial_blocks() {
        assert!(PushConfig::from_values(None, None, None, None)
            .unwrap()
            .is_none());
        let partial = PushConfig::from_values(Some("KEY".to_owned()), None, None, None);
        assert!(partial.is_err(), "partial APNs config must fail loudly");
        let full = PushConfig::from_values(
            Some("KEY".to_owned()),
            Some("TEAM".to_owned()),
            Some("cG8=".to_owned()),
            Some("production".to_owned()),
        )
        .unwrap()
        .unwrap();
        assert!(full.is_production());
        let debug = format!("{full:?}");
        assert!(!debug.contains("cG8="), "the .p8 key must never be logged");
        let sandbox = PushConfig::from_values(
            Some("KEY".to_owned()),
            Some("TEAM".to_owned()),
            Some("cG8=".to_owned()),
            None,
        )
        .unwrap()
        .unwrap();
        assert!(!sandbox.is_production(), "sandbox is the safe default");
        let invalid = PushConfig::from_values(
            Some("KEY".to_owned()),
            Some("TEAM".to_owned()),
            Some("cG8=".to_owned()),
            Some("staging".to_owned()),
        );
        assert!(invalid.is_err());
    }
}
