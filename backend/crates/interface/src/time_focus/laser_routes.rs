//! `/api/v1/laser/*` handlers: the TASK-106 1-click toggle plus the TASK-107
//! explicit start/complete/prayer-pause verbs, Prayer Auto-Pause settings and
//! the macOS Drift Interceptor context.

use std::collections::BTreeMap;

use axum::extract::{OriginalUri, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post, put};
use axum::Json;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::time_focus::laser::{BypassEventInput, DriftEventInput};

use crate::account::{account_problem, account_unavailable};
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::time_focus::dto::{
    BypassEventDto, BypassEventListResponse, BypassEventRequest, BypassEventResponse,
    BypassRangeQuery, BypassSummaryDto, DistractionBlockerRequest, DistractionBlockerSettingsDto,
    DriftContextDto, DriftEventDto, DriftEventRequest, DriftEventResponse, DriftSettingsDto,
    DriftSettingsUpdateRequest, LaserSessionDto, LaserSessionsResponse, LaserStartRequest,
    LaserToggleResponse, PrayerAutoPauseSettingsDto, PrayerLocationRequest, PrayerLocationResponse,
};
use crate::time_focus::error::{time_focus_problem, time_focus_unavailable};
use crate::time_focus::routes::idempotency_key;
use crate::AppState;

/// Builds the `/api/v1/laser` sub-router.
pub fn laser_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/laser/sessions", get(list_laser_sessions))
        .route("/laser/sessions/toggle", post(toggle_laser))
        .route("/laser/start", post(start_laser))
        .route("/laser/complete", post(complete_laser))
        .route("/laser/prayer-pause", post(prayer_pause_laser))
        .route(
            "/laser/settings/prayer-auto-pause",
            get(get_prayer_auto_pause).put(put_prayer_auto_pause),
        )
        .route(
            "/laser/settings/prayer-auto-pause/location",
            put(put_prayer_location),
        )
        .route(
            "/laser/settings/distraction-blocker",
            get(get_distraction_blocker).put(put_distraction_blocker),
        )
        .route(
            "/laser/bypass-events",
            post(record_bypass_event).get(list_bypass_events),
        )
        .route("/laser/bypass-events/summary", get(bypass_summary))
        .route("/laser/drift-events", post(record_drift_event))
        .route(
            "/laser/settings/drift",
            get(get_drift_settings).put(put_drift_settings),
        )
        .route("/laser/drift-context", get(drift_context))
}

fn parse_range_instant(
    raw: Option<&str>,
    field: &str,
    instance: &str,
) -> Result<Option<DateTime<Utc>>, Response> {
    raw.map(|value| {
        DateTime::parse_from_rfc3339(value.trim())
            .map(|instant| instant.with_timezone(&Utc))
            .map_err(|_| {
                ProblemDetails::new(
                    StatusCode::BAD_REQUEST,
                    "Bad Request",
                    format!("{field} must be an ISO-8601 instant"),
                    instance.to_owned(),
                    "invalid_request",
                )
                .into_response()
            })
    })
    .transpose()
}

fn toggle_response(view: lifeos_application::time_focus::LaserToggleView) -> Response {
    (
        StatusCode::OK,
        Json(LaserToggleResponse {
            active: view.active,
            replayed: view.replayed,
            session: LaserSessionDto::from(view.session),
        }),
    )
        .into_response()
}

