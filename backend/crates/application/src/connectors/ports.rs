//! Connector SDK ports (Doc 03 External Integrations §1–2; TASK-205A).
//!
//! The `ConnectorAdapter` trait follows the Doc 03 §1 contract — `authenticate`,
//! `register_webhook`, `pull_deltas`, `push_mutations` — while the vault,
//! registration, external-task, event, budget, cursor and webhook-codec ports
//! isolate the SDK from storage and platform payload shapes (Doc 06 §2.2).

use std::{fmt, sync::Arc};

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_domain::connectors::{
    Ack, AuthError, BudgetDecision, DeltaSet, ExternalTaskDelta, HookId, MutationList, NetError,
    OAuthSession, SyncCursor, WebhookEndpoint, WorkspaceTag,
};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use super::error::ConnectorServiceError;

/// The platform-agnostic connector adapter trait (Doc 03 §1).
///
/// Each registered workspace gets its own adapter instance bound to one
/// connector id, so isolation between workspaces is structural (TASK-205A
/// acceptance criterion).
#[async_trait]
pub trait ConnectorAdapter: Send + Sync {
    /// Produces a valid session, refreshing OAuth2 tokens when needed.
    async fn authenticate(&self) -> Result<OAuthSession, AuthError>;

    /// Registers a callback endpoint with the external platform.
    async fn register_webhook(&self, endpoint: &WebhookEndpoint) -> Result<HookId, NetError>;

    /// Pulls one page of task deltas after `cursor`.
    async fn pull_deltas(&self, cursor: &SyncCursor) -> Result<DeltaSet, NetError>;

    /// Pushes task mutations (status, focus intervals) back to the platform.
    async fn push_mutations(&self, mutations: MutationList) -> Result<Ack, NetError>;

    /// Fetches one current task snapshot by platform id. Supporting capability
    /// for thin webhook payloads (ClickUp sends only `task_id` +
    /// `history_items`), resolved through the same authenticated HTTP layer.
    async fn fetch_task(&self, external_id: &str) -> Result<ExternalTaskDelta, NetError>;
}

/// Builds the adapter bound to one registered workspace.
#[async_trait]
pub trait ConnectorAdapterFactory: Send + Sync {
    /// Returns the adapter for this user's connector registration.
    async fn adapter_for(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<Arc<dyn ConnectorAdapter>, ConnectorServiceError>;
}

/// Decrypted credentials of one registered workspace.
///
/// Stored only inside the AES-256-GCM encrypted vault blob
/// (`mcp_servers.auth_encrypted`, Doc 03 §1). `Debug` redacts every secret.
#[derive(Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ConnectorCredentials {
    /// Isolated workspace tag (e.g. `career_income`).
    pub workspace_tag: String,
    /// Pillar key stamped on every ingested task (e.g. `career`).
    pub pillar_key: String,
    /// Platform bearer token (ClickUp personal token or OAuth access token).
    pub api_token: String,
    /// Optional OAuth2 refresh token.
    #[serde(default)]
    pub refresh_token: Option<String>,
    /// Optional access-token expiry as a Unix timestamp (seconds).
    #[serde(default)]
    pub expires_at_unix: Option<i64>,
    /// Per-registration secret used to verify inbound webhook signatures.
    pub webhook_secret: String,
    /// Platform team/workspace id.
    pub team_id: String,
    /// ClickUp list ids scoped to this workspace.
    #[serde(default)]
    pub list_ids: Vec<String>,
    /// Registered callback URL, when webhook registration succeeded.
    #[serde(default)]
    pub webhook_endpoint: Option<String>,
    /// Optional OAuth2 client id for token refresh.
    #[serde(default)]
    pub oauth_client_id: Option<String>,
    /// Optional OAuth2 client secret for token refresh.
    #[serde(default)]
    pub oauth_client_secret: Option<String>,
}

impl fmt::Debug for ConnectorCredentials {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("ConnectorCredentials")
            .field("workspace_tag", &self.workspace_tag)
            .field("pillar_key", &self.pillar_key)
            .field("api_token", &"<redacted>")
            .field(
                "refresh_token",
                &self.refresh_token.as_ref().map(|_| "<redacted>"),
            )
            .field("expires_at_unix", &self.expires_at_unix)
            .field("webhook_secret", &"<redacted>")
            .field("team_id", &self.team_id)
            .field("list_ids", &self.list_ids)
            .field("webhook_endpoint", &self.webhook_endpoint)
            .field("oauth_client_id", &self.oauth_client_id)
            .field(
                "oauth_client_secret",
                &self.oauth_client_secret.as_ref().map(|_| "<redacted>"),
            )
            .finish()
    }
}

