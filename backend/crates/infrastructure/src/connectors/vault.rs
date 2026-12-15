//! AES-256-GCM encrypted OAuth/token vault (Doc 03 §1; TASK-205A).
//!
//! Each connector registration's credentials are serialized, encrypted with a
//! random 96-bit nonce, and stored in `mcp_servers.auth_encrypted` as
//! `nonce || ciphertext || GCM tag`. Decryption failures are typed errors —
//! never panics — and secret material is never logged.

use aes_gcm::aead::{rand_core::RngCore, Aead, OsRng};
use aes_gcm::{Aes256Gcm, Key, KeyInit, Nonce};
use async_trait::async_trait;
use lifeos_application::connectors::{ConnectorCredentials, TokenVault};
use lifeos_domain::connectors::AuthError;
use sqlx::PgPool;
use uuid::Uuid;

const NONCE_LEN: usize = 12;

/// Default `mcp_servers.name` prefix owned by the ClickUp connector.
pub const CLICKUP_NAME_PREFIX: &str = "clickup:%";
/// `mcp_servers.name` prefix owned by the Google Calendar connector.
pub const GOOGLE_CALENDAR_NAME_PREFIX: &str = "google-calendar:%";

/// AES-256-GCM vault persisting encrypted credentials in `mcp_servers`.
///
/// The vault only reads/writes registrations whose `name` matches its
/// connector prefix, so connectors sharing the `mcp_servers` table cannot
/// overwrite each other's encrypted blobs (TASK-205B; Doc 06 §2.2 reuse).
pub struct AesGcmVault {
    cipher: Aes256Gcm,
    pool: PgPool,
    name_prefix: String,
}

impl AesGcmVault {
    /// Builds the vault from a 32-byte master key (ClickUp registrations by
    /// default; override with [`Self::with_name_prefix`] for other connectors).
    #[must_use]
    pub fn new(pool: PgPool, key_bytes: [u8; 32]) -> Self {
        let key = Key::<Aes256Gcm>::from(key_bytes);
        Self {
            cipher: Aes256Gcm::new(&key),
            pool,
            name_prefix: CLICKUP_NAME_PREFIX.to_owned(),
        }
    }

    /// Scopes this vault to registrations matching another `mcp_servers.name`
    /// prefix (e.g. [`GOOGLE_CALENDAR_NAME_PREFIX`]).
    #[must_use]
    pub fn with_name_prefix(mut self, prefix: impl Into<String>) -> Self {
        self.name_prefix = prefix.into();
        self
    }

    fn encrypt(&self, credentials: &ConnectorCredentials) -> Result<Vec<u8>, AuthError> {
        let plaintext = serde_json::to_vec(credentials)
            .map_err(|error| AuthError::Vault(format!("credential encoding failed: {error}")))?;
        let mut nonce_bytes = [0u8; NONCE_LEN];
        OsRng.fill_bytes(&mut nonce_bytes);
        let nonce = Nonce::from_slice(&nonce_bytes);
        let ciphertext = self
            .cipher
            .encrypt(nonce, plaintext.as_ref())
            .map_err(|_| AuthError::Vault("credential encryption failed".to_owned()))?;
        let mut blob = Vec::with_capacity(NONCE_LEN + ciphertext.len());
        blob.extend_from_slice(&nonce_bytes);
        blob.extend_from_slice(&ciphertext);
        Ok(blob)
    }

    fn decrypt(&self, blob: &[u8]) -> Result<ConnectorCredentials, AuthError> {
        if blob.len() <= NONCE_LEN {
            return Err(AuthError::Vault("ciphertext is truncated".to_owned()));
        }
        let (nonce_bytes, ciphertext) = blob.split_at(NONCE_LEN);
        let nonce = Nonce::from_slice(nonce_bytes);
        let plaintext = self
            .cipher
            .decrypt(nonce, ciphertext)
            .map_err(|_| AuthError::Vault("credential decryption failed".to_owned()))?;
        serde_json::from_slice(&plaintext)
            .map_err(|error| AuthError::Vault(format!("credential decoding failed: {error}")))
    }
}

#[async_trait]
impl TokenVault for AesGcmVault {
    async fn store(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
        credentials: &ConnectorCredentials,
    ) -> Result<(), AuthError> {
        let blob = self.encrypt(credentials)?;
        let result = sqlx::query(
            "UPDATE mcp_servers SET auth_encrypted = $3, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 AND name LIKE $4",
        )
        .bind(user_id)
        .bind(connector_id)
        .bind(&blob)
        .bind(&self.name_prefix)
        .execute(&self.pool)
        .await
        .map_err(|error| AuthError::Store(error.to_string()))?;
        if result.rows_affected() == 0 {
            return Err(AuthError::Store(
                "connector registration not found for this user".to_owned(),
            ));
        }
        Ok(())
    }

    async fn load(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<Option<ConnectorCredentials>, AuthError> {
        let row: Option<(Option<Vec<u8>>,)> = sqlx::query_as(
            "SELECT auth_encrypted FROM mcp_servers \
             WHERE user_id = $1 AND id = $2 AND name LIKE $3",
        )
        .bind(user_id)
        .bind(connector_id)
        .bind(&self.name_prefix)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| AuthError::Store(error.to_string()))?;
        match row {
            None | Some((None,)) => Ok(None),
            Some((Some(blob),)) => Ok(Some(self.decrypt(&blob)?)),
        }
    }

    async fn delete(&self, user_id: Uuid, connector_id: Uuid) -> Result<(), AuthError> {
        sqlx::query(
            "UPDATE mcp_servers SET auth_encrypted = NULL, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 AND name LIKE $3",
        )
        .bind(user_id)
        .bind(connector_id)
        .bind(&self.name_prefix)
        .execute(&self.pool)
        .await
        .map_err(|error| AuthError::Store(error.to_string()))?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn credentials() -> ConnectorCredentials {
        ConnectorCredentials {
            workspace_tag: "career_income".to_owned(),
            pillar_key: "career".to_owned(),
            api_token: "secret-token".to_owned(),
            refresh_token: Some("secret-refresh".to_owned()),
            expires_at_unix: Some(1_800_000_000),
            webhook_secret: "secret-webhook".to_owned(),
            team_id: "team-1".to_owned(),
            list_ids: vec!["list-1".to_owned()],
            webhook_endpoint: Some("https://api.lifeos.app/hook".to_owned()),
            oauth_client_id: None,
            oauth_client_secret: None,
        }
    }

    #[tokio::test]
    async fn decrypt_roundtrips_and_rejects_tampering() {
        // Cipher construction needs no database; exercise the pure envelope here.
        let key = Key::<Aes256Gcm>::from([7u8; 32]);
        let vault = AesGcmVault {
            cipher: Aes256Gcm::new(&key),
            pool: PgPool::connect_lazy("postgres://unused").unwrap(),
            name_prefix: CLICKUP_NAME_PREFIX.to_owned(),
        };
        let blob = vault.encrypt(&credentials()).unwrap();
        assert_ne!(
            &blob[..],
            serde_json::to_vec(&credentials()).unwrap().as_slice()
        );
        assert_eq!(vault.decrypt(&blob).unwrap(), credentials());

        let mut tampered = blob.clone();
        let last = tampered.len() - 1;
        tampered[last] ^= 0xFF;
        assert!(matches!(vault.decrypt(&tampered), Err(AuthError::Vault(_))));
        assert!(matches!(vault.decrypt(&[0u8; 4]), Err(AuthError::Vault(_))));
    }
}