/// `GET /api/v1/laser/sessions?from=YYYY-MM-DD&to=YYYY-MM-DD`: session
/// history in the user-local date range plus the live active session.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "laser_sessions_list",
    path = "/api/v1/laser/sessions",
    security(("bearer" = [])),
    params(
        ("from" = Option<String>, Query, description = "Inclusive start day (YYYY-MM-DD); defaults to six days before `to`"),
        ("to" = Option<String>, Query, description = "Inclusive end day (YYYY-MM-DD); defaults to today in the user's timezone")
    ),
    responses(
        (status = 200, body = LaserSessionsResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_laser_sessions(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let from = match parse_optional_day(&params, "from") {
        Ok(day) => day,
        Err(detail) => return invalid_query(instance, detail),
    };
    let to = match parse_optional_day(&params, "to") {
        Ok(day) => day,
        Err(detail) => return invalid_query(instance, detail),
    };
    match laser.sessions(user.user_id, from, to).await {
        Ok(view) => (StatusCode::OK, Json(LaserSessionsResponse::from(view))).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

fn parse_optional_day(
    params: &BTreeMap<String, String>,
    field: &str,
) -> Result<Option<NaiveDate>, String> {
    match params.get(field) {
        Some(raw) => raw
            .parse::<NaiveDate>()
            .map(Some)
            .map_err(|_| format!("{field} must be YYYY-MM-DD")),
        None => Ok(None),
    }
}

fn invalid_query(instance: String, detail: String) -> Response {
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        detail,
        instance,
        "invalid_request",
    )
    .into_response()
}

/// `POST /api/v1/laser/sessions/toggle`: starts a Laser session for today's
/// Highlight, or pauses the active one; emits `laser.state_changed`.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "laser_sessions_toggle",
    path = "/api/v1/laser/sessions/toggle",
    security(("bearer" = [])),
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 200, body = LaserToggleResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 409, description = "No active Highlight is locked for today", body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn toggle_laser(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let key = match idempotency_key(&headers, &instance) {
        Ok(key) => key,
        Err(response) => return response,
    };
    match laser.toggle(user.user_id, &key).await {
        Ok(view) => toggle_response(view),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `POST /api/v1/laser/start`: starts a Laser session for today's Highlight
/// and pushes `laser.sync` to every paired device (TASK-107 AC1).
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "laser_start",
    path = "/api/v1/laser/start",
    security(("bearer" = [])),
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)")
    ),
    request_body = LaserStartRequest,
    responses(
        (status = 200, body = LaserToggleResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 409, description = "No locked Highlight or a session is already active", body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn start_laser(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    Json(request): Json<LaserStartRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let key = match idempotency_key(&headers, &instance) {
        Ok(key) => key,
        Err(response) => return response,
    };
    let mode = match request.mode() {
        Ok(mode) => mode,
        Err(error) => return time_focus_problem(&error, instance),
    };
    match laser.start(user.user_id, &key, mode).await {
        Ok(view) => toggle_response(view),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `POST /api/v1/laser/complete`: ends the active Laser session cleanly and
/// pushes `laser.sync` (`active: false`) to paired devices.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "laser_complete",
    path = "/api/v1/laser/complete",
    security(("bearer" = [])),
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 200, body = LaserToggleResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 409, description = "No active Laser session", body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn complete_laser(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let key = match idempotency_key(&headers, &instance) {
        Ok(key) => key,
        Err(response) => return response,
    };
    match laser.complete(user.user_id, &key).await {
        Ok(view) => toggle_response(view),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `POST /api/v1/laser/prayer-pause`: clean Adhan pause (no bypass penalty)
/// when Prayer Auto-Pause is enabled (TASK-107 AC2).
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "laser_prayer_pause",
    path = "/api/v1/laser/prayer-pause",
    security(("bearer" = [])),
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 200, body = LaserToggleResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 409, description = "Prayer Auto-Pause disabled or no active Laser session", body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn prayer_pause_laser(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let key = match idempotency_key(&headers, &instance) {
        Ok(key) => key,
        Err(response) => return response,
    };
    match laser.prayer_pause(user.user_id, &key).await {
        Ok(view) => toggle_response(view),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/laser/settings/prayer-auto-pause`: current opt-in value.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "laser_prayer_auto_pause_get",
    path = "/api/v1/laser/settings/prayer-auto-pause",
    security(("bearer" = [])),
    responses(
        (status = 200, body = PrayerAutoPauseSettingsDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_prayer_auto_pause(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    match laser.prayer_auto_pause_enabled(user.user_id).await {
        Ok(enabled) => {
            (StatusCode::OK, Json(PrayerAutoPauseSettingsDto { enabled })).into_response()
        }
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `PUT /api/v1/laser/settings/prayer-auto-pause`: opt in/out of Prayer
/// Auto-Pause.
#[utoipa::path(
    put,
    tag = "Time & Focus",
    operation_id = "laser_prayer_auto_pause_put",
    path = "/api/v1/laser/settings/prayer-auto-pause",
    security(("bearer" = [])),
    request_body = PrayerAutoPauseSettingsDto,
    responses(
        (status = 200, body = PrayerAutoPauseSettingsDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_prayer_auto_pause(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Json(request): Json<PrayerAutoPauseSettingsDto>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    match laser
        .set_prayer_auto_pause(user.user_id, request.enabled)
        .await
    {
        Ok(enabled) => {
            (StatusCode::OK, Json(PrayerAutoPauseSettingsDto { enabled })).into_response()
        }
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `PUT /api/v1/laser/settings/prayer-auto-pause/location`: stores the
/// prayer coordinates the background Adhan job computes from.
#[utoipa::path(
    put,
    tag = "Time & Focus",
    operation_id = "laser_prayer_auto_pause_location_put",
    path = "/api/v1/laser/settings/prayer-auto-pause/location",
    security(("bearer" = [])),
    request_body = PrayerLocationRequest,
    responses(
        (status = 200, body = PrayerLocationResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 403, description = "Location consent is disabled in prayer settings", body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_prayer_location(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Json(request): Json<PrayerLocationRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    // Location consent contract (T-API-04): when the user saved prayer
    // settings with `location_consent = false`, coordinates must not be stored.
    match laser.prayer_location_consent(user.user_id).await {
        Ok(Some(false)) => {
            return ProblemDetails::new(
                StatusCode::FORBIDDEN,
                "Forbidden",
                "location consent is required before storing prayer coordinates",
                instance,
                "location_consent_required",
            )
            .into_response();
        }
        Ok(_) => {}
        Err(error) => return time_focus_problem(&error, instance),
    }
    match laser
        .set_prayer_location(
            user.user_id,
            request.latitude,
            request.longitude,
            request.utc_offset_seconds,
        )
        .await
    {
        Ok(()) => (
            StatusCode::OK,
            Json(PrayerLocationResponse { stored: true }),
        )
            .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/laser/drift-context`: today's Highlight + Anti-Vision excerpt
/// the macOS Drift Interceptor banner renders (TASK-107).
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "laser_drift_context",
    path = "/api/v1/laser/drift-context",
    security(("bearer" = [])),
    responses(
        (status = 200, body = DriftContextDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn drift_context(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    match laser.drift_context(user.user_id).await {
        Ok(context) => (StatusCode::OK, Json(DriftContextDto::from(context))).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/laser/settings/distraction-blocker`: opt-in value for the
/// Focus Shield distraction blocker.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "laser_distraction_blocker_get",
    path = "/api/v1/laser/settings/distraction-blocker",
    security(("bearer" = [])),
    responses(
        (status = 200, body = DistractionBlockerSettingsDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_distraction_blocker(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    match account.distraction_blocker(user.user_id).await {
        Ok(enabled) => (
            StatusCode::OK,
            Json(DistractionBlockerSettingsDto {
                available: true,
                enabled,
                reason: None,
            }),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `PUT /api/v1/laser/settings/distraction-blocker`: opt in/out of the
/// distraction blocker.
#[utoipa::path(
    put,
    tag = "Time & Focus",
    operation_id = "laser_distraction_blocker_put",
    path = "/api/v1/laser/settings/distraction-blocker",
    security(("bearer" = [])),
    request_body = DistractionBlockerRequest,
    responses(
        (status = 200, body = DistractionBlockerSettingsDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_distraction_blocker(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Json(request): Json<DistractionBlockerRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    match account
        .set_distraction_blocker(user.user_id, request.enabled)
        .await
    {
        Ok(enabled) => (
            StatusCode::OK,
            Json(DistractionBlockerSettingsDto {
                available: true,
                enabled,
                reason: None,
            }),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `POST /api/v1/laser/bypass-events`: idempotent bypass-event persistence
/// on `(user, client_event_id)` with active-session linking.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "laser_bypass_event_create",
    path = "/api/v1/laser/bypass-events",
    security(("bearer" = [])),
    request_body = BypassEventRequest,
    responses(
        (status = 201, body = BypassEventResponse),
        (status = 200, description = "Idempotent replay of a previous event", body = BypassEventResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn record_bypass_event(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Json(request): Json<BypassEventRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let input = BypassEventInput {
        client_event_id: request.client_event_id,
        channel: request.channel,
        domain: request.domain,
        statement: request.statement,
        emergency_reason: request.emergency_reason,
        occurred_at: request.occurred_at.unwrap_or_else(Utc::now),
    };
    match laser.record_bypass_event(user.user_id, input).await {
        Ok(outcome) => {
            let status = if outcome.persisted {
                StatusCode::CREATED
            } else {
                StatusCode::OK
            };
            (
                status,
                Json(BypassEventResponse {
                    event: BypassEventDto::from(&outcome.event),
                    persisted: outcome.persisted,
                }),
            )
                .into_response()
        }
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/laser/bypass-events?from&to`: bypass events newest first.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "laser_bypass_events_list",
    path = "/api/v1/laser/bypass-events",
    security(("bearer" = [])),
    params(BypassRangeQuery),
    responses(
        (status = 200, body = BypassEventListResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_bypass_events(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<BypassRangeQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let from = match parse_range_instant(query.from.as_deref(), "from", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    let to = match parse_range_instant(query.to.as_deref(), "to", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    match laser.list_bypass_events(user.user_id, from, to).await {
        Ok(events) => Json(BypassEventListResponse {
            events: events.iter().map(BypassEventDto::from).collect(),
        })
        .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/laser/bypass-events/summary?from&to`: aggregated counts.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "laser_bypass_events_summary",
    path = "/api/v1/laser/bypass-events/summary",
    security(("bearer" = [])),
    params(BypassRangeQuery),
    responses(
        (status = 200, body = BypassSummaryDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn bypass_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<BypassRangeQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let from = match parse_range_instant(query.from.as_deref(), "from", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    let to = match parse_range_instant(query.to.as_deref(), "to", &instance) {
        Ok(value) => value,
        Err(response) => return response,
    };
    match laser.bypass_summary(user.user_id, from, to).await {
        Ok(summary) => Json(BypassSummaryDto {
            from: summary.from.to_rfc3339(),
            to: summary.to.to_rfc3339(),
            total: summary.total,
            by_channel: summary.by_channel,
            by_domain: summary.by_domain,
        })
        .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `POST /api/v1/laser/drift-events`: idempotent drift-event persistence.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "laser_drift_event_create",
    path = "/api/v1/laser/drift-events",
    security(("bearer" = [])),
    request_body = DriftEventRequest,
    responses(
        (status = 201, body = DriftEventResponse),
        (status = 200, description = "Idempotent replay of a previous event", body = DriftEventResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn record_drift_event(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Json(request): Json<DriftEventRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    let input = DriftEventInput {
        client_event_id: request.client_event_id,
        event_type: request.event_type,
        domain: request.domain,
        drift_minutes: request.drift_minutes,
        occurred_at: request.occurred_at.unwrap_or_else(Utc::now),
    };
    match laser.record_drift_event(user.user_id, input).await {
        Ok(outcome) => {
            let status = if outcome.persisted {
                StatusCode::CREATED
            } else {
                StatusCode::OK
            };
            (
                status,
                Json(DriftEventResponse {
                    event: DriftEventDto::from(&outcome.event),
                    persisted: outcome.persisted,
                }),
            )
                .into_response()
        }
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/laser/settings/drift`: stored Focus Shield settings.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "laser_drift_settings_get",
    path = "/api/v1/laser/settings/drift",
    security(("bearer" = [])),
    responses(
        (status = 200, body = DriftSettingsDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_drift_settings(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    match laser.drift_settings(user.user_id).await {
        Ok(settings) => Json(DriftSettingsDto::from(&settings)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `PUT /api/v1/laser/settings/drift`: validates and upserts settings.
#[utoipa::path(
    put,
    tag = "Time & Focus",
    operation_id = "laser_drift_settings_put",
    path = "/api/v1/laser/settings/drift",
    security(("bearer" = [])),
    request_body = DriftSettingsUpdateRequest,
    responses(
        (status = 200, body = DriftSettingsDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_drift_settings(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Json(request): Json<DriftSettingsUpdateRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(laser) = state.laser() else {
        return time_focus_unavailable(instance);
    };
    match laser
        .set_drift_settings(
            user.user_id,
            request.enabled,
            &request.sensitivity,
            request.grace_minutes,
        )
        .await
    {
        Ok(settings) => Json(DriftSettingsDto::from(&settings)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}
