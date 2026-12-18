//! `/api/v1/quick-captures`: unified idempotent capture endpoint (T-API-01).

use axum::extract::{OriginalUri, State};
use axum::http::{header, HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::post;
use axum::Json;
use lifeos_application::account::QuickCaptureCommand;
use serde::{Deserialize, Serialize};
use serde_json::Value;
use utoipa::ToSchema;
use uuid::Uuid;

use crate::account::{account_problem, account_unavailable, validation_bad_request};
use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1/quick-captures` sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new().route("/quick-captures", post(create_quick_capture))
}

/// `POST /api/v1/quick-captures`: validates and stores one capture idempotently.
///
/// `Idempotency-Key` (optional) overrides `client_event_id` as the dedupe key;
/// replaying either key returns the original capture with `200` and
/// `replayed: true` instead of creating a duplicate (`201`).
#[utoipa::path(
    post,
    tag = "Quick Captures",
    operation_id = "quick_capture_create",
    path = "/api/v1/quick-captures",
    security(("bearer" = [])),
    params(
        ("Idempotency-Key" = Option<String>, Header, description = "Optional dedupe key (defaults to client_event_id)"),
        ("X-Device-Id" = Option<uuid::Uuid>, Header, description = "Optional device id; must be owned and not revoked")
    ),
    request_body = QuickCaptureRequest,
    responses(
        (status = 201, body = QuickCaptureResponse),
        (status = 200, body = QuickCaptureResponse, description = "Idempotent replay of an existing capture"),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails, description = "X-Device-Id is not an active device of this account"),
        (status = 422, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn create_quick_capture(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    user: AuthUser,
    ApiJson(body): ApiJson<QuickCaptureRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    let device_id = match headers.get("x-device-id") {
        Some(value) => {
            let parsed = value
                .to_str()
                .ok()
                .and_then(|raw| Uuid::parse_str(raw.trim()).ok());
            match parsed {
                Some(id) => Some(id),
                None => {
                    return validation_bad_request(
                        instance,
                        "X-Device-Id",
                        "X-Device-Id must be a UUID",
                    );
                }
            }
        }
        None => None,
    };
    let idempotency_key = match headers.get("idempotency-key") {
        Some(value) => match value.to_str() {
            Ok(raw) => Some(raw.to_owned()),
            Err(_) => {
                return validation_bad_request(
                    instance,
                    "Idempotency-Key",
                    "Idempotency-Key must be valid ASCII text",
                );
            }
        },
        None => None,
    };
    let command = QuickCaptureCommand {
        kind: body.kind,
        payload: body.payload,
        client_event_id: body.client_event_id,
        captured_at: body.captured_at,
        source: body.source,
        idempotency_key,
        device_id,
    };
    match account.quick_capture(user.user_id, command).await {
        Ok((capture, created)) => {
            let status = if created {
                StatusCode::CREATED
            } else {
                StatusCode::OK
            };
            (
                status,
                [(header::CACHE_CONTROL, "no-store")],
                Json(QuickCaptureResponse {
                    id: capture.id,
                    kind: capture.kind,
                    status: capture.status,
                    target_type: capture.target_type,
                    target_id: capture.target_id,
                    client_event_id: capture.client_event_id,
                    captured_at: capture.captured_at.to_rfc3339(),
                    replayed: !created,
                }),
            )
                .into_response()
        }
        Err(error) => account_problem(&error, instance),
    }
}

/// `POST /api/v1/quick-captures` request body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct QuickCaptureRequest {
    /// `expense`, `task`, `idea` or `book_quote`.
    #[schema(example = "expense")]
    pub kind: String,
    /// Module-specific payload object:
    /// expense `{amount: "12.50", currency?: "EGP"}`; task `{title}`;
    /// idea `{text|title}`; book_quote `{quote|text, book_title?}`.
    #[schema(value_type = Object)]
    pub payload: Value,
    /// Client-generated event id (1..=128 chars); fallback dedupe key.
    pub client_event_id: String,
    /// RFC 3339 capture timestamp from the client.
    pub captured_at: String,
    /// Optional source surface (`today`, `widget`, ...).
    pub source: Option<String>,
}

/// `POST /api/v1/quick-captures` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct QuickCaptureResponse {
    /// Capture id.
    pub id: Uuid,
    /// Capture kind.
    pub kind: String,
    /// `queued` until a module worker promotes it.
    pub status: String,
    /// Optional promoted target type.
    pub target_type: Option<String>,
    /// Optional promoted target id.
    pub target_id: Option<Uuid>,
    /// Echoed client event id.
    pub client_event_id: String,
    /// ISO-8601 capture timestamp.
    pub captured_at: String,
    /// True when the response is an idempotent replay of an existing row.
    pub replayed: bool,
}
