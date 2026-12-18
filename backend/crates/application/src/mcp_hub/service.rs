//! `McpHubService`: server registration, tool discovery/indexing, the AC-2
//! write-tool approval gate, scheduled Goal Metric Polling and mac-stdio
//! manifest indexing (TASK-504A; Doc 03 §4).

use std::sync::Arc;

use chrono::{Duration, Utc};
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use lifeos_domain::mcp_hub::{
    extract_decimal, validate_host_literal, HostPolicy, McpHubError, PendingApproval,
};
use rust_decimal::Decimal;
use serde_json::Value;
use tracing::{info, warn};
use uuid::Uuid;

use super::ports::{
    ApprovalNotifier, ApprovalStore, GoalBinding, GoalBindingStore, GoalMetricState, HabitVerifier,
    IndexedTool, MacServerManifest, MacStdioTunnel, McpAuthMaterial, McpCredentialVault,
    McpEventPublisher, McpServerStore, McpToolSpec, McpTransport, MetricSnapshotRecord,
    MetricStore, NewBinding, NewServer, OAuth21Client, ServerRef, ToolEmbedder, ToolIndexStore,
    TransportKind,
};

/// Runtime tuning for the MCP hub.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct McpHubConfig {
    /// Per-tool call timeout (Doc 03 §4.4-13: 15 s default).
    pub tool_timeout_secs: u64,
    /// Pending approval TTL in hours.
    pub approval_ttl_hours: i64,
    /// Top-K semantic tool matches injected by the router.
    pub embed_top_k: i64,
}

impl Default for McpHubConfig {
    fn default() -> Self {
        Self {
            tool_timeout_secs: 15,
            approval_ttl_hours: 24,
            embed_top_k: 5,
        }
    }
}

/// Result of an MCP tool invocation.
#[derive(Debug, Clone, PartialEq)]
pub enum InvokeOutcome {
    /// Read-only tool executed; the result is returned.
    Executed(Value),
    /// Write tool (`readOnlyHint: false`): execution halted, Level 1 Approval
    /// Card emitted, waiting for the user's confirmation (AC 2).
    ApprovalRequired {
        /// Pending approval id used to confirm/deny.
        approval_id: Uuid,
        /// Structured card rendered in Future Self / returned to the caller.
        card: Box<CoachCard>,
    },
}

/// Read-only live progress view of one bound goal.
#[derive(Debug, Clone, PartialEq)]
pub struct GoalProgress {
    /// The binding row.
    pub binding: GoalBinding,
    /// Owning server display name.
    pub server_name: String,
    /// Owning server transport kind.
    pub server_transport: TransportKind,
    /// Latest metric value.
    pub metric_current: Option<Decimal>,
    /// Goal target metric value.
    pub metric_target: Option<Decimal>,
    /// Most recent snapshots in ascending time order.
    pub snapshots: Vec<MetricSnapshotRecord>,
    /// Bottleneck diagnostic code (`no_data`, `awaiting_poll`, `target_reached`,
    /// `regressing`, `stalled`, `building`, `on_track`).
    pub diagnostic: String,
    /// Change over the last 7 days when at least two snapshots exist.
    pub delta_7d: Option<Decimal>,
    /// Whole days since the last successful poll.
    pub days_since_last_poll: Option<i64>,
}

/// Server registration command (from the HTTP edge).
#[derive(Debug, Clone)]
pub struct RegisterServerCommand {
    /// Display name.
    pub name: String,
    /// Transport kind.
    pub transport: TransportKind,
    /// Remote URL or informational command.
    pub endpoint_or_cmd: Option<String>,
    /// Non-secret OAuth 2.1 metadata.
    pub auth_config: Option<Value>,
    /// Opt-in per-server subscriptions/listen.
    pub subscriptions_enabled: bool,
    /// Allow private/loopback endpoints (Doc 03 §4.4-12 opt-in).
    pub trusted_local: bool,
    /// Optional credential material stored encrypted in the vault.
    pub auth: Option<McpAuthMaterial>,
}