/// AES-256-GCM encrypted OAuth/token vault (Doc 03 §1).
#[async_trait]
pub trait TokenVault: Send + Sync {
    /// Encrypts and stores this connector's credentials (tenanted by user).
    async fn store(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
        credentials: &ConnectorCredentials,
    ) -> Result<(), AuthError>;

    /// Loads and decrypts this connector's credentials.
    async fn load(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<Option<ConnectorCredentials>, AuthError>;

    /// Deletes the stored credentials.
    async fn delete(&self, user_id: Uuid, connector_id: Uuid) -> Result<(), AuthError>;
}

/// A registered workspace reference for the background sync scheduler.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RegistrationRef {
    /// Owner account id.
    pub user_id: Uuid,
    /// Connector id (`mcp_servers.id` row).
    pub connector_id: Uuid,
}

/// Enriched per-registration metadata shown on the workspace list (T-API-05 A9).
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct RegistrationMetadata {
    /// Connector registration id.
    pub connector_id: Uuid,
    /// Human-readable workspace display name.
    pub display_name: Option<String>,
    /// ClickUp team name.
    pub team_name: Option<String>,
    /// Sync state: `ok|syncing|error|idle`.
    pub sync_state: String,
    /// Last sync error message, when the last run failed.
    pub last_error: Option<String>,
    /// Last successful sync instant.
    pub last_synced_at: Option<DateTime<Utc>>,
    /// Number of synced tasks in this workspace.
    pub task_count: u64,
}

/// Persists connector registrations (`mcp_servers` rows — see the plan D4).
#[async_trait]
pub trait ConnectorRegistrationRepository: Send + Sync {
    /// Creates a registration row and returns its connector id.
    async fn create(
        &self,
        user_id: Uuid,
        workspace_tag: &WorkspaceTag,
    ) -> Result<Uuid, ConnectorServiceError>;

    /// Lists this user's connector ids.
    async fn list_ids(&self, user_id: Uuid) -> Result<Vec<Uuid>, ConnectorServiceError>;

    /// Lists every registration across users for the background scheduler.
    async fn list_all(&self) -> Result<Vec<RegistrationRef>, ConnectorServiceError>;

    /// Resolves the owner of a connector id for inbound webhook routing.
    ///
    /// This is the only lookup keyed by connector id alone: it runs before the
    /// HMAC signature is verified, and every read afterwards is tenanted by
    /// the resolved owner (Doc 06 §2.4-10).
    async fn owner_of(&self, connector_id: Uuid) -> Result<Option<Uuid>, ConnectorServiceError>;

    /// Whether this user owns the connector registration.
    async fn exists(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<bool, ConnectorServiceError>;

    /// Deletes a registration; returns whether a row was removed.
    async fn delete(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<bool, ConnectorServiceError>;

    /// Lists enriched metadata for this user's registrations. Default empty
    /// keeps lightweight test doubles source-compatible.
    async fn metadata_for_user(
        &self,
        _user_id: Uuid,
    ) -> Result<Vec<RegistrationMetadata>, ConnectorServiceError> {
        Ok(Vec::new())
    }

    /// Records display/team labels after registration.
    async fn update_profile(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
        _display_name: Option<&str>,
        _team_name: Option<&str>,
    ) -> Result<(), ConnectorServiceError> {
        Ok(())
    }

    /// Records sync lifecycle state (`syncing|ok|error`) plus last error.
    async fn record_sync_state(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
        _sync_state: &str,
        _last_error: Option<&str>,
    ) -> Result<(), ConnectorServiceError> {
        Ok(())
    }
}

/// One ClickUp team returned by guided discovery.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ClickUpTeamChoice {
    /// ClickUp team id.
    pub id: String,
    /// ClickUp team name.
    pub name: String,
}

/// One ClickUp list returned by guided discovery.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ClickUpListChoice {
    /// ClickUp list id.
    pub id: String,
    /// ClickUp list name.
    pub name: String,
    /// Owning ClickUp team id.
    pub team_id: String,
    /// Owning space name, when known.
    pub space_name: Option<String>,
}

