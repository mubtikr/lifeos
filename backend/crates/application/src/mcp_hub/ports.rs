//! Ports (traits + records) for the Universal MCP Client Hub (TASK-504A,
//! Doc 06 §2.2 hexagonal boundaries).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::mcp_hub::{ApprovalStatus, McpHubError};
use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};
use serde_json::Value;
use uuid::Uuid;

/// The two MCP transports (Doc 03 §4.2).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TransportKind {
    /// Remote Streamable HTTP MCP server (rmcp v3.8+).
    StreamableHttp,
    /// Local macOS stdio MCP server tunneled over the authenticated WebSocket.
    MacStdio,
}

impl TransportKind {
    /// Wire/storage string matching the `mcp_servers.transport` CHECK.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::StreamableHttp => "streamable_http",
            Self::MacStdio => "mac_stdio",
        }
    }

    /// Parses a stored transport string.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "streamable_http" => Some(Self::StreamableHttp),
            "mac_stdio" => Some(Self::MacStdio),
            _ => None,
        }
    }
}

/// One registered MCP server row.
#[derive(Debug, Clone, PartialEq)]
pub struct ServerRef {
    /// Server id.
    pub id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Display name (unique per user in practice; `mcp:<name>` rows belong to
    /// connectors and are never exposed through the MCP hub API).
    pub name: String,
    /// Transport kind.
    pub transport: TransportKind,
    /// Remote URL (streamable_http) or informational command (mac_stdio).
    pub endpoint_or_cmd: Option<String>,
    /// Opt-in per-server `subscriptions/listen` (SEP-2575).
    pub subscriptions_enabled: bool,
    /// Operator opted this server into local LAN/VPN endpoints (SSRF policy).
    pub trusted_local: bool,
    /// Non-secret OAuth 2.1 metadata (issuer, authorize/token endpoints, client id, scopes).
    pub auth_config: Option<Value>,
}

/// Registration payload before persistence.
#[derive(Debug, Clone, PartialEq)]
pub struct NewServer {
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
}

/// One tool discovered from an MCP server.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct McpToolSpec {
    /// Tool name.
    pub name: String,
    /// Description shown to the model.
    pub description: String,
    /// JSON Schema of the arguments.
    pub input_schema: Value,
    /// `readOnlyHint` annotation (absent/false means a write tool).
    pub read_only_hint: bool,
}

/// One cached tool row from `mcp_tools_cache`.
#[derive(Debug, Clone, PartialEq)]
pub struct CachedTool {
    /// Cached row id.
    pub id: Uuid,
    /// Server id.
    pub server_id: Uuid,
    /// Server display name.
    pub server_name: String,
    /// Tool name.
    pub tool_name: String,
    /// Description.
    pub description: String,
    /// JSON Schema of the arguments.
    pub input_schema: Value,
    /// `readOnlyHint` annotation.
    pub read_only_hint: bool,
}

/// One cached tool plus its embedding, ready for upsert.
#[derive(Debug, Clone, PartialEq)]
pub struct IndexedTool {
    /// Tool spec.
    pub spec: McpToolSpec,
    /// 1024-dim embedding of the tool's description.
    pub embedding: Option<Vec<f32>>,
}

/// OAuth 2.1 tokens stored encrypted in `mcp_servers.auth_encrypted`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct OAuthTokens {
    /// Access token.
    pub access_token: String,
    /// Rotating refresh token, when issued.
    pub refresh_token: Option<String>,
    /// Absolute expiry (unix seconds), when known.
    pub expires_at_unix: Option<i64>,
}

/// Decrypted credential material for one MCP server.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct McpAuthMaterial {
    /// Static bearer token (also the active OAuth access token when `oauth` is set).
    pub bearer_token: Option<String>,
    /// Extra static headers (name, value) — encrypted at rest.
    pub headers: Vec<(String, String)>,
    /// OAuth 2.1 token set.
    pub oauth: Option<OAuthTokens>,
}

impl McpAuthMaterial {
    /// The active bearer token (OAuth access token takes precedence).
    #[must_use]
    pub fn active_bearer(&self) -> Option<&str> {
        self.oauth
            .as_ref()
            .map(|tokens| tokens.access_token.as_str())
            .or(self.bearer_token.as_deref())
    }
}