/// All ports consumed by [`McpHubService`].
pub struct McpHubPorts {
    /// Server registry store.
    pub servers: Arc<dyn McpServerStore>,
    /// Encrypted credential vault.
    pub credentials: Arc<dyn McpCredentialVault>,
    /// Remote Streamable HTTP transport.
    pub http: Arc<dyn McpTransport>,
    /// Backend half of the macOS stdio tunnel.
    pub mac: Arc<dyn MacStdioTunnel>,
    /// Tool-description embedder.
    pub embedder: Arc<dyn ToolEmbedder>,
    /// Tool cache store.
    pub tools: Arc<dyn ToolIndexStore>,
    /// Goal bindings store.
    pub bindings: Arc<dyn GoalBindingStore>,
    /// Metric snapshots + goal metric store.
    pub metrics: Arc<dyn MetricStore>,
    /// Approval store.
    pub approvals: Arc<dyn ApprovalStore>,
    /// Domain event publisher.
    pub events: Arc<dyn McpEventPublisher>,
    /// Approval card notifier.
    pub notifier: Arc<dyn ApprovalNotifier>,
    /// Habit auto-verification writer.
    pub habits: Arc<dyn HabitVerifier>,
    /// OAuth 2.1 PKCE client (authorize URL + code exchange).
    pub oauth: Arc<dyn OAuth21Client>,
    /// Runtime tuning.
    pub config: McpHubConfig,
}

/// Use-case service for the Universal MCP Client Hub.
pub struct McpHubService {
    ports: McpHubPorts,
}

impl McpHubService {
    /// Builds the service from its ports.
    #[must_use]
    pub const fn new(ports: McpHubPorts) -> Self {
        Self { ports }
    }

    /// Registers one remote or mac-stdio MCP server for `user_id`.
    ///
    /// # Errors
    ///
    /// [`McpHubError::InvalidConfig`] for malformed payloads,
    /// [`McpHubError::SsrfBlocked`] for literal blocked hosts, or store failures.
    pub async fn register_server(
        &self,
        user_id: Uuid,
        command: RegisterServerCommand,
    ) -> Result<ServerRef, McpHubError> {
        let name = command.name.trim();
        if name.is_empty() {
            return Err(McpHubError::InvalidConfig(
                "server name is required".to_owned(),
            ));
        }
        let endpoint = command
            .endpoint_or_cmd
            .as_deref()
            .map(str::trim)
            .filter(|value| !value.is_empty())
            .map(ToOwned::to_owned);
        if command.transport == TransportKind::StreamableHttp {
            let Some(endpoint) = endpoint.as_deref() else {
                return Err(McpHubError::InvalidConfig(
                    "streamable_http servers require an endpoint URL".to_owned(),
                ));
            };
            let (host, _port) = lifeos_domain::mcp_hub::ssrf::parse_endpoint(endpoint)?;
            let policy = if command.trusted_local {
                HostPolicy::TrustedLocal
            } else {
                HostPolicy::Standard
            };
            validate_host_literal(&host, policy)?;
        }
        if let Some(config) = &command.auth_config {
            validate_auth_config(config)?;
        }
        let server = self
            .ports
            .servers
            .insert(
                user_id,
                NewServer {
                    name: name.to_owned(),
                    transport: command.transport,
                    endpoint_or_cmd: endpoint,
                    auth_config: command.auth_config,
                    subscriptions_enabled: command.subscriptions_enabled,
                    trusted_local: command.trusted_local,
                },
            )
            .await?;
        if let Some(auth) = &command.auth {
            self.ports
                .credentials
                .store(user_id, server.id, auth)
                .await?;
        }
        Ok(server)
    }

    /// Lists this tenant's registered MCP servers.
    ///
    /// # Errors
    ///
    /// Store failures.
    pub async fn list_servers(&self, user_id: Uuid) -> Result<Vec<ServerRef>, McpHubError> {
        self.ports.servers.list(user_id).await
    }

    /// Deletes one server and its stored credentials.
    ///
    /// # Errors
    ///
    /// Store failures.
    pub async fn delete_server(&self, user_id: Uuid, server_id: Uuid) -> Result<bool, McpHubError> {
        let deleted = self.ports.servers.delete(user_id, server_id).await?;
        if deleted {
            self.ports.credentials.delete(user_id, server_id).await?;
        }
        Ok(deleted)
    }

