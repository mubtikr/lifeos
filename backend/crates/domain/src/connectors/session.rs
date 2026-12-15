//! Connector session, webhook registration, and endpoint value objects
//! (Doc 03 §1 `ConnectorAdapter` contract).

use std::fmt;

use chrono::{DateTime, Utc};

/// An authenticated connector session (Doc 03 §1 `authenticate`).
///
/// `Debug` redacts the token material so tokens never reach logs.
#[derive(Clone, PartialEq, Eq)]
pub struct OAuthSession {
    /// Bearer token used for outbound connector calls.
    pub access_token: String,
    /// Optional refresh token when the workspace registered OAuth2 credentials.
    pub refresh_token: Option<String>,
    /// Instant after which the access token is no longer valid.
    pub expires_at: Option<DateTime<Utc>>,
}

impl OAuthSession {
    /// Whether the session has expired at `now`.
    #[must_use]
    pub fn is_expired(&self, now: DateTime<Utc>) -> bool {
        self.expires_at.is_some_and(|expires_at| now >= expires_at)
    }
}

impl fmt::Debug for OAuthSession {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("OAuthSession")
            .field("access_token", &"<redacted>")
            .field(
                "refresh_token",
                &self.refresh_token.as_ref().map(|_| "<redacted>"),
            )
            .field("expires_at", &self.expires_at)
            .finish()
    }
}

/// Identifier assigned by the external platform to a registered webhook.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct HookId(String);

impl HookId {
    /// Builds a hook id from a non-empty platform identifier.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        let trimmed = value.trim();
        (!trimmed.is_empty()).then(|| Self(trimmed.to_owned()))
    }

    /// The platform hook id.
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

/// Public HTTPS (or local HTTP) URL the external platform calls back on.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WebhookEndpoint(String);

/// Why a candidate webhook endpoint was rejected.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("invalid webhook endpoint: {0}")]
pub struct WebhookEndpointError(pub String);

/// Maximum accepted endpoint length.
pub const MAX_WEBHOOK_ENDPOINT_LEN: usize = 2048;

impl WebhookEndpoint {
    /// Parses a webhook endpoint URL: `http://` or `https://` with a host and
    /// no whitespace.
    pub fn parse(value: &str) -> Result<Self, WebhookEndpointError> {
        let trimmed = value.trim();
        if trimmed.len() > MAX_WEBHOOK_ENDPOINT_LEN {
            return Err(WebhookEndpointError("endpoint is too long".to_owned()));
        }
        let rest = trimmed
            .strip_prefix("https://")
            .or_else(|| trimmed.strip_prefix("http://"))
            .ok_or_else(|| {
                WebhookEndpointError("endpoint must start with http:// or https://".to_owned())
            })?;
        if rest.is_empty() || rest.chars().any(char::is_whitespace) {
            return Err(WebhookEndpointError(
                "endpoint must contain a host and no whitespace".to_owned(),
            ));
        }
        let host = rest.split('/').next().unwrap_or("");
        if host.is_empty() {
            return Err(WebhookEndpointError("endpoint host is missing".to_owned()));
        }
        Ok(Self(trimmed.to_owned()))
    }

    /// The validated endpoint URL.
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;

    #[test]
    fn session_debug_redacts_tokens() {
        let session = OAuthSession {
            access_token: "super-secret-access".to_owned(),
            refresh_token: Some("super-secret-refresh".to_owned()),
            expires_at: None,
        };
        let rendered = format!("{session:?}");
        assert!(!rendered.contains("super-secret"));
        assert!(rendered.contains("<redacted>"));
    }

    #[test]
    fn session_expiry_is_deterministic() {
        let now = Utc.with_ymd_and_hms(2026, 12, 15, 12, 0, 0).unwrap();
        let expired = OAuthSession {
            access_token: "t".to_owned(),
            refresh_token: None,
            expires_at: Some(now),
        };
        assert!(expired.is_expired(now));
        let valid = OAuthSession {
            access_token: "t".to_owned(),
            refresh_token: None,
            expires_at: Some(now + chrono::Duration::seconds(1)),
        };
        assert!(!valid.is_expired(now));
        let permanent = OAuthSession {
            access_token: "t".to_owned(),
            refresh_token: None,
            expires_at: None,
        };
        assert!(!permanent.is_expired(now));
    }

    #[test]
    fn hook_id_rejects_blank_values() {
        assert!(HookId::parse("  ").is_none());
        assert_eq!(HookId::parse("hook-1").unwrap().as_str(), "hook-1");
    }

    #[test]
    fn webhook_endpoint_accepts_https_and_http_and_rejects_others() {
        assert!(WebhookEndpoint::parse(
            "https://api.lifeos.app/api/v1/connectors/clickup/webhook/1"
        )
        .is_ok());
        assert!(WebhookEndpoint::parse(
            "http://127.0.0.1:4000/api/v1/connectors/clickup/webhook/1"
        )
        .is_ok());
        assert!(WebhookEndpoint::parse("ftp://example.com/hook").is_err());
        assert!(WebhookEndpoint::parse("https://").is_err());
        assert!(WebhookEndpoint::parse("https://example.com/has space").is_err());
        assert!(WebhookEndpoint::parse("").is_err());
    }
}
