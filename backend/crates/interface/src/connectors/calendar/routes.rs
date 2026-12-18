//! `/api/v1/connectors/google-calendar/*` and `/api/v1/calendar/*` handlers
//! (TASK-205B; Doc 07 §3.1, Doc 02 §2.4).

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, patch, post};
use axum::Json;
use chrono::{DateTime, Utc};
use lifeos_domain::connectors::calendar::EventPatch;
use serde::Deserialize;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::connectors::calendar::dto::{
    AuthorizeUrlResponse, CalendarEventDto, CalendarTimelineResponse, CalendarWindowResponse,
    CleanupRequest, CleanupSummaryResponse, DeleteEventResponse, GoogleCalendarStatusResponse,
    OAuthCallbackRequest, PatchCalendarEventRequest, ScheduleProposalRequest,
    ScheduledEventResponse,
};
use crate::connectors::calendar::error::{calendar_problem, calendar_unavailable, invalid_request};
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1` calendar sub-router.
pub fn calendar_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route(
            "/connectors/google-calendar/authorize-url",
            get(authorize_url),
        )
        .route("/connectors/google-calendar/callback", post(complete_oauth))
        .route("/connectors/google-calendar/status", get(status))
        .route("/calendar/busy", get(window))
        .route("/calendar/timeline", get(timeline))
        .route("/calendar/events", post(schedule_event))
        .route(
            "/calendar/events/{event_id}",
            patch(patch_event).delete(delete_event),
        )
        .route("/calendar/cleanup", post(run_cleanup))
}

#[derive(Debug, Deserialize)]
pub struct WindowQuery {
    /// RFC3339 window start.
    pub start_iso: String,
    /// RFC3339 window end.
    pub end_iso: String,
}

fn parse_timestamp(raw: &str, what: &str, instance: &str) -> Result<DateTime<Utc>, Response> {
    DateTime::parse_from_rfc3339(raw.trim())
        .map(|parsed| parsed.with_timezone(&Utc))
        .map_err(|_| {
            invalid_request(
                instance.to_owned(),
                format!("{what} must be an RFC3339 timestamp"),
            )
        })
}

/// `GET /api/v1/connectors/google-calendar/authorize-url`: build the Google
/// consent URL with a state nonce bound to the authenticated user.
#[utoipa::path(
    get,
    tag = "Calendar",
    operation_id = "google_calendar_authorize_url",
    path = "/api/v1/connectors/google-calendar/authorize-url",
    security(("bearer" = [])),
    responses(
        (status = 200, body = AuthorizeUrlResponse),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn authorize_url(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    match calendar.authorization_url(user.user_id) {
        Ok(url) => Json(AuthorizeUrlResponse::from(url)).into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `POST /api/v1/connectors/google-calendar/callback`: exchange the Google
/// authorization code, store the encrypted credentials, and report connected.
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "google_calendar_callback",
    path = "/api/v1/connectors/google-calendar/callback",
    security(("bearer" = [])),
    request_body = OAuthCallbackRequest,
    responses(
        (status = 200, body = GoogleCalendarStatusResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn complete_oauth(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<OAuthCallbackRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    match calendar
        .complete_oauth(user.user_id, &body.code, &body.state)
        .await
    {
        Ok(status) => Json(GoogleCalendarStatusResponse::from(status)).into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `GET /api/v1/connectors/google-calendar/status`: report whether the user's
/// Google Calendar credentials are stored.
#[utoipa::path(
    get,
    tag = "Calendar",
    operation_id = "google_calendar_status",
    path = "/api/v1/connectors/google-calendar/status",
    security(("bearer" = [])),
    responses(
        (status = 200, body = GoogleCalendarStatusResponse),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn status(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    match calendar.status(user.user_id).await {
        Ok(status) => Json(GoogleCalendarStatusResponse::from(status)).into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `GET /api/v1/calendar/busy?start_iso=&end_iso=`: read-through freebusy
/// blocks plus events for the Horizon timeline.
#[utoipa::path(
    get,
    tag = "Calendar",
    operation_id = "list_calendar_window",
    path = "/api/v1/calendar/busy",
    security(("bearer" = [])),
    params(
        ("start_iso" = String, Query, description = "Window start (RFC3339)"),
        ("end_iso" = String, Query, description = "Window end (RFC3339)")
    ),
    responses(
        (status = 200, body = CalendarWindowResponse),
        (status = 400, body = ProblemDetails),
        (status = 409, body = ProblemDetails)
    )
)]
pub async fn window(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<WindowQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    let start = match parse_timestamp(&query.start_iso, "start_iso", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    let end = match parse_timestamp(&query.end_iso, "end_iso", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    match calendar.window(user.user_id, start, end).await {
        Ok(window) => Json(CalendarWindowResponse::from(window)).into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `GET /api/v1/calendar/timeline?start_iso=&end_iso=` (A6): deduped
/// owned/external/busy/proposal entries plus all-day events and provider
/// status.
#[utoipa::path(
    get,
    tag = "Calendar",
    operation_id = "get_calendar_timeline",
    path = "/api/v1/calendar/timeline",
    security(("bearer" = [])),
    params(
        ("start_iso" = String, Query, description = "Window start (RFC3339)"),
        ("end_iso" = String, Query, description = "Window end (RFC3339)")
    ),
    responses(
        (status = 200, body = CalendarTimelineResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails)
    )
)]
pub async fn timeline(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<WindowQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    let start = match parse_timestamp(&query.start_iso, "start_iso", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    let end = match parse_timestamp(&query.end_iso, "end_iso", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    match calendar.timeline(user.user_id, start, end).await {
        Ok(timeline) => Json(CalendarTimelineResponse::from(timeline)).into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `POST /api/v1/calendar/events`: write one approved proposal to Google
/// Calendar with the deterministic `lifeos_event_id` tag.
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "schedule_calendar_proposal",
    path = "/api/v1/calendar/events",
    security(("bearer" = [])),
    request_body = ScheduleProposalRequest,
    responses(
        (status = 201, body = ScheduledEventResponse),
        (status = 400, body = ProblemDetails),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn schedule_event(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<ScheduleProposalRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    match calendar
        .schedule_proposal(user.user_id, body.proposal_id)
        .await
    {
        Ok(scheduled) => (
            StatusCode::CREATED,
            Json(ScheduledEventResponse::from(scheduled)),
        )
            .into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `PATCH /api/v1/calendar/events/{event_id}`: update a LifeOS-owned event.
/// External events without `lifeos_event_id` are refused with 403
/// `guardrail_not_owner` (TASK-205B AC-1).
#[utoipa::path(
    patch,
    tag = "Calendar",
    operation_id = "patch_calendar_event",
    path = "/api/v1/calendar/events/{event_id}",
    security(("bearer" = [])),
    request_body = PatchCalendarEventRequest,
    params(("event_id" = String, Path, description = "Provider event id")),
    responses(
        (status = 200, body = CalendarEventDto),
        (status = 400, body = ProblemDetails),
        (status = 403, body = ProblemDetails),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn patch_event(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(event_id): Path<String>,
    user: AuthUser,
    ApiJson(body): ApiJson<PatchCalendarEventRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    let patch = EventPatch {
        title: body.title,
        start: body.start,
        end: body.end,
        notes: body.notes,
        location: body.location,
    };
    match calendar
        .update_owned_event(user.user_id, &event_id, &patch)
        .await
    {
        Ok(event) => Json(CalendarEventDto::from(event)).into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `DELETE /api/v1/calendar/events/{event_id}`: delete a LifeOS-owned event.
/// External events without `lifeos_event_id` are refused with 403
/// `guardrail_not_owner` (TASK-205B AC-1).
#[utoipa::path(
    delete,
    tag = "Calendar",
    operation_id = "delete_calendar_event",
    path = "/api/v1/calendar/events/{event_id}",
    security(("bearer" = [])),
    params(("event_id" = String, Path, description = "Provider event id")),
    responses(
        (status = 200, body = DeleteEventResponse),
        (status = 403, body = ProblemDetails),
        (status = 404, body = ProblemDetails)
    )
)]
pub async fn delete_event(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Path(event_id): Path<String>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    match calendar.delete_owned_event(user.user_id, &event_id).await {
        Ok(()) => Json(DeleteEventResponse { deleted: true }).into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}

/// `POST /api/v1/calendar/cleanup`: automated cleanup of expired blocks.
/// Attempting to mutate an external event without `lifeos_event_id` fails
/// with 403 `guardrail_not_owner` (TASK-205B AC-1).
#[utoipa::path(
    post,
    tag = "Calendar",
    operation_id = "cleanup_calendar_blocks",
    path = "/api/v1/calendar/cleanup",
    security(("bearer" = [])),
    request_body = CleanupRequest,
    responses(
        (status = 200, body = CleanupSummaryResponse),
        (status = 400, body = ProblemDetails),
        (status = 403, body = ProblemDetails)
    )
)]
pub async fn run_cleanup(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CleanupRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(calendar) = state.calendar() else {
        return calendar_unavailable(instance);
    };
    let cutoff = match body.cutoff_iso.as_deref() {
        Some(raw) => match parse_timestamp(raw, "cutoff_iso", &instance) {
            Ok(value) => value,
            Err(response) => return response,
        },
        None => Utc::now(),
    };
    match calendar.cleanup_expired_blocks(user.user_id, cutoff).await {
        Ok(summary) => Json(CleanupSummaryResponse {
            deleted: summary.deleted,
        })
        .into_response(),
        Err(error) => calendar_problem(&error, instance),
    }
}
