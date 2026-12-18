//! `/api/v1/ai/*` handlers: Future Self coach chat, Morning Briefing and the
//! off-peak Weekly Life Review (TASK-404; Doc 04 §3, Doc 07 §6.4).

use std::collections::BTreeMap;

use axum::extract::{OriginalUri, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use chrono::NaiveDate;

use lifeos_application::ai_orchestrator::briefing::WeeklyReviewOutcome;
use lifeos_application::ai_orchestrator::service::ChatCommand;

use crate::ai_orchestrator::dto::{
    BriefingDto, CoachChatRequest, CoachMessageDto, WeeklyReviewDto, WeeklyReviewRunDto,
};
use crate::ai_orchestrator::error::{ai_problem, ai_unavailable};
use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1` System 2 sub-router.
pub fn ai_routes() -> Router<AppState> {
    Router::new()
        .route("/ai/coach/messages", post(coach_chat))
        .route("/ai/briefing", get(morning_briefing))
        .route("/ai/briefing/refresh", post(refresh_briefing))
        .route("/ai/weekly-review/run", post(run_weekly_review))
        .route("/ai/weekly-review/latest", get(latest_weekly_review))
}

/// `POST /api/v1/ai/coach/messages`: interactive Future Self coach chat.
#[utoipa::path(
    post,
    tag = "AI",
    operation_id = "ai_coach_chat",
    path = "/api/v1/ai/coach/messages",
    security(("bearer" = [])),
    request_body = CoachChatRequest,
    responses(
        (status = 200, body = CoachMessageDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 429, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn coach_chat(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CoachChatRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    let command = ChatCommand {
        message: body.message,
        model_override: body.model_override,
        goal_pillar: body.goal_pillar,
    };
    match service.chat(user.user_id, &command).await {
        Ok(message) => (
            StatusCode::OK,
            Json(CoachMessageDto::new(message.text, &message.cards)),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `GET /api/v1/ai/briefing`: cached daily Morning Briefing (fast tier).
/// Pass `?date=YYYY-MM-DD` to target a specific day; defaults to today (UTC).
#[utoipa::path(
    get,
    tag = "AI",
    operation_id = "ai_morning_briefing",
    path = "/api/v1/ai/briefing",
    security(("bearer" = [])),
    params(
        ("date" = Option<String>, Query, description = "Calendar day in YYYY-MM-DD form; defaults to today (UTC)")
    ),
    responses(
        (status = 200, body = BriefingDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 429, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn morning_briefing(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let date = match parse_briefing_date(&params, &instance) {
        Ok(date) => date,
        Err(response) => return response,
    };
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service
        .daily_briefing(user.user_id, date, None, chrono::Utc::now())
        .await
    {
        Ok(view) => (
            StatusCode::OK,
            Json(BriefingDto::new(&view.record, view.cached)),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `POST /api/v1/ai/briefing/refresh`: force-regenerates and overwrites the
/// cached Morning Briefing for the requested (or current UTC) day.
#[utoipa::path(
    post,
    tag = "AI",
    operation_id = "ai_refresh_briefing",
    path = "/api/v1/ai/briefing/refresh",
    security(("bearer" = [])),
    params(
        ("date" = Option<String>, Query, description = "Calendar day in YYYY-MM-DD form; defaults to today (UTC)")
    ),
    responses(
        (status = 200, body = BriefingDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 429, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn refresh_briefing(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let date = match parse_briefing_date(&params, &instance) {
        Ok(date) => date,
        Err(response) => return response,
    };
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service
        .refresh_briefing(user.user_id, date, None, chrono::Utc::now())
        .await
    {
        Ok(view) => (
            StatusCode::OK,
            Json(BriefingDto::new(&view.record, view.cached)),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// Parses an optional `date` query parameter (`YYYY-MM-DD`).
fn parse_briefing_date(
    params: &BTreeMap<String, String>,
    instance: &str,
) -> Result<Option<NaiveDate>, Response> {
    match params.get("date").map(String::as_str).map(str::trim) {
        None | Some("") => Ok(None),
        Some(raw) => NaiveDate::parse_from_str(raw, "%Y-%m-%d")
            .map(Some)
            .map_err(|_| {
                ProblemDetails::new(
                    StatusCode::BAD_REQUEST,
                    "Bad Request",
                    "date must be a valid YYYY-MM-DD date".to_owned(),
                    instance.to_owned(),
                    "invalid_date",
                )
                .into_response()
            }),
    }
}

/// `POST /api/v1/ai/weekly-review/run`: manual heavy-tier Weekly Life Review.
/// Above 85% of the 5-hour window it defers (202 + `status: deferred`).
#[utoipa::path(
    post,
    tag = "AI",
    operation_id = "ai_run_weekly_review",
    path = "/api/v1/ai/weekly-review/run",
    security(("bearer" = [])),
    responses(
        (status = 200, body = WeeklyReviewRunDto),
        (status = 202, body = WeeklyReviewRunDto),
        (status = 401, body = ProblemDetails),
        (status = 429, body = ProblemDetails),
        (status = 502, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn run_weekly_review(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service
        .run_weekly_review(user.user_id, chrono::Utc::now())
        .await
    {
        Ok(WeeklyReviewOutcome::Completed(record)) => (
            StatusCode::OK,
            Json(WeeklyReviewRunDto {
                status: "completed".to_owned(),
                review: Some(WeeklyReviewDto::from_record(&record)),
                reason: None,
                quota_used_pct: None,
                retry_after_seconds: None,
                resets_at: None,
            }),
        )
            .into_response(),
        Ok(WeeklyReviewOutcome::Deferred(info)) => (
            StatusCode::ACCEPTED,
            Json(WeeklyReviewRunDto {
                status: "deferred".to_owned(),
                review: None,
                reason: Some(info.reason),
                quota_used_pct: Some(info.quota_used_pct),
                retry_after_seconds: Some(info.retry_after_seconds),
                resets_at: info.resets_at.map(|instant| instant.to_rfc3339()),
            }),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `GET /api/v1/ai/weekly-review/latest`: latest stored review.
#[utoipa::path(
    get,
    tag = "AI",
    operation_id = "ai_latest_weekly_review",
    path = "/api/v1/ai/weekly-review/latest",
    security(("bearer" = [])),
    responses(
        (status = 200, body = WeeklyReviewDto),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn latest_weekly_review(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service.latest_weekly_review(user.user_id).await {
        Ok(Some(record)) => {
            (StatusCode::OK, Json(WeeklyReviewDto::from_record(&record))).into_response()
        }
        Ok(None) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            "no weekly review has been generated yet",
            instance,
            "weekly_review_not_found",
        )
        .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}
