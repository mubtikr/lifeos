//! Runtime configuration for the connector SDK (TASK-205A).

use std::time::Duration;

use base64::{engine::general_purpose::STANDARD, Engine as _};

/// Default ClickUp API v2 base URL.
pub const DEFAULT_CLICKUP_BASE_URL: &str = "https://api.clickup.com/api/v2";
/// Default ClickUp OAuth consent URL.
pub const DEFAULT_CLICKUP_OAUTH_AUTHORIZE_URL: &str = "https://app.clickup.com/api";
/// Default background delta-sync cadence in seconds.
pub const DEFAULT_SYNC_INTERVAL_SECS: u64 = 300;
/// Default per-connector request budget per minute (ClickUp allows ~100/min).
pub const DEFAULT_RATE_LIMIT_PER_MIN: u32 = 100;
/// Default apalis retry attempts per sync job.
pub const DEFAULT_RETRY_ATTEMPTS: usize = 5;

/// Development-only 32-byte vault key used when `CONNECTORS_VAULT_KEY` is
/// unset and `LIFEOS_ENV` is not production/staging (mirrors the auth
/// development fallback so `docker compose up` + `cargo run` works clean);
/// stored connector tokens are unreadable if the key changes.
const DEV_VAULT_KEY: [u8; 32] = *b"lifeos-dev-connector-vault-key-3";
const _: () = assert!(DEV_VAULT_KEY.len() == 32);

/// Connector SDK settings resolved from the environment.
#[derive(Debug, Clone)]
pub struct ConnectorSettings {
    /// AES-256-GCM master key for the token vault.
    pub vault_key: [u8; 32],
    /// Cadence of the background delta-sync scheduler.
    pub sync_interval: Duration,
    /// Per-connector request budget per minute.
    pub rate_limit_per_min: u32,
    /// apalis retry attempts per sync job.
    pub retry_attempts: usize,
    /// ClickUp API base URL (overridable for tests/stubs).
    pub clickup_base_url: String,
    /// ClickUp OAuth2 client id (optional; enables OAuth connect).
    pub clickup_client_id: Option<String>,
    /// ClickUp OAuth2 client secret (optional).
    pub clickup_client_secret: Option<String>,
    /// ClickUp consent page URL.
    pub clickup_oauth_authorize_url: String,
}

/// Invalid connector configuration.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("invalid connector configuration: {0}")]
pub struct ConnectorConfigError(pub String);

impl ConnectorSettings {
    /// Builds settings from explicit values (tests).
    #[must_use]
    pub fn from_values(
        vault_key: [u8; 32],
        sync_interval: Duration,
        rate_limit_per_min: u32,
        retry_attempts: usize,
        clickup_base_url: impl Into<String>,
    ) -> Self {
        Self {
            vault_key,
            sync_interval,
            rate_limit_per_min,
            retry_attempts,
            clickup_base_url: clickup_base_url.into(),
            clickup_client_id: None,
            clickup_client_secret: None,
            clickup_oauth_authorize_url: DEFAULT_CLICKUP_OAUTH_AUTHORIZE_URL.to_owned(),
        }
    }

