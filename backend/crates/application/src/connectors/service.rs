//! Connector SDK use-case service (TASK-205A; Doc 03 External Integrations
//! §1–2): registration + encrypted credential vault, multi-workspace ClickUp
//! delta/webhook ingest into `external_tasks`, status/focus-time push-back to
//! the exact source workspace, and `task.synced` emission.

use std::sync::Arc;

use chrono::{DateTime, Duration, Utc};
use lifeos_domain::connectors::{
    Ack, ExternalTaskDelta, ExternalTaskStatus, Mutation, MutationList, SyncCursor,
    WebhookEndpoint, WorkspaceTag,
};
use lifeos_domain::identity::PillarKey;
use uuid::Uuid;

use super::error::ConnectorServiceError;
use super::ports::{
    ClickUpDiscovery, ClickUpDiscoveryPort, ClickUpOAuthPort, ClickUpOAuthToken,
    ConnectorAdapterFactory, ConnectorClock, ConnectorCredentials, ConnectorEvent,
    ConnectorEventPublisher, ConnectorRegistrationRepository, ConnectorWebhookCodec,
    ExternalTaskFilter, ExternalTaskPage, ExternalTaskRecord, ExternalTaskRepository,
    NewExternalTask, RegistrationMetadata, SyncCursorStore, TaskStatusFilter, TokenVault,
    UpsertOutcome, MAX_TASK_PAGE_LIMIT,
};

/// All ports the connector service depends on (Doc 06 §2.2).
pub struct ConnectorPorts {
    /// Registration persistence (`mcp_servers` rows).
    pub registrations: Arc<dyn ConnectorRegistrationRepository>,
    /// AES-256-GCM credential vault.
    pub vault: Arc<dyn TokenVault>,
    /// `external_tasks` persistence.
    pub tasks: Arc<dyn ExternalTaskRepository>,
    /// Builds the adapter bound to one registered workspace.
    pub adapters: Arc<dyn ConnectorAdapterFactory>,
    /// `task.synced` publisher.
    pub events: Arc<dyn ConnectorEventPublisher>,
    /// Sync cursor state between pulls.
    pub cursors: Arc<dyn SyncCursorStore>,
    /// Inbound webhook verification + payload decoding.
    pub webhooks: Arc<dyn ConnectorWebhookCodec>,
    /// Injected clock.
    pub clock: Arc<dyn ConnectorClock>,
    /// Optional guided ClickUp token discovery (API token -> teams/lists).
    pub discovery: Option<Arc<dyn ClickUpDiscoveryPort>>,
    /// Optional ClickUp OAuth2 authorization-code client.
    pub oauth: Option<Arc<dyn ClickUpOAuthPort>>,
}

/// Request to register one independent workspace (e.g. Work vs Private).
#[derive(Debug, Clone)]
pub struct RegisterWorkspace {
    /// Isolated tag (e.g. `career_income`).
    pub workspace_tag: WorkspaceTag,
    /// Pillar key stamped on every ingested task.
    pub pillar_key: PillarKey,
    /// Platform bearer token.
    pub api_token: String,
    /// Optional OAuth2 refresh token.
    pub refresh_token: Option<String>,
    /// Optional access-token expiry.
    pub expires_at: Option<DateTime<Utc>>,
    /// Platform team/workspace id.
    pub team_id: String,
    /// ClickUp list ids scoped to this workspace.
    pub list_ids: Vec<String>,
    /// Public base URL the platform calls back on (the webhook endpoint is
    /// `{webhook_base_url}/api/v1/connectors/clickup/webhook/{connector_id}`).
    pub webhook_base_url: String,
    /// Optional OAuth2 client id for token refresh.
    pub oauth_client_id: Option<String>,
    /// Optional OAuth2 client secret for token refresh.
    pub oauth_client_secret: Option<String>,
    /// Optional human-readable workspace label.
    pub display_name: Option<String>,
    /// Optional ClickUp team name.
    pub team_name: Option<String>,
}

/// Selection made after ClickUp OAuth consent to finish workspace setup.
#[derive(Debug, Clone)]
pub struct ClickUpConnectSelection {
    /// Isolated workspace tag.
    pub workspace_tag: WorkspaceTag,
    /// Pillar key stamped on every ingested task.
    pub pillar_key: PillarKey,
    /// Selected ClickUp team/workspace id.
    pub team_id: String,
    /// Selected ClickUp list ids.
    pub list_ids: Vec<String>,
    /// Public callback base URL for webhook registration.
    pub webhook_base_url: String,
    /// Optional human-readable workspace label.
    pub display_name: Option<String>,
    /// Optional ClickUp team name.
    pub team_name: Option<String>,
}

/// OAuth authorization URL plus CSRF state returned to the client.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ClickUpOAuthStart {
    /// ClickUp consent URL.
    pub url: String,
    /// Opaque state that must be returned on callback.
    pub state: String,
    /// State expiry instant (10 minutes from issue).
    pub expires_at: DateTime<Utc>,
}

/// Redacted summary of one registered workspace (never carries secrets).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WorkspaceSummary {
    /// Registration id.
    pub connector_id: Uuid,
    /// Isolated workspace tag.
    pub workspace_tag: String,
    /// Pillar key stamped on its tasks.
    pub pillar_key: String,
    /// Human-readable workspace display name (A9).
    pub display_name: Option<String>,
    /// ClickUp team name (A9).
    pub team_name: Option<String>,
    /// Sync state: `idle|syncing|ok|error` (A9).
    pub sync_state: String,
    /// Last sync error message, when the last run failed (A9).
    pub last_error: Option<String>,
    /// Last successful sync instant (A9).
    pub last_synced_at: Option<DateTime<Utc>>,
    /// Number of synced tasks in this workspace (A9).
    pub task_count: u64,
}

/// Outcome counts of one ingest run.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct SyncSummary {
    /// Tasks inserted.
    pub ingested: u64,
    /// Tasks updated.
    pub updated: u64,
    /// Deltas that matched the stored row (idempotent replay).
    pub skipped: u64,
}

/// Focus-time log to push back to the source workspace.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FocusLogInput {
    /// Focus duration in seconds (1 second ..= 24 hours).
    pub duration_secs: i64,
    /// When the focus interval started.
    pub started_at: DateTime<Utc>,
}

/// Maximum accepted focus interval (24 hours).
pub const MAX_FOCUS_LOG_SECS: i64 = 86_400;

/// Connector SDK use-case service.
pub struct ConnectorService {
    ports: ConnectorPorts,
}

