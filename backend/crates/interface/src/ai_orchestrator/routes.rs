//! `/api/v1/ai/*` handlers: Future Self coach chat (JSON + SSE), thread
//! history, quota snapshot, Morning Briefing and the off-peak Weekly Life
//! Review (TASK-404, T-P2-01; Doc 04 §3, Doc 07 §6.4).

use std::collections::BTreeMap;
use std::convert::Infallible;
use std::sync::Arc;

use axum::body::{Body, Bytes};
use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{header, HeaderValue, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use chrono::NaiveDate;
use futures_util::stream::unfold;
use serde::Deserialize;
use serde_json::{json, Value};
use uuid::Uuid;

use lifeos_application::ai_orchestrator::briefing::WeeklyReviewOutcome;
use lifeos_application::ai_orchestrator::ports::System2Response as GatewayResponse;
use lifeos_application::ai_orchestrator::service::{
    CoachChatCommand, CoachChatOutcome, CoachTurnStart, OrchestratorService,
};
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;

use crate::ai_orchestrator::dto::{
    BriefingDto, CoachCardDto, CoachChatRequest, CoachMessageDto, CoachMessagePageDto,
    CoachThreadDto, CoachThreadListDto, CreateCoachThreadRequest, QuotaDto, WeeklyReviewDto,
    WeeklyReviewRunDto,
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
        .route(
            "/ai/coach/threads",
            get(list_coach_threads).post(create_coach_thread),
        )
        .route(
            "/ai/coach/threads/{thread_id}",
            axum::routing::delete(delete_coach_thread),
        )
        .route(
            "/ai/coach/threads/{thread_id}/messages",
            get(list_coach_messages),
        )
        .route("/ai/quota", get(get_quota))
        .route("/ai/briefing", get(morning_briefing))
        .route("/ai/briefing/refresh", post(refresh_briefing))
        .route("/ai/weekly-review/run", post(run_weekly_review))
        .route("/ai/weekly-review/latest", get(latest_weekly_review))
}

/// `GET /api/v1/ai/coach/threads/{thread_id}/messages` query parameters.
#[derive(Debug, Default, Deserialize)]
pub struct MessagePageQuery {
    /// Opaque cursor from a previous page.
    pub cursor: Option<String>,
    /// Page size (`1..=100`, default 50).
    pub limit: Option<String>,
}

/// `POST /api/v1/ai/coach/messages`: interactive Future Self coach chat.
/// Supports JSON and `stream=true` SSE (`delta`, `card`, `done`).
#[utoipa::path(
    post,
    tag = "AI",
    operation_id = "ai_coach_chat",
    path = "/api/v1/ai/coach/messages",
    security(("bearer" = [])),
    request_body = CoachChatRequest,
    responses(
        (status = 200, body = CoachMessageDto, content_type = "application/json"),
        (status = 200, description = "SSE stream with delta/card/done events", content_type = "text/event-stream"),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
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
    let Some(service) = state.ai_orchestrator_arc() else {
        return ai_unavailable(instance);
    };
    let command = CoachChatCommand {
        message: body.message,
        model_override: body.model_override,
        goal_pillar: body.goal_pillar,
        context_pillar: body.context_pillar,
        thread_id: body.thread_id,
        client_message_id: body.client_message_id,
    };
    if body.stream.unwrap_or(false) {
        return match service.begin_coach_turn(user.user_id, &command).await {
            Ok(start) => sse_response(service, user.user_id, start),
            Err(error) => ai_problem(&error, instance),
        };
    }
    match service.coach_chat(user.user_id, &command).await {
        Ok(outcome) => (
            StatusCode::OK,
            Json(CoachMessageDto::from_outcome(&outcome)),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `GET /api/v1/ai/coach/threads`: list this tenant's coach threads.
#[utoipa::path(
    get,
    tag = "AI",
    operation_id = "ai_list_coach_threads",
    path = "/api/v1/ai/coach/threads",
    security(("bearer" = [])),
    responses(
        (status = 200, body = CoachThreadListDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_coach_threads(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service.list_coach_threads(user.user_id).await {
        Ok(threads) => (
            StatusCode::OK,
            Json(CoachThreadListDto {
                threads: threads.iter().map(CoachThreadDto::from_thread).collect(),
            }),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `POST /api/v1/ai/coach/threads`: create a thread.
#[utoipa::path(
    post,
    tag = "AI",
    operation_id = "ai_create_coach_thread",
    path = "/api/v1/ai/coach/threads",
    security(("bearer" = [])),
    request_body = CreateCoachThreadRequest,
    responses(
        (status = 201, body = CoachThreadDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn create_coach_thread(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateCoachThreadRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service
        .create_coach_thread(user.user_id, body.title, body.context_pillar)
        .await
    {
        Ok(thread) => (
            StatusCode::CREATED,
            Json(CoachThreadDto::from_thread(&thread)),
        )
            .into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `GET /api/v1/ai/coach/threads/{thread_id}/messages`: cursor page.
#[utoipa::path(
    get,
    tag = "AI",
    operation_id = "ai_list_coach_messages",
    path = "/api/v1/ai/coach/threads/{thread_id}/messages",
    security(("bearer" = [])),
    params(
        ("thread_id" = Uuid, Path, description = "Coach thread id"),
        ("cursor" = Option<String>, Query, description = "Opaque pagination cursor"),
        ("limit" = Option<u32>, Query, description = "Page size 1..=100 (default 50)")
    ),
    responses(
        (status = 200, body = CoachMessagePageDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_coach_messages(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(raw_thread_id): Path<String>,
    Query(query): Query<MessagePageQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    let Ok(thread_id) = Uuid::parse_str(&raw_thread_id) else {
        return ai_problem(
            &AiOrchestratorError::InvalidRequest("invalid thread id".to_owned()),
            instance,
        );
    };
    let limit = match query.limit.as_deref() {
        None => 50,
        Some(raw) => match raw.trim().parse::<usize>() {
            Ok(value) => value,
            Err(_) => {
                return ai_problem(
                    &AiOrchestratorError::InvalidRequest(
                        "limit must be a positive integer".to_owned(),
                    ),
                    instance,
                );
            }
        },
    };
    match service
        .list_coach_messages(user.user_id, thread_id, query.cursor.as_deref(), limit)
        .await
    {
        Ok(page) => (StatusCode::OK, Json(CoachMessagePageDto::from_page(&page))).into_response(),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `DELETE /api/v1/ai/coach/threads/{thread_id}`: delete a thread + cascade.
#[utoipa::path(
    delete,
    tag = "AI",
    operation_id = "ai_delete_coach_thread",
    path = "/api/v1/ai/coach/threads/{thread_id}",
    security(("bearer" = [])),
    params(("thread_id" = Uuid, Path, description = "Coach thread id")),
    responses(
        (status = 204, description = "Deleted (messages cascaded)"),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn delete_coach_thread(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(raw_thread_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    let Ok(thread_id) = Uuid::parse_str(&raw_thread_id) else {
        return ai_problem(
            &AiOrchestratorError::InvalidRequest("invalid thread id".to_owned()),
            instance,
        );
    };
    match service.delete_coach_thread(user.user_id, thread_id).await {
        Ok(true) => StatusCode::NO_CONTENT.into_response(),
        Ok(false) => ai_problem(
            &AiOrchestratorError::NotFound("coach thread not found".to_owned()),
            instance,
        ),
        Err(error) => ai_problem(&error, instance),
    }
}

/// `GET /api/v1/ai/quota`: rolling windows, reserved buckets and resets.
#[utoipa::path(
    get,
    tag = "AI",
    operation_id = "ai_get_quota",
    path = "/api/v1/ai/quota",
    security(("bearer" = [])),
    responses(
        (status = 200, body = QuotaDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn get_quota(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.ai_orchestrator() else {
        return ai_unavailable(instance);
    };
    match service.coach_quota(user.user_id).await {
        Ok(snapshot) => (StatusCode::OK, Json(QuotaDto::from_snapshot(&snapshot))).into_response(),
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
                retry_after_secs: None,
                defer_threshold_pct: None,
                resets_at: None,
            }),
        )
            .into_response(),
        Ok(WeeklyReviewOutcome::Deferred(info)) => {
            let retry_after_secs = u64::try_from(info.retry_after_seconds.max(0)).unwrap_or(0);
            (
                StatusCode::ACCEPTED,
                Json(WeeklyReviewRunDto {
                    status: "deferred".to_owned(),
                    review: None,
                    reason: Some(info.reason),
                    quota_used_pct: Some(info.quota_used_pct),
                    retry_after_seconds: Some(info.retry_after_seconds),
                    retry_after_secs: Some(retry_after_secs),
                    defer_threshold_pct: Some(85.0),
                    resets_at: info.resets_at.map(|instant| instant.to_rfc3339()),
                }),
            )
                .into_response()
        }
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

enum StreamPhase {
    Start {
        service: Arc<OrchestratorService>,
        user_id: Uuid,
        start: CoachTurnStart,
    },
    AwaitGateway {
        service: Arc<OrchestratorService>,
        user_id: Uuid,
        start: CoachTurnStart,
        receiver: tokio::sync::oneshot::Receiver<Result<GatewayResponse, AiOrchestratorError>>,
    },
    Deltas {
        service: Arc<OrchestratorService>,
        user_id: Uuid,
        start: CoachTurnStart,
        response: GatewayResponse,
        chunks: Vec<String>,
        index: usize,
    },
    Cards {
        service: Arc<OrchestratorService>,
        user_id: Uuid,
        start: CoachTurnStart,
        response: GatewayResponse,
        index: usize,
    },
    ExistingDeltas {
        outcome: CoachChatOutcome,
        chunks: Vec<String>,
        index: usize,
    },
    ExistingCards {
        outcome: CoachChatOutcome,
        index: usize,
    },
    Finish {
        service: Arc<OrchestratorService>,
        user_id: Uuid,
        start: CoachTurnStart,
        response: GatewayResponse,
    },
    EmitDone {
        outcome: CoachChatOutcome,
    },
    End,
}

#[allow(clippy::too_many_lines)] // linear SSE state machine
fn sse_response(
    service: Arc<OrchestratorService>,
    user_id: Uuid,
    start: CoachTurnStart,
) -> Response {
    let stream = unfold(
        StreamPhase::Start {
            service,
            user_id,
            start,
        },
        |phase| async move {
            let mut phase = phase;
            loop {
                match phase {
                    StreamPhase::Start {
                        service,
                        user_id,
                        start,
                    } => {
                        if let Some(outcome) = start.existing.clone() {
                            let chunks = split_delta_chunks(&outcome.message.text);
                            phase = StreamPhase::ExistingDeltas {
                                outcome,
                                chunks,
                                index: 0,
                            };
                            continue;
                        }
                        let (sender, receiver) = tokio::sync::oneshot::channel();
                        let task_service = Arc::clone(&service);
                        let task_start = start.clone();
                        tokio::spawn(async move {
                            let outcome = task_service.complete_turn_request(&task_start).await;
                            let _ = sender.send(outcome);
                        });
                        phase = StreamPhase::AwaitGateway {
                            service,
                            user_id,
                            start,
                            receiver,
                        };
                    }
                    StreamPhase::AwaitGateway {
                        service,
                        user_id,
                        start,
                        mut receiver,
                    } => {
                        match tokio::time::timeout(std::time::Duration::from_secs(4), &mut receiver)
                            .await
                        {
                            Err(_elapsed) => {
                                let event = Bytes::from_static(b": keepalive\n\n");
                                return Some((
                                    Ok::<Bytes, Infallible>(event),
                                    StreamPhase::AwaitGateway {
                                        service,
                                        user_id,
                                        start,
                                        receiver,
                                    },
                                ));
                            }
                            Ok(Ok(Ok(response))) => {
                                let chunks = split_delta_chunks(&response.text);
                                phase = StreamPhase::Deltas {
                                    service,
                                    user_id,
                                    start,
                                    response,
                                    chunks,
                                    index: 0,
                                };
                            }
                            Ok(Ok(Err(error))) => {
                                let event = sse_error_event(&error);
                                return Some((Ok::<Bytes, Infallible>(event), StreamPhase::End));
                            }
                            Ok(Err(_closed)) => {
                                let error = AiOrchestratorError::Gateway(
                                    "coach gateway task cancelled".to_owned(),
                                );
                                let event = sse_error_event(&error);
                                return Some((Ok::<Bytes, Infallible>(event), StreamPhase::End));
                            }
                        }
                    }
                    StreamPhase::Deltas {
                        service,
                        user_id,
                        start,
                        response,
                        chunks,
                        index,
                    } => {
                        if let Some(chunk) = chunks.get(index).cloned() {
                            tokio::time::sleep(std::time::Duration::from_millis(15)).await;
                            let event = sse_event("delta", &json!({"delta": chunk}));
                            phase = StreamPhase::Deltas {
                                service,
                                user_id,
                                start,
                                response,
                                chunks,
                                index: index + 1,
                            };
                            return Some((Ok::<Bytes, Infallible>(event), phase));
                        }
                        phase = StreamPhase::Cards {
                            service,
                            user_id,
                            start,
                            response,
                            index: 0,
                        };
                    }
                    StreamPhase::Cards {
                        service,
                        user_id,
                        start,
                        response,
                        index,
                    } => {
                        if let Some(card) = response.cards.get(index) {
                            tokio::time::sleep(std::time::Duration::from_millis(15)).await;
                            let dto = CoachCardDto::from_card(card);
                            let value = serde_json::to_value(&dto).unwrap_or(Value::Null);
                            let event = sse_event("card", &value);
                            phase = StreamPhase::Cards {
                                service,
                                user_id,
                                start,
                                response,
                                index: index + 1,
                            };
                            return Some((Ok::<Bytes, Infallible>(event), phase));
                        }
                        phase = StreamPhase::Finish {
                            service,
                            user_id,
                            start,
                            response,
                        };
                    }
                    StreamPhase::ExistingDeltas {
                        outcome,
                        chunks,
                        index,
                    } => {
                        if let Some(chunk) = chunks.get(index).cloned() {
                            tokio::time::sleep(std::time::Duration::from_millis(15)).await;
                            let event = sse_event("delta", &json!({"delta": chunk}));
                            phase = StreamPhase::ExistingDeltas {
                                outcome,
                                chunks,
                                index: index + 1,
                            };
                            return Some((Ok::<Bytes, Infallible>(event), phase));
                        }
                        phase = StreamPhase::ExistingCards { outcome, index: 0 };
                    }
                    StreamPhase::ExistingCards { outcome, index } => {
                        if let Some(card) = outcome.message.cards.get(index) {
                            tokio::time::sleep(std::time::Duration::from_millis(15)).await;
                            let dto = CoachCardDto::from_card(card);
                            let value = serde_json::to_value(&dto).unwrap_or(Value::Null);
                            let event = sse_event("card", &value);
                            phase = StreamPhase::ExistingCards {
                                outcome,
                                index: index + 1,
                            };
                            return Some((Ok::<Bytes, Infallible>(event), phase));
                        }
                        phase = StreamPhase::EmitDone { outcome };
                    }
                    StreamPhase::Finish {
                        service,
                        user_id,
                        start,
                        response,
                    } => {
                        tokio::time::sleep(std::time::Duration::from_millis(15)).await;
                        match service.finish_coach_turn(user_id, start, response).await {
                            Ok(outcome) => {
                                phase = StreamPhase::EmitDone { outcome };
                            }
                            Err(error) => {
                                let event = sse_error_event(&error);
                                return Some((Ok::<Bytes, Infallible>(event), StreamPhase::End));
                            }
                        }
                    }
                    StreamPhase::EmitDone { outcome } => {
                        let dto = CoachMessageDto::from_outcome(&outcome);
                        let value = serde_json::to_value(&dto).unwrap_or(Value::Null);
                        let event = sse_event("done", &value);
                        return Some((Ok::<Bytes, Infallible>(event), StreamPhase::End));
                    }
                    StreamPhase::End => return None,
                }
            }
        },
    );
    let mut response = Response::new(Body::from_stream(stream));
    *response.status_mut() = StatusCode::OK;
    let headers = response.headers_mut();
    headers.insert(
        header::CONTENT_TYPE,
        HeaderValue::from_static("text/event-stream"),
    );
    headers.insert(header::CACHE_CONTROL, HeaderValue::from_static("no-cache"));
    headers.insert(header::CONNECTION, HeaderValue::from_static("keep-alive"));
    headers.insert("x-accel-buffering", HeaderValue::from_static("no"));
    response
}

fn sse_event(event: &str, data: &Value) -> Bytes {
    let payload = serde_json::to_string(data).unwrap_or_else(|_| "{}".to_owned());
    Bytes::from(format!("event: {event}\ndata: {payload}\n\n"))
}

fn sse_error_event(error: &AiOrchestratorError) -> Bytes {
    let (code, detail) = match error {
        AiOrchestratorError::ModelNotAllowed(_) => ("model_not_allowed", "model not allowed"),
        AiOrchestratorError::InvalidRequest(_) => ("invalid_request", "invalid request"),
        AiOrchestratorError::QuotaExhausted(_) => {
            ("quota_exhausted", "the System 2 quota window is exhausted")
        }
        AiOrchestratorError::NotFound(_) => ("not_found", "resource not found"),
        AiOrchestratorError::Gateway(_) => {
            tracing::warn!(%error, "system 2 gateway failure during stream");
            (
                "ai_gateway_unavailable",
                "the System 2 gateway is unavailable",
            )
        }
        AiOrchestratorError::Store(_) => {
            tracing::error!(%error, "system 2 persistence failure during stream");
            ("ai_store_failure", "the request could not be completed")
        }
    };
    sse_event("error", &json!({"code": code, "detail": detail}))
}

fn split_delta_chunks(text: &str) -> Vec<String> {
    const CHUNK_CHARS: usize = 48;
    let mut chunks = Vec::new();
    let mut current = String::new();
    let mut count = 0usize;
    for character in text.chars() {
        current.push(character);
        count += 1;
        if count >= CHUNK_CHARS {
            chunks.push(std::mem::take(&mut current));
            count = 0;
        }
    }
    if !current.is_empty() {
        chunks.push(current);
    }
    chunks
}
