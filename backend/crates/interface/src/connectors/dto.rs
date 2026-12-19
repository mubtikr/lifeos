//! Connector HTTP DTOs (TASK-205A; Doc 07 §3.1 utoipa contracts).
//! Responses never carry token or webhook-secret material.

use chrono::{DateTime, Utc};
use lifeos_application::connectors::{ExternalTaskRecord, SyncSummary, WorkspaceSummary};
use lifeos_domain::connectors::Ack;
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// Request to register one independent workspace (e.g. Work vs Private).
#[derive(Debug, Deserialize, ToSchema)]
pub struct RegisterWorkspaceRequest {
    /// Isolated workspace tag, e.g. `career_income` or `business_mission`.
    #[schema(example = "career_income")]
    pub workspace_tag: String,
    /// Pillar key stamped on every ingested task (one of the seven pillars).
    #[schema(example = "career")]
    pub pillar_key: String,
    /// Platform bearer token (encrypted at rest, never returned).
    #[schema(example = "pk_...")]
    pub api_token: String,
    /// Optional OAuth2 refresh token.
    #[serde(default)]
    pub refresh_token: Option<String>,
    /// Optional OAuth2 access-token expiry (RFC 3339).
    #[serde(default)]
    pub expires_at: Option<DateTime<Utc>>,
    /// Platform team/workspace id.
    #[schema(example = "9001001")]
    pub team_id: String,
    /// ClickUp list ids scoped to this workspace.
    #[schema(example = json!(["901100001"]))]
    pub list_ids: Vec<String>,
    /// Public API base URL the platform calls back on; the webhook endpoint
    /// becomes `{webhook_base_url}/api/v1/connectors/clickup/webhook/{connector_id}`.
    #[schema(example = "https://api.lifeos.app")]
    pub webhook_base_url: String,
    /// Optional OAuth2 client id for token refresh.
    #[serde(default)]
    pub oauth_client_id: Option<String>,
    /// Optional OAuth2 client secret for token refresh.
    #[serde(default)]
    pub oauth_client_secret: Option<String>,
    /// Optional human-readable workspace label (e.g. ClickUp team name).
    #[serde(default)]
    pub display_name: Option<String>,
    /// Optional ClickUp team name recorded for the workspace.
    #[serde(default)]
    pub team_name: Option<String>,
}

/// Redacted summary of one registered workspace.
#[derive(Debug, Serialize, ToSchema)]
pub struct WorkspaceDto {
    /// Registration id.
    pub connector_id: Uuid,
    /// Isolated workspace tag.
    pub workspace_tag: String,
    /// Pillar key stamped on its tasks.
    pub pillar_key: String,
    /// Human-readable workspace display name.
    pub display_name: Option<String>,
    /// ClickUp team name, when known.
    pub team_name: Option<String>,
    /// Last successful sync instant.
    pub last_synced_at: Option<DateTime<Utc>>,
    /// Sync state: `idle|syncing|ok|error`.
    pub sync_state: String,
    /// Last sync error message, when the last run failed.
    pub last_error: Option<String>,
    /// Number of synced tasks in this workspace.
    pub task_count: u64,
}

impl From<WorkspaceSummary> for WorkspaceDto {
    fn from(summary: WorkspaceSummary) -> Self {
        Self {
            connector_id: summary.connector_id,
            workspace_tag: summary.workspace_tag,
            pillar_key: summary.pillar_key,
            display_name: summary.display_name,
            team_name: summary.team_name,
            last_synced_at: summary.last_synced_at,
            sync_state: summary.sync_state,
            last_error: summary.last_error,
            task_count: summary.task_count,
        }
    }
}

/// List of registered workspaces.
#[derive(Debug, Serialize, ToSchema)]
pub struct WorkspaceListResponse {
    /// Registered workspaces, secrets redacted.
    pub workspaces: Vec<WorkspaceDto>,
}

/// Result of deleting one registration.
#[derive(Debug, Serialize, ToSchema)]
pub struct DeleteWorkspaceResponse {
    /// Whether a registration row was removed.
    pub deleted: bool,
}

/// Outcome counts of one ingest / delta-sync run.
#[derive(Debug, Serialize, ToSchema)]
pub struct SyncSummaryDto {
    /// Tasks inserted.
    pub ingested: u64,
    /// Tasks updated.
    pub updated: u64,
    /// Deltas that matched the stored row (idempotent replay).
    pub skipped: u64,
}

impl From<SyncSummary> for SyncSummaryDto {
    fn from(summary: SyncSummary) -> Self {
        Self {
            ingested: summary.ingested,
            updated: summary.updated,
            skipped: summary.skipped,
        }
    }
}

