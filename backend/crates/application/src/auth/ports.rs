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
    /// Rate limit exhausted; the caller should retry later.
    #[error("too many attempts; retry later")]
    RateLimited,
    /// Input rejected at the API edge.
    #[error("{0}")]
    InvalidRequest(String),
    /// A specific input field was rejected (structured `fields` extension).
    #[error("{message}")]
    InvalidField {
        /// Stable field name matching the request body/header.
        field: &'static str,
        /// Human-readable reason.
        message: String,
    },
    /// Pairing session expired, belongs to another account, or was already used.
    #[error("pairing session expired or already used")]
    PairingExpired,
    /// Device is not owned by the authenticated account.
    #[error("device not found")]
    DeviceNotFound,
    /// Persistence failure; the stored text never reaches clients.
    #[error("persistence failure")]
    Store(String),
}

/// A live pre-auth pairing session started by a desktop companion (TASK-010).
#[derive(Debug, Clone, serde::Serialize, serde::Deserialize)]
pub struct PairingSession {
    /// Session primary key; also the realtime room key.
    pub session_id: Uuid,
    /// Platform of the device that started the session (`macos`).
    pub platform: String,
    /// Human-readable device name shown on the confirming phone.
    pub device_name: String,
    /// SHA-256 hex of the secret only the initiating device holds.
    pub attestation_hash: String,
}

/// A device row as listed in Settings (secrets never included).
#[derive(Debug, Clone)]
pub struct DeviceRecord {
    /// Device primary key.
    pub id: Uuid,
    /// Human-readable name captured at pairing time.
    pub device_name: Option<String>,
    /// `ios`, `macos` or `android`.
    pub platform: String,
    /// Last time this device was seen.
    pub last_seen_at: Option<DateTime<Utc>>,
    /// Set when the user revoked the device from Settings.
    pub revoked_at: Option<DateTime<Utc>>,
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
    /// Looks an account up by primary key (session-scoped profile lookups).
    async fn find_user_by_id(&self, user_id: Uuid) -> Result<Option<UserRecord>, AuthError>;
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
    /// Full JSON export of every user-owned row (secrets excluded).
    async fn export_user_data(&self, user_id: Uuid) -> Result<serde_json::Value, AuthError>;
    /// Replaces any pending reset code with a fresh one.
    async fn replace_reset_code(
        &self,
        user_id: Uuid,
        code_hash: &str,
        expires_at: DateTime<Utc>,
    ) -> Result<(), AuthError>;
    /// Finds a pending reset code by its hash.
    async fn find_reset_code(
        &self,
        user_id: Uuid,
        code_hash: &str,
    ) -> Result<Option<(DateTime<Utc>, i16)>, AuthError>;
    /// Counts one wrong six-digit attempt against the account's codes.
    async fn record_reset_attempt(&self, user_id: Uuid) -> Result<(), AuthError>;
    /// Clears every pending reset code for the account.
    async fn clear_reset_codes(&self, user_id: Uuid) -> Result<(), AuthError>;
    /// Stores a new password hash.
    async fn update_password(&self, user_id: Uuid, password_hash: &str) -> Result<(), AuthError>;
    /// Inserts or updates a device and its APNs token.
    async fn upsert_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        platform: &str,
        apns_token: Option<&str>,
    ) -> Result<(), AuthError>;
    /// Creates a device row with an optional display name and returns its id.
    async fn create_device(
        &self,
        user_id: Uuid,
        platform: &str,
        device_name: Option<&str>,
    ) -> Result<Uuid, AuthError>;
    /// Lists the account's devices, newest seen first.
    async fn list_devices(&self, user_id: Uuid) -> Result<Vec<DeviceRecord>, AuthError>;
    /// Renames a device owned by the account; `None` when not owned/live.
    async fn rename_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        device_name: &str,
    ) -> Result<Option<DeviceRecord>, AuthError>;
    /// Marks a device revoked and kills its refresh-token sessions.
    /// Returns false when the device is not owned by the account.
    async fn revoke_device(&self, user_id: Uuid, device_id: Uuid) -> Result<bool, AuthError>;
}

/// Transactional email port (Resend/Brevo in production, mock in tests).
#[async_trait]
pub trait EmailSender: Send + Sync {
    /// Sends the six-digit password-reset code.
    async fn send_reset_code(&self, email: &str, code: &str) -> Result<(), AuthError>;
}

/// Fixed-window rate limiter (Valkey in production, in-memory in tests).
#[async_trait]
pub trait RateLimiter: Send + Sync {
    /// Counts one hit for `key`; false once `max` hits landed inside the window.
    async fn allow(&self, key: &str, max: u32, window_secs: u64) -> Result<bool, AuthError>;
}

/// Ephemeral, single-use Mac-to-iPhone pairing sessions (TASK-010).
#[async_trait]
pub trait PairingStore: Send + Sync {
    /// Stores a session and its single-use code for `ttl_secs`; false when the
    /// code is already taken (the caller must mint a different one).
    async fn put_session(
        &self,
        session: &PairingSession,
        code_hash: &str,
        ttl_secs: u64,
    ) -> Result<bool, AuthError>;
    /// Reads a live session without consuming it (WS attestation check).
    async fn find_session(&self, session_id: Uuid) -> Result<Option<PairingSession>, AuthError>;
    /// Consumes the code and returns the session it was minted for.
    async fn take_code(&self, code_hash: &str) -> Result<Option<Uuid>, AuthError>;
    /// Reads the session a live code belongs to without consuming it
    /// (manual pairing-code lookup). Defaults to `None` for test fakes.
    async fn peek_code(&self, _code_hash: &str) -> Result<Option<Uuid>, AuthError> {
        Ok(None)
    }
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
    /// Generates a uniformly random six-digit code.
    fn new_six_digit_code(&self) -> String;
    /// Hashes a refresh secret for storage/lookup.
    fn hash_refresh(&self, secret: &str) -> String;
}
