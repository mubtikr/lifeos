//! Wire DTOs for the Universal MCP Client Hub (TASK-504A; utoipa `ToSchema`).

use chrono::{DateTime, Utc};
use lifeos_application::mcp_hub::ports::{ApprovalRecord, CachedTool, GoalBinding, ServerRef};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use utoipa::ToSchema;
use uuid::Uuid;

/// One encrypted header pair supplied at registration.
#[derive(Debug, Clone, Deserialize, ToSchema)]
pub struct HeaderPairDto {
    /// Header name.
    pub name: String,
    /// Header value (stored encrypted).
    pub value: String,
}

/// Auth material supplied at registration (stored AES-256-GCM encrypted).
#[derive(Debug, Clone, Default, Deserialize, ToSchema)]
pub struct McpAuthDto {
    /// Static bearer token (mutually exclusive with OAuth 2.1 tokens).
    #[serde(default)]
    pub bearer_token: Option<String>,
    /// Extra static headers.
    #[serde(default)]
    pub headers: Vec<HeaderPairDto>,
}

/// `POST /api/v1/mcp/servers` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RegisterServerRequest {
    /// Display name.
    pub name: String,
    /// `streamable_http` or `mac_stdio`.
    pub transport: String,
    /// Remote endpoint URL (streamable_http) or informational command (mac_stdio).
    #[serde(default)]
    pub endpoint_or_cmd: Option<String>,
    /// Non-secret OAuth 2.1 metadata (`{"mode":"oauth2_1",...}`).
    #[serde(default)]
    #[schema(value_type = Option<Object>)]
    pub auth_config: Option<Value>,
    /// Opt-in per-server `subscriptions/listen` (SEP-2575).
    #[serde(default)]
    pub subscriptions_enabled: bool,
    /// Allow private/loopback endpoints (Doc 03 §4.4-12 opt-in).
    #[serde(default)]
    pub trusted_local: bool,
    /// Optional credential material stored in the vault.
    #[serde(default)]
    pub auth: Option<McpAuthDto>,
}

/// One registered MCP server.
#[derive(Debug, Serialize, ToSchema)]
pub struct McpServerDto {
    /// Server id.
    pub id: Uuid,
    /// Display name.
    pub name: String,
    /// Transport (`streamable_http` | `mac_stdio`).
    pub transport: String,
    /// Remote URL or informational command.
    pub endpoint_or_cmd: Option<String>,
    /// Opt-in subscriptions/listen.
    pub subscriptions_enabled: bool,
    /// Trusted local LAN/VPN endpoint flag.
    pub trusted_local: bool,
}

impl McpServerDto {
    /// Maps a domain server reference.
    #[must_use]
    pub fn from_ref(server: &ServerRef) -> Self {
        Self {
            id: server.id,
            name: server.name.clone(),
            transport: server.transport.as_str().to_owned(),
            endpoint_or_cmd: server.endpoint_or_cmd.clone(),
            subscriptions_enabled: server.subscriptions_enabled,
            trusted_local: server.trusted_local,
        }
    }
}

/// One cached MCP tool.
#[derive(Debug, Serialize, ToSchema)]
pub struct McpToolDto {
    /// Tool name.
    pub name: String,
    /// Description.
    pub description: String,
    /// JSON Schema of the arguments.
    #[schema(value_type = Object)]
    pub input_schema: Value,
    /// `readOnlyHint` annotation (false = write tool, approval-gated).
    pub read_only_hint: bool,
}

impl McpToolDto {
    /// Maps a cached tool row.
    #[must_use]
    pub fn from_tool(tool: &CachedTool) -> Self {
        Self {
            name: tool.tool_name.clone(),
            description: tool.description.clone(),
            input_schema: tool.input_schema.clone(),
            read_only_hint: tool.read_only_hint,
        }
    }
}

/// `POST /api/v1/mcp/servers/{id}/discover` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct DiscoverResponse {
    /// Number of tools indexed into `mcp_tools_cache`.
    pub indexed_tools: usize,
}

/// `POST /api/v1/mcp/servers/{id}/invoke` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct InvokeToolRequest {
    /// Tool name.
    pub tool: String,
    /// JSON arguments.
    #[serde(default)]
    #[schema(value_type = Object)]
    pub arguments: Value,
}

/// Invoke/confirm response: executed result or the halted approval card.
#[derive(Debug, Serialize, ToSchema)]
pub struct InvokeToolResponse {
    /// `executed` or `approval_required`.
    pub status: String,
    /// Tool result when `status == executed`.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(value_type = Option<Object>)]
    pub result: Option<Value>,
    /// Pending approval id when `status == approval_required`.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub approval_id: Option<Uuid>,
    /// Level 1 Approval Card when `status == approval_required`.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub card: Option<crate::ai_orchestrator::dto::CoachCardDto>,
}

