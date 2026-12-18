//! `/api/v1/mcp/*` handlers (TASK-504A; Doc 03 §4, Doc 07 §3.1).

use axum::extract::{OriginalUri, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{delete, get, post};
use axum::{Json, Router};

use lifeos_application::mcp_hub::ports::{McpAuthMaterial, NewBinding, TransportKind};
use lifeos_application::mcp_hub::{InvokeOutcome, RegisterServerCommand};

use crate::ai_orchestrator::dto::CoachCardDto;
use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::mcp_hub::dto::{
    CreateBindingRequest, DiscoverResponse, InvokeToolRequest, InvokeToolResponse, McpApprovalDto,
    McpGoalBindingDto, McpGoalProgressDto, McpServerDto, McpToolDto, OAuthExchangeRequest,
    OAuthExchangeResponse, OAuthStartRequest, OAuthStartResponse, RegisterServerRequest,
    UpdateServerRequest,
};
use crate::mcp_hub::error::{mcp_problem, mcp_unavailable};
use crate::mcp_hub::extract::ApiPath;
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1` MCP hub sub-router.
pub fn mcp_routes() -> Router<AppState> {
    Router::new()
        .route("/mcp/servers", post(register_server).get(list_servers))
        .route(
            "/mcp/servers/{id}",
            delete(delete_server).patch(update_server),
        )
        .route("/mcp/servers/{id}/discover", post(discover_tools))
        .route("/mcp/servers/{id}/tools", get(list_tools))
        .route("/mcp/servers/{id}/invoke", post(invoke_tool))
        .route("/mcp/servers/{id}/oauth/start", post(oauth_start))
        .route("/mcp/servers/{id}/oauth/exchange", post(oauth_exchange))
        .route(
            "/mcp/goal-bindings",
            post(create_binding).get(list_bindings),
        )
        .route("/mcp/goal-bindings/{id}", delete(delete_binding))
        .route(
            "/mcp/goal-bindings/{id}/progress",
            get(goal_progress),
        )
        .route("/mcp/approvals", get(list_approvals))
        .route("/mcp/approvals/{id}/confirm", post(confirm_approval))
        .route("/mcp/approvals/{id}/deny", post(deny_approval))
}

fn parse_auth(auth: Option<crate::mcp_hub::dto::McpAuthDto>) -> Option<McpAuthMaterial> {
    auth.map(|auth| McpAuthMaterial {
        bearer_token: auth.bearer_token,
        headers: auth
            .headers
            .into_iter()
            .map(|header| (header.name, header.value))
            .collect(),
        oauth: None,
    })
}

/// `POST /api/v1/mcp/servers`: registers a remote or mac-stdio MCP server.
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_register_server",
    path = "/api/v1/mcp/servers",
    security(("bearer" = [])),
    request_body = RegisterServerRequest,
    responses(
        (status = 201, body = McpServerDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn register_server(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<RegisterServerRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    let Some(transport) = TransportKind::parse(&body.transport) else {
        return mcp_problem(
            &lifeos_domain::mcp_hub::McpHubError::InvalidConfig(format!(
                "unknown transport '{}'",
                body.transport
            )),
            instance,
        );
    };
    if body.name.trim().starts_with("clickup:") || body.name.trim().starts_with("google-calendar:")
    {
        return mcp_problem(
            &lifeos_domain::mcp_hub::McpHubError::InvalidConfig(
                "reserved connector name prefix".to_owned(),
            ),
            instance,
        );
    }
    let command = RegisterServerCommand {
        name: body.name,
        transport,
        endpoint_or_cmd: body.endpoint_or_cmd,
        auth_config: body.auth_config,
        subscriptions_enabled: body.subscriptions_enabled,
        trusted_local: body.trusted_local,
        auth: parse_auth(body.auth),
    };
    match service.register_server(user.user_id, command).await {
        Ok(server) => (StatusCode::CREATED, Json(McpServerDto::from_ref(&server))).into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `GET /api/v1/mcp/servers`: lists the tenant's registered MCP servers.
#[utoipa::path(
    get,
    tag = "MCP",
    operation_id = "mcp_list_servers",
    path = "/api/v1/mcp/servers",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<McpServerDto>),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_servers(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.list_servers(user.user_id).await {
        Ok(servers) => {
            let dtos: Vec<McpServerDto> = servers.iter().map(McpServerDto::from_ref).collect();
            (StatusCode::OK, Json(dtos)).into_response()
        }
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `DELETE /api/v1/mcp/servers/{id}`: deletes one server and its credentials.
#[utoipa::path(
    delete,
    tag = "MCP",
    operation_id = "mcp_delete_server",
    path = "/api/v1/mcp/servers/{id}",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "MCP server id")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn delete_server(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.delete_server(user.user_id, id).await {
        Ok(true) => StatusCode::NO_CONTENT.into_response(),
        Ok(false) => mcp_problem(
            &lifeos_domain::mcp_hub::McpHubError::ServerNotFound,
            instance,
        ),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `PATCH /api/v1/mcp/servers/{id}`: toggles opt-in `subscriptions/listen`.
#[utoipa::path(
    patch,
    tag = "MCP",
    operation_id = "mcp_update_server",
    path = "/api/v1/mcp/servers/{id}",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "MCP server id")),
    request_body = UpdateServerRequest,
    responses(
        (status = 200, body = McpServerDto),
        (status = 404, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn update_server(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
    ApiJson(body): ApiJson<UpdateServerRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service
        .set_subscriptions(user.user_id, id, body.subscriptions_enabled)
        .await
    {
        Ok(server) => (StatusCode::OK, Json(McpServerDto::from_ref(&server))).into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `POST /api/v1/mcp/servers/{id}/discover`: lists + indexes the server's tools.
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_discover_tools",
    path = "/api/v1/mcp/servers/{id}/discover",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "MCP server id")),
    responses(
        (status = 200, body = DiscoverResponse),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn discover_tools(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.discover_tools(user.user_id, id).await {
        Ok(indexed_tools) => {
            (StatusCode::OK, Json(DiscoverResponse { indexed_tools })).into_response()
        }
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `GET /api/v1/mcp/servers/{id}/tools`: cached tools of one server.
#[utoipa::path(
    get,
    tag = "MCP",
    operation_id = "mcp_list_tools",
    path = "/api/v1/mcp/servers/{id}/tools",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "MCP server id")),
    responses(
        (status = 200, body = Vec<McpToolDto>),
        (status = 404, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_tools(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.cached_tools(user.user_id, id).await {
        Ok(tools) => {
            let dtos: Vec<McpToolDto> = tools.iter().map(McpToolDto::from_tool).collect();
            (StatusCode::OK, Json(dtos)).into_response()
        }
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `POST /api/v1/mcp/servers/{id}/invoke`: read-only tools execute immediately;
/// write tools (`readOnlyHint: false`) halt with a Level 1 Approval Card (202).
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_invoke_tool",
    path = "/api/v1/mcp/servers/{id}/invoke",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "MCP server id")),
    request_body = InvokeToolRequest,
    responses(
        (status = 200, body = InvokeToolResponse),
        (status = 202, body = InvokeToolResponse),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn invoke_tool(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
    ApiJson(body): ApiJson<InvokeToolRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service
        .invoke_tool(user.user_id, id, &body.tool, body.arguments)
        .await
    {
        Ok(InvokeOutcome::Executed(result)) => {
            (StatusCode::OK, Json(InvokeToolResponse::executed(result))).into_response()
        }
        Ok(InvokeOutcome::ApprovalRequired { approval_id, card }) => (
            StatusCode::ACCEPTED,
            Json(InvokeToolResponse {
                status: "approval_required".to_owned(),
                result: None,
                approval_id: Some(approval_id),
                card: Some(CoachCardDto::from_card(&card)),
            }),
        )
            .into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `POST /api/v1/mcp/servers/{id}/oauth/start`: starts OAuth 2.1 + PKCE.
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_oauth_start",
    path = "/api/v1/mcp/servers/{id}/oauth/start",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "MCP server id")),
    request_body = OAuthStartRequest,
    responses(
        (status = 200, body = OAuthStartResponse),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn oauth_start(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
    ApiJson(body): ApiJson<OAuthStartRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service
        .oauth_start(user.user_id, id, &body.redirect_uri)
        .await
    {
        Ok((authorize_url, code_verifier, state_value)) => (
            StatusCode::OK,
            Json(OAuthStartResponse {
                authorize_url,
                code_verifier,
                state: state_value,
            }),
        )
            .into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `POST /api/v1/mcp/servers/{id}/oauth/exchange`: exchanges the callback code
/// and stores encrypted tokens.
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_oauth_exchange",
    path = "/api/v1/mcp/servers/{id}/oauth/exchange",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "MCP server id")),
    request_body = OAuthExchangeRequest,
    responses(
        (status = 200, body = OAuthExchangeResponse),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn oauth_exchange(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
    ApiJson(body): ApiJson<OAuthExchangeRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service
        .oauth_exchange(
            user.user_id,
            id,
            &body.code,
            &body.code_verifier,
            &body.redirect_uri,
        )
        .await
    {
        Ok(expires_at_unix) => (
            StatusCode::OK,
            Json(OAuthExchangeResponse {
                stored: true,
                expires_at_unix,
            }),
        )
            .into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `POST /api/v1/mcp/goal-bindings`: binds a goal metric to an MCP tool.
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_create_goal_binding",
    path = "/api/v1/mcp/goal-bindings",
    security(("bearer" = [])),
    request_body = CreateBindingRequest,
    responses(
        (status = 201, body = McpGoalBindingDto),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn create_binding(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateBindingRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    let binding = NewBinding {
        goal_id: body.goal_id,
        server_id: body.server_id,
        metric_tool: body.metric_tool,
        jsonpath_expr: body.jsonpath_expr,
        analysis_tools: body.analysis_tools,
        poll_interval_min: body.poll_interval_min,
        habit_id: body.habit_id,
    };
    match service.create_binding(user.user_id, binding).await {
        Ok(created) => (
            StatusCode::CREATED,
            Json(McpGoalBindingDto::from_binding(&created)),
        )
            .into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `GET /api/v1/mcp/goal-bindings`: lists the tenant's Goal bindings.
#[utoipa::path(
    get,
    tag = "MCP",
    operation_id = "mcp_list_goal_bindings",
    path = "/api/v1/mcp/goal-bindings",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<McpGoalBindingDto>),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_bindings(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.list_bindings(user.user_id).await {
        Ok(bindings) => {
            let dtos: Vec<McpGoalBindingDto> = bindings
                .iter()
                .map(McpGoalBindingDto::from_binding)
                .collect();
            (StatusCode::OK, Json(dtos)).into_response()
        }
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `DELETE /api/v1/mcp/goal-bindings/{id}`: deletes one Goal binding.
#[utoipa::path(
    delete,
    tag = "MCP",
    operation_id = "mcp_delete_goal_binding",
    path = "/api/v1/mcp/goal-bindings/{id}",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Binding id")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn delete_binding(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.delete_binding(user.user_id, id).await {
        Ok(true) => StatusCode::NO_CONTENT.into_response(),
        Ok(false) => mcp_problem(
            &lifeos_domain::mcp_hub::McpHubError::BindingNotFound,
            instance,
        ),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `GET /api/v1/mcp/goal-bindings/{id}/progress`: live progress of one bound goal.
#[utoipa::path(
    get,
    tag = "MCP",
    operation_id = "mcp_goal_progress",
    path = "/api/v1/mcp/goal-bindings/{id}/progress",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Binding id")),
    responses(
        (status = 200, body = McpGoalProgressDto),
        (status = 404, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn goal_progress(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.goal_progress(user.user_id, id).await {
        Ok(progress) => (
            StatusCode::OK,
            Json(McpGoalProgressDto::from_progress(&progress)),
        )
            .into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `GET /api/v1/mcp/approvals`: pending Level 1 MCP tool approvals.
#[utoipa::path(
    get,
    tag = "MCP",
    operation_id = "mcp_list_approvals",
    path = "/api/v1/mcp/approvals",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<McpApprovalDto>),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_approvals(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.pending_approvals(user.user_id).await {
        Ok(approvals) => {
            let dtos: Vec<McpApprovalDto> =
                approvals.iter().map(McpApprovalDto::from_record).collect();
            (StatusCode::OK, Json(dtos)).into_response()
        }
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `POST /api/v1/mcp/approvals/{id}/confirm`: executes the approved write tool.
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_confirm_approval",
    path = "/api/v1/mcp/approvals/{id}/confirm",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Approval id")),
    responses(
        (status = 200, body = InvokeToolResponse),
        (status = 404, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn confirm_approval(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.confirm_approval(user.user_id, id).await {
        Ok(result) => (StatusCode::OK, Json(InvokeToolResponse::executed(result))).into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}

/// `POST /api/v1/mcp/approvals/{id}/deny`: dismisses the approval; the tool
/// never executes.
#[utoipa::path(
    post,
    tag = "MCP",
    operation_id = "mcp_deny_approval",
    path = "/api/v1/mcp/approvals/{id}/deny",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Approval id")),
    responses(
        (status = 204, description = "Denied"),
        (status = 404, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn deny_approval(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(id): ApiPath<uuid::Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.mcp_hub() else {
        return mcp_unavailable(instance);
    };
    match service.deny_approval(user.user_id, id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => mcp_problem(&error, instance),
    }
}
