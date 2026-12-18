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
}

impl From<WorkspaceSummary> for WorkspaceDto {
    fn from(summary: WorkspaceSummary) -> Self {
        Self {
            connector_id: summary.connector_id,
            workspace_tag: summary.workspace_tag,
            pillar_key: summary.pillar_key,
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
        }
    }
}

/// List of synced external tasks.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExternalTaskListResponse {
    /// Synced tasks.
    pub tasks: Vec<ExternalTaskDto>,
}

/// Optional filter for the external-task list.
#[derive(Debug, Deserialize)]
pub struct ListTasksQuery {
    /// Only return tasks carrying this workspace tag.
    pub workspace_tag: Option<String>,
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
}

/// `GET /api/v1/connectors` aggregate response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ConnectorsAggregateResponse {
    /// Connected and available providers/workspaces.
    pub items: Vec<ConnectorStatusDto>,
}
