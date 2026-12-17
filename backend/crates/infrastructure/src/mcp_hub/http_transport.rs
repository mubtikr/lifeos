//! Remote Streamable HTTP MCP transport on **rmcp v3.15** (Doc 03 §4.2-9;
//! TASK-504A).
//!
//! - MCP 2026-07-28 stateless lifecycle (`server/discover`) with automatic
//!   fallback to the legacy 2025-11-25 `initialize` handshake
//!   (`ClientLifecycleMode::Auto`).
//! - One fresh session per operation — the 2026-07-28 spec is stateless, so
//!   no session state leaks between polls or tool calls.
//! - SSRF guard: pre-connect DNS resolution checked against the domain
//!   block-list, plus a redirect policy that refuses cross-host redirects and
//!   blocked literal-IP targets.
//! - Per-server circuit breaker + explicit 15 s (60 s Tasks) timeouts.
//! - OAuth 2.1 tokens refresh transparently when within 60 s of expiry.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::mcp_hub::ports::{
    McpAuthMaterial, McpCredentialVault, McpToolSpec, McpTransport, ServerRef,
};
use lifeos_domain::mcp_hub::{
    redirect_policy_decision, validate_resolved_ips, HostPolicy, McpHubError,
};
use rmcp::model::{CallToolRequestParams, ClientConfig, ProtocolVersion};
use rmcp::transport::streamable_http_client::StreamableHttpClientTransportConfig;
use rmcp::transport::StreamableHttpClientTransport;
use rmcp::ClientLifecycleMode;
use rmcp::ClientServiceExt;
use serde_json::Value;

use super::circuit_breaker::McpCircuitBreaker;
use super::config::McpHubSettings;
use super::oauth::{needs_refresh, refresh_tokens};

/// Doc 03 §4.3-3: a tool is auto-executable only when `readOnlyHint: true` and
/// not `destructiveHint: true`; a missing annotation is a write tool.
pub(crate) fn tool_is_read_only(annotations: Option<&rmcp::model::ToolAnnotations>) -> bool {
    let Some(annotations) = annotations else {
        return false;
    };
    annotations.read_only_hint == Some(true) && annotations.destructive_hint != Some(true)
}

/// rmcp-based remote Streamable HTTP transport.
pub struct RmcpHttpTransport {
    settings: McpHubSettings,
    vault: Arc<dyn McpCredentialVault>,
    breakers: Mutex<HashMap<uuid::Uuid, Arc<McpCircuitBreaker>>>,
}

impl RmcpHttpTransport {
    /// Builds the transport with the resolved timeout settings and vault
    /// (vault is used only to persist refreshed OAuth tokens).
    #[must_use]
    pub fn new(settings: McpHubSettings, vault: Arc<dyn McpCredentialVault>) -> Self {
        Self {
            settings,
            vault,
            breakers: Mutex::new(HashMap::new()),
        }
    }

    fn breaker(&self, server_id: uuid::Uuid) -> Arc<McpCircuitBreaker> {
        let mut breakers = self
            .breakers
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        Arc::clone(
            breakers
                .entry(server_id)
                .or_insert_with(|| Arc::new(McpCircuitBreaker::standard())),
        )
    }

    /// Pure breaker accessor for tests.
    #[must_use]
    pub fn breaker_for_test(&self, server_id: uuid::Uuid) -> Arc<McpCircuitBreaker> {
        self.breaker(server_id)
    }

    async fn prepare_auth(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
    ) -> Result<Option<McpAuthMaterial>, McpHubError> {
        let Some(material) = auth else {
            return Ok(None);
        };
        let Some(tokens) = material.oauth.as_ref() else {
            return Ok(Some(material.clone()));
        };
        let Some(config) = server.auth_config.as_ref() else {
            return Ok(Some(material.clone()));
        };
        if !needs_refresh(tokens) {
            return Ok(Some(material.clone()));
        }
        let Some(refresh_token) = tokens.refresh_token.as_deref() else {
            return Ok(Some(material.clone()));
        };
        let refreshed = refresh_tokens(config, refresh_token, server.trusted_local).await?;
        let mut updated = material.clone();
        updated.oauth = Some(lifeos_application::mcp_hub::ports::OAuthTokens {
            refresh_token: refreshed
                .refresh_token
                .clone()
                .or_else(|| tokens.refresh_token.clone()),
            ..refreshed
        });
        if let Err(error) = self.vault.store(server.user_id, server.id, &updated).await {
            tracing::warn!(%error, "failed to persist refreshed MCP OAuth tokens");
        }
        Ok(Some(updated))
    }

