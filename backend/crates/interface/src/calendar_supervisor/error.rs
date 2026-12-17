//! Maps typed calendar-supervisor failures to RFC 7807 Problem Details
//! (Doc 07 §3.1-2; TASK-501).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::calendar_supervisor::SupervisorServiceError;

use crate::connectors::calendar::error::calendar_problem;
use crate::problem::ProblemDetails;

fn problem(
    status: StatusCode,
    title: &'static str,
    detail: impl Into<String>,
    instance: String,
    code: &'static str,
) -> Response {
    ProblemDetails::new(status, title, detail, instance, code).into_response()
}

/// A 503 envelope used when this instance has no supervisor service wired.
#[must_use]
pub fn supervisor_unavailable(instance: String) -> Response {
    problem(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "calendar supervisor services are not configured on this instance",
        instance,
        "calendar_supervisor_unavailable",
    )
}

/// A 400 envelope for malformed supervisor requests.
#[must_use]
pub fn invalid_request(instance: String, detail: impl Into<String>) -> Response {
    problem(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        detail,
        instance,
        "invalid_request",
    )
}

/// Converts a [`SupervisorServiceError`] into its HTTP problem envelope.
#[must_use]
pub fn supervisor_problem(error: &SupervisorServiceError, instance: String) -> Response {
    match error {
        SupervisorServiceError::Validation(detail) => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            detail.clone(),
            instance,
            "invalid_request",
        ),
        SupervisorServiceError::NotFound(detail) => problem(
            StatusCode::NOT_FOUND,
            "Not Found",
            detail.clone(),
            instance,
            "not_found",
        ),
        SupervisorServiceError::Conflict { code, detail } => problem(
            StatusCode::CONFLICT,
            "Conflict",
            detail.clone(),
            instance,
            code,
        ),
        SupervisorServiceError::NoAvailableSlot => problem(
            StatusCode::CONFLICT,
            "Conflict",
            error.to_string(),
            instance,
            "no_available_slot",
        ),
        SupervisorServiceError::Domain(domain) => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            domain.to_string(),
            instance,
            "invalid_request",
        ),
        SupervisorServiceError::Calendar(calendar) => calendar_problem(calendar, instance),
        SupervisorServiceError::Store(_) => {
            tracing::error!(%error, "calendar supervisor persistence failure");
            problem(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "store_failure",
            )
        }
    }
}
