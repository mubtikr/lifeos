//! Self-hosted LiveKit room token issuer for the Ambient Sensory Bus
//! (TASK-505A). HS256 JWTs are signed locally — no external SaaS.

use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine as _;
use chrono::{DateTime, Duration, Utc};
use lifeos_domain::sensory::SensoryError;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

const CLOCK_SKEW_SECONDS: i64 = 10;

/// LiveKit credentials loaded from the environment (`LIVEKIT_URL`,
/// `LIVEKIT_API_KEY`, `LIVEKIT_API_SECRET`). Values are never logged.
#[derive(Debug, Clone)]
pub struct LiveKitConfig {
    url: String,
    api_key: String,
    api_secret: String,
}

/// Issued room token plus connection metadata.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssuedRoomToken {
    pub url: String,
    pub room: String,
    pub token: String,
    pub expires_at: DateTime<Utc>,
}

impl LiveKitConfig {
    /// Builds a configuration from explicit values (used by bootstrap and tests).
    #[must_use]
    pub fn new(
        url: impl AsRef<str>,
        api_key: impl Into<String>,
        api_secret: impl Into<String>,
    ) -> Self {
        Self {
            url: url.as_ref().trim_end_matches('/').to_owned(),
            api_key: api_key.into(),
            api_secret: api_secret.into(),
        }
    }

    /// Reads configuration from the process environment; `None` when the
    /// deployment has not enabled LiveKit.
    #[must_use]
    pub fn from_env() -> Option<Self> {
        let url = std::env::var("LIVEKIT_URL").ok()?;
        let api_key = std::env::var("LIVEKIT_API_KEY").ok()?;
        let api_secret = std::env::var("LIVEKIT_API_SECRET").ok()?;
        if url.trim().is_empty() || api_key.trim().is_empty() || api_secret.trim().is_empty() {
            return None;
        }
        Some(Self::new(url, api_key, api_secret))
    }

    /// Base websocket URL advertised to clients.
    #[must_use]
    pub fn url(&self) -> &str {
        &self.url
    }

    /// Issues a room-join JWT for one participant.
    pub fn issue_room_token(
        &self,
        identity: &str,
        display_name: &str,
        room: &str,
        ttl_seconds: i64,
    ) -> Result<IssuedRoomToken, SensoryError> {
        if identity.trim().is_empty() || room.trim().is_empty() {
            return Err(SensoryError::Validation(
                "token identity and room are required".to_owned(),
            ));
        }
        let now = Utc::now();
        let ttl = ttl_seconds.clamp(60, 3600);
        let expires_at = now + Duration::seconds(ttl);
        let header = serde_json::json!({"alg": "HS256", "typ": "JWT"});
        let video = serde_json::json!({
            "room": room,
            "roomJoin": true,
            "canPublish": true,
            "canSubscribe": true,
        });
        let claims = serde_json::json!({
            "iss": self.api_key,
            "sub": identity,
            "name": display_name,
            "video": video,
            "iat": now.timestamp() - CLOCK_SKEW_SECONDS,
            "nbf": now.timestamp() - CLOCK_SKEW_SECONDS,
            "exp": expires_at.timestamp(),
        });
        let header_b64 = URL_SAFE_NO_PAD.encode(
            serde_json::to_vec(&header).map_err(|error| SensoryError::Store(error.to_string()))?,
        );
        let claims_b64 = URL_SAFE_NO_PAD.encode(
            serde_json::to_vec(&claims).map_err(|error| SensoryError::Store(error.to_string()))?,
        );
        let signing_input = format!("{header_b64}.{claims_b64}");
        let signature = hmac_sha256(self.api_secret.as_bytes(), signing_input.as_bytes());
        let token = format!("{signing_input}.{}", URL_SAFE_NO_PAD.encode(signature));
        Ok(IssuedRoomToken {
            url: self.url.clone(),
            room: room.to_owned(),
            token,
            expires_at,
        })
    }
}

fn hmac_sha256(key: &[u8], message: &[u8]) -> [u8; 32] {
    const BLOCK: usize = 64;
    let mut normalized = [0_u8; BLOCK];
    if key.len() > BLOCK {
        let digest = Sha256::digest(key);
        normalized[..digest.len()].copy_from_slice(&digest);
    } else {
        normalized[..key.len()].copy_from_slice(key);
    }
    let mut inner_pad = [0x36_u8; BLOCK];
    let mut outer_pad = [0x5c_u8; BLOCK];
    for index in 0..BLOCK {
        inner_pad[index] ^= normalized[index];
        outer_pad[index] ^= normalized[index];
    }
    let mut inner = Sha256::new();
    inner.update(inner_pad);
    inner.update(message);
    let inner_digest = inner.finalize();
    let mut outer = Sha256::new();
    outer.update(outer_pad);
    outer.update(inner_digest);
    let result = outer.finalize();
    let mut output = [0_u8; 32];
    output.copy_from_slice(&result);
    output
}

#[cfg(test)]
mod tests {
    use super::*;

    fn config() -> LiveKitConfig {
        LiveKitConfig {
            url: "wss://livekit.example.test".to_owned(),
            api_key: "test-key".to_owned(),
            api_secret: "test-secret".to_owned(),
        }
    }

    #[test]
    fn token_has_three_segments_and_expected_claims() {
        let issued = config()
            .issue_room_token("user-1", "Hesham", "sensory-room", 600)
            .expect("token");
        let parts: Vec<&str> = issued.token.split('.').collect();
        assert_eq!(parts.len(), 3);
        let payload = URL_SAFE_NO_PAD.decode(parts[1]).expect("payload base64");
        let claims: serde_json::Value = serde_json::from_slice(&payload).expect("json");
        assert_eq!(claims["iss"], "test-key");
        assert_eq!(claims["video"]["room"], "sensory-room");
        assert_eq!(claims["video"]["roomJoin"], true);
        assert_eq!(issued.room, "sensory-room");
        assert_eq!(issued.url, "wss://livekit.example.test");
    }

    #[test]
    fn hmac_matches_rfc4231_case_one() {
        use std::fmt::Write as _;
        let key = [0x0b_u8; 20];
        let mac = hmac_sha256(&key, b"Hi There");
        let mut encoded = String::with_capacity(64);
        for byte in mac {
            let _ = write!(&mut encoded, "{byte:02x}");
        }
        assert_eq!(
            encoded,
            "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7"
        );
    }

    #[test]
    fn token_is_deterministic_for_fixed_inputs() {
        let first = hmac_sha256(b"key", b"message");
        let second = hmac_sha256(b"key", b"message");
        assert_eq!(first, second);
        assert_ne!(first, hmac_sha256(b"key", b"other"));
    }

    #[test]
    fn empty_identity_rejected() {
        let error = config()
            .issue_room_token("", "name", "room", 600)
            .expect_err("must reject");
        assert_eq!(error.code(), "sensory_validation_error");
    }
}
