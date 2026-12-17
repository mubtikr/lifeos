//! OAuth 2.1 client adapter over the PKCE + token building blocks.

use async_trait::async_trait;
use lifeos_application::mcp_hub::ports::{OAuth21Client, OAuthTokens};
use lifeos_domain::mcp_hub::McpHubError;
use serde_json::Value;

use super::oauth;

/// Concrete OAuth 2.1 client for MCP servers.
pub struct HttpOAuth21Client;

#[async_trait]
impl OAuth21Client for HttpOAuth21Client {
    fn generate_pkce(&self) -> Result<(String, String), McpHubError> {
        let pair = oauth::PkcePair::generate()?;
        Ok((pair.verifier, pair.challenge))
    }

    fn authorize_url(
        &self,
        auth_config: &Value,
        redirect_uri: &str,
        state: &str,
        code_challenge: &str,
    ) -> Result<String, McpHubError> {
        oauth::build_authorize_url(auth_config, redirect_uri, state, code_challenge)
    }

    async fn exchange_code(
        &self,
        auth_config: &Value,
        code: &str,
        code_verifier: &str,
        redirect_uri: &str,
        trusted_local: bool,
    ) -> Result<OAuthTokens, McpHubError> {
        oauth::exchange_code(
            auth_config,
            code,
            code_verifier,
            redirect_uri,
            trusted_local,
        )
        .await
    }
}
