//! `/api/v1/memory/*` handlers: fact ingest, paginated hybrid inspector
//! listing, detail, supersession history, soft delete/restore, stats, bulk
//! curation and 1-tap Tier-1 Pin/Unpin with rich budget errors (TASK-406,
//! T-API-02, Doc 07 §6.5).

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::memory::dto::{
    parse_edit, parse_ingest, parse_search, BulkFactResultDto, BulkFactsRequest, BulkFactsResponse,
    EditFactRequest, FactDto, HistoryChainItemDto, IngestFactRequest, MemoryFactsResponse,
    MemoryHistoryResponse, MemoryStatsDto, SearchFactsQuery,
};
use crate::memory::error::{
    memory_edit_problem, memory_problem, memory_unavailable, memory_validation_problem,
};
use crate::AppState;
use lifeos_application::memory::service::BulkFactAction;

/// Builds the `/api/v1` memory sub-router.
pub fn memory_routes() -> Router<AppState> {
    Router::new()
        .route("/memory/facts", get(list_facts).post(ingest_fact))
        .route("/memory/facts/bulk", post(bulk_facts))
        .route("/memory/stats", get(memory_stats))
        .route(
            "/memory/facts/{id}",
            get(get_fact).patch(edit_fact).delete(delete_fact),
        )
        .route("/memory/facts/{id}/pin", post(pin_fact).delete(unpin_fact))
        .route("/memory/facts/{id}/history", get(fact_history))
        .route("/memory/facts/{id}/restore", post(restore_fact))
}

