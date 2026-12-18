//! Maps typed auth failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use lifeos_application::auth::AuthError;

use crate::problem::ProblemDetails;

/// `WWW-Authenticate` value required on every 401 (RFC 9110 §15.5.2).
const BEARER_CHALLENGE: &str = "Bearer realm=\"lifeos\", error=\"invalid_token\"";

fn with_challenge(status: StatusCode, problem: ProblemDetails) -> Response {
    let mut response = problem.into_response();
    if status == StatusCode::UNAUTHORIZED {
        response.headers_mut().insert(
            header::WWW_AUTHENTICATE,
            header::HeaderValue::from_static(BEARER_CHALLENGE),
        );
    }
    response
}

/// A 401 envelope with the Bearer challenge attached.
#[must_use]
pub fn unauthorized(instance: String, detail: &'static str, code: &'static str) -> Response {
    with_challenge(
        StatusCode::UNAUTHORIZED,
        ProblemDetails::new(
            StatusCode::UNAUTHORIZED,
            "Unauthorized",
            detail,
            instance,
            code,
        ),
    )
}

/// A 503 envelope used when this instance has no auth services wired.
#[must_use]
pub fn unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "auth services are not configured on this instance",
        instance,
        "auth_unavailable",
    )
    .into_response()
}

/// A 500 envelope; the driver text is logged, never returned.
#[must_use]
pub fn internal_error(instance: String, error: &AuthError) -> Response {
    tracing::error!(%error, "auth persistence failure");
    ProblemDetails::new(
        StatusCode::INTERNAL_SERVER_ERROR,
        "Internal Server Error",
        "the request could not be completed",
        instance,
        "store_failure",
    )
    .into_response()
}

/// Converts an [`AuthError`] into its HTTP problem envelope.
pub fn auth_problem(error: &AuthError, instance: String) -> Response {
    let (status, title, code) = match error {
        AuthError::InvalidCredentials => (
            StatusCode::UNAUTHORIZED,
            "Unauthorized",
            "invalid_credentials",
        ),
        AuthError::EmailTaken => (StatusCode::CONFLICT, "Conflict", "email_taken"),
        AuthError::InvalidToken | AuthError::UserNotFound => {
            (StatusCode::UNAUTHORIZED, "Unauthorized", "invalid_token")
        }
        AuthError::ExpiredToken => (StatusCode::UNAUTHORIZED, "Unauthorized", "token_expired"),
        AuthError::TokenReuse => (StatusCode::UNAUTHORIZED, "Unauthorized", "token_reuse"),
        AuthError::RateLimited => (
            StatusCode::TOO_MANY_REQUESTS,
            "Too Many Requests",
            "rate_limited",
        ),
        AuthError::InvalidRequest(_) => (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request"),
        AuthError::InvalidField { field, message } => {
            let mut fields = serde_json::Map::new();
            fields.insert((*field).to_owned(), serde_json::json!(message));
            return with_challenge(
                StatusCode::BAD_REQUEST,
                ProblemDetails::new(
                    StatusCode::BAD_REQUEST,
                    "Bad Request",
                    message.clone(),
                    instance,
                    "invalid_request",
                )
                .with_field("fields", serde_json::Value::Object(fields)),
            );
        }
        AuthError::PairingExpired => (StatusCode::GONE, "Gone", "pairing_expired"),
        AuthError::DeviceNotFound => (StatusCode::NOT_FOUND, "Not Found", "device_not_found"),
        AuthError::Store(_) => return internal_error(instance, error),
    };
    with_challenge(
        status,
        ProblemDetails::new(status, title, error.to_string(), instance, code),
    )
}
