//! Maps typed finance failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_application::finance::FinanceError;

use crate::problem::ProblemDetails;

/// A 503 envelope used when this instance has no finance services wired.
#[must_use]
pub fn finance_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "finance services are not configured on this instance",
        instance,
        "finance_unavailable",
    )
    .into_response()
}

/// Missing mandatory `Idempotency-Key` header on a capture POST.
#[must_use]
pub fn idempotency_key_required(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        "Idempotency-Key header is mandatory on capture (Doc 07 §3.1-3)",
        instance,
        "idempotency_key_required",
    )
    .into_response()
}

/// Missing or malformed `X-Device-Id` header on a capture POST.
#[must_use]
pub fn device_id_required(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        "X-Device-Id header (UUID) is mandatory on capture (Doc 07 §3.1-3)",
        instance,
        "device_id_required",
    )
    .into_response()
}

/// Converts a [`FinanceError`] into its HTTP problem envelope.
pub fn finance_problem(error: &FinanceError, instance: String) -> Response {
    let (status, title, code) = match error {
        FinanceError::UnparseableSms(_) => (
            StatusCode::UNPROCESSABLE_ENTITY,
            "Unprocessable Entity",
            "unparseable_sms",
        ),
        FinanceError::AccountUnresolved(_) => (
            StatusCode::UNPROCESSABLE_ENTITY,
            "Unprocessable Entity",
            "account_unresolved",
        ),
        FinanceError::CurrencyMismatch { .. } => (
            StatusCode::UNPROCESSABLE_ENTITY,
            "Unprocessable Entity",
            "currency_mismatch",
        ),
        FinanceError::Validation(_) => (StatusCode::BAD_REQUEST, "Bad Request", "invalid_request"),
        FinanceError::NotFound(_) => (StatusCode::NOT_FOUND, "Not Found", "not_found"),
        FinanceError::Conflict { .. } => (StatusCode::CONFLICT, "Conflict", "conflict"),
        FinanceError::Unprocessable { .. } => (
            StatusCode::UNPROCESSABLE_ENTITY,
            "Unprocessable Entity",
            "unprocessable",
        ),
        FinanceError::RateLimited => (
            StatusCode::TOO_MANY_REQUESTS,
            "Too Many Requests",
            "rate_limited",
        ),
        FinanceError::Store(_) => {
            tracing::error!(%error, "finance persistence failure");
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
    let code = if matches!(
        error,
        FinanceError::Conflict { .. } | FinanceError::Unprocessable { .. }
    ) {
        error.code()
    } else {
        code
    };
    ProblemDetails::new(status, title, error.to_string(), instance, code).into_response()
}