    /// Connects to a server, lists its tools and indexes them into
    /// `mcp_tools_cache` with 1024-dim embeddings.
    ///
    /// # Errors
    ///
    /// [`McpHubError::ServerNotFound`] or transport/embedding/store failures.
    pub async fn discover_tools(
        &self,
        user_id: Uuid,
        server_id: Uuid,
    ) -> Result<usize, McpHubError> {
        let server = self.require_server(user_id, server_id).await?;
        let specs = match server.transport {
            TransportKind::StreamableHttp => {
                let auth = self.ports.credentials.load(user_id, server.id).await?;
                self.ports.http.list_tools(&server, auth.as_ref()).await?
            }
            TransportKind::MacStdio => {
                self.ports
                    .mac
                    .list_tools(user_id, &server, self.ports.config.tool_timeout_secs)
                    .await?
            }
        };
        self.index_tools(user_id, server.id, &specs).await?;
        Ok(specs.len())
    }

    /// Lists the cached tools of one server.
    ///
    /// # Errors
    ///
    /// Store failures.
    pub async fn cached_tools(
        &self,
        user_id: Uuid,
        server_id: Uuid,
    ) -> Result<Vec<super::ports::CachedTool>, McpHubError> {
        self.require_server(user_id, server_id).await?;
        self.ports.tools.list(user_id, server_id).await
    }

    /// Indexes the manifest announced by the macOS companion on WS connect.
    ///
    /// # Errors
    ///
    /// Embedding/store failures.
    pub async fn index_mac_manifest(
        &self,
        user_id: Uuid,
        manifest: &[MacServerManifest],
    ) -> Result<usize, McpHubError> {
        let mut total = 0usize;
        for entry in manifest {
            let name = entry.name.trim();
            if name.is_empty() {
                continue;
            }
            let server = match self.ports.servers.find_by_name(user_id, name).await? {
                Some(existing) if existing.transport != TransportKind::MacStdio => {
                    // A companion must never poison a remote server's tool cache
                    // by announcing the same name.
                    warn!(
                        server = %existing.name,
                        "ignoring mac stdio manifest for a non-mac-stdio server name"
                    );
                    continue;
                }
                Some(existing) => existing,
                None => {
                    self.ports
                        .servers
                        .insert(
                            user_id,
                            NewServer {
                                name: name.to_owned(),
                                transport: TransportKind::MacStdio,
                                endpoint_or_cmd: None,
                                auth_config: None,
                                subscriptions_enabled: false,
                                trusted_local: true,
                            },
                        )
                        .await?
                }
            };
            self.index_tools(user_id, server.id, &entry.tools).await?;
            total += entry.tools.len();
        }
        Ok(total)
    }

    /// Invokes a cached tool. Read-only tools execute immediately; write tools
    /// (`readOnlyHint: false`) **halt before any transport call**, persist a
    /// pending approval and emit the Level 1 Approval Card (AC 2, Doc 04 §3.3-30).
    ///
    /// # Errors
    ///
    /// Server/tool not found or transport/store failures.
    pub async fn invoke_tool(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tool_name: &str,
        arguments: Value,
    ) -> Result<InvokeOutcome, McpHubError> {
        let server = self.require_server(user_id, server_id).await?;
        let tool = self
            .ports
            .tools
            .find(user_id, server_id, tool_name)
            .await?
            .ok_or_else(|| McpHubError::ToolNotFound {
                server: server.name.clone(),
                tool: tool_name.to_owned(),
            })?;
        if tool.read_only_hint {
            let result = self
                .execute_tool(&server, &tool.tool_name, &arguments)
                .await?;
            return Ok(InvokeOutcome::Executed(result));
        }
        let expires_at = Utc::now() + Duration::hours(self.ports.config.approval_ttl_hours.max(1));
        let record = self
            .ports
            .approvals
            .create(user_id, server_id, &tool.tool_name, &arguments, expires_at)
            .await?;
        let pending = PendingApproval {
            id: record.id,
            server: record.server_name.clone(),
            tool: record.tool_name.clone(),
            arguments: arguments.clone(),
        };
        let card = pending.to_card();
        if let Err(error) = self
            .ports
            .notifier
            .approval_requested(user_id, &pending)
            .await
        {
            warn!(%error, "failed to push MCP approval card to live sockets");
        }
        Ok(InvokeOutcome::ApprovalRequired {
            approval_id: record.id,
            card: Box::new(card),
        })
    }

