//! Maps typed Module 5 (knowledge) failures to RFC 7807 Problem Details
//! (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_domain::knowledge::KnowledgeError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no knowledge service wired.
#[must_use]
pub fn knowledge_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "knowledge services are not configured on this instance",
        instance,
        "knowledge_unavailable",
    )
    .into_response()
}

/// Converts a [`KnowledgeError`] into its HTTP problem envelope.
pub fn knowledge_problem(error: &KnowledgeError, instance: String) -> Response {
    let (status, title, code) = match error {
        KnowledgeError::Validation(_) => {
            (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request")
        }
        KnowledgeError::NotFound(_) => (StatusCode::NOT_FOUND, "Not Found", "not_found"),
        KnowledgeError::SearchUnavailable(_) => (
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            "search_unavailable",
        ),
        KnowledgeError::ClickUpExportUnavailable => (
            StatusCode::CONFLICT,
            "Conflict",
            "knowledge.clickup_export_unavailable",
        ),
        KnowledgeError::Store(_) => {
            tracing::error!(%error, "knowledge persistence failure");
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
