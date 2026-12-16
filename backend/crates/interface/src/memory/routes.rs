//! `/api/v1/memory/*` handlers: fact ingest, hybrid search/listing (Current
//! Truth vs Historical), edit, delete and 1-tap Tier-1 Pin/Unpin for the AI
//! Memory Inspector (TASK-406, Doc 07 §6.5).

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::memory::dto::{
    parse_edit, parse_ingest, parse_search, EditFactRequest, FactDto, IngestFactRequest,
    SearchFactsQuery,
};
use crate::memory::error::{memory_problem, memory_unavailable};
use crate::AppState;

/// Builds the `/api/v1` memory sub-router.
pub fn memory_routes() -> Router<AppState> {
    Router::new()
        .route("/memory/facts", get(list_facts).post(ingest_fact))
        .route(
            "/memory/facts/{id}",
            get(get_fact).patch(edit_fact).delete(delete_fact),
        )
        .route("/memory/facts/{id}/pin", post(pin_fact).delete(unpin_fact))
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

/// `GET /api/v1/memory/facts`: hybrid search / list, current truth by default.
#[utoipa::path(
    get,
    tag = "Memory",
    operation_id = "memory_list_facts",
    path = "/api/v1/memory/facts",
    security(("bearer" = [])),
    params(SearchFactsQuery),
    responses(
        (status = 200, body = Vec<FactDto>),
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
    match service.search(user.user_id, &parsed).await {
        Ok(views) => {
            let dtos: Vec<FactDto> = views.iter().map(FactDto::from).collect();
            Json(dtos).into_response()
        }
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
        (status = 404, body = crate::problem::ProblemDetails)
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
        Err(error) => return memory_problem(&error, instance),
    };
    match service.edit_fact(user.user_id, id, &command).await {
        Ok(Some(view)) => Json(FactDto::from(&view)).into_response(),
        Ok(None) => memory_problem(
            &lifeos_domain::memory::MemoryError::NotFound("memory fact"),
            instance,
        ),
        Err(error) => memory_problem(&error, instance),
    }
}

/// `DELETE /api/v1/memory/facts/{id}`: forget one fact.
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
