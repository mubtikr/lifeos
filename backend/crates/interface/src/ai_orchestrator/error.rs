//! Maps typed System 2 orchestrator failures to RFC 7807 Problem Details
//! (Doc 07 §3.1-2; Doc 06 §2.3-3).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no System 2 service wired.
#[must_use]
pub fn ai_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "System 2 services are not configured on this instance",
        instance,
        "ai_orchestrator_unavailable",
    )
    .into_response()
}

/// Converts an [`AiOrchestratorError`] into its HTTP problem envelope.
pub fn ai_problem(error: &AiOrchestratorError, instance: String) -> Response {
    match error {
        AiOrchestratorError::ModelNotAllowed(_) => ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            error.to_string(),
            instance,
            "model_not_allowed",
        )
        .into_response(),
        AiOrchestratorError::InvalidRequest(_) => ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            error.to_string(),
            instance,
            "invalid_request",
        )
        .into_response(),
        AiOrchestratorError::QuotaExhausted(_) => ProblemDetails::new(
            StatusCode::TOO_MANY_REQUESTS,
            "Too Many Requests",
            "the System 2 quota window is exhausted; try again later",
            instance,
            "quota_exhausted",
        )
        .into_response(),
        AiOrchestratorError::NotFound(_) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            error.to_string(),
            instance,
            "not_found",
        )
        .into_response(),
        AiOrchestratorError::Gateway(_) => {
            tracing::warn!(%error, "system 2 gateway failure");
            ProblemDetails::new(
                StatusCode::BAD_GATEWAY,
                "Bad Gateway",
                "the System 2 gateway is unavailable",
                instance,
                "ai_gateway_unavailable",
            )
            .into_response()
        }
        AiOrchestratorError::Store(_) => {
            tracing::error!(%error, "system 2 persistence failure");
            ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "ai_store_failure",
            )
            .into_response()
        }
    }
}
