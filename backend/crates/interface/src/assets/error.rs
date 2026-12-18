//! Maps typed asset failures to RFC 7807 Problem Details (TASK-503A).

use axum::http::header::RETRY_AFTER;
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};

use lifeos_application::assets::AssetError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no asset service wired.
#[must_use]
pub fn assets_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "asset services are not configured on this instance",
        instance,
        "assets_unavailable",
    )
    .into_response()
}

/// Converts an [`AssetError`] into its HTTP problem envelope.
#[must_use]
pub fn asset_problem(error: &AssetError, instance: String) -> Response {
    let code = error.code();
    match error {
        AssetError::Validation(_) => ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        AssetError::NotFound(_) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        AssetError::ValuationCooldown { retry_after_secs } => {
            let mut response = ProblemDetails::new(
                StatusCode::TOO_MANY_REQUESTS,
                "Too Many Requests",
                error.to_string(),
                instance,
                code,
            )
            .with_field("retry_after_secs", serde_json::json!(retry_after_secs))
            .into_response();
            if let Ok(value) = retry_after_secs.to_string().parse() {
                response.headers_mut().insert(RETRY_AFTER, value);
            }
            response
        }
        AssetError::ValuationUnavailable(_) => ProblemDetails::new(
            StatusCode::BAD_GATEWAY,
            "Bad Gateway",
            error.to_string(),
            instance,
            code,
        )
        .into_response(),
        AssetError::Store(_) => {
            tracing::error!(%error, "asset persistence failure");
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
