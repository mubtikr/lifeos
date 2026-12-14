//! Maps typed health failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::health_habits::HealthError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no health services wired.
#[must_use]
pub fn health_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "health services are not configured on this instance",
        instance,
        "health_unavailable",
    )
    .into_response()
}

/// Missing mandatory `Idempotency-Key` header on the biometric webhook.
#[must_use]
pub fn idempotency_key_required(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        "Idempotency-Key header is mandatory on biometric ingest (Doc 06 §2.3-5, Doc 07 §3.1-3)",
        instance,
        "idempotency_key_required",
    )
    .into_response()
}

/// Missing or malformed `X-Device-Id` header on the biometric webhook.
#[must_use]
pub fn device_id_required(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        "X-Device-Id header (UUID) is mandatory on biometric ingest (Doc 07 §3.1-3)",
        instance,
        "device_id_required",
    )
    .into_response()
}

/// Converts a [`HealthError`] into its HTTP problem envelope.
pub fn health_problem(error: &HealthError, instance: String) -> Response {
    let (status, title, code) = match error {
        HealthError::Validation(_) => (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request"),
        HealthError::NotFound(_) => (StatusCode::NOT_FOUND, "Not Found", "not_found"),
        HealthError::Store(_) => {
            tracing::error!(%error, "health persistence failure");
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
