//! `/api/v1/connectors/*` handlers (TASK-205A; Doc 07 §3.1).

use axum::body::Bytes;
use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, patch, post};
use axum::Json;
use chrono::{DateTime, Utc};
use lifeos_application::connectors::{
    ClickUpConnectSelection, ExternalTaskFilter, FocusLogInput, RegisterWorkspace,
    TaskStatusFilter, DEFAULT_TASK_PAGE_LIMIT,
};
use lifeos_domain::connectors::{ExternalTaskStatus, WorkspaceTag};
use lifeos_domain::identity::PillarKey;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::connectors::calendar::error::calendar_problem;
use crate::connectors::dto::{
    AckDto, ClickUpDiscoveryDto, ClickUpListDto, ClickUpOAuthCallbackQuery,
    ClickUpOAuthCallbackRequest, ClickUpOAuthStartDto, ClickUpOAuthStartRequest, ClickUpTeamDto,
    ConnectorStatusDto, ConnectorsAggregateResponse, DeleteWorkspaceResponse,
    DiscoverClickUpRequest, ExternalTaskDto, ExternalTaskListResponse, ExternalTaskMetaDto,
    FocusTimeRequest, ListTasksQuery, RegisterWorkspaceRequest, SyncSummaryDto,
    UpdateExternalTaskRequest, WorkspaceDto, WorkspaceListResponse,
};
use crate::connectors::error::{
    connector_problem, connectors_unavailable, invalid_webhook_signature,
};
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1` connector sub-router.
pub fn connectors_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/connectors", get(list_connectors))
        .route(
            "/connectors/clickup/workspaces",
            get(list_workspaces).post(register_workspace),
        )
        .route(
            "/connectors/clickup/workspaces/{connector_id}",
            axum::routing::delete(delete_workspace),
        )
        .route(
            "/connectors/clickup/workspaces/{connector_id}/sync",
            post(sync_workspace),
        )
        .route(
            "/connectors/clickup/webhook/{connector_id}",
            post(ingest_webhook),
        )
        .route("/connectors/clickup/discover", post(discover_clickup))
        .route("/connectors/clickup/oauth/start", post(start_clickup_oauth))
        .route(
            "/connectors/clickup/oauth/callback",
            get(clickup_oauth_callback_get).post(clickup_oauth_callback_post),
        )
        .route("/connectors/external-tasks", get(list_tasks))
        .route(
            "/connectors/external-tasks/{task_id}",
            patch(update_external_task),
        )
        .route(
            "/connectors/external-tasks/{task_id}/complete",
            post(complete_task),
        )
        .route(
            "/connectors/external-tasks/{task_id}/reopen",
            post(reopen_task),
        )
        .route(
            "/connectors/external-tasks/{task_id}/focus-time",
            post(log_focus_time),
        )
}

fn invalid_request(instance: String, detail: impl Into<String>) -> Response {
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        detail,
        instance,
        "invalid_request",
    )
    .into_response()
}

fn parse_uuid(raw: &str, what: &str, instance: String) -> Result<Uuid, Response> {
    Uuid::parse_str(raw.trim())
        .map_err(|_| invalid_request(instance, format!("{what} must be a UUID")))
}

/// `GET /api/v1/connectors`: aggregate status of ClickUp workspaces and Google
/// Calendar for the Settings connectors screen (T-API-01 API-24).
#[utoipa::path(
    get,
    tag = "Connectors",
    operation_id = "list_connectors",
    path = "/api/v1/connectors",
    security(("bearer" = [])),
    responses(
        (status = 200, body = ConnectorsAggregateResponse),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_connectors(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let workspaces = match connectors.list_workspaces(user.user_id).await {
        Ok(workspaces) => workspaces,
        Err(error) => return connector_problem(&error, instance),
    };
    let mut items = Vec::new();
    if workspaces.is_empty() {
        items.push(ConnectorStatusDto {
            provider: "clickup".to_owned(),
            connected: false,
            account_label: None,
            status: "disconnected".to_owned(),
            workspace_tag: None,
            pillar_key: None,
            connector_id: None,
            task_count: None,
            sync_state: None,
        });
    } else {
        let mut workspaces = workspaces;
        workspaces.sort_by(|left, right| {
            left.workspace_tag
                .cmp(&right.workspace_tag)
                .then_with(|| left.connector_id.cmp(&right.connector_id))
        });
        for workspace in workspaces {
            let label = workspace
                .display_name
                .clone()
                .filter(|value| !value.trim().is_empty())
                .or_else(|| {
                    workspace
                        .team_name
                        .clone()
                        .filter(|value| !value.trim().is_empty())
                })
                .unwrap_or_else(|| workspace.workspace_tag.clone());
            items.push(ConnectorStatusDto {
                provider: "clickup".to_owned(),
                connected: true,
                account_label: Some(label),
                status: "connected".to_owned(),
                workspace_tag: Some(workspace.workspace_tag),
                pillar_key: Some(workspace.pillar_key),
                connector_id: Some(workspace.connector_id),
                task_count: Some(workspace.task_count),
                sync_state: Some(workspace.sync_state),
            });
        }
    }
    if let Some(calendar) = state.calendar() {
        match calendar.list_connections(user.user_id).await {
            Ok(statuses) if statuses.is_empty() => items.push(ConnectorStatusDto {
                provider: "google_calendar".to_owned(),
                connected: false,
                account_label: None,
                status: "disconnected".to_owned(),
                workspace_tag: None,
                pillar_key: None,
                connector_id: None,
                task_count: None,
                sync_state: None,
            }),
            Ok(statuses) => {
                for status in statuses {
                    let connected = status.connected;
                    items.push(ConnectorStatusDto {
                        provider: "google_calendar".to_owned(),
                        connected,
                        account_label: status.email.clone().or_else(|| status.calendar_id.clone()),
                        status: if connected {
                            "connected".to_owned()
                        } else {
                            "disconnected".to_owned()
                        },
                        workspace_tag: None,
                        pillar_key: None,
                        connector_id: status.connection_id,
                        task_count: None,
                        sync_state: None,
                    });
                }
            }
            Err(error) => return calendar_problem(&error, instance),
        }
    }
    (
        StatusCode::OK,
        [(axum::http::header::CACHE_CONTROL, "no-store")],
        Json(ConnectorsAggregateResponse { items }),
    )
        .into_response()
}

/// `POST /api/v1/connectors/clickup/workspaces`: register one independent
/// ClickUp workspace (encrypted credentials + webhook registration).
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "register_clickup_workspace",
    path = "/api/v1/connectors/clickup/workspaces",
    security(("bearer" = [])),
    request_body = RegisterWorkspaceRequest,
    responses(
        (status = 201, body = WorkspaceDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn register_workspace(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<RegisterWorkspaceRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let workspace_tag = match WorkspaceTag::parse(&body.workspace_tag) {
        Ok(tag) => tag,
        Err(error) => return invalid_request(instance, error.to_string()),
    };
    let Some(pillar_key) = PillarKey::parse(&body.pillar_key) else {
        let accepted = lifeos_domain::identity::ALL_PILLARS
            .iter()
            .map(|pillar| pillar.as_str())
            .collect::<Vec<_>>()
            .join(", ");
        return invalid_request(
            instance,
            format!(
                "unknown pillar_key '{}' (accepted: {accepted})",
                body.pillar_key
            ),
        );
    };
    let request = RegisterWorkspace {
        workspace_tag,
        pillar_key,
        api_token: body.api_token,
        refresh_token: body.refresh_token,
        expires_at: body.expires_at,
        team_id: body.team_id,
        list_ids: body.list_ids,
        webhook_base_url: body.webhook_base_url,
        oauth_client_id: body.oauth_client_id,
        oauth_client_secret: body.oauth_client_secret,
        display_name: body.display_name,
        team_name: body.team_name,
    };
    match connectors.register_workspace(user.user_id, request).await {
        Ok(summary) => (StatusCode::CREATED, Json(WorkspaceDto::from(summary))).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `GET /api/v1/connectors/clickup/workspaces`: list registered workspaces
/// (secrets redacted).
#[utoipa::path(
    get,
    tag = "Connectors",
    operation_id = "list_clickup_workspaces",
    path = "/api/v1/connectors/clickup/workspaces",
    security(("bearer" = [])),
    responses(
        (status = 200, body = WorkspaceListResponse),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn list_workspaces(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    match connectors.list_workspaces(user.user_id).await {
        Ok(summaries) => Json(WorkspaceListResponse {
            workspaces: summaries.into_iter().map(WorkspaceDto::from).collect(),
        })
        .into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `DELETE /api/v1/connectors/clickup/workspaces/{connector_id}`: unregister a
/// workspace and erase its encrypted credentials.
#[utoipa::path(
    delete,
    tag = "Connectors",
    operation_id = "delete_clickup_workspace",
    path = "/api/v1/connectors/clickup/workspaces/{connector_id}",
    security(("bearer" = [])),
    params(("connector_id" = String, Path, description = "Connector registration UUID")),
    responses(
        (status = 200, body = DeleteWorkspaceResponse),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn delete_workspace(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(raw_id): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let connector_id = match parse_uuid(&raw_id, "connector id", instance.clone()) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match connectors
        .unregister_workspace(user.user_id, connector_id)
        .await
    {
        Ok(true) => Json(DeleteWorkspaceResponse { deleted: true }).into_response(),
        Ok(false) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            "connector registration not found",
            instance,
            "not_found",
        )
        .into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/clickup/workspaces/{connector_id}/sync`: run one
