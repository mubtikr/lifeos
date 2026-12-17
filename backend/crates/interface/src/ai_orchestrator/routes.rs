//! `/api/v1/ai/*` handlers: Future Self coach chat, Morning Briefing and the
//! off-peak Weekly Life Review (TASK-404; Doc 04 §3, Doc 07 §6.4).

use axum::extract::{OriginalUri, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};

use lifeos_application::ai_orchestrator::briefing::WeeklyReviewOutcome;
use lifeos_application::ai_orchestrator::service::ChatCommand;

use crate::ai_orchestrator::dto::{
    CoachChatRequest, CoachMessageDto, WeeklyReviewDto, WeeklyReviewRunDto,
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

/// `GET /api/v1/ai/briefing`: fast-tier Morning Briefing generator.
#[utoipa::path(
    get,
    tag = "AI",
    operation_id = "ai_morning_briefing",
    path = "/api/v1/ai/briefing",
    security(("bearer" = [])),
    responses(
        (status = 200, body = CoachMessageDto),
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
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service.morning_briefing(user.user_id, None).await {
        Ok(message) => (
            StatusCode::OK,
            Json(CoachMessageDto::new(message.text, &message.cards)),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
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
            }),
        )
            .into_response(),
        Ok(WeeklyReviewOutcome::Deferred) => (
            StatusCode::ACCEPTED,
            Json(WeeklyReviewRunDto {
                status: "deferred".to_owned(),
                review: None,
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