impl ConnectorService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(ports: ConnectorPorts) -> Self {
        Self { ports }
    }

    /// Registers one workspace: validates credentials, stores them AES-256-GCM
    /// encrypted, authenticates, and registers the callback webhook. Any
    /// failure after the row is created rolls the registration back.
    pub async fn register_workspace(
        &self,
        user_id: Uuid,
        request: RegisterWorkspace,
    ) -> Result<WorkspaceSummary, ConnectorServiceError> {
        validate_registration(&request)?;
        self.ensure_unique_workspace_tag(user_id, &request.workspace_tag)
            .await?;
        let base = request.webhook_base_url.trim().trim_end_matches('/');
        WebhookEndpoint::parse(base)
            .map_err(|error| ConnectorServiceError::Validation(error.to_string()))?;
        let connector_id = self
            .ports
            .registrations
            .create(user_id, &request.workspace_tag)
            .await?;
        let endpoint = format!("{base}/api/v1/connectors/clickup/webhook/{connector_id}");
        let result = self
            .activate_registration(user_id, connector_id, &request, &endpoint)
            .await;
        if let Err(error) = result {
            self.rollback_registration(user_id, connector_id).await;
            return Err(error);
        }
        let tag = request.workspace_tag.as_str().to_owned();
        let clean = |value: &Option<String>| {
            value
                .as_deref()
                .map(str::trim)
                .filter(|value| !value.is_empty())
                .map(str::to_owned)
        };
        let display_name = clean(&request.display_name).unwrap_or_else(|| tag.clone());
        let team_name = clean(&request.team_name);
        if let Err(error) = self
            .ports
            .registrations
            .update_profile(
                user_id,
                connector_id,
                Some(&display_name),
                team_name.as_deref(),
            )
            .await
        {
            self.rollback_registration(user_id, connector_id).await;
            return Err(error);
        }
        Ok(WorkspaceSummary {
            connector_id,
            workspace_tag: tag.clone(),
            pillar_key: request.pillar_key.as_str().to_owned(),
            display_name: Some(display_name),
            team_name,
            sync_state: "idle".to_owned(),
            last_error: None,
            last_synced_at: None,
            task_count: 0,
        })
    }

    async fn activate_registration(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
        request: &RegisterWorkspace,
        endpoint: &str,
    ) -> Result<(), ConnectorServiceError> {
        let endpoint = WebhookEndpoint::parse(endpoint)
            .map_err(|error| ConnectorServiceError::Validation(error.to_string()))?;
        let credentials = ConnectorCredentials {
            workspace_tag: request.workspace_tag.as_str().to_owned(),
            pillar_key: request.pillar_key.as_str().to_owned(),
            api_token: request.api_token.trim().to_owned(),
            refresh_token: request
                .refresh_token
                .as_ref()
                .map(|token| token.trim().to_owned())
                .filter(|token| !token.is_empty()),
            expires_at_unix: request.expires_at.map(|instant| instant.timestamp()),
            webhook_secret: generate_webhook_secret(),
            team_id: request.team_id.trim().to_owned(),
            list_ids: request
                .list_ids
                .iter()
                .map(|list| list.trim().to_owned())
                .filter(|list| !list.is_empty())
                .collect(),
            webhook_endpoint: Some(endpoint.as_str().to_owned()),
            oauth_client_id: request.oauth_client_id.clone(),
            oauth_client_secret: request.oauth_client_secret.clone(),
        };
        self.ports
            .vault
            .store(user_id, connector_id, &credentials)
            .await?;
        let adapter = self
            .ports
            .adapters
            .adapter_for(user_id, connector_id)
            .await?;
        let _session = adapter.authenticate().await?;
        adapter.register_webhook(&endpoint).await?;
        Ok(())
    }

    async fn rollback_registration(&self, user_id: Uuid, connector_id: Uuid) {
        if let Err(error) = self.ports.vault.delete(user_id, connector_id).await {
            tracing::warn!(%error, %connector_id, "connector vault rollback failed");
        }
        if let Err(error) = self.ports.registrations.delete(user_id, connector_id).await {
            tracing::warn!(%error, %connector_id, "connector registration rollback failed");
        }
    }

    /// Lists this user's registered workspaces (redacted; decrypted only to
    /// read the non-secret tag and pillar).
    pub async fn list_workspaces(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<WorkspaceSummary>, ConnectorServiceError> {
        let ids = self.ports.registrations.list_ids(user_id).await?;
        let metadata: std::collections::HashMap<Uuid, RegistrationMetadata> = self
            .ports
            .registrations
            .metadata_for_user(user_id)
            .await?
            .into_iter()
            .map(|item| (item.connector_id, item))
            .collect();
        let mut summaries = Vec::with_capacity(ids.len());
        for connector_id in ids {
            let Some(credentials) = self.ports.vault.load(user_id, connector_id).await? else {
                continue;
            };
            let meta = metadata.get(&connector_id).cloned().unwrap_or_default();
            let sync_state = if meta.sync_state.trim().is_empty() {
                "idle".to_owned()
            } else {
                meta.sync_state
            };
            summaries.push(WorkspaceSummary {
                connector_id,
                workspace_tag: credentials.workspace_tag,
                pillar_key: credentials.pillar_key,
                display_name: meta.display_name,
                team_name: meta.team_name,
                sync_state,
                last_error: meta.last_error,
                last_synced_at: meta.last_synced_at,
                task_count: meta.task_count,
            });
        }
        Ok(summaries)
    }

    /// Deletes a registration together with its encrypted credentials.
    pub async fn unregister_workspace(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<bool, ConnectorServiceError> {
        let deleted = self
            .ports
            .registrations
            .delete(user_id, connector_id)
            .await?;
        if deleted {
            self.ports.vault.delete(user_id, connector_id).await?;
        }
        Ok(deleted)
    }

    /// Runs one delta-sync pass for a registered workspace: `pull_deltas`
    /// from the stored cursor, idempotent upserts stamped with this
    /// workspace's tag + pillar, `task.synced` per changed task, and cursor
    /// persistence.
    pub async fn sync_workspace(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<SyncSummary, ConnectorServiceError> {
        let owned = self
            .ports
            .registrations
            .exists(user_id, connector_id)
            .await?;
        if !owned {
            return Err(ConnectorServiceError::NotFound(format!(
                "connector registration {connector_id} not found"
            )));
        }
        let _ = self
            .ports
            .registrations
            .record_sync_state(user_id, connector_id, "syncing", None)
            .await;
        let result = self.sync_workspace_inner(user_id, connector_id).await;
        match &result {
            Ok(_) => {
                if let Err(error) = self
                    .ports
                    .registrations
                    .record_sync_state(user_id, connector_id, "ok", None)
                    .await
                {
                    tracing::warn!(%error, %connector_id, "failed to record connector sync ok state");
                }
            }
            Err(error) => {
                tracing::warn!(%error, %connector_id, "connector sync failed");
                let detail = error.to_string();
                if let Err(record_error) = self
                    .ports
                    .registrations
                    .record_sync_state(user_id, connector_id, "error", Some(&detail))
                    .await
                {
                    tracing::warn!(%record_error, %connector_id, "failed to record connector sync error state");
                }
            }
        }
        result
    }

    async fn sync_workspace_inner(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<SyncSummary, ConnectorServiceError> {
        let credentials = self
            .ports
            .vault
            .load(user_id, connector_id)
            .await?
            .ok_or_else(|| {
                ConnectorServiceError::NotFound("connector credentials not found".to_owned())
            })?;
        let encoded = self.ports.cursors.get(connector_id).await?;
        let cursor = encoded
            .as_deref()
            .and_then(SyncCursor::decode)
            .unwrap_or_else(SyncCursor::initial);
        let adapter = self
            .ports
            .adapters
            .adapter_for(user_id, connector_id)
            .await?;
        let _session = adapter.authenticate().await?;
        let delta_set = adapter.pull_deltas(&cursor).await?;
        // Ingest first: the cursor only advances once the page is persisted, so
        // a failed ingest is retried instead of silently skipping deltas.
        let summary = self
            .ingest_deltas(user_id, connector_id, &credentials, delta_set.tasks)
            .await?;
        match &delta_set.next_cursor {
            Some(next) => self.ports.cursors.set(connector_id, &next.encode()).await?,
            None => self.ports.cursors.clear(connector_id).await?,
        }
        Ok(summary)
    }

    /// Ingests one signed inbound webhook body for `connector_id`. The
    /// signature is verified against the registration's encrypted secret
    /// before any task is touched.
    pub async fn ingest_webhook(
        &self,
        connector_id: Uuid,
        signature: &str,
        body: &[u8],
    ) -> Result<SyncSummary, ConnectorServiceError> {
        let owner = self
            .ports
            .registrations
            .owner_of(connector_id)
            .await?
            .ok_or_else(|| {
                ConnectorServiceError::NotFound("connector registration not found".to_owned())
            })?;
        let credentials = self
            .ports
            .vault
            .load(owner, connector_id)
            .await?
            .ok_or_else(|| {
                ConnectorServiceError::NotFound("connector credentials not found".to_owned())
            })?;
        if !self
            .ports
            .webhooks
            .verify(&credentials.webhook_secret, signature, body)
        {
            return Err(ConnectorServiceError::InvalidSignature);
        }
        let task_ids = self.ports.webhooks.decode_task_ids(body)?;
        if task_ids.is_empty() {
            return Ok(SyncSummary::default());
        }
        let adapter = self.ports.adapters.adapter_for(owner, connector_id).await?;
        let mut deltas = Vec::with_capacity(task_ids.len());
        let mut out_of_scope = 0u64;
        for external_id in task_ids {
            let delta = adapter.fetch_task(&external_id).await?;
            // A signed webhook for a task outside this registration's
            // configured lists must not pick up its workspace_tag + pillar_key
            // (same isolation as the list-scoped delta pull).
            if let Some(list_id) = delta.list_id.as_deref() {
                if !credentials.list_ids.is_empty()
                    && !credentials
                        .list_ids
                        .iter()
                        .any(|allowed| allowed == list_id)
                {
                    out_of_scope += 1;
                    continue;
                }
            }
            deltas.push(delta);
        }
        let mut summary = self
            .ingest_deltas(owner, connector_id, &credentials, deltas)
            .await?;
        summary.skipped += out_of_scope;
        Ok(summary)
    }

    async fn ingest_deltas(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
        credentials: &ConnectorCredentials,
        deltas: Vec<ExternalTaskDelta>,
    ) -> Result<SyncSummary, ConnectorServiceError> {
        let workspace_tag = WorkspaceTag::parse(&credentials.workspace_tag).map_err(|error| {
            ConnectorServiceError::store(format!("stored workspace tag invalid: {error}"))
        })?;
        let pillar_key = PillarKey::parse(&credentials.pillar_key).ok_or_else(|| {
            ConnectorServiceError::store(format!(
                "stored pillar key invalid: {}",
                credentials.pillar_key
            ))
        })?;
        let mut summary = SyncSummary::default();
        for delta in deltas {
            if delta.external_id.trim().is_empty() {
                return Err(ConnectorServiceError::Validation(
                    "external task id must not be empty".to_owned(),
                ));
            }
            if delta.title.trim().is_empty() {
                return Err(ConnectorServiceError::Validation(
                    "external task title must not be empty".to_owned(),
                ));
            }
            let new_task = NewExternalTask {
                connector_id,
                workspace_tag: workspace_tag.as_str().to_owned(),
                external_id: delta.external_id.clone(),
                pillar_key: pillar_key.as_str().to_owned(),
                title: delta.title.clone(),
                due_at: delta.due_at,
                status: delta.status.as_str().to_owned(),
                priority: delta.priority_hint.map(|hint| hint.as_str().to_owned()),
                list_name: delta.list_name.clone(),
                url: delta.url.clone(),
                description: delta.description.clone(),
                assignee_name: delta.assignee_name.clone(),
                completed_at: delta.completed_at,
                parent_id: delta.parent_id.clone(),
            };
            let outcome = self.ports.tasks.upsert(user_id, &new_task).await?;
            match outcome {
                UpsertOutcome::Inserted(_) => summary.ingested += 1,
                UpsertOutcome::Updated(_) => summary.updated += 1,
                UpsertOutcome::Unchanged(_) => summary.skipped += 1,
            }
            if outcome.changed() {
                self.ports
                    .events
                    .publish(
                        user_id,
                        ConnectorEvent {
                            workspace_tag: new_task.workspace_tag,
                            pillar_key: new_task.pillar_key,
                            external_id: new_task.external_id,
                            title: new_task.title,
                            status: new_task.status,
                        },
                    )
                    .await;
            }
        }
        Ok(summary)
    }

    /// Completes an external task in LifeOS and pushes the status mutation
    /// back to the exact source workspace (TASK-205A acceptance criterion).
    pub async fn complete_task(
        &self,
        user_id: Uuid,
        task_id: Uuid,
    ) -> Result<ExternalTaskRecord, ConnectorServiceError> {
        self.push_status(user_id, task_id, ExternalTaskStatus::Complete)
            .await
    }

    /// Reopens a completed task (A10): pushes `open` back to the source
    /// workspace and refreshes the local row.
    pub async fn reopen_task(
        &self,
        user_id: Uuid,
        task_id: Uuid,
    ) -> Result<ExternalTaskRecord, ConnectorServiceError> {
        self.push_status(user_id, task_id, ExternalTaskStatus::Open)
            .await
    }

    /// Sets (or, with `None`, reads) an external task status (A10).
    pub async fn set_task_status(
        &self,
        user_id: Uuid,
        task_id: Uuid,
        status: Option<ExternalTaskStatus>,
    ) -> Result<ExternalTaskRecord, ConnectorServiceError> {
        match status {
            Some(status) => self.push_status(user_id, task_id, status).await,
            None => self.load_owned_task(user_id, task_id).await,
        }
    }

    async fn push_status(
        &self,
        user_id: Uuid,
        task_id: Uuid,
        status: ExternalTaskStatus,
    ) -> Result<ExternalTaskRecord, ConnectorServiceError> {
        let task = self.load_owned_task(user_id, task_id).await?;
        if task.status == status.as_str() {
            return Ok(task);
        }
        let adapter = self
            .ports
            .adapters
            .adapter_for(user_id, task.connector_id)
            .await?;
        let _session = adapter.authenticate().await?;
        let mutation = Mutation::SetStatus {
            external_id: task.external_id.clone(),
            status,
        };
        let ack = adapter
            .push_mutations(MutationList::single(mutation))
            .await?;
        ensure_accepted(&ack, &task.external_id)?;
        let updated = self
            .ports
            .tasks
            .update_status(user_id, task_id, status.as_str())
            .await?;
        if !updated {
            return Err(ConnectorServiceError::NotFound(
                "external task disappeared during status update".to_owned(),
            ));
        }
        let refreshed = self.load_owned_task(user_id, task_id).await?;
        self.ports
            .events
            .publish(
                user_id,
                ConnectorEvent {
                    workspace_tag: refreshed.workspace_tag.clone(),
                    pillar_key: refreshed.pillar_key.clone(),
                    external_id: refreshed.external_id.clone(),
                    title: refreshed.title.clone(),
                    status: refreshed.status.clone(),
                },
            )
            .await;
        Ok(refreshed)
    }

    /// Runs guided ClickUp discovery with a user-supplied personal token.
    pub async fn discover_clickup(
        &self,
        api_token: &str,
    ) -> Result<ClickUpDiscovery, ConnectorServiceError> {
        let token = api_token.trim();
        if token.is_empty() {
            return Err(ConnectorServiceError::Validation(
                "api_token must not be empty".to_owned(),
            ));
        }
        let discovery = self.ports.discovery.as_ref().ok_or_else(|| {
            ConnectorServiceError::Unavailable(
                "clickup discovery is not configured on this instance".to_owned(),
            )
        })?;
        discovery.discover(token).await
    }

    /// Starts ClickUp OAuth consent for this user (A5/A9).
    #[allow(clippy::unused_async, clippy::unused_async_trait_impl)] // authorization URL synthesis is synchronous
    pub async fn start_clickup_oauth(
        &self,
        user_id: Uuid,
        redirect_uri: &str,
    ) -> Result<ClickUpOAuthStart, ConnectorServiceError> {
        let redirect = redirect_uri.trim();
        if redirect.is_empty() {
            return Err(ConnectorServiceError::Validation(
                "redirect_uri must not be empty".to_owned(),
            ));
        }
        let oauth = self.ports.oauth.as_ref().ok_or_else(|| {
            ConnectorServiceError::Unavailable(
                "clickup oauth is not configured on this instance".to_owned(),
            )
        })?;
        let state = format!("{user_id}:{}", Uuid::new_v4().simple());
        let url = oauth.authorization_url(&state, redirect)?;
        let expires_at = self.ports.clock.now() + Duration::minutes(10);
        Ok(ClickUpOAuthStart {
            url,
            state,
            expires_at,
        })
    }

    /// Finishes ClickUp OAuth: validates state ownership, exchanges the code,
    /// and registers the selected workspace through the standard pipeline.
    pub async fn complete_clickup_oauth(
        &self,
        user_id: Uuid,
        selection: ClickUpConnectSelection,
        code: &str,
        state: &str,
    ) -> Result<WorkspaceSummary, ConnectorServiceError> {
        validate_oauth_state(user_id, state)?;
        let code = code.trim();
        if code.is_empty() {
            return Err(ConnectorServiceError::Validation(
                "code must not be empty".to_owned(),
            ));
        }
        let oauth = self.ports.oauth.as_ref().ok_or_else(|| {
            ConnectorServiceError::Unavailable(
                "clickup oauth is not configured on this instance".to_owned(),
            )
        })?;
        let token: ClickUpOAuthToken = oauth.exchange_code(code).await?;
        let request = RegisterWorkspace {
            workspace_tag: selection.workspace_tag,
            pillar_key: selection.pillar_key,
            api_token: token.access_token,
            refresh_token: None,
            expires_at: None,
            team_id: selection.team_id,
            list_ids: selection.list_ids,
            webhook_base_url: selection.webhook_base_url,
            oauth_client_id: None,
            oauth_client_secret: None,
            display_name: selection.display_name,
            team_name: selection.team_name,
        };
        self.register_workspace(user_id, request).await
    }

    /// Pushes a LifeOS focus interval to the exact source workspace as a
    /// time-tracking mutation (Doc 03 §2).
    pub async fn log_focus_time(
        &self,
        user_id: Uuid,
        task_id: Uuid,
        input: FocusLogInput,
    ) -> Result<Ack, ConnectorServiceError> {
        if input.duration_secs <= 0 || input.duration_secs > MAX_FOCUS_LOG_SECS {
            return Err(ConnectorServiceError::Validation(format!(
                "duration_secs must be between 1 and {MAX_FOCUS_LOG_SECS}"
            )));
        }
        let task = self.load_owned_task(user_id, task_id).await?;
        let adapter = self
            .ports
            .adapters
            .adapter_for(user_id, task.connector_id)
            .await?;
        let _session = adapter.authenticate().await?;
        let mutation = Mutation::LogFocus {
            external_id: task.external_id.clone(),
            duration_secs: input.duration_secs,
            started_at: input.started_at,
        };
        let ack = adapter
            .push_mutations(MutationList::single(mutation))
            .await?;
        ensure_accepted(&ack, &task.external_id)?;
        Ok(ack)
    }

    /// Lists this user's synced external tasks, optionally filtered by
    /// workspace tag (AC isolation checks).
    pub async fn list_tasks(
        &self,
        user_id: Uuid,
        workspace_tag: Option<&str>,
    ) -> Result<Vec<ExternalTaskRecord>, ConnectorServiceError> {
        let filter = match workspace_tag {
            Some(raw) => Some(
                WorkspaceTag::parse(raw)
                    .map_err(|error| ConnectorServiceError::Validation(error.to_string()))?,
            ),
            None => None,
        };
        self.ports
            .tasks
            .list_for_user(user_id, filter.as_ref().map(WorkspaceTag::as_str))
            .await
    }

    /// Lists external tasks with A8 filters, totals, and cursor pagination.
    pub async fn list_tasks_filtered(
        &self,
        user_id: Uuid,
        filter: ExternalTaskFilter,
    ) -> Result<ExternalTaskPage, ConnectorServiceError> {
        if filter.limit == 0 || filter.limit > MAX_TASK_PAGE_LIMIT {
            return Err(ConnectorServiceError::Validation(format!(
                "limit must be between 1 and {MAX_TASK_PAGE_LIMIT}"
            )));
        }
        let tag = match filter.workspace_tag.as_deref().map(str::trim) {
            Some(raw) if !raw.is_empty() => Some(
                WorkspaceTag::parse(raw)
                    .map_err(|error| ConnectorServiceError::Validation(error.to_string()))?,
            ),
            _ => None,
        };
        let offset = match filter.cursor.as_deref() {
            Some(raw) => decode_task_cursor(raw)?,
            None => 0,
        };
        let rows = self
            .ports
            .tasks
            .list_for_user(user_id, tag.as_ref().map(WorkspaceTag::as_str))
            .await?;
        let mut total_open = 0u64;
        let mut total_done = 0u64;
        for row in &rows {
            if is_done_status(&row.status) {
                total_done += 1;
            } else {
                total_open += 1;
            }
        }
        let mut filtered: Vec<ExternalTaskRecord> = rows
            .into_iter()
            .filter(|row| match filter.status {
                TaskStatusFilter::Open => !is_done_status(&row.status),
                TaskStatusFilter::Done => is_done_status(&row.status),
                TaskStatusFilter::All => true,
            })
            .filter(|row| {
                filter
                    .due_before
                    .is_none_or(|cutoff| row.due_at.is_some_and(|due_at| due_at < cutoff))
            })
            .collect();
        filtered.sort_by(|left, right| {
            compare_due(left.due_at, right.due_at)
                .then_with(|| left.external_id.cmp(&right.external_id))
                .then_with(|| left.id.cmp(&right.id))
        });
        let total_filtered = filtered.len();
        let start = offset.min(total_filtered);
        let end = start
            .saturating_add(filter.limit as usize)
            .min(total_filtered);
        let tasks = filtered[start..end].to_vec();
        let next_cursor = if end < total_filtered {
            Some(format!("v1:{end}"))
        } else {
            None
        };
        Ok(ExternalTaskPage {
            tasks,
            total_open,
            total_done,
            next_cursor,
        })
    }

    async fn load_owned_task(
        &self,
        user_id: Uuid,
        task_id: Uuid,
    ) -> Result<ExternalTaskRecord, ConnectorServiceError> {
        self.ports
            .tasks
            .get_for_user(user_id, task_id)
            .await?
            .ok_or_else(|| {
                ConnectorServiceError::NotFound(format!("external task {task_id} not found"))
            })
    }

    async fn ensure_unique_workspace_tag(
        &self,
        user_id: Uuid,
        workspace_tag: &WorkspaceTag,
    ) -> Result<(), ConnectorServiceError> {
        for connector_id in self.ports.registrations.list_ids(user_id).await? {
            if let Some(credentials) = self.ports.vault.load(user_id, connector_id).await? {
                if credentials.workspace_tag == workspace_tag.as_str() {
                    return Err(ConnectorServiceError::Validation(format!(
                        "workspace tag '{}' is already registered",
                        workspace_tag.as_str()
                    )));
                }
            }
        }
        Ok(())
    }
}

fn is_done_status(status: &str) -> bool {
    matches!(
        ExternalTaskStatus::parse(status),
        Some(ExternalTaskStatus::Complete | ExternalTaskStatus::Cancelled)
    )
}

fn compare_due(left: Option<DateTime<Utc>>, right: Option<DateTime<Utc>>) -> std::cmp::Ordering {
    match (left, right) {
        (Some(a), Some(b)) => a.cmp(&b),
        (Some(_), None) => std::cmp::Ordering::Less,
        (None, Some(_)) => std::cmp::Ordering::Greater,
        (None, None) => std::cmp::Ordering::Equal,
    }
}

fn decode_task_cursor(raw: &str) -> Result<usize, ConnectorServiceError> {
    let trimmed = raw.trim();
    let offset = trimmed
        .strip_prefix("v1:")
        .ok_or_else(|| ConnectorServiceError::Validation("invalid cursor".to_owned()))?
        .parse::<usize>()
        .map_err(|_| ConnectorServiceError::Validation("invalid cursor".to_owned()))?;
    Ok(offset)
}

fn validate_oauth_state(user_id: Uuid, state: &str) -> Result<(), ConnectorServiceError> {
    let prefix = format!("{user_id}:");
    let Some(rest) = state.trim().strip_prefix(&prefix) else {
        return Err(ConnectorServiceError::Validation(
            "oauth state does not belong to this user".to_owned(),
        ));
    };
    if rest.trim().is_empty() {
        return Err(ConnectorServiceError::Validation(
            "oauth state is invalid".to_owned(),
        ));
    }
    Ok(())
}

fn ensure_accepted(ack: &Ack, external_id: &str) -> Result<(), ConnectorServiceError> {
    if ack.accepts(external_id) {
        return Ok(());
    }
    let reason = ack
        .rejected
        .iter()
        .find(|rejected| rejected.external_id == external_id)
        .map_or_else(
            || "not acknowledged by the platform".to_owned(),
            |rejected| rejected.reason.clone(),
        );
    Err(ConnectorServiceError::Rejected(format!(
        "{external_id}: {reason}"
    )))
}

fn validate_registration(request: &RegisterWorkspace) -> Result<(), ConnectorServiceError> {
    if request.api_token.trim().is_empty() {
        return Err(ConnectorServiceError::Validation(
            "api_token must not be empty".to_owned(),
        ));
    }
    if request.team_id.trim().is_empty() {
        return Err(ConnectorServiceError::Validation(
            "team_id must not be empty".to_owned(),
        ));
    }
    if request.list_ids.iter().all(|list| list.trim().is_empty()) {
        return Err(ConnectorServiceError::Validation(
            "list_ids must contain at least one non-empty list id".to_owned(),
        ));
    }
    if request.webhook_base_url.trim().is_empty() {
        return Err(ConnectorServiceError::Validation(
            "webhook_base_url must not be empty".to_owned(),
        ));
    }
    Ok(())
}

/// 32 bytes of OS randomness (two v4 UUIDs concatenated as 64 hex chars)
/// used as the per-registration inbound webhook HMAC secret.
fn generate_webhook_secret() -> String {
    format!("{}{}", Uuid::new_v4().simple(), Uuid::new_v4().simple())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::collections::HashMap;
    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::TimeZone;
    use lifeos_domain::connectors::{
        AuthError, DeltaSet, ExternalTaskDelta, ExternalTaskStatus, HookId, NetError, OAuthSession,
    };

    use super::*;
    use crate::connectors::ports::{ConnectorAdapter, RegistrationRef, SyncCursorStore};

    const USER_A: Uuid = Uuid::nil();

    fn user_b() -> Uuid {
        Uuid::from_u128(2)
    }

    fn fixed_now() -> DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 15, 10, 0, 0).unwrap()
    }

    #[derive(Default)]
    struct FakeRegistrations {
        rows: Mutex<Vec<(Uuid, Uuid, String)>>,
    }

    #[async_trait]
    impl ConnectorRegistrationRepository for FakeRegistrations {
        async fn create(
            &self,
            user_id: Uuid,
            workspace_tag: &WorkspaceTag,
        ) -> Result<Uuid, ConnectorServiceError> {
            let id = Uuid::new_v4();
            self.rows
                .lock()
                .unwrap()
                .push((user_id, id, workspace_tag.as_str().to_owned()));
            Ok(id)
        }

        async fn list_ids(&self, user_id: Uuid) -> Result<Vec<Uuid>, ConnectorServiceError> {
            Ok(self
                .rows
                .lock()
                .unwrap()
                .iter()
                .filter(|(user, _, _)| *user == user_id)
                .map(|(_, id, _)| *id)
                .collect())
        }

        async fn list_all(&self) -> Result<Vec<RegistrationRef>, ConnectorServiceError> {
            Ok(self
                .rows
                .lock()
                .unwrap()
                .iter()
                .map(|(user_id, connector_id, _)| RegistrationRef {
                    user_id: *user_id,
                    connector_id: *connector_id,
                })
                .collect())
        }

        async fn owner_of(
            &self,
            connector_id: Uuid,
        ) -> Result<Option<Uuid>, ConnectorServiceError> {
            Ok(self
                .rows
                .lock()
                .unwrap()
                .iter()
                .find(|(_, id, _)| *id == connector_id)
                .map(|(user, _, _)| *user))
        }

        async fn exists(
            &self,
            user_id: Uuid,
            connector_id: Uuid,
        ) -> Result<bool, ConnectorServiceError> {
            Ok(self
                .rows
                .lock()
                .unwrap()
                .iter()
                .any(|(user, id, _)| *user == user_id && *id == connector_id))
        }

        async fn delete(
            &self,
            user_id: Uuid,
            connector_id: Uuid,
        ) -> Result<bool, ConnectorServiceError> {
            let mut rows = self.rows.lock().unwrap();
            let before = rows.len();
            rows.retain(|(user, id, _)| !(*user == user_id && *id == connector_id));
            Ok(rows.len() != before)
        }
    }

    #[derive(Default)]
    struct FakeVault {
        entries: Mutex<HashMap<(Uuid, Uuid), ConnectorCredentials>>,
    }

    #[async_trait]
    impl TokenVault for FakeVault {
        async fn store(
            &self,
            user_id: Uuid,
            connector_id: Uuid,
            credentials: &ConnectorCredentials,
        ) -> Result<(), AuthError> {
            self.entries
                .lock()
                .unwrap()
                .insert((user_id, connector_id), credentials.clone());
            Ok(())
        }

        async fn load(
            &self,
            user_id: Uuid,
            connector_id: Uuid,
        ) -> Result<Option<ConnectorCredentials>, AuthError> {
            Ok(self
                .entries
                .lock()
                .unwrap()
                .get(&(user_id, connector_id))
                .cloned())
        }

        async fn delete(&self, user_id: Uuid, connector_id: Uuid) -> Result<(), AuthError> {
            self.entries
                .lock()
                .unwrap()
                .remove(&(user_id, connector_id));
            Ok(())
        }
    }

    #[derive(Default)]
    struct FakeTasks {
        rows: Mutex<Vec<(Uuid, ExternalTaskRecord)>>,
    }

    #[async_trait]
    impl ExternalTaskRepository for FakeTasks {
        async fn upsert(
            &self,
            user_id: Uuid,
            task: &NewExternalTask,
        ) -> Result<UpsertOutcome, ConnectorServiceError> {
            let mut rows = self.rows.lock().unwrap();
            let existing = rows.iter_mut().find(|(user, row)| {
                *user == user_id
                    && row.connector_id == task.connector_id
                    && row.workspace_tag == task.workspace_tag
                    && row.external_id == task.external_id
            });
            if let Some((_, row)) = existing {
                if row.title == task.title
                    && row.status == task.status
                    && row.due_at == task.due_at
                    && row.priority == task.priority
                    && row.list_name == task.list_name
                    && row.url == task.url
                    && row.description == task.description
                    && row.assignee_name == task.assignee_name
                    && row.completed_at == task.completed_at
                    && row.parent_id == task.parent_id
                {
                    return Ok(UpsertOutcome::Unchanged(row.id));
                }
                row.title.clone_from(&task.title);
                row.status.clone_from(&task.status);
                row.due_at = task.due_at;
                row.pillar_key.clone_from(&task.pillar_key);
                row.priority.clone_from(&task.priority);
                row.list_name.clone_from(&task.list_name);
                row.url.clone_from(&task.url);
                row.description.clone_from(&task.description);
                row.assignee_name.clone_from(&task.assignee_name);
                row.completed_at = task.completed_at;
                row.parent_id.clone_from(&task.parent_id);
                row.updated_at = Utc::now();
                return Ok(UpsertOutcome::Updated(row.id));
            }
            let id = Uuid::new_v4();
            rows.push((
                user_id,
                ExternalTaskRecord {
                    id,
                    connector_id: task.connector_id,
                    workspace_tag: task.workspace_tag.clone(),
                    external_id: task.external_id.clone(),
                    pillar_key: task.pillar_key.clone(),
                    title: task.title.clone(),
                    due_at: task.due_at,
                    status: task.status.clone(),
                    updated_at: Utc::now(),
                    priority: task.priority.clone(),
                    list_name: task.list_name.clone(),
                    url: task.url.clone(),
                    description: task.description.clone(),
                    assignee_name: task.assignee_name.clone(),
                    completed_at: task.completed_at,
                    parent_id: task.parent_id.clone(),
                    sync_state: "synced".to_owned(),
                },
            ));
            Ok(UpsertOutcome::Inserted(id))
        }

        async fn get_for_user(
            &self,
            user_id: Uuid,
            task_id: Uuid,
        ) -> Result<Option<ExternalTaskRecord>, ConnectorServiceError> {
            Ok(self
                .rows
                .lock()
                .unwrap()
                .iter()
                .find(|(user, row)| *user == user_id && row.id == task_id)
                .map(|(_, row)| row.clone()))
        }

        async fn update_status(
            &self,
            user_id: Uuid,
            task_id: Uuid,
            status: &str,
        ) -> Result<bool, ConnectorServiceError> {
            let mut rows = self.rows.lock().unwrap();
            let found = rows
                .iter_mut()
                .find(|(user, row)| *user == user_id && row.id == task_id);
            if let Some((_, row)) = found {
                status.clone_into(&mut row.status);
                row.updated_at = Utc::now();
                return Ok(true);
            }
            Ok(false)
        }

        async fn list_for_user(
            &self,
            user_id: Uuid,
            workspace_tag: Option<&str>,
        ) -> Result<Vec<ExternalTaskRecord>, ConnectorServiceError> {
            Ok(self
                .rows
                .lock()
                .unwrap()
                .iter()
                .filter(|(user, row)| {
                    *user == user_id && workspace_tag.is_none_or(|tag| row.workspace_tag == tag)
                })
                .map(|(_, row)| row.clone())
                .collect())
        }
    }

    #[derive(Default)]
    struct FakeAdapter {
        deltas: Mutex<Vec<ExternalTaskDelta>>,
        next_cursor: Mutex<Option<SyncCursor>>,
        pulled: Mutex<usize>,
        pushed: Mutex<Vec<MutationList>>,
        webhook_endpoints: Mutex<Vec<String>>,
    }

    #[async_trait]
    impl ConnectorAdapter for FakeAdapter {
        async fn authenticate(&self) -> Result<OAuthSession, AuthError> {
            Ok(OAuthSession {
                access_token: "fake-token".to_owned(),
                refresh_token: None,
                expires_at: None,
            })
        }

        async fn register_webhook(&self, endpoint: &WebhookEndpoint) -> Result<HookId, NetError> {
            self.webhook_endpoints
                .lock()
                .unwrap()
                .push(endpoint.as_str().to_owned());
            Ok(HookId::parse("hook-fake").unwrap())
        }

        async fn pull_deltas(&self, _cursor: &SyncCursor) -> Result<DeltaSet, NetError> {
            *self.pulled.lock().unwrap() += 1;
            Ok(DeltaSet {
                tasks: self.deltas.lock().unwrap().clone(),
                next_cursor: self.next_cursor.lock().unwrap().clone(),
            })
        }

        async fn push_mutations(&self, mutations: MutationList) -> Result<Ack, NetError> {
            let accepted = mutations
                .mutations
                .iter()
                .map(|mutation| mutation.external_id().to_owned())
                .collect();
            self.pushed.lock().unwrap().push(mutations);
            Ok(Ack {
                accepted,
                rejected: Vec::new(),
            })
        }

        async fn fetch_task(&self, external_id: &str) -> Result<ExternalTaskDelta, NetError> {
            self.deltas
                .lock()
                .unwrap()
                .iter()
                .find(|delta| delta.external_id == external_id)
                .cloned()
                .ok_or_else(|| NetError::Status { status: 404 })
        }
    }

    #[derive(Default)]
    struct FakeFactory {
        adapters: Mutex<HashMap<Uuid, Arc<FakeAdapter>>>,
    }

    impl FakeFactory {
        fn adapter(&self, connector_id: Uuid) -> Arc<FakeAdapter> {
            Arc::clone(
                self.adapters
                    .lock()
                    .unwrap()
                    .entry(connector_id)
                    .or_insert_with(|| Arc::new(FakeAdapter::default())),
            )
        }
    }

    #[async_trait]
    impl ConnectorAdapterFactory for FakeFactory {
        async fn adapter_for(
            &self,
            _user_id: Uuid,
            connector_id: Uuid,
        ) -> Result<Arc<dyn ConnectorAdapter>, ConnectorServiceError> {
            Ok(self.adapter(connector_id))
        }
    }

    #[derive(Default)]
    struct RecordingPublisher {
        events: Mutex<Vec<(Uuid, ConnectorEvent)>>,
    }

    #[async_trait]
    impl ConnectorEventPublisher for RecordingPublisher {
        async fn publish(&self, user_id: Uuid, event: ConnectorEvent) {
            self.events.lock().unwrap().push((user_id, event));
        }
    }

    struct FixedClock;

    impl ConnectorClock for FixedClock {
        fn now(&self) -> DateTime<Utc> {
            fixed_now()
        }
    }

    #[derive(Default)]
    struct FakeCursors {
        entries: Mutex<HashMap<Uuid, String>>,
    }

    #[async_trait]
    impl SyncCursorStore for FakeCursors {
        async fn get(&self, connector_id: Uuid) -> Result<Option<String>, ConnectorServiceError> {
            Ok(self.entries.lock().unwrap().get(&connector_id).cloned())
        }

        async fn set(&self, connector_id: Uuid, cursor: &str) -> Result<(), ConnectorServiceError> {
            self.entries
                .lock()
                .unwrap()
                .insert(connector_id, cursor.to_owned());
            Ok(())
        }

        async fn clear(&self, connector_id: Uuid) -> Result<(), ConnectorServiceError> {
            self.entries.lock().unwrap().remove(&connector_id);
            Ok(())
        }
    }

    #[derive(Default)]
    struct FakeWebhookCodec {
        task_ids: Mutex<Vec<String>>,
    }

    impl ConnectorWebhookCodec for FakeWebhookCodec {
        fn verify(&self, _secret: &str, signature: &str, _body: &[u8]) -> bool {
            signature == "valid-signature"
        }

        fn decode_task_ids(&self, _body: &[u8]) -> Result<Vec<String>, NetError> {
            Ok(self.task_ids.lock().unwrap().clone())
        }
    }

    struct Fixture {
        service: ConnectorService,
        vault: Arc<FakeVault>,
        factory: Arc<FakeFactory>,
        events: Arc<RecordingPublisher>,
        cursors: Arc<FakeCursors>,
        webhooks: Arc<FakeWebhookCodec>,
    }

    fn fixture() -> Fixture {
        fixture_with_tasks(Arc::new(FakeTasks::default()))
    }

    fn fixture_with_tasks(tasks: Arc<dyn ExternalTaskRepository>) -> Fixture {
        let vault = Arc::new(FakeVault::default());
        let factory = Arc::new(FakeFactory::default());
        let events = Arc::new(RecordingPublisher::default());
        let cursors = Arc::new(FakeCursors::default());
        let webhooks = Arc::new(FakeWebhookCodec::default());
        let service = ConnectorService::new(ConnectorPorts {
            registrations: Arc::new(FakeRegistrations::default()),
            vault: vault.clone(),
            tasks,
            adapters: factory.clone(),
            events: events.clone(),
            cursors: cursors.clone(),
            webhooks: webhooks.clone(),
            clock: Arc::new(FixedClock),
            discovery: None,
            oauth: None,
        });
        Fixture {
            service,
            vault,
            factory,
            events,
            cursors,
            webhooks,
        }
    }

    struct FailingTasks;

    #[async_trait]
    impl ExternalTaskRepository for FailingTasks {
        async fn upsert(
            &self,
            _user_id: Uuid,
            _task: &NewExternalTask,
        ) -> Result<UpsertOutcome, ConnectorServiceError> {
            Err(ConnectorServiceError::store(
                "simulated persistence failure",
            ))
        }

        async fn get_for_user(
            &self,
            _user_id: Uuid,
            _task_id: Uuid,
        ) -> Result<Option<ExternalTaskRecord>, ConnectorServiceError> {
            Ok(None)
        }

        async fn update_status(
            &self,
            _user_id: Uuid,
            _task_id: Uuid,
            _status: &str,
        ) -> Result<bool, ConnectorServiceError> {
            Ok(false)
        }

        async fn list_for_user(
            &self,
            _user_id: Uuid,
            _workspace_tag: Option<&str>,
        ) -> Result<Vec<ExternalTaskRecord>, ConnectorServiceError> {
            Ok(Vec::new())
        }
    }

    async fn register(
        service: &ConnectorService,
        user_id: Uuid,
        workspace_tag: &str,
        pillar_key: PillarKey,
    ) -> WorkspaceSummary {
        service
            .register_workspace(
                user_id,
                RegisterWorkspace {
                    workspace_tag: WorkspaceTag::parse(workspace_tag).unwrap(),
                    pillar_key,
                    api_token: "secret-token".to_owned(),
                    refresh_token: None,
                    expires_at: None,
                    team_id: format!("team-{workspace_tag}"),
                    list_ids: vec![format!("list-{workspace_tag}")],
                    webhook_base_url: "https://api.lifeos.app".to_owned(),
                    oauth_client_id: None,
                    oauth_client_secret: None,
                    display_name: None,
                    team_name: None,
                },
            )
            .await
            .unwrap()
    }

    fn delta(id: &str, title: &str, status: ExternalTaskStatus) -> ExternalTaskDelta {
        ExternalTaskDelta {
            external_id: id.to_owned(),
            title: title.to_owned(),
            due_at: None,
            status,
            priority_hint: None,
            updated_at: None,
            list_id: None,
            list_name: None,
            url: None,
            description: None,
            assignee_name: None,
            completed_at: None,
            parent_id: None,
        }
    }

    #[tokio::test]
    async fn register_workspace_stamps_pillar_and_encrypts_credentials() {
        let fixture = fixture();
        let summary = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        assert_eq!(summary.workspace_tag, "career_income");
        assert_eq!(summary.pillar_key, "career");

        let stored = fixture
            .vault
            .load(USER_A, summary.connector_id)
            .await
            .unwrap()
            .unwrap();
        assert_eq!(stored.workspace_tag, "career_income");
        assert_eq!(stored.pillar_key, "career");
        assert_eq!(stored.webhook_secret.len(), 64);
        assert!(!stored.webhook_secret.contains("secret-token"));
        let endpoint = stored.webhook_endpoint.unwrap();
        assert!(endpoint.ends_with(&format!(
            "/api/v1/connectors/clickup/webhook/{}",
            summary.connector_id
        )));
        let adapter = fixture.factory.adapter(summary.connector_id);
        assert_eq!(
            adapter.webhook_endpoints.lock().unwrap().as_slice(),
            [endpoint]
        );
    }

    #[tokio::test]
    async fn failed_webhook_registration_rolls_back_the_row_and_vault() {
        struct RejectingFactory;
        #[async_trait]
        impl ConnectorAdapterFactory for RejectingFactory {
            async fn adapter_for(
                &self,
                _user_id: Uuid,
                _connector_id: Uuid,
            ) -> Result<Arc<dyn ConnectorAdapter>, ConnectorServiceError> {
                struct RejectingAdapter;
                #[async_trait]
                impl ConnectorAdapter for RejectingAdapter {
                    async fn authenticate(&self) -> Result<OAuthSession, AuthError> {
                        Ok(OAuthSession {
                            access_token: "t".to_owned(),
                            refresh_token: None,
                            expires_at: None,
                        })
                    }
                    async fn register_webhook(
                        &self,
                        _endpoint: &WebhookEndpoint,
                    ) -> Result<HookId, NetError> {
                        Err(NetError::Status { status: 500 })
                    }
                    async fn pull_deltas(
                        &self,
                        _cursor: &SyncCursor,
                    ) -> Result<DeltaSet, NetError> {
                        unreachable!("no pull during registration")
                    }
                    async fn push_mutations(
                        &self,
                        _mutations: MutationList,
                    ) -> Result<Ack, NetError> {
                        unreachable!("no push during registration")
                    }
                    async fn fetch_task(
                        &self,
                        _external_id: &str,
                    ) -> Result<ExternalTaskDelta, NetError> {
                        unreachable!("no fetch during registration")
                    }
                }
                Ok(Arc::new(RejectingAdapter))
            }
        }

        let vault = Arc::new(FakeVault::default());
        let registrations = Arc::new(FakeRegistrations::default());
        let service = ConnectorService::new(ConnectorPorts {
            registrations: registrations.clone(),
            vault: vault.clone(),
            tasks: Arc::new(FakeTasks::default()),
            adapters: Arc::new(RejectingFactory),
            events: Arc::new(RecordingPublisher::default()),
            cursors: Arc::new(FakeCursors::default()),
            webhooks: Arc::new(FakeWebhookCodec::default()),
            clock: Arc::new(FixedClock),
            discovery: None,
            oauth: None,
        });
        let result = service
            .register_workspace(
                USER_A,
                RegisterWorkspace {
                    workspace_tag: WorkspaceTag::parse("career_income").unwrap(),
                    pillar_key: PillarKey::Career,
                    api_token: "secret-token".to_owned(),
                    refresh_token: None,
                    expires_at: None,
                    team_id: "team".to_owned(),
                    list_ids: vec!["list".to_owned()],
                    webhook_base_url: "https://api.lifeos.app".to_owned(),
                    oauth_client_id: None,
                    oauth_client_secret: None,
                    display_name: None,
                    team_name: None,
                },
            )
            .await;
        assert_eq!(
            result,
            Err(ConnectorServiceError::Net(NetError::Status { status: 500 }))
        );
        assert!(registrations.list_ids(USER_A).await.unwrap().is_empty());
        assert!(vault.entries.lock().unwrap().is_empty());
    }

    #[tokio::test]
    async fn ingest_delta_isolates_two_workspaces() {
        let fixture = fixture();
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        let private = register(
            &fixture.service,
            USER_A,
            "business_mission",
            PillarKey::Business,
        )
        .await;

        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta("shared-id", "Ship invoice", ExternalTaskStatus::Open));
        fixture
            .factory
            .adapter(private.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta(
                "shared-id",
                "Design venture",
                ExternalTaskStatus::InProgress,
            ));

        let work_summary = fixture
            .service
            .sync_workspace(USER_A, work.connector_id)
            .await
            .unwrap();
        let private_summary = fixture
            .service
            .sync_workspace(USER_A, private.connector_id)
            .await
            .unwrap();
        assert_eq!(work_summary.ingested, 1);
        assert_eq!(private_summary.ingested, 1);

        let tasks = fixture.service.list_tasks(USER_A, None).await.unwrap();
        assert_eq!(tasks.len(), 2);
        for task in &tasks {
            match task.workspace_tag.as_str() {
                "career_income" => {
                    assert_eq!(task.pillar_key, "career");
                    assert_eq!(task.connector_id, work.connector_id);
                    assert_eq!(task.title, "Ship invoice");
                }
                "business_mission" => {
                    assert_eq!(task.pillar_key, "business");
                    assert_eq!(task.connector_id, private.connector_id);
                    assert_eq!(task.title, "Design venture");
                }
                other => panic!("unexpected workspace tag {other}"),
            }
        }
        let career_only = fixture
            .service
            .list_tasks(USER_A, Some("career_income"))
            .await
            .unwrap();
        assert_eq!(career_only.len(), 1);
        assert_eq!(career_only[0].pillar_key, "career");
        // Other users never see these rows.
        assert!(fixture
            .service
            .list_tasks(user_b(), None)
            .await
            .unwrap()
            .is_empty());
    }

    #[tokio::test]
    async fn completing_a_task_pushes_status_to_its_exact_source_workspace() {
        let fixture = fixture();
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        let private = register(
            &fixture.service,
            USER_A,
            "business_mission",
            PillarKey::Business,
        )
        .await;
        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta("work-task", "Ship invoice", ExternalTaskStatus::Open));
        fixture
            .factory
            .adapter(private.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta(
                "private-task",
                "Design venture",
                ExternalTaskStatus::Open,
            ));
        fixture
            .service
            .sync_workspace(USER_A, work.connector_id)
            .await
            .unwrap();
        fixture
            .service
            .sync_workspace(USER_A, private.connector_id)
            .await
            .unwrap();

        let work_task = fixture
            .service
            .list_tasks(USER_A, Some("career_income"))
            .await
            .unwrap()
            .remove(0);
        let completed = fixture
            .service
            .complete_task(USER_A, work_task.id)
            .await
            .unwrap();
        assert_eq!(completed.status, "complete");

        let work_pushes = fixture
            .factory
            .adapter(work.connector_id)
            .pushed
            .lock()
            .unwrap()
            .clone();
        assert_eq!(work_pushes.len(), 1);
        assert_eq!(
            work_pushes[0].mutations,
            vec![Mutation::SetStatus {
                external_id: "work-task".to_owned(),
                status: ExternalTaskStatus::Complete,
            }]
        );
        let private_pushes = fixture
            .factory
            .adapter(private.connector_id)
            .pushed
            .lock()
            .unwrap()
            .clone();
        assert!(
            private_pushes.is_empty(),
            "Private workspace must receive nothing"
        );

        // Another user cannot complete this task.
        assert!(matches!(
            fixture.service.complete_task(user_b(), work_task.id).await,
            Err(ConnectorServiceError::NotFound(_))
        ));
    }

    #[tokio::test]
    async fn ingest_emits_task_synced_per_task_and_duplicate_ingest_is_idempotent() {
        let fixture = fixture();
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta("t1", "One", ExternalTaskStatus::Open));
        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta("t2", "Two", ExternalTaskStatus::Open));

        let first = fixture
            .service
            .sync_workspace(USER_A, work.connector_id)
            .await
            .unwrap();
        assert_eq!(first.ingested, 2);
        assert_eq!(ConnectorEvent::EVENT_NAME, "task.synced");
        let events = fixture.events.events.lock().unwrap().clone();
        assert_eq!(events.len(), 2);
        assert!(events
            .iter()
            .all(|(user, event)| *user == USER_A && event.workspace_tag == "career_income"));

        let second = fixture
            .service
            .sync_workspace(USER_A, work.connector_id)
            .await
            .unwrap();
        assert_eq!(second.ingested, 0);
        assert_eq!(second.skipped, 2);
        assert_eq!(fixture.events.events.lock().unwrap().len(), 2);
        assert_eq!(
            fixture
                .service
                .list_tasks(USER_A, None)
                .await
                .unwrap()
                .len(),
            2
        );
    }

    #[tokio::test]
    async fn webhook_ingest_requires_valid_signature_and_uses_registration_owner() {
        let fixture = fixture();
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta("hook-task", "From webhook", ExternalTaskStatus::Open));
        fixture
            .webhooks
            .task_ids
            .lock()
            .unwrap()
            .push("hook-task".to_owned());

        let rejected = fixture
            .service
            .ingest_webhook(work.connector_id, "forged", b"{}")
            .await;
        assert_eq!(rejected, Err(ConnectorServiceError::InvalidSignature));
        assert!(fixture
            .service
            .list_tasks(USER_A, None)
            .await
            .unwrap()
            .is_empty());

        let summary = fixture
            .service
            .ingest_webhook(work.connector_id, "valid-signature", b"{}")
            .await
            .unwrap();
        assert_eq!(summary.ingested, 1);
        let tasks = fixture.service.list_tasks(USER_A, None).await.unwrap();
        assert_eq!(tasks.len(), 1);
        assert_eq!(tasks[0].workspace_tag, "career_income");
        assert_eq!(tasks[0].pillar_key, "career");
    }

    #[tokio::test]
    async fn webhook_task_outside_registered_lists_is_skipped() {
        let fixture = fixture();
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        let mut outside = delta("outside-task", "Outside list", ExternalTaskStatus::Open);
        outside.list_id = Some("list-other".to_owned());
        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(outside);
        fixture
            .webhooks
            .task_ids
            .lock()
            .unwrap()
            .push("outside-task".to_owned());

        let summary = fixture
            .service
            .ingest_webhook(work.connector_id, "valid-signature", b"{}")
            .await
            .unwrap();
        assert_eq!(summary.ingested, 0);
        assert_eq!(summary.skipped, 1);
        assert!(fixture
            .service
            .list_tasks(USER_A, None)
            .await
            .unwrap()
            .is_empty());
        assert!(fixture.events.events.lock().unwrap().is_empty());
    }

    #[tokio::test]
    async fn invalid_stored_pillar_is_a_typed_store_error() {
        let fixture = fixture();
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        {
            let mut entries = fixture.vault.entries.lock().unwrap();
            let credentials = entries.get_mut(&(USER_A, work.connector_id)).unwrap();
            credentials.pillar_key = "wellness".to_owned();
        }
        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta("t1", "One", ExternalTaskStatus::Open));
        let result = fixture
            .service
            .sync_workspace(USER_A, work.connector_id)
            .await;
        assert!(matches!(result, Err(ConnectorServiceError::Store(_))));
    }

    #[tokio::test]
    async fn duplicate_workspace_tag_is_rejected() {
        let fixture = fixture();
        register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        let duplicate = fixture
            .service
            .register_workspace(
                USER_A,
                RegisterWorkspace {
                    workspace_tag: WorkspaceTag::parse("career_income").unwrap(),
                    pillar_key: PillarKey::Business,
                    api_token: "other-token".to_owned(),
                    refresh_token: None,
                    expires_at: None,
                    team_id: "team-other".to_owned(),
                    list_ids: vec!["list-other".to_owned()],
                    webhook_base_url: "https://api.lifeos.app".to_owned(),
                    oauth_client_id: None,
                    oauth_client_secret: None,
                    display_name: None,
                    team_name: None,
                },
            )
            .await;
        assert!(matches!(
            duplicate,
            Err(ConnectorServiceError::Validation(_))
        ));
        assert_eq!(
            fixture.service.list_workspaces(USER_A).await.unwrap().len(),
            1
        );
    }

    #[tokio::test]
    async fn failed_ingest_keeps_the_cursor_unchanged() {
        let fixture = fixture_with_tasks(Arc::new(FailingTasks));
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        let adapter = fixture.factory.adapter(work.connector_id);
        adapter
            .deltas
            .lock()
            .unwrap()
            .push(delta("t1", "One", ExternalTaskStatus::Open));
        *adapter.next_cursor.lock().unwrap() = Some(SyncCursor {
            updated_since: None,
            page: 1,
        });
        let result = fixture
            .service
            .sync_workspace(USER_A, work.connector_id)
            .await;
        assert!(matches!(result, Err(ConnectorServiceError::Store(_))));
        assert!(
            fixture
                .cursors
                .get(work.connector_id)
                .await
                .unwrap()
                .is_none(),
            "cursor must not advance when ingest fails"
        );
    }

    #[tokio::test]
    async fn focus_time_push_targets_only_the_source_workspace() {
        let fixture = fixture();
        let work = register(&fixture.service, USER_A, "career_income", PillarKey::Career).await;
        let private = register(
            &fixture.service,
            USER_A,
            "business_mission",
            PillarKey::Business,
        )
        .await;
        fixture
            .factory
            .adapter(work.connector_id)
            .deltas
            .lock()
            .unwrap()
            .push(delta("w1", "Work", ExternalTaskStatus::Open));
        fixture
            .service
            .sync_workspace(USER_A, work.connector_id)
            .await
            .unwrap();
        let task = fixture
            .service
            .list_tasks(USER_A, None)
            .await
            .unwrap()
            .remove(0);
        let started = fixed_now();
        let ack = fixture
            .service
            .log_focus_time(
                USER_A,
                task.id,
                FocusLogInput {
                    duration_secs: 1500,
                    started_at: started,
                },
            )
            .await
            .unwrap();
        assert!(ack.accepts("w1"));
        assert!(fixture
            .factory
            .adapter(private.connector_id)
            .pushed
            .lock()
            .unwrap()
            .is_empty());
        assert!(matches!(
            fixture
                .service
                .log_focus_time(
                    USER_A,
                    task.id,
                    FocusLogInput {
                        duration_secs: 0,
                        started_at: started,
                    },
                )
                .await,
            Err(ConnectorServiceError::Validation(_))
        ));
    }
}
