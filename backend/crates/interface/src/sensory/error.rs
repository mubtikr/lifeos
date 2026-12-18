//! Maps typed sensory failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_domain::sensory::SensoryError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no sensory service wired.
#[must_use]
pub fn sensory_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "sensory services are not configured on this instance",
        instance,
        "sensory_unavailable",
    )
    .into_response()
}

/// LiveKit not configured.
#[must_use]
pub fn livekit_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "LiveKit is not configured on this instance",
        instance,
        "livekit_unavailable",
    )
    .into_response()
}

/// Converts a [`SensoryError`] into its HTTP problem envelope.
#[must_use]
pub fn sensory_problem(error: &SensoryError, instance: String) -> Response {
    let code = error.code();
    match error {
        SensoryError::NotFound(_) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        SensoryError::Validation(_) | SensoryError::VoiceCommand(_) => ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        SensoryError::ListeningPaused
        | SensoryError::DeviceUnavailable(_)
        | SensoryError::SanctuaryMuted(_) => ProblemDetails::new(
            StatusCode::CONFLICT,
            "Conflict",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        SensoryError::Unavailable(_) => ProblemDetails::new(
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        SensoryError::Store(_) => {
            tracing::error!(%error, "sensory persistence failure");
            ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                code,
            )
            .into_response()
        }
    }
}
