//! Environment-driven auth settings (Doc 06 §2.4), pure and unit-tested.

use lifeos_application::auth::AuthError;

use super::crypto::Ed25519Issuer;

/// Access-token lifetime: 15 minutes.
pub const ACCESS_TTL_SECS: i64 = 15 * 60;
/// Refresh-token lifetime: 30 days, absolute per family.
pub const REFRESH_TTL_SECS: i64 = 30 * 24 * 60 * 60;
/// Pepper used only when `LIFEOS_ENV` is not production.
const DEVELOPMENT_PEPPER: &str = "lifeos-development-pepper";

/// Resolved auth configuration for one process.
#[derive(Clone)]
pub struct AuthSettings {
    /// Ed25519 signing seed.
    pub seed: [u8; 32],
    /// Argon2 pepper appended to every password.
    pub pepper: String,
    /// Access-token lifetime.
    pub access_ttl_secs: i64,
    /// Refresh-token lifetime.
    pub refresh_ttl_secs: i64,
    /// JWT issuer claim.
    pub issuer: String,
}

impl std::fmt::Debug for AuthSettings {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter
            .debug_struct("AuthSettings")
            .field("seed", &"[redacted]")
            .field("pepper", &"[redacted]")
            .field("access_ttl_secs", &self.access_ttl_secs)
            .field("refresh_ttl_secs", &self.refresh_ttl_secs)
            .field("issuer", &self.issuer)
            .finish()
    }
}

impl AuthSettings {
    /// Reads the process environment.
    pub fn from_env() -> Result<Self, AuthError> {
        Self::from_values(
            std::env::var("LIFEOS_JWT_SECRET").ok(),
            std::env::var("ARGON2_PEPPER").ok(),
            std::env::var("LIFEOS_ENV").ok().as_deref(),
        )
    }

    /// Pure resolution: production requires both secrets; development falls
    /// back to an ephemeral key and a documented development pepper.
    pub fn from_values(
        secret: Option<String>,
        pepper: Option<String>,
        environment: Option<&str>,
    ) -> Result<Self, AuthError> {
        let production = matches!(environment, Some("production" | "prod" | "staging"));
        if environment.is_none() {
            // CI Gate 7 boots the image with no LIFEOS_* env (docker smoke), and
            // the TASK-001 AC requires `cargo run` to work on a clean checkout.
            tracing::warn!(
                "LIFEOS_ENV is unset: auth uses an ephemeral signing key and the development \
                 pepper. Set LIFEOS_ENV=production plus LIFEOS_JWT_SECRET/ARGON2_PEPPER in deployments."
            );
        }
        let seed = match secret {
            Some(value) => Ed25519Issuer::seed_from_base64(&value)?,
            None if production => {
                return Err(AuthError::InvalidRequest(
                    "LIFEOS_JWT_SECRET is required in production".to_owned(),
                ));
            }
            None => Ed25519Issuer::random_seed(),
        };
        let pepper = match pepper {
            Some(value) if !value.trim().is_empty() => value,
            _ if production => {
                return Err(AuthError::InvalidRequest(
                    "ARGON2_PEPPER is required in production".to_owned(),
                ));
            }
            _ => DEVELOPMENT_PEPPER.to_owned(),
        };
        Ok(Self {
            seed,
            pepper,
            access_ttl_secs: ACCESS_TTL_SECS,
            refresh_ttl_secs: REFRESH_TTL_SECS,
            issuer: "lifeos".to_owned(),
        })
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn base64_48() -> String {
        // `openssl rand -base64 48` shape: 48 bytes -> 64 base64 characters.
        base64::Engine::encode(
            &base64::engine::general_purpose::STANDARD,
            [3u8; 48].as_slice(),
        )
    }

    #[test]
    fn development_defaults_when_secrets_are_absent() {
        let settings = AuthSettings::from_values(None, None, None).unwrap();
        assert_eq!(settings.pepper, DEVELOPMENT_PEPPER);
        assert_eq!(settings.access_ttl_secs, 900);
        assert_eq!(settings.refresh_ttl_secs, 2_592_000);
    }

    #[test]
    fn documented_48_byte_secret_is_accepted() {
        let settings =
            AuthSettings::from_values(Some(base64_48()), Some("pepper".to_owned()), None).unwrap();
        assert_eq!(settings.seed.len(), 32);
        assert_eq!(settings.pepper, "pepper");
    }

    #[test]
    fn production_requires_both_secrets_and_rejects_invalid_base64() {
        assert!(AuthSettings::from_values(None, Some("p".to_owned()), Some("production")).is_err());
        assert!(AuthSettings::from_values(Some(base64_48()), None, Some("production")).is_err());
        assert!(AuthSettings::from_values(
            Some("not base64!!".to_owned()),
            Some("p".to_owned()),
            None
        )
        .is_err());
        assert!(
            AuthSettings::from_values(Some("short".to_owned()), Some("p".to_owned()), None)
                .is_err()
        );
    }
}
