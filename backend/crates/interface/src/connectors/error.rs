//! Maps typed connector failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::connectors::ConnectorServiceError;
use lifeos_domain::connectors::{AuthError, NetError};

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no connector services wired.
#[must_use]
pub fn connectors_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "connector services are not configured on this instance",
        instance,
        "connector_unavailable",
    )
    .into_response()
}

/// Missing or invalid `X-Signature` on the inbound webhook route.
#[must_use]
pub fn invalid_webhook_signature(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::UNAUTHORIZED,
        "Unauthorized",
        "a valid X-Signature header is required on connector webhooks",
        instance,
        "invalid_webhook_signature",
    )
    .into_response()
}

fn problem(
    status: StatusCode,
    title: &'static str,
    detail: impl Into<String>,
    instance: String,
    code: &'static str,
) -> Response {
    ProblemDetails::new(status, title, detail, instance, code).into_response()
}

/// Converts a [`ConnectorServiceError`] into its HTTP problem envelope.
#[must_use]
pub fn connector_problem(error: &ConnectorServiceError, instance: String) -> Response {
    match error {
        ConnectorServiceError::Validation(detail) => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            detail.clone(),
            instance,
            "invalid_request",
        ),
        ConnectorServiceError::NotFound(detail) => problem(
            StatusCode::NOT_FOUND,
            "Not Found",
            detail.clone(),
            instance,
            "not_found",
        ),
        ConnectorServiceError::InvalidSignature => invalid_webhook_signature(instance),
        ConnectorServiceError::Rejected(detail) => problem(
            StatusCode::BAD_GATEWAY,
            "Bad Gateway",
            detail.clone(),
            instance,
            "connector_rejected_mutation",
        ),
        ConnectorServiceError::Store(_) => {
            tracing::error!(%error, "connector persistence failure");
            problem(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "store_failure",
            )
        }
        ConnectorServiceError::Auth(auth_error) => auth_problem(auth_error, instance),
        ConnectorServiceError::Net(net_error) => net_problem(net_error, instance),
        ConnectorServiceError::Unavailable(detail) => problem(
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            detail.clone(),
            instance,
            "connector_unavailable",
        ),
    }
}

fn auth_problem(error: &AuthError, instance: String) -> Response {
    match error {
        AuthError::InvalidToken | AuthError::ExpiredSession => problem(
            StatusCode::UNAUTHORIZED,
            "Unauthorized",
            error.to_string(),
            instance,
            error.code(),
        ),
        AuthError::RefreshFailed(_) => problem(
            StatusCode::BAD_GATEWAY,
            "Bad Gateway",
            error.to_string(),
            instance,
            error.code(),
        ),
        AuthError::Vault(_) => {
            tracing::error!(%error, "connector vault failure");
            problem(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the connector credential store could not be read",
                instance,
                error.code(),
            )
        }
        AuthError::Store(_) => {
            tracing::error!(%error, "connector registration store failure");
            problem(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                error.code(),
            )
        }
    }
}

fn net_problem(error: &NetError, instance: String) -> Response {
    match error {
        NetError::RateLimited { retry_after_secs } => {
            let mut response = problem(
                StatusCode::TOO_MANY_REQUESTS,
                "Too Many Requests",
                error.to_string(),
                instance,
                error.code(),
            );
            if let Ok(value) =
                axum::http::HeaderValue::from_str(&retry_after_secs.max(&0).to_string())
            {
                response
                    .headers_mut()
                    .insert(axum::http::header::RETRY_AFTER, value);
            }
            response
        }
        NetError::Timeout => problem(
            StatusCode::GATEWAY_TIMEOUT,
            "Gateway Timeout",
            error.to_string(),
            instance,
            error.code(),
        ),
        NetError::Status { .. } | NetError::InvalidResponse(_) => problem(
            StatusCode::BAD_GATEWAY,
            "Bad Gateway",
            error.to_string(),
            instance,
            error.code(),
        ),
        NetError::CircuitOpen { .. } => problem(
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            error.to_string(),
            instance,
            error.code(),
        ),
        NetError::Transport(_) => {
            tracing::warn!(%error, "connector transport failure");
            problem(
                StatusCode::BAD_GATEWAY,
                "Bad Gateway",
                "the external connector could not be reached",
                instance,
                error.code(),
            )
        }
    }
}
