//! `/api/v1/laser/*` handlers (TASK-106): the popover's 1-click Laser toggle.

use axum::extract::{OriginalUri, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::post;
use axum::Json;

use crate::auth::AuthUser;
use crate::time_focus::dto::{LaserSessionDto, LaserToggleResponse};
use crate::time_focus::error::{time_focus_problem, time_focus_unavailable};
use crate::time_focus::routes::idempotency_key;
use crate::AppState;

/// Builds the `/api/v1/laser` sub-router.
pub fn laser_routes() -> axum::Router<AppState> {
    axum::Router::new().route("/laser/sessions/toggle", post(toggle_laser))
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
        Ok(view) => (
            StatusCode::OK,
            Json(LaserToggleResponse {
                active: view.active,
                replayed: view.replayed,
                session: LaserSessionDto::from(view.session),
            }),
        )
            .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}
