//! Maps typed time/focus failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::time_focus::TimeFocusError;

use crate::problem::ProblemDetails;
use crate::time_focus::dto::HighlightDto;

/// A 503 envelope used when this instance has no time/focus services wired.
#[must_use]
pub fn time_focus_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "time/focus services are not configured on this instance",
        instance,
        "time_focus_unavailable",
    )
    .into_response()
}

/// Converts a [`TimeFocusError`] into its HTTP problem envelope.
///
/// A stale optimistic version is a `409 Conflict` whose body embeds the latest
/// server Highlight as the RFC 7807 `latest` extension member (task: "409
/// Conflict with latest server payload").
pub fn time_focus_problem(error: &TimeFocusError, instance: String) -> Response {
    let (status, title, code) = match error {
        TimeFocusError::VersionConflict { latest } => {
            return ProblemDetails::new(
                StatusCode::CONFLICT,
                "Conflict",
                "a newer version of today's Highlight exists",
                instance,
                "version_conflict",
            )
            .with_latest(serde_json::json!(HighlightDto::from(
                latest.as_ref().clone()
            )))
            .into_response();
        }
        TimeFocusError::Validation(_) => {
            (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request")
        }
        TimeFocusError::NotFound(_) => (StatusCode::NOT_FOUND, "Not Found", "not_found"),
        TimeFocusError::NoActiveHighlight => {
            (StatusCode::CONFLICT, "Conflict", "no_active_highlight")
        }
        TimeFocusError::LaserAlreadyActive => {
            (StatusCode::CONFLICT, "Conflict", "laser_already_active")
        }
        TimeFocusError::NoActiveLaserSession => {
            (StatusCode::CONFLICT, "Conflict", "no_active_laser_session")
        }
        TimeFocusError::PrayerAutoPauseDisabled => (
            StatusCode::CONFLICT,
            "Conflict",
            "prayer_auto_pause_disabled",
        ),
        TimeFocusError::Unavailable(_) => (
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            "not_configured",
        ),
        TimeFocusError::Store(_) => {
            tracing::error!(%error, "time/focus persistence failure");
            return ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "store_failure",
            )
            .into_response();
        }
    };
    ProblemDetails::new(status, title, error.to_string(), instance, code).into_response()
}
