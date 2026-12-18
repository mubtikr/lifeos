//! Google OAuth2 authorization-code + refresh client (TASK-205B).
//!
//! Google Calendar is a secondary connector (Doc 06 §2.4-8.2): first-party
//! email+password remains the only sign-in method, so Apple Guideline 4.8 is
//! not triggered.

use std::sync::Arc;
use std::time::Duration;

use async_trait::async_trait;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine as _;
use chrono::{DateTime, Utc};
use lifeos_application::connectors::calendar::{
    CalendarOAuth, CalendarServiceError, OAuthTokenSet,
};
use lifeos_application::connectors::{ConnectorClock, ConnectorCredentials};
use lifeos_domain::connectors::{AuthError, NetError};
use serde_json::Value;
use uuid::Uuid;

/// Default Google consent endpoint.
pub const DEFAULT_GOOGLE_AUTH_URL: &str = "https://accounts.google.com/o/oauth2/v2/auth";
/// Default Google token endpoint.
pub const DEFAULT_GOOGLE_TOKEN_URL: &str = "https://oauth2.googleapis.com/token";
/// Default Google token revocation endpoint.
pub const DEFAULT_GOOGLE_REVOKE_URL: &str = "https://oauth2.googleapis.com/revoke";
/// Default callback URL (must be registered on the Google OAuth client).
pub const DEFAULT_GOOGLE_REDIRECT_URI: &str =
    "http://localhost:8080/api/v1/connectors/google-calendar/callback";
/// Scopes requested: OpenID email (for the connected account email) plus
/// read calendar/busy + read/write LifeOS-created events.
pub const GOOGLE_CALENDAR_SCOPES: [&str; 4] = [
    "openid",
    "email",
    "https://www.googleapis.com/auth/calendar.readonly",
    "https://www.googleapis.com/auth/calendar.events",
];
const DEFAULT_TOKEN_TIMEOUT: Duration = Duration::from_secs(15);

/// Google OAuth2 client configuration.
#[derive(Debug, Clone)]
pub struct GoogleOAuthConfig {
    /// Consent screen endpoint.
    pub auth_url: String,
    /// Token exchange/refresh endpoint.
    pub token_url: String,
    /// Token revocation endpoint (disconnect flow).
    pub revoke_url: String,
    /// OAuth client id (`GOOGLE_OAUTH_CLIENT_ID`).
    pub client_id: Option<String>,
    /// OAuth client secret (`GOOGLE_OAUTH_CLIENT_SECRET`).
    pub client_secret: Option<String>,
    /// Registered redirect URI.
    pub redirect_uri: String,
    /// Requested scopes.
    pub scopes: Vec<String>,
}

impl GoogleOAuthConfig {
    /// Builds config from explicit values with the default calendar scopes.
    #[must_use]
    pub fn new(
        auth_url: impl Into<String>,
        token_url: impl Into<String>,
        client_id: Option<String>,
        client_secret: Option<String>,
        redirect_uri: impl Into<String>,
    ) -> Self {
        let token_url = token_url.into();
        let revoke_url = derive_revoke_url(&token_url);
        Self {
            auth_url: auth_url.into(),
            token_url,
            revoke_url,
            client_id: client_id.filter(|value| !value.trim().is_empty()),
            client_secret: client_secret.filter(|value| !value.trim().is_empty()),
            redirect_uri: redirect_uri.into(),
            scopes: GOOGLE_CALENDAR_SCOPES
                .iter()
                .map(|scope| (*scope).to_owned())
                .collect(),
        }
    }

    /// Resolves config from the environment:
    /// `GOOGLE_OAUTH_CLIENT_ID`, `GOOGLE_OAUTH_CLIENT_SECRET`,
    /// `GOOGLE_OAUTH_REDIRECT_URI`, `GOOGLE_OAUTH_AUTH_URL`,
    /// `GOOGLE_OAUTH_TOKEN_URL`.
    #[must_use]
    pub fn from_env() -> Self {
        let client_id = non_empty_env("GOOGLE_OAUTH_CLIENT_ID");
        let client_secret = non_empty_env("GOOGLE_OAUTH_CLIENT_SECRET");
        let redirect_uri = non_empty_env("GOOGLE_OAUTH_REDIRECT_URI")
            .unwrap_or_else(|| DEFAULT_GOOGLE_REDIRECT_URI.to_owned());
        let auth_url = non_empty_env("GOOGLE_OAUTH_AUTH_URL")
            .unwrap_or_else(|| DEFAULT_GOOGLE_AUTH_URL.to_owned());
        let token_url = non_empty_env("GOOGLE_OAUTH_TOKEN_URL")
            .unwrap_or_else(|| DEFAULT_GOOGLE_TOKEN_URL.to_owned());
        let mut config = Self::new(auth_url, token_url, client_id, client_secret, redirect_uri);
        if let Some(revoke_url) = non_empty_env("GOOGLE_OAUTH_REVOKE_URL") {
            config.revoke_url = revoke_url;
        }
        config
    }
}

