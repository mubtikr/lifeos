//! Maps typed memory failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_domain::memory::MemoryError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no memory service wired.
#[must_use]
pub fn memory_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "memory services are not configured on this instance",
        instance,
        "memory_unavailable",
    )
    .into_response()
}

/// Converts a [`MemoryError`] into its HTTP problem envelope.
pub fn memory_problem(error: &MemoryError, instance: String) -> Response {
    let (status, title, code) = match error {
        MemoryError::InvalidFact(_)
        | MemoryError::InvalidImportance(_)
        | MemoryError::InvalidBudget(_) => {
            (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request")
        }
        MemoryError::UnknownModality(_) => (
            StatusCode::BAD_REQUEST,
            "Bad Request",
            "unknown_source_modality",
        ),
        MemoryError::NotFound(_) => (StatusCode::NOT_FOUND, "Not Found", "memory_not_found"),
        MemoryError::CoreBudgetExceeded(_) => (
            StatusCode::UNPROCESSABLE_ENTITY,
            "Unprocessable Entity",
            "memory_core_budget",
        ),
        MemoryError::Embedder(_) => (
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            "memory_embedder_unavailable",
        ),
        MemoryError::Store(_) => {
            tracing::error!(%error, "memory persistence failure");
            return ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "memory_store_failure",
            )
            .into_response();
        }
    };
    ProblemDetails::new(status, title, error.to_string(), instance, code).into_response()
}
