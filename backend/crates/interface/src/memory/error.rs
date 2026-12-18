//! Maps typed memory failures to RFC 7807 Problem Details (Doc 07 §3.1-2).

use std::collections::BTreeMap;

use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use lifeos_domain::memory::MemoryError;
use serde_json::{json, Value};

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

fn validation_fields(error: &MemoryError) -> BTreeMap<String, String> {
    let mut fields = BTreeMap::new();
    match error {
        MemoryError::InvalidFact(message) => {
            let field = [
                "fact_text",
                "scope",
                "limit",
                "sort",
                "cursor",
                "source_title",
                "source_excerpt",
                "ids",
            ]
            .iter()
            .find(|candidate| message.contains(**candidate))
            .copied();
            if let Some(field) = field {
                fields.insert(field.to_owned(), message.clone());
            }
        }
        MemoryError::InvalidImportance(message) => {
            fields.insert("importance".to_owned(), message.clone());
        }
        MemoryError::InvalidBudget(message) => {
            fields.insert("budget".to_owned(), message.clone());
        }
        MemoryError::UnknownModality(message) => {
            fields.insert(
                "source_modality".to_owned(),
                format!("unknown source modality: {message}"),
            );
        }
        MemoryError::NotFound(_)
        | MemoryError::CoreBudgetExceeded { .. }
        | MemoryError::Embedder(_)
        | MemoryError::Store(_) => {}
    }
    fields
}

fn budget_problem(used_tokens: i64, limit_tokens: i64, detail: &str, instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::UNPROCESSABLE_ENTITY,
        "Unprocessable Entity",
        detail,
        instance,
        "memory_core_budget",
    )
    .with_fields([
        ("used_tokens", json!(used_tokens)),
        ("limit_tokens", json!(limit_tokens)),
    ])
    .into_response()
}

/// Converts a [`MemoryError`] into its HTTP problem envelope (ingest/list
/// semantics; validation failures stay `400` with a structured `fields` map).
pub fn memory_problem(error: &MemoryError, instance: String) -> Response {
    match error {
        MemoryError::CoreBudgetExceeded {
            used_tokens,
            limit_tokens,
            message,
        } => budget_problem(
            *used_tokens,
            *limit_tokens,
            &MemoryError::CoreBudgetExceeded {
                used_tokens: *used_tokens,
                limit_tokens: *limit_tokens,
                message: message.clone(),
            }
            .to_string(),
            instance,
        ),
        MemoryError::NotFound(_) => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            error.to_string(),
            instance,
            "memory_not_found",
        )
        .into_response(),
        MemoryError::Embedder(_) => ProblemDetails::new(
            StatusCode::SERVICE_UNAVAILABLE,
            "Service Unavailable",
            error.to_string(),
            instance,
            "memory_embedder_unavailable",
        )
        .into_response(),
        MemoryError::Store(_) => {
            tracing::error!(%error, "memory persistence failure");
            ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "memory_store_failure",
            )
            .into_response()
        }
        MemoryError::InvalidFact(_)
        | MemoryError::InvalidImportance(_)
        | MemoryError::InvalidBudget(_)
        | MemoryError::UnknownModality(_) => {
            let code = if matches!(error, MemoryError::UnknownModality(_)) {
                "unknown_source_modality"
            } else {
                "invalid_request"
            };
            let fields = validation_fields(error);
            let mut problem = ProblemDetails::new(
                StatusCode::BAD_REQUEST,
                "Bad Request",
                error.to_string(),
                instance,
                code,
            );
            if !fields.is_empty() {
                let map: serde_json::Map<String, Value> = fields
                    .into_iter()
                    .map(|(key, value)| (key, Value::String(value)))
                    .collect();
                problem = problem.with_field("fields", Value::Object(map));
            }
            problem.into_response()
        }
    }
}

/// `PATCH /memory/facts/{id}` mapping: validation failures are `422
/// validation_error` with structured fields; budget overflow is `422
/// memory_core_budget` with numeric token fields.
pub fn memory_edit_problem(error: &MemoryError, instance: String) -> Response {
    match error {
        MemoryError::CoreBudgetExceeded {
            used_tokens,
            limit_tokens,
            message,
        } => budget_problem(
            *used_tokens,
            *limit_tokens,
            &MemoryError::CoreBudgetExceeded {
                used_tokens: *used_tokens,
                limit_tokens: *limit_tokens,
                message: message.clone(),
            }
            .to_string(),
            instance,
        ),
        MemoryError::InvalidFact(_)
        | MemoryError::InvalidImportance(_)
        | MemoryError::InvalidBudget(_) => {
            let fields = validation_fields(error);
            let mut problem = ProblemDetails::new(
                StatusCode::UNPROCESSABLE_ENTITY,
                "Unprocessable Entity",
                error.to_string(),
                instance,
                "validation_error",
            );
            if !fields.is_empty() {
                let map: serde_json::Map<String, Value> = fields
                    .into_iter()
                    .map(|(key, value)| (key, Value::String(value)))
                    .collect();
                problem = problem.with_field("fields", Value::Object(map));
            }
            problem.into_response()
        }
        _ => memory_problem(error, instance),
    }
}

/// Structured `422 validation_error` used for malformed bulk requests.
pub fn memory_validation_problem(
    detail: impl Into<String>,
    field: &str,
    instance: String,
) -> Response {
    let detail = detail.into();
    ProblemDetails::new(
        StatusCode::UNPROCESSABLE_ENTITY,
        "Unprocessable Entity",
        detail.clone(),
        instance,
        "validation_error",
    )
    .with_field("fields", json!({ field: detail }))
    .into_response()
}
