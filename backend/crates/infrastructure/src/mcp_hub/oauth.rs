//! OAuth 2.1 authorization-code + PKCE (S256) building blocks and token
//! client for remote MCP servers (TASK-504A; Doc 03 §4.2-9.1).
//!
//! Tokens live only in the AES-256-GCM vault; non-secret metadata (issuer,
//! endpoints, client id, scopes) lives in `mcp_servers.auth_config`.
//! Note: `auth_config` is stored in the `config` object of the JSON body of
//! each endpoint — the caller passes it verbatim.

use std::time::{SystemTime, UNIX_EPOCH};

use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine as _;
use lifeos_application::mcp_hub::ports::OAuthTokens;
use lifeos_domain::mcp_hub::McpHubError;
use reqwest::Client;
use serde::Deserialize;
use serde_json::Value;
use sha2::{Digest, Sha256};

/// Default token exchange timeout.
const OAUTH_TIMEOUT: std::time::Duration = std::time::Duration::from_secs(15);

/// One PKCE verifier + its S256 challenge (RFC 7636).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PkcePair {
    /// High-entropy code verifier (kept by the native client).
    pub verifier: String,
    /// `BASE64URL(SHA256(verifier))`.
    pub challenge: String,
}

impl PkcePair {
    /// Generates a fresh PKCE pair from OS randomness.
    ///
    /// # Errors
    ///
    /// [`McpHubError::OAuth`] when the OS RNG is unavailable.
    pub fn generate() -> Result<Self, McpHubError> {
        use aes_gcm::aead::{rand_core::RngCore, OsRng};
        let mut bytes = [0u8; 32];
        OsRng
            .try_fill_bytes(&mut bytes)
            .map_err(|_| McpHubError::OAuth("OS random generator unavailable".to_owned()))?;
        let verifier = URL_SAFE_NO_PAD.encode(bytes);
        let challenge = URL_SAFE_NO_PAD.encode(Sha256::digest(verifier.as_bytes()));
        Ok(Self {
            verifier,
            challenge,
        })
    }
}

fn field<'a>(config: &'a Value, key: &str) -> Result<&'a str, McpHubError> {
    config
        .get(key)
        .and_then(Value::as_str)
        .filter(|value| !value.trim().is_empty())
        .ok_or_else(|| McpHubError::InvalidConfig(format!("oauth2_1 auth_config requires '{key}'")))
}

/// Builds the authorization URL for the authorization-code + PKCE flow.
///
/// # Errors
///
/// [`McpHubError::InvalidConfig`] when the OAuth metadata is incomplete.
pub fn build_authorize_url(
    config: &Value,
    redirect_uri: &str,
    state: &str,
    code_challenge: &str,
) -> Result<String, McpHubError> {
    let endpoint = field(config, "authorization_endpoint")?;
    let client_id = field(config, "client_id")?;
    let mut url = reqwest::Url::parse(endpoint).map_err(|error| {
        McpHubError::InvalidConfig(format!("bad authorization_endpoint: {error}"))
    })?;
    url.query_pairs_mut()
        .append_pair("response_type", "code")
        .append_pair("client_id", client_id)
        .append_pair("redirect_uri", redirect_uri)
        .append_pair("state", state)
        .append_pair("code_challenge", code_challenge)
        .append_pair("code_challenge_method", "S256");
    if let Some(scopes) = config.get("scopes").and_then(Value::as_array) {
        let joined: Vec<String> = scopes
            .iter()
            .filter_map(Value::as_str)
            .map(ToOwned::to_owned)
            .collect();
        if !joined.is_empty() {
            url.query_pairs_mut()
                .append_pair("scope", &joined.join(" "));
        }
    }
    Ok(url.to_string())
}

#[derive(Deserialize)]
struct TokenResponse {
    access_token: String,
    #[serde(default)]
    refresh_token: Option<String>,
    #[serde(default)]
    expires_in: Option<i64>,
}

fn now_unix() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_or(0, |duration| {
            i64::try_from(duration.as_secs()).unwrap_or(i64::MAX)
        })
}