/// A synced external task row.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExternalTaskDto {
    /// Row id.
    pub id: Uuid,
    /// Source connector registration id.
    pub connector_id: Uuid,
    /// Isolated workspace tag.
    pub workspace_tag: String,
    /// Platform task id.
    pub external_id: String,
    /// Pillar key stamped at ingest.
    pub pillar_key: String,
    /// Task title.
    pub title: String,
    /// Deadline boundary.
    pub due_at: Option<DateTime<Utc>>,
    /// Lifecycle status.
    pub status: String,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
    /// Platform list name, when known.
    pub list_name: Option<String>,
    /// Priority wire label (`urgent|high|normal|low`), when known.
    pub priority: Option<String>,
    /// Deep link on the source platform.
    pub url: Option<String>,
    /// Task description/notes.
    pub description: Option<String>,
    /// Assignee display name.
    pub assignee_name: Option<String>,
    /// Completion instant reported by the platform.
    pub completed_at: Option<DateTime<Utc>>,
    /// Parent task id for subtasks.
    pub parent_id: Option<String>,
    /// Sync state of this task row (`synced|pending|error`).
    pub sync_state: String,
}

impl From<ExternalTaskRecord> for ExternalTaskDto {
    fn from(record: ExternalTaskRecord) -> Self {
        Self {
            id: record.id,
            connector_id: record.connector_id,
            workspace_tag: record.workspace_tag,
            external_id: record.external_id,
            pillar_key: record.pillar_key,
            title: record.title,
            due_at: record.due_at,
            status: record.status,
            updated_at: record.updated_at,
            list_name: record.list_name,
            priority: record.priority,
            url: record.url,
            description: record.description,
            assignee_name: record.assignee_name,
            completed_at: record.completed_at,
            parent_id: record.parent_id,
            sync_state: record.sync_state,
        }
    }
}

/// Workspace-wide task totals shown alongside a page.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExternalTaskMetaDto {
    /// Open / in-progress tasks.
    pub total_open: u64,
    /// Completed / cancelled tasks.
    pub total_done: u64,
}

/// List of synced external tasks plus workspace totals.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExternalTaskListResponse {
    /// Synced tasks in the requested page.
    pub tasks: Vec<ExternalTaskDto>,
    /// Workspace-wide open/done totals (ignores status/due filters).
    pub meta: ExternalTaskMetaDto,
    /// Opaque cursor for the next page, when more rows remain.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub next_cursor: Option<String>,
}

/// Filter/pagination query for the external-task list (A8).
#[derive(Debug, Deserialize)]
pub struct ListTasksQuery {
    /// Only return tasks carrying this workspace tag.
    pub workspace_tag: Option<String>,
    /// Status bucket: `open|done|all` (default `all`).
    pub status: Option<String>,
    /// Only return tasks due strictly before this RFC 3339 instant.
    pub due_before: Option<String>,
    /// Page size (1..=200, default 50).
    pub limit: Option<String>,
    /// Opaque pagination cursor from a previous page.
    pub cursor: Option<String>,
}

/// Request body for `PATCH /connectors/external-tasks/{task_id}` (A10).
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateExternalTaskRequest {
    /// Target lifecycle status (`open|in_progress|complete|cancelled`).
    #[serde(default)]
    pub status: Option<String>,
}

/// Guided ClickUp token discovery request (A9).
#[derive(Debug, Deserialize, ToSchema)]
pub struct DiscoverClickUpRequest {
    /// ClickUp personal API token (never persisted or returned).
    pub api_token: String,
}

/// One selectable ClickUp team.
#[derive(Debug, Serialize, ToSchema)]
pub struct ClickUpTeamDto {
    /// Team id.
    pub id: String,
    /// Team name.
    pub name: String,
}

/// One selectable ClickUp list.
#[derive(Debug, Serialize, ToSchema)]
pub struct ClickUpListDto {
    /// List id.
    pub id: String,
    /// List name.
    pub name: String,
    /// Owning team id.
    pub team_id: String,
    /// Owning space name, when known.
    pub space_name: Option<String>,
}

/// Result of guided ClickUp discovery.
#[derive(Debug, Serialize, ToSchema)]
pub struct ClickUpDiscoveryDto {
    /// Teams visible to the token.
    pub teams: Vec<ClickUpTeamDto>,
    /// Lists visible to the token.
    pub lists: Vec<ClickUpListDto>,
}

