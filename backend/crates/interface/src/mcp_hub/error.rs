//! Maps typed MCP hub failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::header::RETRY_AFTER;
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_domain::mcp_hub::McpHubError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no MCP hub service wired.
#[must_use]
pub fn mcp_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "MCP hub services are not configured on this instance",
        instance,
        "mcp_hub_unavailable",
    )
    .into_response()
}

/// Converts an [`McpHubError`] into its HTTP problem envelope.
#[must_use]
pub fn mcp_problem(error: &McpHubError, instance: String) -> Response {
    let code = error.code();
    match error {
        McpHubError::ServerNotFound
        | McpHubError::ToolNotFound { .. }
        | McpHubError::ApprovalNotFound
        | McpHubError::BindingNotFound => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        McpHubError::ApprovalNotPending { .. } | McpHubError::MacOffline => ProblemDetails::new(
            StatusCode::CONFLICT,
            "Conflict",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        McpHubError::SsrfBlocked { .. }
        | McpHubError::InvalidConfig(_)
        | McpHubError::ExtractionFailed { .. } => ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        McpHubError::CircuitOpen { retry_after_secs } => {
            let mut response = ProblemDetails::new(
                StatusCode::SERVICE_UNAVAILABLE,
                "Service Unavailable",
                error.to_string(),
                instance,
                code,
            )
            .with_latest(serde_json::json!({ "retry_after_secs": retry_after_secs }))
            .into_response();
            if let Ok(value) = retry_after_secs.to_string().parse() {
                response.headers_mut().insert(RETRY_AFTER, value);
            }
            response
        }
        McpHubError::Transport(_) | McpHubError::OAuth(_) => {
            tracing::warn!(%error, "MCP transport/oauth failure");
            ProblemDetails::new(
                StatusCode::BAD_GATEWAY,
                "Bad Gateway",
                error.to_string(),
                instance,
                code,
            )
            .into_response()
        }
        McpHubError::Store(_) => {
            tracing::error!(%error, "MCP hub persistence failure");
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
