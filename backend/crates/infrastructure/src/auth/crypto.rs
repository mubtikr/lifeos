//! Cryptographic adapters: Argon2id passwords and Ed25519 JWT access tokens.

use argon2::password_hash::rand_core::OsRng;
use argon2::password_hash::{rand_core::RngCore, SaltString};
use argon2::{Algorithm, Argon2, Params, PasswordHash, PasswordHasher, PasswordVerifier, Version};
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine;
use chrono::Utc;
use ed25519_dalek::{Signature, Signer, SigningKey, Verifier, VerifyingKey};
use lifeos_application::auth::{AuthError, CredentialsHasher, TokenIssuer};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use uuid::Uuid;

/// Argon2id hasher with OWASP parameters and a server-side pepper.
pub struct Argon2Hasher {
    pepper: String,
}

impl Argon2Hasher {
    /// Builds a hasher; the pepper is appended to every password.
    #[must_use]
    pub fn new(pepper: impl Into<String>) -> Self {
        Self {
            pepper: pepper.into(),
        }
    }

    fn argon2() -> Result<Argon2<'static>, AuthError> {
        // OWASP 2024 recommendation: m=19 MiB, t=2, p=1.
        let params = Params::new(19_456, 2, 1, None)
            .map_err(|error| AuthError::Store(format!("argon2 params: {error}")))?;
        Ok(Argon2::new(Algorithm::Argon2id, Version::V0x13, params))
    }
}

impl CredentialsHasher for Argon2Hasher {
    fn hash(&self, password: &str) -> Result<String, AuthError> {
        let salt = SaltString::generate(&mut OsRng);
        let peppered = format!("{password}{}", self.pepper);
        Self::argon2()?
            .hash_password(peppered.as_bytes(), &salt)
            .map(|hash| hash.to_string())
            .map_err(|error| AuthError::Store(format!("argon2 hash: {error}")))
    }

    fn verify(&self, password: &str, phc: &str) -> Result<bool, AuthError> {
        let parsed = PasswordHash::new(phc)
            .map_err(|error| AuthError::Store(format!("argon2 phc: {error}")))?;
        let peppered = format!("{password}{}", self.pepper);
        Ok(Self::argon2()?
            .verify_password(peppered.as_bytes(), &parsed)
            .is_ok())
    }
}

#[derive(Serialize, Deserialize)]
struct Claims {
    sub: String,
    iss: String,
    iat: i64,
    exp: i64,
}

/// Ed25519 access-token issuer (JWS compact, `alg: EdDSA`).
pub struct Ed25519Issuer {
    key: SigningKey,
    issuer: String,
    access_ttl_secs: i64,
}

impl Ed25519Issuer {
    /// Builds an issuer from a 32-byte Ed25519 seed.
    #[must_use]
    pub fn new(seed: [u8; 32], issuer: impl Into<String>, access_ttl_secs: i64) -> Self {
        Self {
            key: SigningKey::from_bytes(&seed),
            issuer: issuer.into(),
            access_ttl_secs,
        }
    }

    /// Derives the Ed25519 seed from a base64 secret of any length ≥ 16 bytes
    /// (`openssl rand -base64 48` is the documented recipe), hashed to 32 bytes.
    pub fn seed_from_base64(value: &str) -> Result<[u8; 32], AuthError> {
        let trimmed = value.trim();
        if trimmed.is_empty() {
            return Err(AuthError::InvalidRequest(
                "LIFEOS_JWT_SECRET is empty".to_owned(),
            ));
        }
        let bytes = URL_SAFE_NO_PAD
            .decode(trimmed)
            .or_else(|_| base64::engine::general_purpose::STANDARD.decode(trimmed))
            .or_else(|_| base64::engine::general_purpose::STANDARD_NO_PAD.decode(trimmed))
            .map_err(|error| {
                AuthError::InvalidRequest(format!("LIFEOS_JWT_SECRET is not base64: {error}"))
            })?;
        if bytes.len() < 16 {
            return Err(AuthError::InvalidRequest(
                "LIFEOS_JWT_SECRET must decode to at least 16 bytes".to_owned(),
            ));
        }
        Ok(Sha256::digest(&bytes).into())
    }

    /// Generates a random seed for local runs without a configured secret.
    #[must_use]
    pub fn random_seed() -> [u8; 32] {
        let mut bytes = [0u8; 32];
        OsRng.fill_bytes(&mut bytes);
        bytes
    }

    fn encode<T: Serialize>(value: &T) -> Result<String, AuthError> {
        let bytes = serde_json::to_vec(value)
            .map_err(|error| AuthError::Store(format!("jwt json: {error}")))?;
        Ok(URL_SAFE_NO_PAD.encode(bytes))
    }
}