async fn post_token(
    form: &[(&str, &str)],
    config: &Value,
    trusted_local: bool,
) -> Result<OAuthTokens, McpHubError> {
    let endpoint = field(config, "token_endpoint")?;
    validate_token_endpoint(endpoint, trusted_local).await?;
    let http = Client::builder()
        .timeout(OAUTH_TIMEOUT)
        .connect_timeout(OAUTH_TIMEOUT / 2)
        // Never follow redirects: a public token endpoint must not be able to
        // redirect the backend to loopback/private metadata addresses and
        // leak the authorization code, PKCE verifier or refresh token
        // (Doc 03 §4.4-12).
        .redirect(reqwest::redirect::Policy::none())
        .build()
        .map_err(|error| McpHubError::OAuth(error.to_string()))?;
    let response = http
        .post(endpoint)
        .header("accept", "application/json")
        .form(form)
        .send()
        .await
        .map_err(|error| McpHubError::OAuth(error.to_string()))?;
    if !response.status().is_success() {
        return Err(McpHubError::OAuth(format!(
            "token endpoint returned {}",
            response.status()
        )));
    }
    let parsed: TokenResponse = response
        .json()
        .await
        .map_err(|error| McpHubError::OAuth(error.to_string()))?;
    Ok(OAuthTokens {
        access_token: parsed.access_token,
        refresh_token: parsed.refresh_token,
        expires_at_unix: parsed.expires_in.map(|seconds| now_unix() + seconds),
    })
}

/// Exchanges an authorization code (+ PKCE verifier) for tokens.
///
/// # Errors
///
/// [`McpHubError::OAuth`] on transport/token-endpoint failures or missing config.
pub async fn exchange_code(
    config: &Value,
    code: &str,
    code_verifier: &str,
    redirect_uri: &str,
    trusted_local: bool,
) -> Result<OAuthTokens, McpHubError> {
    let client_id = field(config, "client_id")?;
    let form = [
        ("grant_type", "authorization_code"),
        ("code", code),
        ("code_verifier", code_verifier),
        ("redirect_uri", redirect_uri),
        ("client_id", client_id),
    ];
    post_token(&form, config, trusted_local).await
}

/// Applies the SSRF host policy to the OAuth token endpoint before any
/// outbound POST (Doc 03 §4.4-12): a malicious `auth_config` must never make
/// the backend call loopback/private metadata addresses.
async fn validate_token_endpoint(endpoint: &str, trusted_local: bool) -> Result<(), McpHubError> {
    use lifeos_domain::mcp_hub::{validate_host_literal, validate_resolved_ips, HostPolicy};
    let policy = if trusted_local {
        HostPolicy::TrustedLocal
    } else {
        HostPolicy::Standard
    };
    let (host, port) = lifeos_domain::mcp_hub::ssrf::parse_endpoint(endpoint)?;
    validate_host_literal(&host, policy)?;
    if host.parse::<std::net::IpAddr>().is_err() && !host.eq_ignore_ascii_case("localhost") {
        let resolved: Vec<std::net::IpAddr> = tokio::net::lookup_host((host.as_str(), port))
            .await
            .map_err(|error| McpHubError::OAuth(format!("token endpoint DNS failed: {error}")))?
            .map(|address| address.ip())
            .collect();
        validate_resolved_ips(&host, &resolved, policy)?;
    }
    Ok(())
}

/// Refreshes tokens with a rotating refresh token.
///
/// # Errors
///
/// [`McpHubError::OAuth`] on transport/token-endpoint failures.
pub async fn refresh_tokens(
    config: &Value,
    refresh_token: &str,
    trusted_local: bool,
) -> Result<OAuthTokens, McpHubError> {
    let client_id = field(config, "client_id")?;
    let form = [
        ("grant_type", "refresh_token"),
        ("refresh_token", refresh_token),
        ("client_id", client_id),
    ];
    post_token(&form, config, trusted_local).await
}

/// True when the tokens expire within the next 60 seconds.
#[must_use]
pub fn needs_refresh(tokens: &OAuthTokens) -> bool {
    tokens
        .expires_at_unix
        .is_some_and(|expires_at| expires_at <= now_unix() + 60)
}