/// Request to begin ClickUp OAuth consent.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ClickUpOAuthStartRequest {
    /// Redirect URI registered with the ClickUp OAuth app.
    pub redirect_uri: String,
}

/// OAuth consent URL plus CSRF state.
#[derive(Debug, Serialize, ToSchema)]
pub struct ClickUpOAuthStartDto {
    /// Consent URL to open.
    pub url: String,
    /// Opaque state that must be echoed to the callback.
    pub state: String,
    /// State expiry instant.
    pub expires_at: DateTime<Utc>,
}

/// POST body for finishing ClickUp OAuth and registering a workspace.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ClickUpOAuthCallbackRequest {
    /// Authorization code from ClickUp.
    pub code: String,
    /// State returned by `/oauth/start`.
    pub state: String,
    /// Isolated workspace tag.
    pub workspace_tag: String,
    /// Pillar key stamped on tasks.
    pub pillar_key: String,
    /// Selected ClickUp team id.
    pub team_id: String,
    /// Selected ClickUp list ids.
    pub list_ids: Vec<String>,
    /// Public API base URL for webhook callbacks.
    pub webhook_base_url: String,
    /// Optional workspace display name.
    #[serde(default)]
    pub display_name: Option<String>,
    /// Optional ClickUp team name.
    #[serde(default)]
    pub team_name: Option<String>,
}

/// GET query for the ClickUp OAuth callback (browser redirect).
#[derive(Debug, Deserialize)]
pub struct ClickUpOAuthCallbackQuery {
    /// Authorization code from ClickUp.
    pub code: String,
    /// State returned by `/oauth/start`.
    pub state: String,
    /// Isolated workspace tag.
    pub workspace_tag: String,
    /// Pillar key stamped on tasks.
    pub pillar_key: String,
    /// Selected ClickUp team id.
    pub team_id: String,
    /// Comma-separated selected ClickUp list ids.
    pub list_ids: String,
    /// Public API base URL for webhook callbacks.
    pub webhook_base_url: String,
    /// Optional workspace display name.
    pub display_name: Option<String>,
    /// Optional ClickUp team name.
    pub team_name: Option<String>,
}

/// Focus-time interval to push back to the source workspace.
#[derive(Debug, Deserialize, ToSchema)]
pub struct FocusTimeRequest {
    /// Focus duration in seconds (1..=86400).
    pub duration_secs: i64,
    /// When the focus interval started (defaults to now).
    #[serde(default)]
    pub started_at: Option<DateTime<Utc>>,
}

/// A mutation refused by the external platform.
#[derive(Debug, Serialize, ToSchema)]
pub struct RejectedMutationDto {
    /// Platform task id.
    pub external_id: String,
    /// Human-readable refusal reason.
    pub reason: String,
}

/// Acknowledgement of pushed mutations.
#[derive(Debug, Serialize, ToSchema)]
pub struct AckDto {
    /// Accepted platform task ids.
    pub accepted: Vec<String>,
    /// Refused mutations.
    pub rejected: Vec<RejectedMutationDto>,
}

impl From<Ack> for AckDto {
    fn from(ack: Ack) -> Self {
        Self {
            accepted: ack.accepted,
            rejected: ack
                .rejected
                .into_iter()
                .map(|rejected| RejectedMutationDto {
                    external_id: rejected.external_id,
                    reason: rejected.reason,
                })
                .collect(),
        }
    }
}

/// One provider (or one ClickUp workspace registration) in the aggregate list.
#[derive(Debug, Serialize, ToSchema)]
pub struct ConnectorStatusDto {
    /// `clickup` or `google_calendar`.
    pub provider: String,
    /// Whether the provider is connected for this account.
    pub connected: bool,
    /// Human-readable account/workspace label, when known.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub account_label: Option<String>,
    /// `connected` or `disconnected`.
    pub status: String,
    /// ClickUp workspace tag, when this row is one registration.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub workspace_tag: Option<String>,
    /// Pillar key stamped on the workspace's tasks.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub pillar_key: Option<String>,
    /// Per-connection id: the ClickUp workspace registration id or the Google
    /// connection id (used for per-connection disconnect/sync).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub connector_id: Option<Uuid>,
    /// Number of synced tasks in a ClickUp workspace, when connected.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub task_count: Option<u64>,
    /// Sync state (`idle|syncing|ok|error`) for a ClickUp workspace.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub sync_state: Option<String>,
}

/// `GET /api/v1/connectors` aggregate response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ConnectorsAggregateResponse {
    /// Connected and available providers/workspaces.
    pub items: Vec<ConnectorStatusDto>,
}
