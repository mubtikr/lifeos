//! Maps typed calendar failures to RFC 7807 Problem Details (Doc 07 §3.1-2).
//! The Ownership Guardrail refusal is HTTP 403 `guardrail_not_owner`
//! (TASK-205B AC-1).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::connectors::calendar::CalendarServiceError;
use lifeos_domain::connectors::{AuthError, NetError};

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

/// A 503 envelope used when this instance has no calendar services wired.
#[must_use]
pub fn calendar_unavailable(instance: String) -> Response {
    problem(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "calendar services are not configured on this instance",
        instance,
        "calendar_unavailable",
    )
}

/// A 400 envelope for malformed calendar requests.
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

/// Converts a [`CalendarServiceError`] into its HTTP problem envelope.
#[must_use]
pub fn calendar_problem(error: &CalendarServiceError, instance: String) -> Response {
    match error {
        CalendarServiceError::Validation(detail) => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            detail.clone(),
            instance,
            "invalid_request",
        ),
        CalendarServiceError::NotFound(detail) => problem(
            StatusCode::NOT_FOUND,
            "Not Found",
            detail.clone(),
            instance,
            "not_found",
        ),
        CalendarServiceError::NotConnected => problem(
            StatusCode::CONFLICT,
            "Conflict",
            "google calendar is not connected for this user",
            instance,
            "calendar_not_connected",
        ),
        CalendarServiceError::AccessDenied => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            "the google consent screen was denied",
            instance,
            "access_denied",
        ),
        CalendarServiceError::InvalidState => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            "the oauth state is invalid or has already been used",
            instance,
            "invalid_state",
        ),
        CalendarServiceError::StateExpired => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            "the oauth state has expired",
            instance,
            "state_expired",
        ),
        CalendarServiceError::ConfigMissing => problem(
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            "google oauth client configuration is missing on this instance",
            instance,
            "config_missing",
        ),
        CalendarServiceError::OAuthExchangeFailed(_) => {
            tracing::warn!(%error, "google oauth exchange failure");
            problem(
                StatusCode::BAD_GATEWAY,
                "Bad Gateway",
                "the google authorization code exchange failed",
                instance,
                "oauth_exchange_failed",
            )
        }
        CalendarServiceError::Guardrail(violation) => problem(
            StatusCode::FORBIDDEN,
            "Forbidden",
            violation.to_string(),
            instance,
            violation.code(),
        ),
        CalendarServiceError::Domain(domain) => problem(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            domain.to_string(),
            instance,
            "invalid_request",
        ),
        CalendarServiceError::Store(_) => {
            tracing::error!(%error, "calendar persistence failure");
            problem(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "store_failure",
            )
        }
        CalendarServiceError::Auth(auth_error) => auth_problem(auth_error, instance),
        CalendarServiceError::Net(net_error) => net_problem(net_error, instance),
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
            tracing::error!(%error, "calendar vault failure");
            problem(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the calendar credential store could not be read",
                instance,
                error.code(),
            )
        }
        AuthError::Store(_) => {
            tracing::error!(%error, "calendar registration store failure");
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
            tracing::warn!(%error, "calendar transport failure");
            problem(
                StatusCode::BAD_GATEWAY,
                "Bad Gateway",
                "the calendar provider could not be reached",
                instance,
                error.code(),
            )
        }
    }
}
