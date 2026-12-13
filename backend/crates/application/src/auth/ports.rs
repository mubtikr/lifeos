//! Ports for the auth use-case: persistence, hashing and token issuance.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use thiserror::Error;
use uuid::Uuid;

/// Typed auth failures mapped to RFC 7807 Problem Details at the HTTP edge.
#[derive(Debug, Error)]
pub enum AuthError {
    /// Email/password pair did not match a stored account.
    #[error("invalid email or password")]
    InvalidCredentials,
    /// Registration attempted with an email that already exists.
    #[error("email already registered")]
    EmailTaken,
    /// Token is malformed, forged, or revoked.
    #[error("invalid or expired token")]
    InvalidToken,
    /// Signature is valid but the token has expired (client should refresh).
    #[error("access token expired")]
    ExpiredToken,
    /// A rotated refresh token was replayed; the whole family was revoked.
    #[error("refresh token reuse detected; session revoked")]
    TokenReuse,
    /// Authenticated subject no longer exists (deleted account).
    #[error("account not found")]
    UserNotFound,
    /// Input rejected at the API edge.
    #[error("{0}")]
    InvalidRequest(String),
    /// Persistence failure; the stored text never reaches clients.
    #[error("persistence failure")]
    Store(String),
}

/// A stored account row (password hash never leaves the server).
#[derive(Debug, Clone)]
pub struct UserRecord {
    /// Account primary key.
    pub id: Uuid,
    /// Unique login email.
    pub email: String,
    /// Argon2id PHC string.
    pub password_hash: String,
    /// Optional display name.
    pub display_name: Option<String>,
    /// IANA timezone.
    pub timezone: String,
    /// UI locale.
    pub locale: String,
}

/// A refresh-token row; only the hash of the opaque secret is stored.
#[derive(Debug, Clone)]
pub struct RefreshTokenRecord {
    /// Owning account.
    pub user_id: Uuid,
    /// Rotation family shared by every token of one session chain.
    pub family_id: Uuid,
    /// SHA-256 hex of the opaque secret.
    pub token_hash: String,
    /// Device that owns the session, when known.
    pub device_id: Option<Uuid>,
    /// Absolute expiry of the family, carried forward on every rotation.
    pub expires_at: DateTime<Utc>,
    /// Set when rotated or logged out.
    pub revoked_at: Option<DateTime<Utc>>,
}

/// Persistence port for accounts and refresh tokens.
#[async_trait]
pub trait AuthStore: Send + Sync {
    /// Inserts an account and returns the stored row.
    async fn create_user(
        &self,
        email: &str,
        password_hash: &str,
        display_name: Option<&str>,
    ) -> Result<UserRecord, AuthError>;
    /// Looks an account up by login email.
    async fn find_user_by_email(&self, email: &str) -> Result<Option<UserRecord>, AuthError>;
    /// Tenancy/existence probe used by the JWT extractor.
    async fn user_exists(&self, user_id: Uuid) -> Result<bool, AuthError>;
    /// Stores a freshly minted refresh token.
    async fn insert_refresh_token(&self, record: &RefreshTokenRecord) -> Result<(), AuthError>;
    /// Resolves a presented secret hash to its row.
    async fn find_refresh_token(
        &self,
        token_hash: &str,
    ) -> Result<Option<RefreshTokenRecord>, AuthError>;
    /// Atomically revokes `presented_hash` and inserts `new_hash` in the same
    /// family, carrying the family expiry forward. Returns the owning
    /// `(user_id, family_id)` or `None` when the presented token was not live.
    async fn rotate_refresh_token(
        &self,
        presented_hash: &str,
        new_hash: &str,
    ) -> Result<Option<(Uuid, Uuid)>, AuthError>;
    /// Revokes every live token of a rotation family (reuse detection).
    async fn revoke_family(&self, user_id: Uuid, family_id: Uuid) -> Result<(), AuthError>;
    /// Revokes every live token of an account (password reset).
    async fn revoke_all_tokens(&self, user_id: Uuid) -> Result<(), AuthError>;
    /// Deletes the account; FK cascades purge every user-owned row.
    async fn delete_user(&self, user_id: Uuid) -> Result<bool, AuthError>;
}

/// Password hashing port (Argon2id adapter in infrastructure).
pub trait CredentialsHasher: Send + Sync {
    /// Hashes a plaintext password into a PHC string.
    fn hash(&self, password: &str) -> Result<String, AuthError>;
    /// Verifies a plaintext password against a PHC string.
    fn verify(&self, password: &str, phc: &str) -> Result<bool, AuthError>;
}

/// Token issuance port (Ed25519 JWT + opaque refresh secrets).
pub trait TokenIssuer: Send + Sync {
    /// Issues a short-lived access JWT; returns the token and its TTL seconds.
    fn issue_access(&self, user_id: Uuid) -> Result<(String, i64), AuthError>;
    /// Verifies an access JWT and returns its subject.
    fn verify_access(&self, token: &str) -> Result<Uuid, AuthError>;
    /// Generates a new opaque refresh secret.
    fn new_refresh_secret(&self) -> String;
    /// Hashes a refresh secret for storage/lookup.
    fn hash_refresh(&self, secret: &str) -> String;
}