/// `POST /api/v1/memory/facts`: ingest one fact (validated, embedded locally).
#[utoipa::path(
    post,
    tag = "Memory",
    operation_id = "memory_ingest_fact",
    path = "/api/v1/memory/facts",
    security(("bearer" = [])),
    request_body = IngestFactRequest,
    responses(
        (status = 201, body = FactDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn ingest_fact(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<IngestFactRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    let command = match parse_ingest(&body) {
        Ok(command) => command,
        Err(error) => return memory_problem(&error, instance),
    };
    match service.ingest_fact(user.user_id, command).await {
        Ok(view) => (StatusCode::CREATED, Json(FactDto::from(&view))).into_response(),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `GET /api/v1/memory/facts`: paginated hybrid search / listing, current
/// truth by default, with facets, total, cursor and core-budget meter.
#[utoipa::path(
    get,
    tag = "Memory",
    operation_id = "memory_list_facts",
    path = "/api/v1/memory/facts",
    security(("bearer" = [])),
    params(SearchFactsQuery),
    responses(
        (status = 200, body = MemoryFactsResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_facts(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<SearchFactsQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    let parsed = match parse_search(&query) {
        Ok(parsed) => parsed,
        Err(error) => return memory_problem(&error, instance),
    };
    match service.browse_facts(user.user_id, &parsed).await {
        Ok(page) => Json(MemoryFactsResponse::from(&page)).into_response(),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `GET /api/v1/memory/facts/{id}`: one fact with provenance and pin flag.
#[utoipa::path(
    get,
    tag = "Memory",
    operation_id = "memory_get_fact",
    path = "/api/v1/memory/facts/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Fact id")),
    responses(
        (status = 200, body = FactDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_fact(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    match service.get_fact(user.user_id, id).await {
        Ok(Some(view)) => Json(FactDto::from(&view)).into_response(),
        Ok(None) => memory_problem(
            &lifeos_domain::memory::MemoryError::NotFound("memory fact"),
            instance,
        ),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `GET /api/v1/memory/facts/{id}/history`: supersession chain timeline.
#[utoipa::path(
    get,
    tag = "Memory",
    operation_id = "memory_fact_history",
    path = "/api/v1/memory/facts/{id}/history",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Fact id")),
    responses(
        (status = 200, body = MemoryHistoryResponse),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn fact_history(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    match service.fact_history(user.user_id, id).await {
        Ok(Some(history)) => Json(MemoryHistoryResponse {
            chain: history
                .chain
                .into_iter()
                .map(|item| HistoryChainItemDto {
                    id: item.id,
                    fact_text: item.fact_text,
                    valid_from: item.valid_from.to_rfc3339(),
                    valid_until: item.valid_until.map(|at| at.to_rfc3339()),
                    relation: item.relation,
                })
                .collect(),
            supersedes: history.supersedes,
            superseded_by: history.superseded_by,
        })
        .into_response(),
        Ok(None) => memory_problem(
            &lifeos_domain::memory::MemoryError::NotFound("memory fact"),
            instance,
        ),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `PATCH /api/v1/memory/facts/{id}`: edit text, pillar or importance.
#[utoipa::path(
    patch,
    tag = "Memory",
    operation_id = "memory_edit_fact",
    path = "/api/v1/memory/facts/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Fact id")),
    request_body = EditFactRequest,
    responses(
        (status = 200, body = FactDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn edit_fact(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
    ApiJson(body): ApiJson<EditFactRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    let command = match parse_edit(&body) {
        Ok(command) => command,
        Err(error) => return memory_edit_problem(&error, instance),
    };
    match service.edit_fact(user.user_id, id, &command).await {
        Ok(Some(view)) => Json(FactDto::from(&view)).into_response(),
        Ok(None) => memory_problem(
            &lifeos_domain::memory::MemoryError::NotFound("memory fact"),
            instance,
        ),
        Err(error) => memory_edit_problem(&error, instance),
    }
}

/// `DELETE /api/v1/memory/facts/{id}`: soft-delete one fact (undoable via
/// `POST /memory/facts/{id}/restore`).
#[utoipa::path(
    delete,
    tag = "Memory",
    operation_id = "memory_delete_fact",
    path = "/api/v1/memory/facts/{id}",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Fact id")),
    responses(
        (status = 204),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_fact(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    match service.delete_fact(user.user_id, id).await {
        Ok(true) => StatusCode::NO_CONTENT.into_response(),
        Ok(false) => memory_problem(
            &lifeos_domain::memory::MemoryError::NotFound("memory fact"),
            instance,
        ),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `POST /api/v1/memory/facts/{id}/restore`: undo a soft-delete.
#[utoipa::path(
    post,
    tag = "Memory",
    operation_id = "memory_restore_fact",
    path = "/api/v1/memory/facts/{id}/restore",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Soft-deleted fact id")),
    responses(
        (status = 200, body = FactDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn restore_fact(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    match service.restore_fact(user.user_id, id).await {
        Ok(Some(view)) => Json(FactDto::from(&view)).into_response(),
        Ok(None) => memory_problem(
            &lifeos_domain::memory::MemoryError::NotFound("memory fact"),
            instance,
        ),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `GET /api/v1/memory/stats`: inspector header counts and budget data.
#[utoipa::path(
    get,
    tag = "Memory",
    operation_id = "memory_stats",
    path = "/api/v1/memory/stats",
    security(("bearer" = [])),
    responses(
        (status = 200, body = MemoryStatsDto),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn memory_stats(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    match service.stats(user.user_id).await {
        Ok(summary) => Json(MemoryStatsDto::from(&summary)).into_response(),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `POST /api/v1/memory/facts/bulk`: per-item pin/unpin/delete results.
#[utoipa::path(
    post,
    tag = "Memory",
    operation_id = "memory_bulk_facts",
    path = "/api/v1/memory/facts/bulk",
    security(("bearer" = [])),
    request_body = BulkFactsRequest,
    responses(
        (status = 200, body = BulkFactsResponse),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn bulk_facts(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<BulkFactsRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    let Some(action) = BulkFactAction::parse(&body.action) else {
        return memory_validation_problem(
            "action must be one of: pin, unpin, delete",
            "action",
            instance,
        );
    };
    if body.ids.is_empty() || body.ids.len() > 100 {
        return memory_validation_problem(
            "ids must contain between 1 and 100 entries",
            "ids",
            instance,
        );
    }
    match service.bulk_facts(user.user_id, &body.ids, action).await {
        Ok(outcomes) => {
            let results: Vec<BulkFactResultDto> = outcomes
                .into_iter()
                .map(|outcome| BulkFactResultDto {
                    id: outcome.id,
                    success: outcome.success,
                    code: outcome.code.map(str::to_owned),
                    detail: outcome.detail,
                    used_tokens: outcome.used_tokens,
                    limit_tokens: outcome.limit_tokens,
                })
                .collect();
            let succeeded =
                i64::try_from(results.iter().filter(|r| r.success).count()).unwrap_or(i64::MAX);
            let failed = i64::try_from(results.len()).unwrap_or(i64::MAX) - succeeded;
            Json(BulkFactsResponse {
                succeeded,
                failed,
                results,
            })
            .into_response()
        }
        Err(error) => memory_problem(&error, instance),
    }
}

/// `POST /api/v1/memory/facts/{id}/pin`: 1-tap Tier-1 pin (≤ 800 tokens).
#[utoipa::path(
    post,
    tag = "Memory",
    operation_id = "memory_pin_fact",
    path = "/api/v1/memory/facts/{id}/pin",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Fact id")),
    responses(
        (status = 200, body = FactDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 422, body = crate::problem::ProblemDetails)
    )
)]
pub async fn pin_fact(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    match service.pin_fact(user.user_id, id).await {
        Ok(view) => Json(FactDto::from(&view)).into_response(),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `DELETE /api/v1/memory/facts/{id}/pin`: remove a fact from the core block.
#[utoipa::path(
    delete,
    tag = "Memory",
    operation_id = "memory_unpin_fact",
    path = "/api/v1/memory/facts/{id}/pin",
    security(("bearer" = [])),
    params(("id" = Uuid, Path, description = "Fact id")),
    responses(
        (status = 200, body = FactDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn unpin_fact(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.memory() else {
        return memory_unavailable(instance);
    };
    match service.unpin_fact(user.user_id, id).await {
        Ok(view) => Json(FactDto::from(&view)).into_response(),
        Err(error) => memory_problem(&error, instance),
    }
}