/// Result of guided ClickUp discovery (`POST /connectors/clickup/discover`).
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct ClickUpDiscovery {
    /// Teams visible to the token.
    pub teams: Vec<ClickUpTeamChoice>,
    /// Lists visible to the token.
    pub lists: Vec<ClickUpListChoice>,
}

/// Validates a ClickUp API token and lists selectable teams/lists.
#[async_trait]
pub trait ClickUpDiscoveryPort: Send + Sync {
    /// Runs discovery against ClickUp without persisting the credential.
    async fn discover(&self, api_token: &str) -> Result<ClickUpDiscovery, ConnectorServiceError>;
}

/// Token response of the ClickUp OAuth code exchange.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ClickUpOAuthToken {
    /// OAuth access token.
    pub access_token: String,
}

/// ClickUp OAuth2 authorization-code port.
#[async_trait]
pub trait ClickUpOAuthPort: Send + Sync {
    /// Builds the ClickUp consent URL bound to `state`.
    fn authorization_url(
        &self,
        state: &str,
        redirect_uri: &str,
    ) -> Result<String, ConnectorServiceError>;
    /// Exchanges an authorization code for an access token.
    async fn exchange_code(&self, code: &str) -> Result<ClickUpOAuthToken, ConnectorServiceError>;
}

/// Insert payload for one ingested external task.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewExternalTask {
    /// Source connector registration id.
    pub connector_id: Uuid,
    /// Isolated workspace tag.
    pub workspace_tag: String,
    /// Platform task id.
    pub external_id: String,
    /// Pillar key stamped from the registration.
    pub pillar_key: String,
    /// Task title.
    pub title: String,
    /// Deadline boundary.
    pub due_at: Option<DateTime<Utc>>,
    /// Persisted lifecycle status string.
    pub status: String,
    /// Priority wire label (`urgent|high|normal|low`), when known.
    pub priority: Option<String>,
    /// Platform list name.
    pub list_name: Option<String>,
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
}

/// Outcome of an idempotent external-task upsert.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum UpsertOutcome {
    /// A new row was inserted.
    Inserted(Uuid),
    /// An existing row changed and was updated.
    Updated(Uuid),
    /// The incoming delta matched the stored row.
    Unchanged(Uuid),
}

impl UpsertOutcome {
    /// The stored external task id.
    #[must_use]
    pub const fn task_id(self) -> Uuid {
        match self {
            Self::Inserted(id) | Self::Updated(id) | Self::Unchanged(id) => id,
        }
    }

    /// Whether the stored row changed (a `task.synced` event is due).
    #[must_use]
    pub const fn changed(self) -> bool {
        matches!(self, Self::Inserted(_) | Self::Updated(_))
    }
}

/// A persisted `external_tasks` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExternalTaskRecord {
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
    /// Persisted lifecycle status.
    pub status: String,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
    /// Priority wire label (`urgent|high|normal|low`), when known.
    pub priority: Option<String>,
    /// Platform list name.
    pub list_name: Option<String>,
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

/// Status bucket filter accepted by the external-task list endpoint.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum TaskStatusFilter {
    /// Open / in-progress tasks.
    Open,
    /// Completed / cancelled tasks.
    Done,
    /// Every task regardless of status (default, preserves legacy listing).
    #[default]
    All,
}

impl TaskStatusFilter {
    /// Parses `open|done|all`.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim().to_ascii_lowercase().as_str() {
            "open" => Some(Self::Open),
            "done" => Some(Self::Done),
            "all" => Some(Self::All),
            _ => None,
        }
    }
}

/// Filter/query parsed for `GET /connectors/external-tasks`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExternalTaskFilter {
    /// Optional workspace tag filter.
    pub workspace_tag: Option<String>,
    /// Status bucket (`open|done|all`).
    pub status: TaskStatusFilter,
    /// Only tasks due strictly before this instant.
    pub due_before: Option<DateTime<Utc>>,
    /// Page size (1..=200, default 50).
    pub limit: u32,
    /// Opaque pagination cursor from a previous page.
    pub cursor: Option<String>,
}

impl Default for ExternalTaskFilter {
    fn default() -> Self {
        Self {
            workspace_tag: None,
            status: TaskStatusFilter::Open,
            due_before: None,
            limit: DEFAULT_TASK_PAGE_LIMIT,
            cursor: None,
        }
    }
}

