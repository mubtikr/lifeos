//! `/api/v1/laser/*` handlers: the TASK-106 1-click toggle plus the TASK-107
//! explicit start/complete/prayer-pause verbs, Prayer Auto-Pause settings and
//! the macOS Drift Interceptor context.

use std::collections::BTreeMap;

use axum::extract::{OriginalUri, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post, put};
use axum::Json;
use chrono::NaiveDate;

use crate::account::{account_problem, account_unavailable};
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::time_focus::dto::{
    DistractionBlockerRequest, DistractionBlockerSettingsDto, DriftContextDto, LaserSessionDto,
    LaserSessionsResponse, LaserStartRequest, LaserToggleResponse, PrayerAutoPauseSettingsDto,
    PrayerLocationRequest, PrayerLocationResponse,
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
        .route("/laser/drift-context", get(drift_context))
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
