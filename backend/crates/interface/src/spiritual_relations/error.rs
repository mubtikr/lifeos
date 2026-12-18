//! Maps Module 6 (spiritual_relations) failures to RFC 7807 Problem Details
//! (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::spiritual_relations::SpiritualError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no spiritual_relations service
/// wired.
#[must_use]
pub fn spiritual_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "spiritual relations services are not configured on this instance",
        instance,
        "spiritual_relations_unavailable",
    )
    .into_response()
}

/// Converts a [`SpiritualError`] into its HTTP problem envelope.
pub fn spiritual_problem(error: &SpiritualError, instance: String) -> Response {
    let (status, title, code) = match error {
        SpiritualError::Validation(_) => {
            (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request")
        }
        SpiritualError::NotFound(_) => (StatusCode::NOT_FOUND, "Not Found", "not_found"),
        SpiritualError::NotesCorrupt => {
            tracing::error!(%error, "relationship care notes failed decryption");
            return ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "notes_unreadable",
            )
            .into_response();
        }
        SpiritualError::Unavailable(_) => {
            return ProblemDetails::new(
                StatusCode::SERVICE_UNAVAILABLE,
                "Service Unavailable",
                error.to_string(),
                instance,
                "feature_unavailable",
            )
            .into_response();
        }
        SpiritualError::Store(_) => {
            tracing::error!(%error, "spiritual relations persistence failure");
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