    /// Resolves settings from env:
    /// `CONNECTORS_VAULT_KEY` (base64, 32 bytes), `CONNECTORS_SYNC_INTERVAL_SECS`,
    /// `CONNECTORS_RATE_LIMIT_PER_MIN`, `CONNECTORS_RETRY_ATTEMPTS`,
    /// `CLICKUP_API_BASE_URL`.
    pub fn from_env() -> Result<Self, ConnectorConfigError> {
        let vault_key = if let Some(encoded) = non_empty_env("CONNECTORS_VAULT_KEY") {
            decode_vault_key(&encoded)?
        } else {
            let env = std::env::var("LIFEOS_ENV").unwrap_or_default();
            if matches!(env.as_str(), "production" | "prod" | "staging") {
                return Err(ConnectorConfigError(
                    "CONNECTORS_VAULT_KEY (base64, 32 bytes) is required in production".to_owned(),
                ));
            }
            tracing::warn!(
                "CONNECTORS_VAULT_KEY not set; using the development connector vault key"
            );
            DEV_VAULT_KEY
        };
        let sync_interval_secs =
            env_parse::<u64>("CONNECTORS_SYNC_INTERVAL_SECS", DEFAULT_SYNC_INTERVAL_SECS)?;
        let rate_limit_per_min =
            env_parse::<u32>("CONNECTORS_RATE_LIMIT_PER_MIN", DEFAULT_RATE_LIMIT_PER_MIN)?;
        let retry_attempts =
            env_parse::<usize>("CONNECTORS_RETRY_ATTEMPTS", DEFAULT_RETRY_ATTEMPTS)?;
        let clickup_base_url = non_empty_env("CLICKUP_API_BASE_URL")
            .unwrap_or_else(|| DEFAULT_CLICKUP_BASE_URL.to_owned());
        Ok(Self {
            vault_key,
            sync_interval: Duration::from_secs(sync_interval_secs.max(1)),
            rate_limit_per_min,
            retry_attempts,
            clickup_base_url,
            clickup_client_id: non_empty_env("CLICKUP_CLIENT_ID"),
            clickup_client_secret: non_empty_env("CLICKUP_CLIENT_SECRET"),
            clickup_oauth_authorize_url: non_empty_env("CLICKUP_OAUTH_AUTHORIZE_URL")
                .unwrap_or_else(|| DEFAULT_CLICKUP_OAUTH_AUTHORIZE_URL.to_owned()),
        })
    }
}

fn decode_vault_key(encoded: &str) -> Result<[u8; 32], ConnectorConfigError> {
    let decoded = STANDARD.decode(encoded.trim()).map_err(|error| {
        ConnectorConfigError(format!("CONNECTORS_VAULT_KEY is not base64: {error}"))
    })?;
    decoded.try_into().map_err(|_| {
        ConnectorConfigError("CONNECTORS_VAULT_KEY must decode to exactly 32 bytes".to_owned())
    })
}

fn non_empty_env(name: &str) -> Option<String> {
    std::env::var(name)
        .ok()
        .map(|value| value.trim().to_owned())
        .filter(|value| !value.is_empty())
}

fn env_parse<T: std::str::FromStr>(name: &str, default: T) -> Result<T, ConnectorConfigError> {
    match non_empty_env(name) {
        Some(raw) => raw
            .parse::<T>()
            .map_err(|_| ConnectorConfigError(format!("{name} is not a valid number"))),
        None => Ok(default),
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn vault_key_must_decode_to_32_bytes() {
        let encoded = STANDARD.encode([5u8; 32]);
        assert_eq!(decode_vault_key(&encoded).unwrap(), [5u8; 32]);
        assert!(decode_vault_key("not base64!!").is_err());
        assert!(decode_vault_key(&STANDARD.encode([1u8; 16])).is_err());
    }

    #[test]
    fn from_values_keeps_explicit_configuration() {
        let settings = ConnectorSettings::from_values(
            [1u8; 32],
            Duration::from_secs(15),
            42,
            2,
            "http://127.0.0.1:9/api/v2",
        );
        assert_eq!(settings.vault_key, [1u8; 32]);
        assert_eq!(settings.sync_interval, Duration::from_secs(15));
        assert_eq!(settings.rate_limit_per_min, 42);
        assert_eq!(settings.retry_attempts, 2);
        assert_eq!(settings.clickup_base_url, "http://127.0.0.1:9/api/v2");
    }

    #[test]
    fn blank_numeric_env_falls_back_to_default() {
        let name = "LIFEOS_TEST_BLANK_CONNECTORS_INTERVAL";
        std::env::set_var(name, "   ");
        assert_eq!(env_parse::<u64>(name, 300).unwrap(), 300);
        std::env::set_var(name, " 42 ");
        assert_eq!(env_parse::<u64>(name, 300).unwrap(), 42);
        std::env::remove_var(name);
    }
}