/// Default external-task page size.
pub const DEFAULT_TASK_PAGE_LIMIT: u32 = 50;
/// Maximum external-task page size.
pub const MAX_TASK_PAGE_LIMIT: u32 = 200;

/// Paginated external-task list plus workspace totals.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExternalTaskPage {
    /// Tasks in the requested page.
    pub tasks: Vec<ExternalTaskRecord>,
    /// Open/in-progress tasks in this workspace scope (ignores status/due filters).
    pub total_open: u64,
    /// Completed/cancelled tasks in this workspace scope.
    pub total_done: u64,
    /// Cursor for the next page, when more rows remain.
    pub next_cursor: Option<String>,
}

/// Tenanted persistence for `external_tasks` (Doc 07 §2).
#[async_trait]
pub trait ExternalTaskRepository: Send + Sync {
    /// Transactionally deduplicates on
    /// `(user_id, connector_id, workspace_tag, external_id)` and inserts or
    /// updates the row.
    async fn upsert(
        &self,
        user_id: Uuid,
        task: &NewExternalTask,
    ) -> Result<UpsertOutcome, ConnectorServiceError>;

    /// Loads one row owned by this user.
    async fn get_for_user(
        &self,
        user_id: Uuid,
        task_id: Uuid,
    ) -> Result<Option<ExternalTaskRecord>, ConnectorServiceError>;

    /// Updates the status of one row owned by this user.
    async fn update_status(
        &self,
        user_id: Uuid,
        task_id: Uuid,
        status: &str,
    ) -> Result<bool, ConnectorServiceError>;

    /// Lists this user's tasks, optionally filtered by workspace tag.
    async fn list_for_user(
        &self,
        user_id: Uuid,
        workspace_tag: Option<&str>,
    ) -> Result<Vec<ExternalTaskRecord>, ConnectorServiceError>;
}

/// Payload of the `task.synced` domain event (Doc 07 §3.3 name contract).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ConnectorEvent {
    /// Isolated workspace tag the task belongs to.
    pub workspace_tag: String,
    /// Pillar key stamped at ingest.
    pub pillar_key: String,
    /// Platform task id.
    pub external_id: String,
    /// Task title.
    pub title: String,
    /// Synced lifecycle status.
    pub status: String,
}

impl ConnectorEvent {
    /// The Doc 07 §3.3 dotted event name.
    pub const EVENT_NAME: &'static str = "task.synced";
}

/// Publishes `task.synced` after an ingest or status sync.
#[async_trait]
pub trait ConnectorEventPublisher: Send + Sync {
    /// Publishes one event for `user_id`; publishing must not fail the sync.
    async fn publish(&self, user_id: Uuid, event: ConnectorEvent);
}

/// Per-connector rate-limit budget (Doc 03 §1).
pub trait ConnectorRateLimiter: Send + Sync {
    /// Evaluates and consumes one request slot for `connector_id`.
    fn check(&self, connector_id: Uuid, now: DateTime<Utc>) -> BudgetDecision;
}

/// Persists the sync cursor per connector (Doc 03 §1 "sync cursor states").
#[async_trait]
pub trait SyncCursorStore: Send + Sync {
    /// Loads the encoded cursor, if any.
    async fn get(&self, connector_id: Uuid) -> Result<Option<String>, ConnectorServiceError>;

    /// Stores the encoded cursor.
    async fn set(&self, connector_id: Uuid, cursor: &str) -> Result<(), ConnectorServiceError>;

    /// Clears the cursor once a sync run completed its last page.
    async fn clear(&self, connector_id: Uuid) -> Result<(), ConnectorServiceError>;
}

/// Platform webhook signature verification and payload decoding.
pub trait ConnectorWebhookCodec: Send + Sync {
    /// Verifies `signature` over the raw `body` using the registration secret.
    fn verify(&self, secret: &str, signature: &str, body: &[u8]) -> bool;

    /// Decodes a platform-shaped webhook body into the platform task ids it
    /// affects; the service fetches each task snapshot through the adapter
    /// before mapping it (ClickUp task webhooks carry `task_id` +
    /// `history_items`, never a full task object).
    fn decode_task_ids(&self, body: &[u8]) -> Result<Vec<String>, NetError>;
}

/// Time source injected into the connector service.
pub trait ConnectorClock: Send + Sync {
    /// The current instant.
    fn now(&self) -> DateTime<Utc>;
}