/// One `mcp_goal_bindings` row.
#[derive(Debug, Clone, PartialEq)]
pub struct GoalBinding {
    /// Binding id.
    pub id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Bound goal id.
    pub goal_id: Uuid,
    /// Bound goal title (joined for events / habit rule).
    pub goal_title: String,
    /// Owning server id.
    pub server_id: Uuid,
    /// Read-only tool polled for the metric.
    pub metric_tool: String,
    /// JSONPath expression applied to the tool result.
    pub jsonpath_expr: Option<String>,
    /// Analytical read-only tools exposed to System 2.
    pub analysis_tools: Vec<String>,
    /// Poll cadence in minutes (`None` = manual only).
    pub poll_interval_min: Option<i32>,
    /// Optional habit auto-verified on metric progress.
    pub habit_id: Option<Uuid>,
}

/// Binding creation payload.
#[derive(Debug, Clone, PartialEq)]
pub struct NewBinding {
    /// Bound goal id.
    pub goal_id: Uuid,
    /// Owning server id.
    pub server_id: Uuid,
    /// Read-only tool polled for the metric.
    pub metric_tool: String,
    /// JSONPath expression applied to the tool result.
    pub jsonpath_expr: Option<String>,
    /// Analytical read-only tools exposed to System 2.
    pub analysis_tools: Vec<String>,
    /// Poll cadence in minutes.
    pub poll_interval_min: Option<i32>,
    /// Optional habit auto-verified on metric progress.
    pub habit_id: Option<Uuid>,
}

/// One persisted approval row (joined with its server name).
#[derive(Debug, Clone, PartialEq)]
pub struct ApprovalRecord {
    /// Approval id.
    pub id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Owning server id.
    pub server_id: Uuid,
    /// Owning server name.
    pub server_name: String,
    /// Tool name.
    pub tool_name: String,
    /// Exact JSON arguments to execute on confirm.
    pub arguments: Value,
    /// Lifecycle status.
    pub status: ApprovalStatus,
    /// Expiry instant.
    pub expires_at: DateTime<Utc>,
}

/// Storage for `mcp_servers` (hub-owned rows only — names never starting with `mcp:`/connector prefixes).
#[async_trait]
pub trait McpServerStore: Send + Sync {
    /// Inserts one server for `user_id`.
    async fn insert(&self, user_id: Uuid, server: NewServer) -> Result<ServerRef, McpHubError>;
    /// Lists this tenant's hub servers.
    async fn list(&self, user_id: Uuid) -> Result<Vec<ServerRef>, McpHubError>;
    /// Fetches one server by id for this tenant.
    async fn get(&self, user_id: Uuid, server_id: Uuid) -> Result<Option<ServerRef>, McpHubError>;
    /// Finds a hub server by display name for this tenant.
    async fn find_by_name(
        &self,
        user_id: Uuid,
        name: &str,
    ) -> Result<Option<ServerRef>, McpHubError>;
    /// Deletes one server (cascades cache/bindings/approvals).
    async fn delete(&self, user_id: Uuid, server_id: Uuid) -> Result<bool, McpHubError>;
    /// Toggles opt-in `subscriptions/listen` for one server.
    async fn set_subscriptions(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        enabled: bool,
    ) -> Result<Option<ServerRef>, McpHubError>;
    /// Lists every server with `subscriptions_enabled = TRUE` (runtime context).
    async fn list_subscription_servers(&self) -> Result<Vec<ServerRef>, McpHubError>;
}

/// Encrypted credential store for MCP servers (AES-256-GCM in `mcp_servers.auth_encrypted`).
#[async_trait]
pub trait McpCredentialVault: Send + Sync {
    /// Encrypts and stores the credential material for one server.
    async fn store(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        material: &McpAuthMaterial,
    ) -> Result<(), McpHubError>;
    /// Loads and decrypts the credential material, if any.
    async fn load(
        &self,
        user_id: Uuid,
        server_id: Uuid,
    ) -> Result<Option<McpAuthMaterial>, McpHubError>;
    /// Removes stored credentials.
    async fn delete(&self, user_id: Uuid, server_id: Uuid) -> Result<(), McpHubError>;
}

