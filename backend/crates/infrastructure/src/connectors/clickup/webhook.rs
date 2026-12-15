//! Inbound ClickUp webhook signature verification (HMAC-SHA256, RFC 2104)
//! and payload decoding.
//!
//! The signature header is ClickUp's `X-Signature: hex(HMAC-SHA256(secret,
//! raw_body))`, compared in constant time against the webhook secret ClickUp
//! returned at registration time.

use lifeos_application::connectors::ConnectorWebhookCodec;
use lifeos_domain::connectors::{ExternalTaskDelta, NetError};
use sha2::{Digest, Sha256};

use super::mapping;

/// Block size of SHA-256.
const BLOCK_SIZE: usize = 64;

/// ClickUp webhook codec (HMAC-SHA256 + task payload mapping).
#[derive(Debug, Clone, Copy, Default)]
pub struct ClickUpWebhookCodec;

impl ConnectorWebhookCodec for ClickUpWebhookCodec {
    fn verify(&self, secret: &str, signature: &str, body: &[u8]) -> bool {
        let expected = hmac_sha256(secret.as_bytes(), body);
        let Ok(provided) = hex::decode(signature.trim()) else {
            return false;
        };
        constant_time_eq(&expected, &provided)
    }

    fn decode_tasks(&self, body: &[u8]) -> Result<Vec<ExternalTaskDelta>, NetError> {
        mapping::decode_webhook_tasks(body)
    }
}

/// RFC 2104 HMAC-SHA256.
fn hmac_sha256(key: &[u8], message: &[u8]) -> [u8; 32] {
    let mut block_key = [0u8; BLOCK_SIZE];
    if key.len() > BLOCK_SIZE {
        let digest = Sha256::digest(key);
        block_key[..digest.len()].copy_from_slice(&digest);
    } else {
        block_key[..key.len()].copy_from_slice(key);
    }
    let mut inner_pad = [0x36u8; BLOCK_SIZE];
    let mut outer_pad = [0x5cu8; BLOCK_SIZE];
    for index in 0..BLOCK_SIZE {
        inner_pad[index] ^= block_key[index];
        outer_pad[index] ^= block_key[index];
    }
    let mut inner = Sha256::new();
    inner.update(inner_pad);
    inner.update(message);
    let inner_digest = inner.finalize();

    let mut outer = Sha256::new();
    outer.update(outer_pad);
    outer.update(inner_digest);
    let digest = outer.finalize();
    let mut out = [0u8; 32];
    out.copy_from_slice(&digest);
    out
}

/// Constant-time byte comparison (no early exit on content mismatch).
fn constant_time_eq(left: &[u8], right: &[u8]) -> bool {
    if left.len() != right.len() {
        return false;
    }
    let mut difference = 0u8;
    for (a, b) in left.iter().zip(right.iter()) {
        difference |= a ^ b;
    }
    difference == 0
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn hmac_matches_rfc_4231_case_2() {
        // RFC 4231 Test Case 2: key "Jefe", data "what do ya want for nothing?"
        let mac = hmac_sha256(b"Jefe", b"what do ya want for nothing?");
        let expected = "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843";
        assert_eq!(hex::encode(mac), expected);
    }

    #[test]
    fn verify_accepts_valid_signature_and_rejects_forgeries() {
        let codec = ClickUpWebhookCodec;
        let secret = "registration-secret";
        let body = br#"{"task":{"id":"t1","name":"One"}}"#;
        let signature = hex::encode(hmac_sha256(secret.as_bytes(), body));
        assert!(codec.verify(secret, &signature, body));
        assert!(!codec.verify(secret, &signature, b"tampered"));
        assert!(!codec.verify("other-secret", &signature, body));
        assert!(!codec.verify(secret, "not-hex", body));
        assert!(!codec.verify(secret, &signature[..signature.len() - 2], body));
    }

    #[test]
    fn constant_time_eq_compares_lengths_and_content() {
        assert!(constant_time_eq(b"abc", b"abc"));
        assert!(!constant_time_eq(b"abc", b"abd"));
        assert!(!constant_time_eq(b"abc", b"ab"));
    }
}
