//! Auth use-cases (Doc 06 §2.4): register, login, rotate, logout, delete.

use std::sync::Arc;

use chrono::{Duration, Utc};
use uuid::Uuid;

use super::ports::{
    AuthError, AuthStore, CredentialsHasher, DeviceRecord, EmailSender, PairingSession,
    PairingStore, RateLimiter, RefreshTokenRecord, TokenIssuer, UserRecord,
};

/// Password-reset code lifetime: 15 minutes.
pub const RESET_TTL_SECS: i64 = 15 * 60;
/// Pairing-session lifetime: 90 seconds (inside the 60–120s window, TASK-010).
pub const PAIRING_TTL_SECS: u64 = 90;
/// Password-reset requests per hour per email (task rule: 5/hour).
const RESET_ATTEMPTS_PER_HOUR: u32 = 5;
/// Wrong six-digit attempts allowed per pending code.
const RESET_CODE_ATTEMPTS: i16 = 5;
/// Maximum characters accepted for a device display name.
const DEVICE_NAME_MAX_CHARS: usize = 64;
/// Minimum length of the initiator-held attestation secret.
const ATTESTATION_SECRET_MIN_CHARS: usize = 16;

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

/// A freshly started pre-auth pairing session returned to the Mac.
#[derive(Debug, Clone)]
pub struct PairRequest {
    /// Session primary key (also the realtime room key).
    pub session_id: Uuid,
    /// Single-use six-digit fallback code.
    pub code: String,
    /// Session lifetime in seconds.
    pub expires_in: u64,
    /// Echo of the initiator's device name.
    pub device_name: String,
}

/// Public metadata of a live pairing session resolved from its fallback code.
#[derive(Debug, Clone)]
pub struct PairLookup {
    /// Session id to submit with `pair/confirm`.
    pub session_id: Uuid,
    /// Mac name shown on the phone's confirm sheet.
    pub device_name: String,
    /// Initiating platform (`macos`).
    pub platform: String,
}

