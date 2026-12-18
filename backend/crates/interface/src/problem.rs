//! RFC 7807 Problem Details envelope shared by every API error path (Doc 07 §3.1-2).

use axum::{
    http::{header, StatusCode},
    response::{IntoResponse, Response},
    Json,
};
use serde::Serialize;
use serde_json::Value;
use utoipa::ToSchema;

/// RFC 7807 error body: `{type, title, status, detail, instance, code}`.
#[derive(Debug, Serialize, ToSchema)]
pub struct ProblemDetails {
    #[serde(rename = "type")]
    kind: &'static str,
    title: &'static str,
    status: u16,
    detail: String,
    instance: String,
    code: &'static str,
    /// RFC 7807 §3.2 extension member: the latest server payload behind a
    /// `409 Conflict` (omitted on every other problem).
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(value_type = Object, nullable)]
    latest: Option<Value>,
    /// RFC 7807 §3.2 extension members used for localization-friendly,
    /// structured error data (numeric budgets, field-level validation maps,
    /// onboarding constraint numbers). Omitted when empty.
    #[serde(flatten)]
    #[schema(value_type = Object)]
    extra: serde_json::Map<String, Value>,
}

impl ProblemDetails {
    /// Builds a problem response for the given request path.
    #[must_use]
    pub fn new(
        status: StatusCode,
        title: &'static str,
        detail: impl Into<String>,
        instance: String,
        code: &'static str,
    ) -> Self {
        Self {
            kind: "about:blank",
            title,
            status: status.as_u16(),
            detail: detail.into(),
            instance,
            code,
            latest: None,
            extra: serde_json::Map::new(),
        }
    }

    /// Attaches the latest server payload to a conflict envelope.
    #[must_use]
    pub fn with_latest(mut self, latest: Value) -> Self {
        self.latest = Some(latest);
        self
    }

    /// Attaches one structured extension member (RFC 7807 §3.2).
    #[must_use]
    pub fn with_field(mut self, key: &str, value: Value) -> Self {
        self.extra.insert(key.to_owned(), value);
        self
    }

    /// Attaches several structured extension members at once.
    #[must_use]
    pub fn with_fields(mut self, fields: impl IntoIterator<Item = (&'static str, Value)>) -> Self {
        for (key, value) in fields {
            self.extra.insert(key.to_owned(), value);
        }
        self
    }
}

impl IntoResponse for ProblemDetails {
    fn into_response(self) -> Response {
        let status = StatusCode::from_u16(self.status).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR);
        (
            status,
            [(header::CONTENT_TYPE, "application/problem+json")],
            Json(self),
        )
            .into_response()
    }
}
