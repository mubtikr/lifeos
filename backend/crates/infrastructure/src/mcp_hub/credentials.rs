//! AES-256-GCM credential vault for MCP hub servers (TASK-504A; Doc 03 §4.2).
//!
//! Same envelope discipline as the connector vault
//! (`infrastructure/src/connectors/vault.rs`): `nonce(12B) ‖ ciphertext+tag`
//! serialized JSON stored in `mcp_servers.auth_encrypted`, keyed by the shared
//! 32-byte master key. The payload type is MCP-specific ([`McpAuthMaterial`]),
//! so this vault reuses the crypto envelope rather than the connector-typed
//! `AesGcmVault`. Connector vaults are scoped by `name LIKE '<connector>:%'`;
//! this vault refuses every connector-owned prefix so the two families can
//! never overwrite each other.

use aes_gcm::aead::{rand_core::RngCore, Aead, OsRng};
use aes_gcm::{Aes256Gcm, Key, KeyInit, Nonce};
use async_trait::async_trait;
use lifeos_application::mcp_hub::ports::{McpAuthMaterial, McpCredentialVault};
use lifeos_domain::mcp_hub::McpHubError;
use sqlx::PgPool;
use uuid::Uuid;

const NONCE_LEN: usize = 12;

/// `mcp_servers.name` prefix reserved for the MCP hub's own credential rows.
pub const MCP_NAME_PREFIX: &str = "mcp:";

/// Prefixes owned by the connector vaults — never readable/writable here.
const CONNECTOR_PREFIXES: [&str; 2] = ["clickup:%", "google-calendar:%"];

/// AES-256-GCM vault persisting encrypted MCP credential material.
pub struct PgMcpCredentialVault {
    cipher: Aes256Gcm,
    pool: PgPool,
}

impl PgMcpCredentialVault {
    /// Builds the vault from the shared 32-byte master key.
    #[must_use]
    pub fn new(pool: PgPool, key_bytes: [u8; 32]) -> Self {
        let key = Key::<Aes256Gcm>::from(key_bytes);
        Self {
            cipher: Aes256Gcm::new(&key),
            pool,
        }
    }

    fn encrypt(&self, material: &McpAuthMaterial) -> Result<Vec<u8>, McpHubError> {
        let plaintext = serde_json::to_vec(material)
            .map_err(|error| McpHubError::Store(format!("credential encoding failed: {error}")))?;
        let mut nonce_bytes = [0u8; NONCE_LEN];
        OsRng.fill_bytes(&mut nonce_bytes);
        let nonce = Nonce::from_slice(&nonce_bytes);
        let ciphertext = self
            .cipher
            .encrypt(nonce, plaintext.as_ref())
            .map_err(|_| McpHubError::Store("credential encryption failed".to_owned()))?;
        let mut blob = Vec::with_capacity(NONCE_LEN + ciphertext.len());
        blob.extend_from_slice(&nonce_bytes);
        blob.extend_from_slice(&ciphertext);
        Ok(blob)
    }

    fn decrypt(&self, blob: &[u8]) -> Result<McpAuthMaterial, McpHubError> {
        if blob.len() <= NONCE_LEN {
            return Err(McpHubError::Store("ciphertext is truncated".to_owned()));
        }
        let (nonce_bytes, ciphertext) = blob.split_at(NONCE_LEN);
        let nonce = Nonce::from_slice(nonce_bytes);
        let plaintext = self
            .cipher
            .decrypt(nonce, ciphertext)
            .map_err(|_| McpHubError::Store("credential decryption failed".to_owned()))?;
        serde_json::from_slice(&plaintext)
            .map_err(|error| McpHubError::Store(format!("credential decoding failed: {error}")))
    }

    /// Pure envelope round-trip (used by tests without a database).
    ///
    /// # Errors
    ///
    /// Store error when tampered/truncated.
    pub fn round_trip_for_test(
        &self,
        material: &McpAuthMaterial,
    ) -> Result<McpAuthMaterial, McpHubError> {
        let blob = self.encrypt(material)?;
        self.decrypt(&blob)
    }
}

#[async_trait]
impl McpCredentialVault for PgMcpCredentialVault {
    async fn store(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        material: &McpAuthMaterial,
    ) -> Result<(), McpHubError> {
        let blob = self.encrypt(material)?;
        let result = sqlx::query(
            "UPDATE mcp_servers SET auth_encrypted = $3, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 \
               AND name NOT LIKE $4 AND name NOT LIKE $5",
        )
        .bind(user_id)
        .bind(server_id)
        .bind(&blob)
        .bind(CONNECTOR_PREFIXES[0])
        .bind(CONNECTOR_PREFIXES[1])
        .execute(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        if result.rows_affected() == 0 {
            return Err(McpHubError::ServerNotFound);
        }
        Ok(())
    }

    async fn load(
        &self,
        user_id: Uuid,
        server_id: Uuid,
    ) -> Result<Option<McpAuthMaterial>, McpHubError> {
        let row: Option<(Option<Vec<u8>>,)> = sqlx::query_as(
            "SELECT auth_encrypted FROM mcp_servers \
             WHERE user_id = $1 AND id = $2 \
               AND name NOT LIKE $3 AND name NOT LIKE $4",
        )
        .bind(user_id)
        .bind(server_id)
        .bind(CONNECTOR_PREFIXES[0])
        .bind(CONNECTOR_PREFIXES[1])
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        match row {
            None | Some((None,)) => Ok(None),
            Some((Some(blob),)) => Ok(Some(self.decrypt(&blob)?)),
        }
    }

    async fn delete(&self, user_id: Uuid, server_id: Uuid) -> Result<(), McpHubError> {
        sqlx::query(
            "UPDATE mcp_servers SET auth_encrypted = NULL, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 \
               AND name NOT LIKE $3 AND name NOT LIKE $4",
        )
        .bind(user_id)
        .bind(server_id)
        .bind(CONNECTOR_PREFIXES[0])
        .bind(CONNECTOR_PREFIXES[1])
        .execute(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(())
    }
}
