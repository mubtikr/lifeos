//! Auth use-cases (Doc 06 §2.4): register, login, rotate, logout, delete.

use std::sync::Arc;

use chrono::{Duration, Utc};
use uuid::Uuid;

use super::ports::{
    AuthError, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    RefreshTokenRecord, TokenIssuer, UserRecord,
};

/// Password-reset code lifetime: 15 minutes.
pub const RESET_TTL_SECS: i64 = 15 * 60;
/// Pairing-code lifetime: 10 minutes.
pub const PAIRING_TTL_SECS: u64 = 10 * 60;
/// Password-reset requests per hour per email (task rule: 5/hour).
const RESET_ATTEMPTS_PER_HOUR: u32 = 5;
/// Wrong six-digit attempts allowed per pending code.
const RESET_CODE_ATTEMPTS: i16 = 5;

/// One issued session: access JWT plus the opaque refresh secret.
#[derive(Debug, Clone)]
pub struct TokenPair {
    /// Short-lived EdDSA JWT (15 minutes).
    pub access_token: String,
    /// Opaque rotating refresh secret (30 days); only its hash is stored.
    pub refresh_token: String,
    /// Access-token lifetime in seconds.
    pub expires_in: i64,
}

/// Orchestrates the identity use-cases over the injected ports.
pub struct AuthService {
    store: Arc<dyn AuthStore>,
    hasher: Arc<dyn CredentialsHasher>,
    tokens: Arc<dyn TokenIssuer>,
    refresh_ttl_secs: i64,
    /// Hash of a fixed throwaway password, verified when the email is unknown
    /// so login latency does not disclose account existence.
    dummy_hash: String,
    email: Arc<dyn EmailSender>,
    limiter: Arc<dyn RateLimiter>,
    pairing: Arc<dyn PairingStore>,
}

fn invalid(message: &str) -> AuthError {
    AuthError::InvalidRequest(message.to_owned())
}

fn validate_credentials(email: &str, password: &str) -> Result<(), AuthError> {
    let email = email.trim();
    if email.chars().count() < 3 || email.chars().count() > 254 || !email.contains('@') {
        return Err(invalid("email is not valid"));
    }
    if !(8..=128).contains(&password.chars().count()) {
        return Err(invalid("password must be 8 to 128 characters"));
    }
    Ok(())
}

fn checked_add(ttl_secs: i64) -> Result<chrono::DateTime<Utc>, AuthError> {
    let ttl = Duration::try_seconds(ttl_secs).ok_or_else(|| invalid("invalid token lifetime"))?;
    Utc::now()
        .checked_add_signed(ttl)
        .ok_or_else(|| invalid("invalid token lifetime"))
}

impl AuthService {
    /// Builds the service; hashes the timing-oracle dummy up front.
    pub fn new(
        store: Arc<dyn AuthStore>,
        hasher: Arc<dyn CredentialsHasher>,
        tokens: Arc<dyn TokenIssuer>,
        refresh_ttl_secs: i64,
        email: Arc<dyn EmailSender>,
        limiter: Arc<dyn RateLimiter>,
        pairing: Arc<dyn PairingStore>,
    ) -> Result<Self, AuthError> {
        let dummy_hash = hasher.hash("lifeos-timing-oracle-dummy")?;
        Ok(Self {
            store,
            hasher,
            tokens,
            refresh_ttl_secs,
            dummy_hash,
            email,
            limiter,
            pairing,
        })
    }

    /// Registers a new account and starts its first session.
    pub async fn register(
        &self,
        email: &str,
        password: &str,
        display_name: Option<&str>,
    ) -> Result<(UserRecord, TokenPair), AuthError> {
        validate_credentials(email, password)?;
        if display_name.is_some_and(|name| name.chars().count() > 100) {
            return Err(invalid("display name must be at most 100 characters"));
        }
        let email = email.trim().to_lowercase();
        let hasher = Arc::clone(&self.hasher);
        let password = password.to_owned();
        let hash = tokio::task::spawn_blocking(move || hasher.hash(&password))
            .await
            .map_err(|error| AuthError::Store(error.to_string()))??;
        let user = self.store.create_user(&email, &hash, display_name).await?;
        match self.start_session(user.id, None).await {
            Ok(pair) => Ok((user, pair)),
            Err(error) => {
                // Compensating write: never leave a session-less account behind.
                let _ = self.store.delete_user(user.id).await;
                Err(error)
            }
        }
    }

