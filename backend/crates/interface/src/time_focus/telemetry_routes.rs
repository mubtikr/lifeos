//! `/api/v1/telemetry/*` handlers (TASK-106; Doc 07 §3.1): idempotent batch
//! flush of 1-minute activity blocks and the live focus breakdown summary.

use std::collections::BTreeMap;

use axum::extract::{OriginalUri, Query, State};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;
use chrono::NaiveDate;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::time_focus::dto::{
    TelemetryBatchRequest, TelemetryBatchResponse, TelemetrySummaryResponse,
    TelemetryTimelineResponse,
};
use crate::time_focus::error::{time_focus_problem, time_focus_unavailable};
use crate::time_focus::routes::device_id;
use crate::AppState;
use axum::http::{HeaderMap, StatusCode};

/// Builds the `/api/v1/telemetry` sub-router.
pub fn telemetry_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/telemetry/sessions/batch", post(ingest_telemetry_batch))
        .route("/telemetry/sessions/summary", get(telemetry_summary))
        .route("/telemetry/sessions/timeline", get(telemetry_timeline))
}

/// `POST /api/v1/telemetry/sessions/batch`: flushes buffered 1-minute
/// activity blocks; replayed blocks are counted as duplicates, never inserted.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "telemetry_sessions_batch",
    path = "/api/v1/telemetry/sessions/batch",
    security(("bearer" = [])),
    request_body = TelemetryBatchRequest,
    responses(
        (status = 200, body = TelemetryBatchResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn ingest_telemetry_batch(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<TelemetryBatchRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(telemetry) = state.telemetry() else {
        return time_focus_unavailable(instance);
    };
    // Doc 07 §3.1-3: X-Device-Id is mandatory on every capture write.
    if let Err(response) = device_id(&headers, &instance) {
        return response;
    }
    let blocks = match body.into_blocks() {
        Ok(blocks) => blocks,
        Err(error) => return time_focus_problem(&error, instance),
    };
    match telemetry
        .ingest_batch(user.user_id, blocks, chrono::Utc::now())
        .await
    {
        Ok(outcome) => Json(TelemetryBatchResponse {
            persisted: outcome.persisted,
            duplicates: outcome.duplicates,
        })
        .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/telemetry/sessions/summary?date=YYYY-MM-DD`: today's live
/// focus breakdown plus the active Laser session.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "telemetry_sessions_summary",
    path = "/api/v1/telemetry/sessions/summary",
    security(("bearer" = [])),
    params(
        ("date" = Option<String>, Query, description = "Calendar day (YYYY-MM-DD); defaults to today in the user's timezone")
    ),
    responses(
        (status = 200, body = TelemetrySummaryResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn telemetry_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(telemetry) = state.telemetry() else {
        return time_focus_unavailable(instance);
    };
    let date = match params.get("date") {
        Some(raw) => match raw.parse::<NaiveDate>() {
            Ok(date) => Some(date),
            Err(_) => {
                return ProblemDetails::new(
                    StatusCode::BAD_REQUEST,
                    "Bad Request",
                    "date must be YYYY-MM-DD",
                    instance,
                    "invalid_request",
                )
                .into_response();
            }
        },
        None => None,
    };
    match telemetry.summary(user.user_id, date).await {
        Ok(view) => Json(TelemetrySummaryResponse::from(view)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/telemetry/sessions/timeline?date=YYYY-MM-DD`: block-level
/// activity stored for the day, ordered by start.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "telemetry_sessions_timeline",
    path = "/api/v1/telemetry/sessions/timeline",
    security(("bearer" = [])),
    params(
        ("date" = Option<String>, Query, description = "Calendar day (YYYY-MM-DD); defaults to today in the user's timezone")
    ),
    responses(
        (status = 200, body = TelemetryTimelineResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn telemetry_timeline(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(telemetry) = state.telemetry() else {
        return time_focus_unavailable(instance);
    };
    let date = match params.get("date") {
        Some(raw) => match raw.parse::<NaiveDate>() {
            Ok(date) => Some(date),
            Err(_) => {
                return ProblemDetails::new(
                    StatusCode::BAD_REQUEST,
                    "Bad Request",
                    "date must be YYYY-MM-DD",
                    instance,
                    "invalid_request",
                )
                .into_response();
            }
        },
        None => None,
    };
    match telemetry.timeline(user.user_id, date).await {
        Ok(view) => Json(TelemetryTimelineResponse::from(view)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}