/// delta-sync pass for a registered workspace.
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "sync_clickup_workspace",
    path = "/api/v1/connectors/clickup/workspaces/{connector_id}/sync",
    security(("bearer" = [])),
    params(("connector_id" = String, Path, description = "Connector registration UUID")),
    responses(
        (status = 200, body = SyncSummaryDto),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn sync_workspace(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(raw_id): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let connector_id = match parse_uuid(&raw_id, "connector id", instance.clone()) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match connectors.sync_workspace(user.user_id, connector_id).await {
        Ok(summary) => Json(SyncSummaryDto::from(summary)).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/clickup/webhook/{connector_id}`: inbound platform
/// webhook, authenticated by ClickUp's `X-Signature` header
/// (`hex(HMAC-SHA256(webhook_secret, raw_body))`).
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "ingest_clickup_webhook",
    path = "/api/v1/connectors/clickup/webhook/{connector_id}",
    params(
        ("connector_id" = String, Path, description = "Connector registration UUID"),
        ("X-Signature" = String, Header, description = "ClickUp hex HMAC-SHA256 over the raw body")
    ),
    responses(
        (status = 200, body = SyncSummaryDto),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails)
    )
)]
#[allow(clippy::needless_pass_by_value)]
pub async fn ingest_webhook(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(raw_id): Path<String>,
    headers: HeaderMap,
    body: Bytes,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let connector_id = match parse_uuid(&raw_id, "connector id", instance.clone()) {
        Ok(id) => id,
        Err(response) => return response,
    };
    let signature = headers
        .get("x-signature")
        .and_then(|value| value.to_str().ok())
        .map_or("", str::trim);
    if signature.is_empty() {
        return invalid_webhook_signature(instance);
    }
    match connectors
        .ingest_webhook(connector_id, signature, &body)
        .await
    {
        Ok(summary) => Json(SyncSummaryDto::from(summary)).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `GET /api/v1/connectors/external-tasks`: list synced external tasks with
/// A8 filters (`workspace_tag`, `status`, `due_before`, `limit`, `cursor`),
/// enriched DTO fields, and workspace totals.
#[utoipa::path(
    get,
    tag = "Connectors",
    operation_id = "list_external_tasks",
    path = "/api/v1/connectors/external-tasks",
    security(("bearer" = [])),
    params(
        ("workspace_tag" = Option<String>, Query, description = "Filter by workspace tag"),
        ("status" = Option<String>, Query, description = "Status bucket: open|done|all"),
        ("due_before" = Option<String>, Query, description = "Only tasks due before this RFC 3339 instant"),
        ("limit" = Option<u32>, Query, description = "Page size (1..=200, default 50)"),
        ("cursor" = Option<String>, Query, description = "Opaque pagination cursor")
    ),
    responses(
        (status = 200, body = ExternalTaskListResponse),
        (status = 400, body = ProblemDetails)
    )
)]
pub async fn list_tasks(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ListTasksQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let filter = match parse_task_filter(query, &instance) {
        Ok(filter) => filter,
        Err(response) => return response,
    };
    match connectors.list_tasks_filtered(user.user_id, filter).await {
        Ok(page) => Json(ExternalTaskListResponse {
            tasks: page.tasks.into_iter().map(ExternalTaskDto::from).collect(),
            meta: ExternalTaskMetaDto {
                total_open: page.total_open,
                total_done: page.total_done,
            },
            next_cursor: page.next_cursor,
        })
        .into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

fn parse_task_filter(
    query: ListTasksQuery,
    instance: &str,
) -> Result<ExternalTaskFilter, Response> {
    let status = match query.status.as_deref().map(str::trim) {
        Some(raw) if !raw.is_empty() => TaskStatusFilter::parse(raw).ok_or_else(|| {
            invalid_request(
                instance.to_owned(),
                format!("status must be one of open, done, all (got '{raw}')"),
            )
        })?,
        _ => TaskStatusFilter::All,
    };
    let due_before = match query.due_before.as_deref().map(str::trim) {
        Some(raw) if !raw.is_empty() => Some(
            DateTime::parse_from_rfc3339(raw)
                .map(|value| value.with_timezone(&Utc))
                .map_err(|_| {
                    invalid_request(
                        instance.to_owned(),
                        "due_before must be an RFC 3339 timestamp",
                    )
                })?,
        ),
        _ => None,
    };
    let limit = match query.limit.as_deref().map(str::trim) {
        Some(raw) if !raw.is_empty() => raw.parse::<u32>().map_err(|_| {
            invalid_request(instance.to_owned(), "limit must be a positive integer")
        })?,
        _ => DEFAULT_TASK_PAGE_LIMIT,
    };
    Ok(ExternalTaskFilter {
        workspace_tag: query.workspace_tag,
        status,
        due_before,
        limit,
        cursor: query.cursor,
    })
}

/// `PATCH /api/v1/connectors/external-tasks/{task_id}` (A10): update an
/// external task status and push the mutation back to its source workspace.
#[utoipa::path(
    patch,
    tag = "Connectors",
    operation_id = "update_external_task",
    path = "/api/v1/connectors/external-tasks/{task_id}",
    security(("bearer" = [])),
    request_body = UpdateExternalTaskRequest,
    params(("task_id" = String, Path, description = "External task UUID")),
    responses(
        (status = 200, body = ExternalTaskDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn update_external_task(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(raw_id): Path<String>,
    user: AuthUser,
    ApiJson(body): ApiJson<UpdateExternalTaskRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let task_id = match parse_uuid(&raw_id, "task id", instance.clone()) {
        Ok(id) => id,
        Err(response) => return response,
    };
    let status = match body.status.as_deref().map(str::trim) {
        Some(raw) if !raw.is_empty() => {
            let normalized = raw.to_ascii_lowercase();
            match ExternalTaskStatus::parse(&normalized) {
                Some(status) => Some(status),
                None => {
                    return invalid_request(
                        instance,
                        format!(
                            "status must be one of open, in_progress, complete, cancelled (got '{raw}')"
                        ),
                    );
                }
            }
        }
        _ => None,
    };
    match connectors
        .set_task_status(user.user_id, task_id, status)
        .await
    {
        Ok(record) => Json(ExternalTaskDto::from(record)).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/external-tasks/{task_id}/reopen` (A10): reopen a
/// completed task and push `open` to the source workspace.
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "reopen_external_task",
    path = "/api/v1/connectors/external-tasks/{task_id}/reopen",
    security(("bearer" = [])),
    params(("task_id" = String, Path, description = "External task UUID")),
    responses(
        (status = 200, body = ExternalTaskDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn reopen_task(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(raw_id): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let task_id = match parse_uuid(&raw_id, "task id", instance.clone()) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match connectors.reopen_task(user.user_id, task_id).await {
        Ok(record) => Json(ExternalTaskDto::from(record)).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/external-tasks/{task_id}/complete`: complete an
/// external task in LifeOS and push the status back to its exact source
/// workspace (TASK-205A acceptance criterion).
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "complete_external_task",
    path = "/api/v1/connectors/external-tasks/{task_id}/complete",
    security(("bearer" = [])),
    params(("task_id" = String, Path, description = "External task UUID")),
    responses(
        (status = 200, body = ExternalTaskDto),
        (status = 404, body = ProblemDetails),
        (status = 429, body = ProblemDetails)
    )
)]
pub async fn complete_task(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(raw_id): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let task_id = match parse_uuid(&raw_id, "task id", instance.clone()) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match connectors.complete_task(user.user_id, task_id).await {
        Ok(record) => Json(ExternalTaskDto::from(record)).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/external-tasks/{task_id}/focus-time`: push a
/// LifeOS focus interval to the task's exact source workspace.
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "log_external_task_focus_time",
    path = "/api/v1/connectors/external-tasks/{task_id}/focus-time",
    security(("bearer" = [])),
    request_body = FocusTimeRequest,
    params(("task_id" = String, Path, description = "External task UUID")),
    responses(
        (status = 200, body = AckDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn log_focus_time(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(raw_id): Path<String>,
    user: AuthUser,
    ApiJson(body): ApiJson<FocusTimeRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let task_id = match parse_uuid(&raw_id, "task id", instance.clone()) {
        Ok(id) => id,
        Err(response) => return response,
    };
    let input = FocusLogInput {
        duration_secs: body.duration_secs,
        started_at: body.started_at.unwrap_or_else(Utc::now),
    };
    match connectors
        .log_focus_time(user.user_id, task_id, input)
        .await
    {
        Ok(ack) => Json(AckDto::from(ack)).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/clickup/discover` (A9): validate a ClickUp
/// personal token and return selectable teams/lists without persisting it.
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "discover_clickup_workspaces",
    path = "/api/v1/connectors/clickup/discover",
    security(("bearer" = [])),
    request_body = DiscoverClickUpRequest,
    responses(
        (status = 200, body = ClickUpDiscoveryDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn discover_clickup(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    _user: AuthUser,
    ApiJson(body): ApiJson<DiscoverClickUpRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    match connectors.discover_clickup(&body.api_token).await {
        Ok(discovery) => Json(ClickUpDiscoveryDto {
            teams: discovery
                .teams
                .into_iter()
                .map(|team| ClickUpTeamDto {
                    id: team.id,
                    name: team.name,
                })
                .collect(),
            lists: discovery
                .lists
                .into_iter()
                .map(|list| ClickUpListDto {
                    id: list.id,
                    name: list.name,
                    team_id: list.team_id,
                    space_name: list.space_name,
                })
                .collect(),
        })
        .into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/clickup/oauth/start` (A5/A9): returns the
/// ClickUp consent URL bound to a user-scoped CSRF state.
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "start_clickup_oauth",
    path = "/api/v1/connectors/clickup/oauth/start",
    security(("bearer" = [])),
    request_body = ClickUpOAuthStartRequest,
    responses(
        (status = 200, body = ClickUpOAuthStartDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn start_clickup_oauth(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<ClickUpOAuthStartRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    match connectors
        .start_clickup_oauth(user.user_id, &body.redirect_uri)
        .await
    {
        Ok(start) => Json(ClickUpOAuthStartDto {
            url: start.url,
            state: start.state,
            expires_at: start.expires_at,
        })
        .into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

/// `GET /api/v1/connectors/clickup/oauth/callback` (A9): finishes the OAuth
/// flow from the browser redirect. The user is identified by the signed
/// state prefix and verified by the service; no bearer header is required.
#[utoipa::path(
    get,
    tag = "Connectors",
    operation_id = "complete_clickup_oauth_get",
    path = "/api/v1/connectors/clickup/oauth/callback",
    params(
        ("code" = String, Query, description = "Authorization code"),
        ("state" = String, Query, description = "State issued by /oauth/start"),
        ("workspace_tag" = String, Query, description = "Isolated workspace tag"),
        ("pillar_key" = String, Query, description = "Pillar key"),
        ("team_id" = String, Query, description = "ClickUp team id"),
        ("list_ids" = String, Query, description = "Comma-separated ClickUp list ids"),
        ("webhook_base_url" = String, Query, description = "Public webhook base URL"),
        ("display_name" = Option<String>, Query, description = "Optional workspace label"),
        ("team_name" = Option<String>, Query, description = "Optional team name")
    ),
    responses(
        (status = 201, body = WorkspaceDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn clickup_oauth_callback_get(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Query(query): Query<ClickUpOAuthCallbackQuery>,
) -> Response {
    let list_ids = query
        .list_ids
        .split(',')
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_owned)
        .collect::<Vec<_>>();
    finish_clickup_oauth(
        state,
        &uri,
        &query.code,
        &query.state,
        &query.workspace_tag,
        &query.pillar_key,
        &query.team_id,
        list_ids,
        &query.webhook_base_url,
        query.display_name.as_deref(),
        query.team_name.as_deref(),
    )
    .await
}

/// `POST /api/v1/connectors/clickup/oauth/callback` (A9): JSON variant of the
/// callback for SPA clients.
#[utoipa::path(
    post,
    tag = "Connectors",
    operation_id = "complete_clickup_oauth_post",
    path = "/api/v1/connectors/clickup/oauth/callback",
    request_body = ClickUpOAuthCallbackRequest,
    responses(
        (status = 201, body = WorkspaceDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn clickup_oauth_callback_post(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    ApiJson(body): ApiJson<ClickUpOAuthCallbackRequest>,
) -> Response {
    finish_clickup_oauth(
        state,
        &uri,
        &body.code,
        &body.state,
        &body.workspace_tag,
        &body.pillar_key,
        &body.team_id,
        body.list_ids,
        &body.webhook_base_url,
        body.display_name.as_deref(),
        body.team_name.as_deref(),
    )
    .await
}

#[allow(clippy::too_many_arguments)]
async fn finish_clickup_oauth(
    state: AppState,
    uri: &axum::http::Uri,
    code: &str,
    state_token: &str,
    workspace_tag: &str,
    pillar_key: &str,
    team_id: &str,
    list_ids: Vec<String>,
    webhook_base_url: &str,
    display_name: Option<&str>,
    team_name: Option<&str>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(connectors) = state.connectors() else {
        return connectors_unavailable(instance);
    };
    let Some(user_id) = state_user_id(state_token) else {
        return invalid_request(instance, "oauth state is invalid");
    };
    let workspace_tag = match WorkspaceTag::parse(workspace_tag) {
        Ok(tag) => tag,
        Err(error) => return invalid_request(instance, error.to_string()),
    };
    let Some(pillar_key) = PillarKey::parse(pillar_key) else {
        return invalid_request(instance, format!("unknown pillar_key '{pillar_key}'"));
    };
    let selection = ClickUpConnectSelection {
        workspace_tag,
        pillar_key,
        team_id: team_id.to_owned(),
        list_ids,
        webhook_base_url: webhook_base_url.to_owned(),
        display_name: display_name.map(str::to_owned),
        team_name: team_name.map(str::to_owned),
    };
    match connectors
        .complete_clickup_oauth(user_id, selection, code, state_token)
        .await
    {
        Ok(summary) => (StatusCode::CREATED, Json(WorkspaceDto::from(summary))).into_response(),
        Err(error) => connector_problem(&error, instance),
    }
}

fn state_user_id(state_token: &str) -> Option<Uuid> {
    let (prefix, suffix) = state_token.trim().split_once(':')?;
    if suffix.trim().is_empty() {
        return None;
    }
    Uuid::parse_str(prefix).ok()
}