    /// Verifies credentials and starts a new session family.
    pub async fn login(&self, email: &str, password: &str) -> Result<TokenPair, AuthError> {
        let email = email.trim().to_lowercase();
        let found = self.store.find_user_by_email(&email).await?;
        let (user_id, phc) = match &found {
            Some(user) => (user.id, user.password_hash.clone()),
            None => (Uuid::nil(), self.dummy_hash.clone()),
        };
        let hasher = Arc::clone(&self.hasher);
        let password = password.to_owned();
        let matches = tokio::task::spawn_blocking(move || hasher.verify(&password, &phc))
            .await
            .map_err(|error| AuthError::Store(error.to_string()))??;
        if found.is_none() || !matches {
            return Err(AuthError::InvalidCredentials);
        }
        self.start_session(user_id, None).await
    }

    /// Rotates a refresh token; replayed tokens revoke their whole family.
    pub async fn refresh(&self, presented: &str) -> Result<TokenPair, AuthError> {
        let presented_hash = self.tokens.hash_refresh(presented);
        let secret = self.tokens.new_refresh_secret();
        let new_hash = self.tokens.hash_refresh(&secret);
        let rotated = self
            .store
            .rotate_refresh_token(&presented_hash, &new_hash)
            .await?;
        if let Some((user_id, _family_id)) = rotated {
            let (access_token, expires_in) = self.tokens.issue_access(user_id)?;
            return Ok(TokenPair {
                access_token,
                refresh_token: secret,
                expires_in,
            });
        }
        // Not live: distinguish replay (revoke family) from garbage.
        if let Some(record) = self.store.find_refresh_token(&presented_hash).await? {
            if record.revoked_at.is_some() {
                self.store
                    .revoke_family(record.user_id, record.family_id)
                    .await?;
                return Err(AuthError::TokenReuse);
            }
        }
        Err(AuthError::InvalidToken)
    }

    /// Revokes the session family that owns the presented refresh token.
    pub async fn logout(&self, presented: &str) -> Result<(), AuthError> {
        let hash = self.tokens.hash_refresh(presented);
        if let Some(record) = self.store.find_refresh_token(&hash).await? {
            self.store
                .revoke_family(record.user_id, record.family_id)
                .await?;
        }
        Ok(())
    }

    /// Verifies a Bearer access token and proves the account still exists.
    pub async fn authenticate(&self, token: &str) -> Result<Uuid, AuthError> {
        let user_id = self.tokens.verify_access(token)?;
        if !self.store.user_exists(user_id).await? {
            return Err(AuthError::InvalidToken);
        }
        Ok(user_id)
    }

    /// Issues a six-digit reset code (5 requests/hour per email).
    ///
    /// Always succeeds for unknown emails so the endpoint cannot enumerate
    /// accounts; the rate limiter is keyed on the normalized email.
    pub async fn forgot_password(&self, email: &str) -> Result<(), AuthError> {
        let email = email.trim().to_lowercase();
        if !self
            .limiter
            .allow(&format!("pwreset:{email}"), RESET_ATTEMPTS_PER_HOUR, 3600)
            .await?
        {
            return Err(AuthError::RateLimited);
        }
        let Some(user) = self.store.find_user_by_email(&email).await? else {
            return Ok(());
        };
        let code = self.tokens.new_six_digit_code();
        let expires_at = checked_add(RESET_TTL_SECS)?;
        self.store
            .replace_reset_code(user.id, &self.tokens.hash_refresh(&code), expires_at)
            .await?;
        // Fire-and-forget keeps the known-email path as fast as the unknown one,
        // so timing does not disclose account existence (provider calls can take
        // up to 10 s and must not run on the response path).
        let email_client = Arc::clone(&self.email);
        tokio::spawn(async move {
            if let Err(error) = email_client.send_reset_code(&email, &code).await {
                tracing::error!(%error, "password reset email failed");
            }
        });
        Ok(())
    }