    /// Confirms a pending approval and executes the write tool exactly once.
    ///
    /// # Errors
    ///
    /// [`McpHubError::ApprovalNotFound`], [`McpHubError::ApprovalNotPending`]
    /// (denied/expired/already confirmed) or transport failures.
    pub async fn confirm_approval(
        &self,
        user_id: Uuid,
        approval_id: Uuid,
    ) -> Result<Value, McpHubError> {
        let record = self
            .ports
            .approvals
            .get(user_id, approval_id)
            .await?
            .ok_or(McpHubError::ApprovalNotFound)?;
        if record.status != lifeos_domain::mcp_hub::ApprovalStatus::Pending {
            return Err(McpHubError::ApprovalNotPending {
                status: record.status.as_str().to_owned(),
            });
        }
        if Utc::now() > record.expires_at {
            let _ = self
                .ports
                .approvals
                .decide(
                    user_id,
                    approval_id,
                    lifeos_domain::mcp_hub::ApprovalStatus::Expired,
                )
                .await?;
            return Err(McpHubError::ApprovalNotPending {
                status: "expired".to_owned(),
            });
        }
        let decided = self
            .ports
            .approvals
            .decide(
                user_id,
                approval_id,
                lifeos_domain::mcp_hub::ApprovalStatus::Confirmed,
            )
            .await?
            .ok_or_else(|| McpHubError::ApprovalNotPending {
                status: "decided".to_owned(),
            })?;
        let server = self.require_server(user_id, decided.server_id).await?;
        self.execute_tool(&server, &decided.tool_name, &decided.arguments)
            .await
    }

    /// Denies a pending approval (the tool never executes).
    ///
    /// # Errors
    ///
    /// [`McpHubError::ApprovalNotFound`], [`McpHubError::ApprovalNotPending`].
    pub async fn deny_approval(&self, user_id: Uuid, approval_id: Uuid) -> Result<(), McpHubError> {
        let record = self
            .ports
            .approvals
            .get(user_id, approval_id)
            .await?
            .ok_or(McpHubError::ApprovalNotFound)?;
        if record.status != lifeos_domain::mcp_hub::ApprovalStatus::Pending {
            return Err(McpHubError::ApprovalNotPending {
                status: record.status.as_str().to_owned(),
            });
        }
        self.ports
            .approvals
            .decide(
                user_id,
                approval_id,
                lifeos_domain::mcp_hub::ApprovalStatus::Denied,
            )
            .await?
            .ok_or_else(|| McpHubError::ApprovalNotPending {
                status: "decided".to_owned(),
            })?;
        Ok(())
    }