impl TokenIssuer for Ed25519Issuer {
    fn issue_access(&self, user_id: Uuid) -> Result<(String, i64), AuthError> {
        let now = Utc::now().timestamp();
        let claims = Claims {
            sub: user_id.to_string(),
            iss: self.issuer.clone(),
            iat: now,
            exp: now + self.access_ttl_secs,
        };
        let header = Self::encode(&serde_json::json!({"alg": "EdDSA", "typ": "JWT"}))?;
        let payload = Self::encode(&claims)?;
        let signing_input = format!("{header}.{payload}");
        let signature = URL_SAFE_NO_PAD.encode(self.key.sign(signing_input.as_bytes()).to_bytes());
        Ok((format!("{signing_input}.{signature}"), self.access_ttl_secs))
    }

    fn verify_access(&self, token: &str) -> Result<Uuid, AuthError> {
        let parts: Vec<&str> = token.split('.').collect();
        if parts.len() != 3 {
            return Err(AuthError::InvalidToken);
        }
        let signature_bytes = URL_SAFE_NO_PAD
            .decode(parts[2])
            .map_err(|_| AuthError::InvalidToken)?;
        let signature =
            Signature::from_slice(&signature_bytes).map_err(|_| AuthError::InvalidToken)?;
        let verifying_key: VerifyingKey = self.key.verifying_key();
        verifying_key
            .verify(format!("{}.{}", parts[0], parts[1]).as_bytes(), &signature)
            .map_err(|_| AuthError::InvalidToken)?;
        let claims_bytes = URL_SAFE_NO_PAD
            .decode(parts[1])
            .map_err(|_| AuthError::InvalidToken)?;
        let claims: Claims =
            serde_json::from_slice(&claims_bytes).map_err(|_| AuthError::InvalidToken)?;
        if claims.iss != self.issuer {
            return Err(AuthError::InvalidToken);
        }
        if claims.exp <= Utc::now().timestamp() {
            return Err(AuthError::ExpiredToken);
        }
        Uuid::parse_str(&claims.sub).map_err(|_| AuthError::InvalidToken)
    }

    fn new_refresh_secret(&self) -> String {
        let mut bytes = [0u8; 32];
        OsRng.fill_bytes(&mut bytes);
        hex::encode(bytes)
    }

    fn hash_refresh(&self, secret: &str) -> String {
        hex::encode(Sha256::digest(secret.as_bytes()))
    }

    fn new_six_digit_code(&self) -> String {
        // Rejection sampling: 4_294_000_000 is the largest multiple of 10^6
        // that fits in u32, so the six digits stay uniform.
        loop {
            let mut bytes = [0u8; 4];
            OsRng.fill_bytes(&mut bytes);
            let value = u32::from_le_bytes(bytes);
            if value < 4_294_000_000 {
                return format!("{:06}", value % 1_000_000);
            }
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn argon2id_roundtrip_and_rejects_wrong_password() {
        let hasher = Argon2Hasher::new("pepper");
        let phc = hasher.hash("correct horse battery").unwrap();
        assert!(phc.starts_with("$argon2id$"));
        assert!(hasher.verify("correct horse battery", &phc).unwrap());
        assert!(!hasher.verify("wrong password", &phc).unwrap());
    }

    #[test]
    fn jwt_roundtrip_rejects_tampering_expiry_and_foreign_issuer() {
        let user_id = Uuid::new_v4();
        let issuer = Ed25519Issuer::new([7u8; 32], "lifeos", 900);
        let (token, ttl) = issuer.issue_access(user_id).unwrap();
        assert_eq!(ttl, 900);
        assert_eq!(issuer.verify_access(&token).unwrap(), user_id);

        let mut tampered = token.clone();
        tampered.push('x');
        assert!(issuer.verify_access(&tampered).is_err());

        let foreign = Ed25519Issuer::new([7u8; 32], "other-service", 900);
        assert!(foreign.verify_access(&token).is_err());

        let expired = Ed25519Issuer::new([7u8; 32], "lifeos", 0);
        let (token, _) = expired.issue_access(user_id).unwrap();
        assert!(matches!(
            expired.verify_access(&token),
            Err(AuthError::ExpiredToken)
        ));
    }

    #[test]
    fn refresh_secrets_are_opaque_and_hashed() {
        let issuer = Ed25519Issuer::new([1u8; 32], "lifeos", 900);
        let secret = issuer.new_refresh_secret();
        assert_eq!(secret.len(), 64);
        assert_ne!(secret, issuer.new_refresh_secret());
        assert_eq!(issuer.hash_refresh(&secret).len(), 64);
        assert_ne!(issuer.hash_refresh(&secret), secret);
    }
}