    /// Validates the endpoint (parse + DNS resolution) against the SSRF policy.
    async fn validate_endpoint(&self, server: &ServerRef) -> Result<(String, u16), McpHubError> {
        let endpoint = server
            .endpoint_or_cmd
            .as_deref()
            .ok_or_else(|| McpHubError::InvalidConfig("server has no endpoint".to_owned()))?;
        let (host, port) = lifeos_domain::mcp_hub::ssrf::parse_endpoint(endpoint)?;
        let policy = if server.trusted_local {
            HostPolicy::TrustedLocal
        } else {
            HostPolicy::Standard
        };
        lifeos_domain::mcp_hub::validate_host_literal(&host, policy)?;
        if host.parse::<std::net::IpAddr>().is_err() && !host.eq_ignore_ascii_case("localhost") {
            let resolved: Vec<std::net::IpAddr> = tokio::net::lookup_host((host.as_str(), port))
                .await
                .map_err(|error| McpHubError::Transport(format!("endpoint DNS failed: {error}")))?
                .map(|address| address.ip())
                .collect();
            validate_resolved_ips(&host, &resolved, policy)?;
        }
        Ok((host, port))
    }

    fn build_http_client(
        &self,
        host: &str,
        policy: HostPolicy,
    ) -> Result<reqwest_rmcp::Client, McpHubError> {
        let original_host = host.to_owned();
        let timeout = Duration::from_secs(self.settings.tasks_timeout_secs);
        reqwest_rmcp::Client::builder()
            .connect_timeout(Duration::from_secs(5))
            .timeout(timeout)
            .redirect(reqwest_rmcp::redirect::Policy::custom(move |attempt| {
                if attempt.previous().len() >= 3 {
                    return attempt.stop();
                }
                let next_host = attempt.url().host_str().unwrap_or_default();
                if redirect_policy_decision(&original_host, next_host, policy) {
                    attempt.follow()
                } else {
                    // Cross-host or blocked-target redirects are never followed
                    // (Doc 03 §4.4-12), so auth headers cannot leak elsewhere.
                    attempt.stop()
                }
            }))
            .build()
            .map_err(|error| McpHubError::Transport(error.to_string()))
    }

    fn transport_config(
        endpoint: &str,
        auth: Option<&McpAuthMaterial>,
        timeout: Duration,
    ) -> Result<StreamableHttpClientTransportConfig, McpHubError> {
        let mut config = StreamableHttpClientTransportConfig::with_uri(endpoint)
            .control_request_timeout(timeout);
        if let Some(material) = auth {
            if let Some(token) = material.active_bearer() {
                config = config.auth_header(token.to_owned());
            }
            if !material.headers.is_empty() {
                let mut headers = HashMap::new();
                for (name, value) in &material.headers {
                    let header_name =
                        http::HeaderName::from_bytes(name.as_bytes()).map_err(|_| {
                            McpHubError::InvalidConfig(format!("invalid header name '{name}'"))
                        })?;
                    let header_value = http::HeaderValue::from_str(value).map_err(|_| {
                        McpHubError::InvalidConfig(format!("invalid header value for '{name}'"))
                    })?;
                    headers.insert(header_name, header_value);
                }
                config = config.custom_headers(headers);
            }
        }
        Ok(config)
    }

    async fn with_session<F, T>(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
        timeout: Duration,
        operation: F,
    ) -> Result<T, McpHubError>
    where
        F: AsyncFnOnce(
            &rmcp::service::RunningService<rmcp::RoleClient, ClientConfig>,
        ) -> Result<T, McpHubError>,
    {
        let endpoint = server
            .endpoint_or_cmd
            .as_deref()
            .ok_or_else(|| McpHubError::InvalidConfig("server has no endpoint".to_owned()))?;
        let (host, _port) = self.validate_endpoint(server).await?;
        let policy = if server.trusted_local {
            HostPolicy::TrustedLocal
        } else {
            HostPolicy::Standard
        };
        let prepared_auth = self.prepare_auth(server, auth).await?;
        let http = self.build_http_client(&host, policy)?;
        let config = Self::transport_config(endpoint, prepared_auth.as_ref(), timeout)?;
        let transport = StreamableHttpClientTransport::with_client(http, config);
        let lifecycle = ClientLifecycleMode::Auto {
            preferred_versions: vec![ProtocolVersion::V_2026_07_28],
            legacy_version: Some(ProtocolVersion::V_2025_11_25),
        };
        let client = tokio::time::timeout(
            timeout,
            ClientConfig::default().serve_with_lifecycle(transport, lifecycle),
        )
        .await
        .map_err(|_| McpHubError::Transport("MCP session timed out".to_owned()))?
        .map_err(|error| McpHubError::Transport(error.to_string()))?;
        let result = match tokio::time::timeout(timeout, operation(&client)).await {
            Ok(inner) => inner,
            Err(_) => Err(McpHubError::Transport("MCP request timed out".to_owned())),
        };
        let _ = client.cancel().await;
        result
    }