    /// Lists pending approvals for this tenant.
    ///
    /// # Errors
    ///
    /// Store failures.
    pub async fn pending_approvals(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<super::ports::ApprovalRecord>, McpHubError> {
        self.ports.approvals.list_pending(user_id).await
    }

    /// Starts the OAuth 2.1 authorization-code + PKCE flow for a server: returns
    /// `(authorize_url, code_verifier, state)` (the native client keeps the
    /// verifier and calls [`Self::oauth_exchange`] with the callback code).
    ///
    /// # Errors
    ///
    /// [`McpHubError::ServerNotFound`] or [`McpHubError::InvalidConfig`] when
    /// the server has no `oauth2_1` `auth_config`.
    pub async fn oauth_start(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        redirect_uri: &str,
    ) -> Result<(String, String, String), McpHubError> {
        let server = self.require_server(user_id, server_id).await?;
        let config = server
            .auth_config
            .as_ref()
            .ok_or_else(|| McpHubError::InvalidConfig("server has no auth_config".to_owned()))?;
        if config.get("mode").and_then(Value::as_str) != Some("oauth2_1") {
            return Err(McpHubError::InvalidConfig(
                "server auth mode is not oauth2_1".to_owned(),
            ));
        }
        let (verifier, challenge) = self.ports.oauth.generate_pkce()?;
        let state = Uuid::new_v4().to_string();
        let url = self
            .ports
            .oauth
            .authorize_url(config, redirect_uri, &state, &challenge)?;
        Ok((url, verifier, state))
    }

    /// Completes the OAuth 2.1 flow: exchanges the code, stores the encrypted
    /// tokens in the vault and returns the token expiry (unix seconds).
    ///
    /// # Errors
    ///
    /// [`McpHubError::ServerNotFound`], [`McpHubError::InvalidConfig`] or
    /// [`McpHubError::OAuth`].
    pub async fn oauth_exchange(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        code: &str,
        code_verifier: &str,
        redirect_uri: &str,
    ) -> Result<Option<i64>, McpHubError> {
        let server = self.require_server(user_id, server_id).await?;
        let config = server
            .auth_config
            .as_ref()
            .ok_or_else(|| McpHubError::InvalidConfig("server has no auth_config".to_owned()))?;
        let tokens = self
            .ports
            .oauth
            .exchange_code(
                config,
                code,
                code_verifier,
                redirect_uri,
                server.trusted_local,
            )
            .await?;
        let mut material = self
            .ports
            .credentials
            .load(user_id, server_id)
            .await?
            .unwrap_or_default();
        let expires_at = tokens.expires_at_unix;
        material.oauth = Some(tokens);
        self.ports
            .credentials
            .store(user_id, server_id, &material)
            .await?;
        Ok(expires_at)
    }

    /// Creates one Goal metric binding.
    ///
    /// # Errors
    ///
    /// [`McpHubError::InvalidConfig`] or store failures (goal/server tenancy).
    pub async fn create_binding(
        &self,
        user_id: Uuid,
        binding: NewBinding,
    ) -> Result<GoalBinding, McpHubError> {
        if binding.metric_tool.trim().is_empty() {
            return Err(McpHubError::InvalidConfig(
                "metric_tool is required".to_owned(),
            ));
        }
        if let Some(interval) = binding.poll_interval_min {
            if interval < 1 {
                return Err(McpHubError::InvalidConfig(
                    "poll_interval_min must be at least 1 minute".to_owned(),
                ));
            }
        }
        let _ = self.require_server(user_id, binding.server_id).await?;
        // A scheduled poll must never execute a write tool silently: the bound
        // metric tool has to be a cached read-only tool of this server (AC 2,
        // Doc 03 §4.3-3).
        let metric_tool = self
            .ports
            .tools
            .find(user_id, binding.server_id, binding.metric_tool.trim())
            .await?
            .ok_or_else(|| {
                McpHubError::InvalidConfig(
                    "metric_tool must be a cached tool of this server".to_owned(),
                )
            })?;
        if !metric_tool.read_only_hint {
            return Err(McpHubError::InvalidConfig(
                "metric_tool must be read-only (readOnlyHint: true)".to_owned(),
            ));
        }
        self.ports.bindings.insert(user_id, binding).await
    }

    /// Deletes one binding.
    ///
    /// # Errors
    ///
    /// Store failures.
    pub async fn delete_binding(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
    ) -> Result<bool, McpHubError> {
        self.ports.bindings.delete(user_id, binding_id).await
    }

    /// Lists this tenant's bindings.
    ///
    /// # Errors
    ///
    /// Store failures.
    pub async fn list_bindings(&self, user_id: Uuid) -> Result<Vec<GoalBinding>, McpHubError> {
        self.ports.bindings.list(user_id).await
    }

    /// Toggles opt-in `subscriptions/listen` for one server.
    ///
    /// # Errors
    ///
    /// [`McpHubError::ServerNotFound`] or store failures.
    pub async fn set_subscriptions(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        enabled: bool,
    ) -> Result<ServerRef, McpHubError> {
        self.ports
            .servers
            .set_subscriptions(user_id, server_id, enabled)
            .await?
            .ok_or(McpHubError::ServerNotFound)
    }

    /// Returns the live progress view of one bound goal (progress ring,
    /// historical snapshots and the System 2 bottleneck diagnostic).
    ///
    /// # Errors
    ///
    /// [`McpHubError::BindingNotFound`], [`McpHubError::ServerNotFound`] or
    /// store failures.
    pub async fn goal_progress(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
    ) -> Result<GoalProgress, McpHubError> {
        let binding = self
            .ports
            .bindings
            .get(user_id, binding_id)
            .await?
            .ok_or(McpHubError::BindingNotFound)?;
        let server = self.require_server(user_id, binding.server_id).await?;
        let goal_metrics = self
            .ports
            .metrics
            .goal_metrics(user_id, binding.goal_id)
            .await?
            .unwrap_or(GoalMetricState {
                metric_current: None,
                metric_target: None,
            });
        let snapshots = self
            .ports
            .metrics
            .list_snapshots(user_id, binding.id, 30)
            .await?;
        let latest = snapshots.last().map(|snapshot| snapshot.value);
        let metric_current = latest.or(goal_metrics.metric_current);
        let now = Utc::now();
        let days_since_last_poll = snapshots
            .last()
            .map(|snapshot| (now - snapshot.recorded_at).num_days().max(0));
        let delta_7d = if snapshots.len() >= 2 {
            let latest_snapshot = snapshots[snapshots.len() - 1].value;
            let cutoff = now - Duration::days(7);
            let baseline = snapshots
                .iter()
                .rev()
                .skip(1)
                .find(|snapshot| snapshot.recorded_at <= cutoff)
                .unwrap_or(&snapshots[0]);
            Some(latest_snapshot - baseline.value)
        } else {
            None
        };
        let diagnostic = progress_diagnostic(
            goal_metrics.metric_target,
            metric_current,
            &snapshots,
            days_since_last_poll,
        );
        Ok(GoalProgress {
            binding,
            server_name: server.name,
            server_transport: server.transport,
            metric_current,
            metric_target: goal_metrics.metric_target,
            snapshots,
            diagnostic: diagnostic.to_owned(),
            delta_7d,
            days_since_last_poll,
        })
    }

    /// All due `(user_id, binding_id)` pairs (used by the apalis scheduler tick).
    ///
    /// # Errors
    ///
    /// Store failures.
    pub async fn due_binding_jobs(&self) -> Result<Vec<(Uuid, Uuid)>, McpHubError> {
        Ok(self
            .ports
            .bindings
            .due_bindings(Utc::now())
            .await?
            .into_iter()
            .map(|binding| (binding.user_id, binding.id))
            .collect())
    }

    /// Polls one binding, extracts its metric, records the snapshot + goal
    /// update atomically, emits `mcp.metric_updated` and (optionally) verifies
    /// the bound habit. A mac-stdio server whose companion is offline degrades
    /// gracefully to the last cached snapshot (Doc 03 §4.4-13).
    ///
    /// # Errors
    ///
    /// Transport failures (remote), extraction failures or store failures.
    /// Returns `Ok(None)` when the binding is gone or the companion is offline.
    pub async fn poll_binding(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
    ) -> Result<Option<Decimal>, McpHubError> {
        let Some(binding) = self.ports.bindings.get(user_id, binding_id).await? else {
            return Ok(None);
        };
        let Some(server) = self.ports.servers.get(user_id, binding.server_id).await? else {
            return Ok(None);
        };
        // Defence in depth for AC 2: even if a binding predates the creation
        // check (or the tool's annotation changed), a scheduled poll refuses
        // to execute anything that is not cached as read-only.
        let metric_tool = self
            .ports
            .tools
            .find(user_id, binding.server_id, binding.metric_tool.trim())
            .await?
            .ok_or_else(|| McpHubError::ToolNotFound {
                server: server.name.clone(),
                tool: binding.metric_tool.clone(),
            })?;
        if !metric_tool.read_only_hint {
            return Err(McpHubError::InvalidConfig(
                "scheduled poll refuses a non-read-only metric tool".to_owned(),
            ));
        }
        let arguments = serde_json::json!({});
        let result = match self
            .execute_tool(&server, &binding.metric_tool, &arguments)
            .await
        {
            Ok(value) => value,
            Err(McpHubError::MacOffline) => {
                info!(
                    binding_id = %binding.id,
                    "mac stdio companion offline; keeping last cached snapshot"
                );
                return Ok(None);
            }
            Err(error) => return Err(error),
        };
        let path = binding.jsonpath_expr.as_deref().unwrap_or("$");
        let value = extract_decimal(&result, path)?;
        let now = Utc::now();
        let previous = self
            .ports
            .metrics
            .record_metric(user_id, binding.goal_id, binding.id, now, value)
            .await?;
        if let Err(error) = self
            .ports
            .events
            .metric_updated(
                user_id,
                binding.id,
                binding.goal_id,
                &binding.goal_title,
                value,
            )
            .await
        {
            warn!(%error, "failed to publish mcp.metric_updated");
        }
        if let Some(habit_id) = binding.habit_id {
            if previous.is_some_and(|previous| value > previous) {
                let date = now.date_naive();
                let client_event_id = format!("mcp:{}:{}", binding.id, date);
                if let Err(error) = self
                    .ports
                    .habits
                    .mark_done(user_id, habit_id, date, &client_event_id)
                    .await
                {
                    warn!(%error, "failed to auto-verify MCP-bound habit");
                }
            }
        }
        Ok(Some(value))
    }

    /// Polls every due binding (called by the apalis ticker and by tests).
    ///
    /// # Errors
    ///
    /// Store failure from the due-bindings query; per-binding failures are
    /// logged and skipped so one bad server cannot stall the others.
    pub async fn poll_due_bindings(&self) -> Result<usize, McpHubError> {
        let due = self.ports.bindings.due_bindings(Utc::now()).await?;
        let mut polled = 0usize;
        for binding in due {
            match self.poll_binding(binding.user_id, binding.id).await {
                Ok(Some(_)) => polled += 1,
                Ok(None) => {}
                Err(error) => warn!(%error, binding_id = %binding.id, "MCP metric poll failed"),
            }
        }
        Ok(polled)
    }

    async fn index_tools(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        specs: &[McpToolSpec],
    ) -> Result<(), McpHubError> {
        let mut indexed = Vec::with_capacity(specs.len());
        for spec in specs {
            let text = if spec.description.trim().is_empty() {
                spec.name.clone()
            } else {
                format!("{}: {}", spec.name, spec.description)
            };
            let embedding = self.ports.embedder.embed(&text).await?;
            indexed.push(IndexedTool {
                spec: spec.clone(),
                embedding: Some(embedding),
            });
        }
        self.ports
            .tools
            .replace_tools(user_id, server_id, &indexed)
            .await
    }

    async fn require_server(
        &self,
        user_id: Uuid,
        server_id: Uuid,
    ) -> Result<ServerRef, McpHubError> {
        self.ports
            .servers
            .get(user_id, server_id)
            .await?
            .ok_or(McpHubError::ServerNotFound)
    }

    async fn execute_tool(
        &self,
        server: &ServerRef,
        tool: &str,
        arguments: &Value,
    ) -> Result<Value, McpHubError> {
        match server.transport {
            TransportKind::StreamableHttp => {
                let auth = self
                    .ports
                    .credentials
                    .load(server.user_id, server.id)
                    .await?;
                self.ports
                    .http
                    .call_tool(server, auth.as_ref(), tool, arguments)
                    .await
            }
            TransportKind::MacStdio => {
                self.ports
                    .mac
                    .call_tool(
                        server.user_id,
                        server,
                        tool,
                        arguments,
                        self.ports.config.tool_timeout_secs,
                    )
                    .await
            }
        }
    }
}

/// Validates the non-secret OAuth 2.1 metadata when `mode == "oauth2_1"`.
fn validate_auth_config(config: &Value) -> Result<(), McpHubError> {
    if config.get("mode").and_then(Value::as_str) == Some("oauth2_1") {
        for field in ["authorization_endpoint", "token_endpoint", "client_id"] {
            let present = config
                .get(field)
                .and_then(Value::as_str)
                .is_some_and(|value| !value.trim().is_empty());
            if !present {
                return Err(McpHubError::InvalidConfig(format!(
                    "oauth2_1 auth_config requires '{field}'"
                )));
            }
        }
    }
    Ok(())
}

fn progress_diagnostic(
    target: Option<Decimal>,
    current: Option<Decimal>,
    snapshots: &[MetricSnapshotRecord],
    days_since_last_poll: Option<i64>,
) -> &'static str {
    let Some(current_value) = current else {
        return "no_data";
    };
    if target.is_some_and(|target| target > Decimal::ZERO && current_value >= target) {
        return "target_reached";
    }
    if snapshots.len() >= 2 {
        let latest = snapshots[snapshots.len() - 1].value;
        let previous = snapshots[snapshots.len() - 2].value;
        if latest < previous {
            return "regressing";
        }
        if days_since_last_poll.is_some_and(|days| days >= 3) {
            return "stalled";
        }
        if latest > previous {
            return "building";
        }
        return "on_track";
    }
    if snapshots.is_empty() {
        return "awaiting_poll";
    }
    if days_since_last_poll.is_some_and(|days| days >= 3) {
        return "stalled";
    }
    "on_track"
}