    /// Verifies a six-digit code and replaces the password.
    pub async fn reset_password(
        &self,
        email: &str,
        code: &str,
        new_password: &str,
    ) -> Result<(), AuthError> {
        if !(8..=128).contains(&new_password.chars().count()) {
            return Err(invalid("password must be 8 to 128 characters"));
        }
        let email = email.trim().to_lowercase();
        let Some(user) = self.store.find_user_by_email(&email).await? else {
            return Err(AuthError::InvalidToken);
        };
        let code_hash = self.tokens.hash_refresh(code.trim());
        let Some((expires_at, attempts)) = self.store.find_reset_code(user.id, &code_hash).await?
        else {
            self.store.record_reset_attempt(user.id).await?;
            return Err(AuthError::InvalidToken);
        };
        if expires_at <= Utc::now() || attempts >= RESET_CODE_ATTEMPTS {
            return Err(AuthError::InvalidToken);
        }
        let hasher = Arc::clone(&self.hasher);
        let password = new_password.to_owned();
        let hash = tokio::task::spawn_blocking(move || hasher.hash(&password))
            .await
            .map_err(|error| AuthError::Store(error.to_string()))??;
        self.store.update_password(user.id, &hash).await?;
        self.store.clear_reset_codes(user.id).await?;
        self.store.revoke_all_tokens(user.id).await?;
        Ok(())
    }

    /// Full JSON export of the account (Apple 5.1.1(v)).
    pub async fn export_account(&self, user_id: Uuid) -> Result<serde_json::Value, AuthError> {
        self.store.export_user_data(user_id).await
    }

    /// Registers/updates a device and its APNs token.
    pub async fn register_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        platform: &str,
        apns_token: Option<&str>,
    ) -> Result<(), AuthError> {
        if !matches!(platform, "ios" | "macos" | "android") {
            return Err(invalid("platform must be ios, macos or android"));
        }
        self.store
            .upsert_device(user_id, device_id, platform, apns_token)
            .await
    }

    /// Issues a ten-minute pairing code for a signed-in device.
    pub async fn pair_start(&self, user_id: Uuid) -> Result<String, AuthError> {
        if !self
            .limiter
            .allow(&format!("pair-start:{user_id}"), 10, 3600)
            .await?
        {
            return Err(AuthError::RateLimited);
        }
        // Collisions on a 6-digit code are possible; NX insert + retry keeps
        // each code bound to exactly one account.
        for _ in 0..5 {
            let code = self.tokens.new_six_digit_code();
            let stored = self
                .pairing
                .put_code(&self.tokens.hash_refresh(&code), user_id, PAIRING_TTL_SECS)
                .await?;
            if stored {
                return Ok(code);
            }
        }
        Err(AuthError::RateLimited)
    }

    /// Consumes a pairing code and starts the new device's first session.
    pub async fn pair_confirm(
        &self,
        code: &str,
        platform: &str,
        client_hint: &str,
    ) -> Result<(Uuid, TokenPair), AuthError> {
        if !matches!(platform, "ios" | "macos" | "android") {
            return Err(invalid("platform must be ios, macos or android"));
        }
        let code_hash = self.tokens.hash_refresh(code.trim());
        // Three gates: per submitted code, per client hint (X-Forwarded-For),
        // and a coarse global ceiling that bounds guessing across fresh codes
        // without letting one attacker lock pairing out entirely.
        for (key, max, window) in [
            (format!("pair-confirm:code:{code_hash}"), 5, 60),
            (format!("pair-confirm:client:{client_hint}"), 10, 60),
            ("pair-confirm:global".to_owned(), 120, 60),
        ] {
            if !self.limiter.allow(&key, max, window).await? {
                return Err(AuthError::RateLimited);
            }
        }
        let user_id = self
            .pairing
            .take_code(&code_hash)
            .await?
            .ok_or(AuthError::InvalidToken)?;
        let device_id = self.store.create_device(user_id, platform).await?;
        let pair = self.start_session(user_id, Some(device_id)).await?;
        Ok((device_id, pair))
    }

    /// Deletes the account; cascading FKs purge every user-owned row.
    pub async fn delete_account(&self, user_id: Uuid) -> Result<(), AuthError> {
        if !self.store.delete_user(user_id).await? {
            return Err(AuthError::UserNotFound);
        }
        Ok(())
    }

    async fn start_session(
        &self,
        user_id: Uuid,
        device_id: Option<Uuid>,
    ) -> Result<TokenPair, AuthError> {
        let secret = self.tokens.new_refresh_secret();
        let (access_token, expires_in) = self.tokens.issue_access(user_id)?;
        self.store
            .insert_refresh_token(&RefreshTokenRecord {
                user_id,
                family_id: Uuid::new_v4(),
                token_hash: self.tokens.hash_refresh(&secret),
                device_id,
                expires_at: checked_add(self.refresh_ttl_secs)?,
                revoked_at: None,
            })
            .await?;
        Ok(TokenPair {
            access_token,
            refresh_token: secret,
            expires_in,
        })
    }
}