/// Derives the revocation endpoint from the token endpoint (`/token` →
/// `/revoke`), falling back to Google's public revocation URL.
fn derive_revoke_url(token_url: &str) -> String {
    token_url.strip_suffix("/token").map_or_else(
        || DEFAULT_GOOGLE_REVOKE_URL.to_owned(),
        |base| format!("{base}/revoke"),
    )
}

fn non_empty_env(name: &str) -> Option<String> {
    std::env::var(name)
        .ok()
        .map(|value| value.trim().to_owned())
        .filter(|value| !value.is_empty())
}

/// Percent-encodes one query/form component (RFC 3986 unreserved set kept).
fn encode_component(value: &str) -> String {
    let mut encoded = String::with_capacity(value.len());
    for byte in value.bytes() {
        match byte {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => {
                encoded.push(char::from(byte));
            }
            _ => {
                const HEX: &[u8; 16] = b"0123456789ABCDEF";
                encoded.push('%');
                encoded.push(char::from(HEX[usize::from(byte >> 4)]));
                encoded.push(char::from(HEX[usize::from(byte & 0x0F)]));
            }
        }
    }
    encoded
}

fn token_request<'a>(
    client: &'a reqwest::Client,
    url: &'a str,
    form: &'a [(&'a str, &'a str)],
) -> reqwest::RequestBuilder {
    client
        .post(url)
        .timeout(DEFAULT_TOKEN_TIMEOUT)
        .header(
            reqwest::header::ACCEPT,
            reqwest::header::HeaderValue::from_static("application/json"),
        )
        .form(form)
}

/// Extracts the account email from the `email` claim of a Google `id_token`
/// (JWT payload, when the provider returned one).
fn email_from_id_token(body: &Value) -> Option<String> {
    let id_token = body.get("id_token").and_then(Value::as_str)?;
    let payload = id_token.split('.').nth(1)?;
    let decoded = URL_SAFE_NO_PAD.decode(payload).ok()?;
    let claims: Value = serde_json::from_slice(&decoded).ok()?;
    claims
        .get("email")
        .and_then(Value::as_str)
        .filter(|email| !email.trim().is_empty())
        .map(str::to_owned)
}

fn parse_token_set(
    body: &Value,
    now: DateTime<Utc>,
) -> Result<OAuthTokenSet, CalendarServiceError> {
    let access_token = body
        .get("access_token")
        .and_then(Value::as_str)
        .filter(|token| !token.is_empty())
        .ok_or_else(|| {
            CalendarServiceError::Net(NetError::InvalidResponse(
                "google token response is missing access_token".to_owned(),
            ))
        })?
        .to_owned();
    let expires_in = body
        .get("expires_in")
        .and_then(Value::as_i64)
        .filter(|seconds| *seconds > 0)
        .unwrap_or(3600);
    let refresh_token = body
        .get("refresh_token")
        .and_then(Value::as_str)
        .filter(|token| !token.is_empty())
        .map(str::to_owned);
    Ok(OAuthTokenSet {
        access_token,
        refresh_token,
        expires_at_unix: now.timestamp() + expires_in,
        email: email_from_id_token(body),
    })
}

async fn response_json(response: reqwest::Response) -> Result<(u16, Value), CalendarServiceError> {
    let status = response.status().as_u16();
    let text = response
        .text()
        .await
        .map_err(|error| NetError::Transport(error.to_string()))?;
    let value = if text.trim().is_empty() {
        Value::Null
    } else {
        serde_json::from_str(&text).map_err(|error| NetError::InvalidResponse(error.to_string()))?
    };
    Ok((status, value))
}

/// HTTP implementation of the Google OAuth2 port.
pub struct HttpGoogleOAuth {
    config: GoogleOAuthConfig,
    http: reqwest::Client,
    clock: Arc<dyn ConnectorClock>,
}

impl HttpGoogleOAuth {
    /// Builds the OAuth client.
    #[must_use]
    pub fn new(config: GoogleOAuthConfig, clock: Arc<dyn ConnectorClock>) -> Self {
        let http = reqwest::Client::builder()
            .connect_timeout(Duration::from_secs(5))
            .timeout(DEFAULT_TOKEN_TIMEOUT)
            .build()
            .unwrap_or_else(|_| reqwest::Client::new());
        Self {
            config,
            http,
            clock,
        }
    }