/// Remote Streamable HTTP transport (rmcp v3.8+).
#[async_trait]
pub trait McpTransport: Send + Sync {
    /// Runs `tools/list` against the server.
    async fn list_tools(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
    ) -> Result<Vec<McpToolSpec>, McpHubError>;
    /// Runs `tools/call` against the server.
    async fn call_tool(
        &self,
        server: &ServerRef,
        auth: Option<&McpAuthMaterial>,
        tool: &str,
        arguments: &Value,
    ) -> Result<Value, McpHubError>;
}

/// Tool-description embedder (1024-dim, reused from the local laya-service).
#[async_trait]
pub trait ToolEmbedder: Send + Sync {
    /// Embeds one text into a 1024-dim vector.
    async fn embed(&self, text: &str) -> Result<Vec<f32>, McpHubError>;
}

/// `mcp_tools_cache` repository.
#[async_trait]
pub trait ToolIndexStore: Send + Sync {
    /// Replaces the cached tool set of one server with `tools` (upsert + prune).
    async fn replace_tools(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tools: &[IndexedTool],
    ) -> Result<(), McpHubError>;
    /// Lists cached tools of one server for this tenant.
    async fn list(&self, user_id: Uuid, server_id: Uuid) -> Result<Vec<CachedTool>, McpHubError>;
    /// Finds one cached tool by server + name.
    async fn find(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tool_name: &str,
    ) -> Result<Option<CachedTool>, McpHubError>;
    /// Tools bound through `mcp_goal_bindings` to the active goal pillar (or any
    /// binding when `goal_pillar` is `None`).
    async fn bound_tools(
        &self,
        user_id: Uuid,
        goal_pillar: Option<&str>,
    ) -> Result<Vec<CachedTool>, McpHubError>;
    /// Top-`limit` tools by pgvector cosine distance to `query_embedding`.
    async fn top_k_semantic(
        &self,
        user_id: Uuid,
        query_embedding: &[f32],
        limit: i64,
    ) -> Result<Vec<CachedTool>, McpHubError>;
}

/// `mcp_goal_bindings` repository.
#[async_trait]
pub trait GoalBindingStore: Send + Sync {
    /// Inserts a binding (goal + server must belong to the tenant).
    async fn insert(&self, user_id: Uuid, binding: NewBinding) -> Result<GoalBinding, McpHubError>;
    /// Deletes one binding for this tenant.
    async fn delete(&self, user_id: Uuid, binding_id: Uuid) -> Result<bool, McpHubError>;
    /// Lists this tenant's bindings.
    async fn list(&self, user_id: Uuid) -> Result<Vec<GoalBinding>, McpHubError>;
    /// Fetches one binding for this tenant.
    async fn get(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
    ) -> Result<Option<GoalBinding>, McpHubError>;
    /// Bindings whose `poll_interval_min` elapsed since the last snapshot (all tenants).
    async fn due_bindings(&self, now: DateTime<Utc>) -> Result<Vec<GoalBinding>, McpHubError>;
}

/// One historical metric snapshot row.
#[derive(Debug, Clone, PartialEq)]
pub struct MetricSnapshotRecord {
    /// Poll instant.
    pub recorded_at: DateTime<Utc>,
    /// Extracted numeric value.
    pub value: Decimal,
}

/// Current and target metric values for a bound goal.
#[derive(Debug, Clone, PartialEq)]
pub struct GoalMetricState {
    /// Latest `goals.metric_current`.
    pub metric_current: Option<Decimal>,
    /// `goals.metric_target`.
    pub metric_target: Option<Decimal>,
}

/// Goal metric + snapshot persistence (transactional).
#[async_trait]
pub trait MetricStore: Send + Sync {
    /// Inserts a snapshot and updates `goals.metric_current` in one transaction.
    /// Returns the previous `metric_current` value.
    async fn record_metric(
        &self,
        user_id: Uuid,
        goal_id: Uuid,
        binding_id: Uuid,
        recorded_at: DateTime<Utc>,
        value: Decimal,
    ) -> Result<Option<Decimal>, McpHubError>;
    /// Lists the most recent snapshots of one binding in ascending time order.
    async fn list_snapshots(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
        limit: i64,
    ) -> Result<Vec<MetricSnapshotRecord>, McpHubError>;
    /// Reads the goal's current and target metric values.
    async fn goal_metrics(
        &self,
        user_id: Uuid,
        goal_id: Uuid,
    ) -> Result<Option<GoalMetricState>, McpHubError>;
}

