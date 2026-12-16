//! Maps typed identity failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::identity::IdentityError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no identity services wired.
#[must_use]
pub fn identity_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "identity services are not configured on this instance",
        instance,
        "identity_unavailable",
    )
    .into_response()
}

/// Converts an [`IdentityError`] into its HTTP problem envelope.
///
/// The Over-Constraint failure carries the exact hour deficit in `detail`
/// (TASK-101 AC1) and uses the dedicated `over_constraint` code so the wizard
/// can render it calmly instead of treating it as a transport error.
pub fn identity_problem(error: &IdentityError, instance: String) -> Response {
    let (status, title, code) = match error {
        IdentityError::OverConstraint { .. } => (
            StatusCode::UNPROCESSABLE_ENTITY,
            "Unprocessable Entity",
            "over_constraint",
        ),
        IdentityError::Validation(_) => (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request"),
        IdentityError::NotFound(_) => (StatusCode::NOT_FOUND, "Not Found", "not_found"),
        IdentityError::OnboardingIncomplete(_) => {
            (StatusCode::CONFLICT, "Conflict", "onboarding_incomplete")
        }
        IdentityError::Store(_) => {
            tracing::error!(%error, "identity persistence failure");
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