    fn client_credentials(&self) -> Result<(&str, &str), CalendarServiceError> {
        let Some(client_id) = self.config.client_id.as_deref() else {
            return Err(CalendarServiceError::ConfigMissing);
        };
        let Some(client_secret) = self.config.client_secret.as_deref() else {
            return Err(CalendarServiceError::ConfigMissing);
        };
        Ok((client_id, client_secret))
    }
}

#[async_trait]
impl CalendarOAuth for HttpGoogleOAuth {
    fn authorization_url(
        &self,
        _user_id: Uuid,
        state: &str,
    ) -> Result<String, CalendarServiceError> {
        let (client_id, _) = self.client_credentials()?;
        let scopes = self.config.scopes.join(" ");
        let query = [
            ("client_id", encode_component(client_id)),
            ("redirect_uri", encode_component(&self.config.redirect_uri)),
            ("response_type", "code".to_owned()),
            ("scope", encode_component(&scopes)),
            ("access_type", "offline".to_owned()),
            ("prompt", "consent".to_owned()),
            ("include_granted_scopes", "true".to_owned()),
            ("state", encode_component(state)),
        ]
        .iter()
        .map(|(key, value)| format!("{key}={value}"))
        .collect::<Vec<_>>()
        .join("&");
        Ok(format!(
            "{}?{query}",
            self.config.auth_url.trim_end_matches('?')
        ))
    }

    async fn exchange_code(&self, code: &str) -> Result<OAuthTokenSet, CalendarServiceError> {
        let (client_id, client_secret) = self.client_credentials()?;
        let response = token_request(
            &self.http,
            &self.config.token_url,
            &[
                ("grant_type", "authorization_code"),
                ("code", code),
                ("client_id", client_id),
                ("client_secret", client_secret),
                ("redirect_uri", self.config.redirect_uri.as_str()),
            ],
        )
        .send()
        .await
        .map_err(|error| net_error_from_reqwest(&error))?;
        let (status, body) = response_json(response).await?;
        if status != 200 {
            return Err(CalendarServiceError::OAuthExchangeFailed(format!(
                "google rejected the authorization code (HTTP {status})"
            )));
        }
        parse_token_set(&body, self.clock.now())
    }

    async fn refresh(
        &self,
        credentials: &ConnectorCredentials,
        now: DateTime<Utc>,
    ) -> Result<OAuthTokenSet, CalendarServiceError> {
        let Some(refresh_token) = credentials.refresh_token.as_deref() else {
            return Err(CalendarServiceError::Auth(AuthError::ExpiredSession));
        };
        let client_id = credentials
            .oauth_client_id
            .clone()
            .or_else(|| self.config.client_id.clone())
            .ok_or_else(|| {
                CalendarServiceError::Auth(AuthError::RefreshFailed(
                    "google oauth client credentials are not configured".to_owned(),
                ))
            })?;
        let client_secret = credentials
            .oauth_client_secret
            .clone()
            .or_else(|| self.config.client_secret.clone())
            .ok_or_else(|| {
                CalendarServiceError::Auth(AuthError::RefreshFailed(
                    "google oauth client credentials are not configured".to_owned(),
                ))
            })?;
        let response = token_request(
            &self.http,
            &self.config.token_url,
            &[
                ("grant_type", "refresh_token"),
                ("refresh_token", refresh_token),
                ("client_id", client_id.as_str()),
                ("client_secret", client_secret.as_str()),
            ],
        )
        .send()
        .await
        .map_err(|error| {
            CalendarServiceError::Auth(AuthError::RefreshFailed(
                net_error_from_reqwest(&error).to_string(),
            ))
        })?;
        let (status, body) = response_json(response).await.map_err(|error| {
            CalendarServiceError::Auth(AuthError::RefreshFailed(error.to_string()))
        })?;
        if status != 200 {
            if status == 400 || status == 401 {
                return Err(CalendarServiceError::Auth(AuthError::ExpiredSession));
            }
            return Err(CalendarServiceError::Auth(AuthError::RefreshFailed(
                format!("google rejected the token refresh (HTTP {status})"),
            )));
        }
        parse_token_set(&body, now)
    }

    async fn revoke(&self, token: &str) -> Result<(), CalendarServiceError> {
        let response = self
            .http
            .post(&self.config.revoke_url)
            .timeout(DEFAULT_TOKEN_TIMEOUT)
            .form(&[("token", token)])
            .send()
            .await
            .map_err(|error| net_error_from_reqwest(&error))?;
        if response.status().is_success() {
            Ok(())
        } else {
            Err(CalendarServiceError::OAuthExchangeFailed(format!(
                "google rejected the token revocation (HTTP {})",
                response.status().as_u16()
            )))
        }
    }
}

fn net_error_from_reqwest(error: &reqwest::Error) -> NetError {
    if error.is_timeout() {
        NetError::Timeout
    } else {
        NetError::Transport(error.to_string())
    }
}