    /// Opens an opt-in `subscriptions/listen` stream and sends `()` on
    /// `changes` for every `toolsListChanged`/`resourcesListChanged`
    /// notification; returns when the stream closes or fails.
    ///
    /// # Errors
    ///
    /// Transport/protocol failures.
    pub async fn listen_tools_changed(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
        timeout: Duration,
        changes: tokio::sync::mpsc::Sender<()>,
    ) -> Result<(), McpHubError> {
        use rmcp::model::{ServerNotification, SubscriptionFilter};
        let endpoint = server
            .endpoint_or_cmd
            .as_deref()
            .ok_or_else(|| McpHubError::InvalidConfig("server has no endpoint".to_owned()))?;
        let (host, _port) = self.validate_endpoint(server).await?;
        let policy = if server.trusted_local {
            HostPolicy::TrustedLocal
        } else {
            HostPolicy::Standard
        };
        let prepared_auth = self.prepare_auth(server, auth).await?;
        let http = self.build_http_client(&host, policy)?;
        let config = Self::transport_config(endpoint, prepared_auth.as_ref(), timeout)?;
        let transport = StreamableHttpClientTransport::with_client(http, config);
        let lifecycle = ClientLifecycleMode::Auto {
            preferred_versions: vec![ProtocolVersion::V_2026_07_28],
            legacy_version: Some(ProtocolVersion::V_2025_11_25),
        };
        let client = ClientConfig::default()
            .serve_with_lifecycle(transport, lifecycle)
            .await
            .map_err(|error| McpHubError::Transport(error.to_string()))?;
        let filter = SubscriptionFilter::builder()
            .tools_list_changed()
            .resources_list_changed()
            .build();
        let result = match client.listen(filter).await {
            Ok(mut subscription) => {
                let mut outcome = Ok(());
                loop {
                    match subscription.next().await {
                        Ok(Some(
                            ServerNotification::ToolListChangedNotification(_)
                            | ServerNotification::ResourceListChangedNotification(_),
                        )) => {
                            if changes.try_send(()).is_err() {
                                // Receiver gone — the manager stopped the listener.
                                break;
                            }
                        }
                        Ok(Some(_)) => {}
                        Ok(None) => break,
                        Err(error) => {
                            outcome = Err(McpHubError::Transport(error.to_string()));
                            break;
                        }
                    }
                }
                outcome
            }
            Err(error) => Err(McpHubError::Transport(error.to_string())),
        };
        let _ = client.cancel().await;
        result
    }

    async fn list_tools_inner(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
        timeout: Duration,
    ) -> Result<Vec<McpToolSpec>, McpHubError> {
        self.with_session(server, auth, timeout, async |client| {
            let page = client
                .list_tools(None)
                .await
                .map_err(|error| McpHubError::Transport(error.to_string()))?;
            Ok(page
                .tools
                .into_iter()
                .map(|tool| McpToolSpec {
                    name: tool.name.to_string(),
                    description: tool
                        .description
                        .map(|description| description.to_string())
                        .unwrap_or_default(),
                    input_schema: Value::Object((*tool.input_schema).clone()),
                    read_only_hint: tool_is_read_only(tool.annotations.as_ref()),
                })
                .collect())
        })
        .await
    }

    async fn call_tool_inner(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
        tool: &str,
        arguments: &Value,
        timeout: Duration,
    ) -> Result<Value, McpHubError> {
        let object = arguments
            .as_object()
            .cloned()
            .unwrap_or_else(serde_json::Map::new);
        let params = CallToolRequestParams::new(tool.to_owned()).with_arguments(object);
        self.with_session(server, auth, timeout, async |client| {
            let result = client
                .call_tool(params)
                .await
                .map_err(|error| McpHubError::Transport(error.to_string()))?;
            if result.is_error == Some(true) {
                return Err(McpHubError::Transport(format!(
                    "tool '{tool}' returned an error result"
                )));
            }
            if let Some(structured) = result.structured_content.clone() {
                return Ok(structured);
            }
            serde_json::to_value(&result).map_err(|error| McpHubError::Transport(error.to_string()))
        })
        .await
    }
}

#[async_trait]
impl McpTransport for RmcpHttpTransport {
    async fn list_tools(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
    ) -> Result<Vec<McpToolSpec>, McpHubError> {
        let breaker = self.breaker(server.id);
        breaker
            .allow()
            .map_err(|retry_after_secs| McpHubError::CircuitOpen { retry_after_secs })?;
        let timeout = Duration::from_secs(self.settings.tool_timeout_secs);
        let result = self.list_tools_inner(server, auth, timeout).await;
        breaker.record(result.is_ok());
        result
    }

    async fn call_tool(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
        tool: &str,
        arguments: &Value,
    ) -> Result<Value, McpHubError> {
        let breaker = self.breaker(server.id);
        breaker
            .allow()
            .map_err(|retry_after_secs| McpHubError::CircuitOpen { retry_after_secs })?;
        let timeout = Duration::from_secs(self.settings.tool_timeout_secs);
        let result = self
            .call_tool_inner(server, auth, tool, arguments, timeout)
            .await;
        breaker.record(result.is_ok());
        result
    }
}