impl InvokeToolResponse {
    /// Executed response.
    #[must_use]
    pub fn executed(result: Value) -> Self {
        Self {
            status: "executed".to_owned(),
            result: Some(result),
            approval_id: None,
            card: None,
        }
    }
}

/// `POST /api/v1/mcp/servers/{id}/oauth/start` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct OAuthStartRequest {
    /// Native-client redirect URI.
    pub redirect_uri: String,
}

/// `POST /api/v1/mcp/servers/{id}/oauth/start` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct OAuthStartResponse {
    /// Authorization URL to open in the browser.
    pub authorize_url: String,
    /// PKCE code verifier (kept by the native client).
    pub code_verifier: String,
    /// OAuth state value (kept by the native client).
    pub state: String,
}

/// `POST /api/v1/mcp/servers/{id}/oauth/exchange` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct OAuthExchangeRequest {
    /// Authorization code from the callback.
    pub code: String,
    /// PKCE code verifier from the start response.
    pub code_verifier: String,
    /// Same redirect URI used at start.
    pub redirect_uri: String,
}

/// OAuth exchange result.
#[derive(Debug, Serialize, ToSchema)]
pub struct OAuthExchangeResponse {
    /// True when tokens were encrypted and stored.
    pub stored: bool,
    /// Token expiry (unix seconds), when issued.
    pub expires_at_unix: Option<i64>,
}

/// `POST /api/v1/mcp/goal-bindings` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateBindingRequest {
    /// Bound goal id.
    pub goal_id: Uuid,
    /// Owning MCP server id.
    pub server_id: Uuid,
    /// Read-only tool polled for the metric.
    pub metric_tool: String,
    /// JSONPath expression applied to the tool result.
    #[serde(default)]
    pub jsonpath_expr: Option<String>,
    /// Analytical read-only tools exposed to System 2.
    #[serde(default)]
    pub analysis_tools: Vec<String>,
    /// Poll cadence in minutes (`null` = manual only).
    #[serde(default)]
    pub poll_interval_min: Option<i32>,
    /// Optional habit auto-verified on metric progress.
    #[serde(default)]
    pub habit_id: Option<Uuid>,
}

/// One Goal metric binding.
#[derive(Debug, Serialize, ToSchema)]
pub struct McpGoalBindingDto {
    /// Binding id.
    pub id: Uuid,
    /// Bound goal id.
    pub goal_id: Uuid,
    /// Bound goal title.
    pub goal_title: String,
    /// Owning server id.
    pub server_id: Uuid,
    /// Polled metric tool.
    pub metric_tool: String,
    /// JSONPath expression.
    pub jsonpath_expr: Option<String>,
    /// Analytical read-only tools.
    pub analysis_tools: Vec<String>,
    /// Poll cadence in minutes.
    pub poll_interval_min: Option<i32>,
    /// Optional auto-verified habit id.
    pub habit_id: Option<Uuid>,
}

impl McpGoalBindingDto {
    /// Maps a binding.
    #[must_use]
    pub fn from_binding(binding: &GoalBinding) -> Self {
        Self {
            id: binding.id,
            goal_id: binding.goal_id,
            goal_title: binding.goal_title.clone(),
            server_id: binding.server_id,
            metric_tool: binding.metric_tool.clone(),
            jsonpath_expr: binding.jsonpath_expr.clone(),
            analysis_tools: binding.analysis_tools.clone(),
            poll_interval_min: binding.poll_interval_min,
            habit_id: binding.habit_id,
        }
    }
}

/// One pending MCP tool approval (Level 1 Approval Card).
#[derive(Debug, Serialize, ToSchema)]
pub struct McpApprovalDto {
    /// Approval id.
    pub id: Uuid,
    /// Owning server id.
    pub server_id: Uuid,
    /// Owning server name.
    pub server_name: String,
    /// Tool name.
    pub tool_name: String,
    /// Exact JSON arguments.
    #[schema(value_type = Object)]
    pub arguments: Value,
    /// `pending` | `confirmed` | `denied` | `expired`.
    pub status: String,
    /// Expiry instant.
    pub expires_at: DateTime<Utc>,
}

impl McpApprovalDto {
    /// Maps an approval record.
    #[must_use]
    pub fn from_record(record: &ApprovalRecord) -> Self {
        Self {
            id: record.id,
            server_id: record.server_id,
            server_name: record.server_name.clone(),
            tool_name: record.tool_name.clone(),
            arguments: record.arguments.clone(),
            status: record.status.as_str().to_owned(),
            expires_at: record.expires_at,
        }
    }
}