/// The outcome of a phone-confirmed pairing: the new Mac device and its session.
#[derive(Debug, Clone)]
pub struct PairConfirmOutcome {
    /// Created Mac device id.
    pub device_id: Uuid,
    /// Mac device name (from the QR session).
    pub device_name: String,
    /// Name of the confirming phone, echoed to the Mac.
    pub phone_device_name: String,
    /// Token pair minted for the Mac.
    pub tokens: TokenPair,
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

fn invalid_field(field: &'static str, message: &str) -> AuthError {
    AuthError::InvalidField {
        field,
        message: message.to_owned(),
    }
}

fn validate_credentials(email: &str, password: &str) -> Result<(), AuthError> {
    let email = email.trim();
    if email.chars().count() < 3 || email.chars().count() > 254 || !email.contains('@') {
        return Err(invalid_field("email", "email is not valid"));
    }
    if !(8..=128).contains(&password.chars().count()) {
        return Err(invalid_field(
            "password",
            "password must be 8 to 128 characters",
        ));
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
            return Err(invalid_field(
                "display_name",
                "display name must be at most 100 characters",
            ));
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
        if !matches!(platform, "ios" | "macos" | "android" | "windows") {
            return Err(invalid_field(
                "platform",
                "platform must be ios, macos, android or windows",
            ));
        }
        self.store
            .upsert_device(user_id, device_id, platform, apns_token)
            .await
    }

    /// Starts a pre-auth pairing session on the Mac (TASK-010, AC1/AC7).
    ///
    /// The brand-new Mac sends only its device name, platform and a
    /// client-generated attestation secret; nothing here proves an account
    /// yet — the phone's confirm binds the session to its signed-in account.
    pub async fn pair_request(
        &self,
        platform: &str,
        device_name: &str,
        attestation_secret: &str,
        client_hint: &str,
    ) -> Result<PairRequest, AuthError> {
        if platform != "macos" {
            return Err(invalid_field(
                "platform",
                "only macOS may start a pairing session",
            ));
        }
        let device_name = device_name.trim();
        if device_name.is_empty() || device_name.chars().count() > DEVICE_NAME_MAX_CHARS {
            return Err(invalid_field(
                "device_name",
                "device_name must be 1 to 64 characters",
            ));
        }
        if attestation_secret.chars().count() < ATTESTATION_SECRET_MIN_CHARS {
            return Err(invalid_field(
                "attestation_secret",
                "attestation_secret is too short",
            ));
        }
        // Pre-auth endpoint: bound per client hint and globally so a fresh
        // attacker cannot mint sessions without limit.
        for (key, max, window) in [
            (format!("pair-request:client:{client_hint}"), 10, 60),
            ("pair-request:global".to_owned(), 120, 60),
        ] {
            if !self.limiter.allow(&key, max, window).await? {
                return Err(AuthError::RateLimited);
            }
        }
        let attestation_hash = self.tokens.hash_refresh(attestation_secret);
        // Collisions on a 6-digit code are possible; NX insert + retry keeps
        // each code bound to exactly one live session.
        for _ in 0..5 {
            let code = self.tokens.new_six_digit_code();
            let session = PairingSession {
                session_id: Uuid::new_v4(),
                platform: platform.to_owned(),
                device_name: device_name.to_owned(),
                attestation_hash: attestation_hash.clone(),
            };
            let stored = self
                .pairing
                .put_session(&session, &self.tokens.hash_refresh(&code), PAIRING_TTL_SECS)
                .await?;
            if stored {
                return Ok(PairRequest {
                    session_id: session.session_id,
                    code,
                    expires_in: PAIRING_TTL_SECS,
                    device_name: device_name.to_owned(),
                });
            }
        }
        Err(AuthError::RateLimited)
    }

    /// Proves the socket belongs to the Mac that started the session.
    pub async fn verify_pair_session(
        &self,
        session_id: Uuid,
        attestation_secret: &str,
    ) -> Result<PairingSession, AuthError> {
        let session = self
            .pairing
            .find_session(session_id)
            .await?
            .ok_or(AuthError::PairingExpired)?;
        if session.attestation_hash != self.tokens.hash_refresh(attestation_secret) {
            return Err(AuthError::InvalidToken);
        }
        Ok(session)
    }

    /// Consumes the session on behalf of the signed-in phone and signs the Mac in.
    ///
    /// The token pair is minted for the phone's account and handed back for
    /// realtime delivery over the pairing room; the HTTP caller only learns
    /// which Mac device joined the account (TASK-010, AC2/AC3/AC7).
    pub async fn pair_confirm(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        code: &str,
        platform: &str,
        phone_device_name: &str,
        client_hint: &str,
    ) -> Result<PairConfirmOutcome, AuthError> {
        if !matches!(platform, "ios" | "android") {
            return Err(invalid_field("platform", "platform must be ios or android"));
        }
        let phone_device_name = phone_device_name.trim();
        if phone_device_name.is_empty() || phone_device_name.chars().count() > DEVICE_NAME_MAX_CHARS
        {
            return Err(invalid_field(
                "device_name",
                "device_name must be 1 to 64 characters",
            ));
        }
        if code.trim().is_empty() {
            return Err(invalid_field("code", "code is required"));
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
        let code_session = self
            .pairing
            .take_code(&code_hash)
            .await?
            .ok_or(AuthError::PairingExpired)?;
        if code_session != session_id {
            return Err(AuthError::PairingExpired);
        }
        let session = self
            .pairing
            .find_session(session_id)
            .await?
            .ok_or(AuthError::PairingExpired)?;
        let device_id = self
            .store
            .create_device(user_id, &session.platform, Some(&session.device_name))
            .await?;
        let tokens = self.start_session(user_id, Some(device_id)).await?;
        // The session entry stays in Valkey until its short TTL so a Mac whose
        // socket reconnects can still attest and collect the deferred
        // `pairing.completed` envelope; the single-use code is already gone
        // (GETDEL) so the session cannot be confirmed twice.
        Ok(PairConfirmOutcome {
            device_id,
            device_name: session.device_name,
            phone_device_name: phone_device_name.to_owned(),
            tokens,
        })
    }

    /// Looks up a live pairing session from its six-digit fallback code
    /// without consuming it, then re-reads the session for display metadata.
    pub async fn pair_lookup(
        &self,
        code: &str,
        client_hint: &str,
    ) -> Result<PairLookup, AuthError> {
        let code = code.trim();
        if code.is_empty() || code.chars().count() > 12 {
            return Err(invalid_field("code", "code must be 1 to 12 characters"));
        }
        let code_hash = self.tokens.hash_refresh(code);
        for (key, max, window) in [
            (format!("pair-lookup:code:{code_hash}"), 10, 60),
            (format!("pair-lookup:client:{client_hint}"), 30, 60),
            ("pair-lookup:global".to_owned(), 240, 60),
        ] {
            if !self.limiter.allow(&key, max, window).await? {
                return Err(AuthError::RateLimited);
            }
        }
        let session_id = self
            .pairing
            .peek_code(&code_hash)
            .await?
            .ok_or(AuthError::PairingExpired)?;
        let session = self
            .pairing
            .find_session(session_id)
            .await?
            .ok_or(AuthError::PairingExpired)?;
        Ok(PairLookup {
            session_id: session.session_id,
            device_name: session.device_name,
            platform: session.platform,
        })
    }

    /// Renames a licensed device owned by the account.
    pub async fn rename_device(
        &self,
        user_id: Uuid,
        device_id: Uuid,
        device_name: &str,
    ) -> Result<DeviceRecord, AuthError> {
        let device_name = device_name.trim();
        if device_name.is_empty() || device_name.chars().count() > DEVICE_NAME_MAX_CHARS {
            return Err(invalid_field(
                "device_name",
                "device_name must be 1 to 64 characters",
            ));
        }
        self.store
            .rename_device(user_id, device_id, device_name)
            .await?
            .ok_or(AuthError::DeviceNotFound)
    }

    /// Returns the authenticated account's login email (profile fallback for
    /// anti-phishing confirm sheets on restored sessions, TASK-010 Edit 1).
    pub async fn account_email(&self, user_id: Uuid) -> Result<String, AuthError> {
        self.store
            .find_user_by_id(user_id)
            .await?
            .map(|user| user.email)
            .ok_or(AuthError::UserNotFound)
    }

    /// Lists the account's devices (tenanted).
    pub async fn list_devices(&self, user_id: Uuid) -> Result<Vec<DeviceRecord>, AuthError> {
        self.store.list_devices(user_id).await
    }

    /// Revokes a device and kills its refresh-token sessions (TASK-010 Edit 1).
    pub async fn revoke_device(&self, user_id: Uuid, device_id: Uuid) -> Result<(), AuthError> {
        if !self.store.revoke_device(user_id, device_id).await? {
            return Err(AuthError::DeviceNotFound);
        }
        Ok(())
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