/// `mcp_tool_approvals` repository.
#[async_trait]
pub trait ApprovalStore: Send + Sync {
    /// Persists a pending approval.
    async fn create(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tool_name: &str,
        arguments: &Value,
        expires_at: DateTime<Utc>,
    ) -> Result<ApprovalRecord, McpHubError>;
    /// Fetches one approval for this tenant.
    async fn get(
        &self,
        user_id: Uuid,
        approval_id: Uuid,
    ) -> Result<Option<ApprovalRecord>, McpHubError>;
    /// Atomically transitions a pending approval to `status`.
    async fn decide(
        &self,
        user_id: Uuid,
        approval_id: Uuid,
        status: ApprovalStatus,
    ) -> Result<Option<ApprovalRecord>, McpHubError>;
    /// Lists pending approvals for this tenant.
    async fn list_pending(&self, user_id: Uuid) -> Result<Vec<ApprovalRecord>, McpHubError>;
}

/// Domain event publisher (`mcp.metric_updated`).
#[async_trait]
pub trait McpEventPublisher: Send + Sync {
    /// Emits `mcp.metric_updated` for one successful poll.
    async fn metric_updated(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
        goal_id: Uuid,
        goal_title: &str,
        value: Decimal,
    ) -> Result<(), McpHubError>;
}

/// Pushes the Level 1 approval card to the user's live sockets.
#[async_trait]
pub trait ApprovalNotifier: Send + Sync {
    /// Publishes the approval card (`proposal.new` envelope, `kind: mcp_approval`).
    async fn approval_requested(
        &self,
        user_id: Uuid,
        approval: &lifeos_domain::mcp_hub::PendingApproval,
    ) -> Result<(), McpHubError>;
}

/// Backend half of the macOS stdio tunnel (`mcp.stdio_request` / `mcp.stdio_response`).
#[async_trait]
pub trait MacStdioTunnel: Send + Sync {
    /// Sends a tool invocation to the macOS companion and awaits its response.
    async fn call_tool(
        &self,
        user_id: Uuid,
        server: &ServerRef,
        tool: &str,
        arguments: &Value,
        timeout_secs: u64,
    ) -> Result<Value, McpHubError>;
    /// Asks the companion for the current tool manifest of one local server.
    async fn list_tools(
        &self,
        user_id: Uuid,
        server: &ServerRef,
        timeout_secs: u64,
    ) -> Result<Vec<McpToolSpec>, McpHubError>;
}

/// OAuth 2.1 authorization-code + PKCE client (Doc 03 §4.2-9.1).
#[async_trait]
pub trait OAuth21Client: Send + Sync {
    /// Generates a PKCE `(verifier, S256 challenge)` pair.
    fn generate_pkce(&self) -> Result<(String, String), McpHubError>;
    /// Builds the authorization URL for the server's `auth_config`.
    fn authorize_url(
        &self,
        auth_config: &Value,
        redirect_uri: &str,
        state: &str,
        code_challenge: &str,
    ) -> Result<String, McpHubError>;
    /// Exchanges an authorization code (+ PKCE verifier) for tokens.
    async fn exchange_code(
        &self,
        auth_config: &Value,
        code: &str,
        code_verifier: &str,
        redirect_uri: &str,
        trusted_local: bool,
    ) -> Result<OAuthTokens, McpHubError>;
}

/// Optional habit auto-verification writer.
#[async_trait]
pub trait HabitVerifier: Send + Sync {
    /// Upserts today's `habit_logs` row (`status = 'done'`) idempotently via
    /// the deterministic `client_event_id`. Returns true when newly persisted.
    async fn mark_done(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        date: NaiveDate,
        client_event_id: &str,
    ) -> Result<bool, McpHubError>;
}

/// One server announced by the macOS companion on WS connect.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct MacServerManifest {
    /// Local server name.
    pub name: String,
    /// Tools the companion discovered from the local process.
    pub tools: Vec<McpToolSpec>,
}
