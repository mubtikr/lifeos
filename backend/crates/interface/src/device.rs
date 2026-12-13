//! `/api/v1/devices` handlers: registration, APNs token, Mac pairing (Doc 07 §6.1).

use axum::extract::{OriginalUri, State};
use axum::http::header::HeaderMap;
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::post;
use axum::Json;

use crate::api_json::ApiJson;
use crate::auth::dto::{
    DeviceRegisterRequest, DeviceResponse, PairConfirmRequest, PairConfirmResponse,
    PairStartResponse,
};
use crate::auth::error::{auth_problem, unavailable};
use crate::auth::AuthUser;
use crate::AppState;

/// Builds the `/api/v1/devices` sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/devices/register", post(register))
        .route("/devices/pair/start", post(pair_start))
        .route("/devices/pair/confirm", post(pair_confirm))
}

fn device_id(headers: &HeaderMap) -> Option<uuid::Uuid> {
    headers
        .get("x-device-id")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| uuid::Uuid::parse_str(value).ok())
}

/// `POST /api/v1/devices/register`: upsert by `X-Device-Id` + store APNs token.
#[utoipa::path(
    post,
    tag = "Devices",
    operation_id = "device_register",
    path = "/api/v1/devices/register",
    request_body = DeviceRegisterRequest,
    security(("bearer" = [])),
    params(("x-device-id" = uuid::Uuid, Header, description = "Stable client-generated device id")),
    responses((status = 200, body = DeviceResponse), (status = 401, body = crate::problem::ProblemDetails))
)]
pub async fn register(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    user: AuthUser,
    ApiJson(body): ApiJson<DeviceRegisterRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let Some(device_id) = device_id(&headers) else {
        return auth_problem(
            &lifeos_application::auth::AuthError::InvalidRequest(
                "X-Device-Id must be a UUID".to_owned(),
            ),
            instance,
        );
    };
    match auth
        .register_device(
            user.user_id,
            device_id,
            &body.platform,
            body.apns_token.as_deref(),
        )
        .await
    {
        Ok(()) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(DeviceResponse { device_id }),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

/// `POST /api/v1/devices/pair/start`: signed-in device issues a 6-digit code.
#[utoipa::path(
    post,
    tag = "Devices",
    operation_id = "device_pair_start",
    path = "/api/v1/devices/pair/start",
    security(("bearer" = [])),
    responses((status = 200, body = PairStartResponse), (status = 401, body = crate::problem::ProblemDetails))
)]
pub async fn pair_start(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.pair_start(user.user_id).await {
        Ok(code) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(PairStartResponse {
                code,
                expires_in: lifeos_application::auth::service::PAIRING_TTL_SECS,
            }),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

/// `POST /api/v1/devices/pair/confirm`: unauthenticated Mac redeems the code.
#[utoipa::path(
    post,
    tag = "Devices",
    operation_id = "device_pair_confirm",
    path = "/api/v1/devices/pair/confirm",
    request_body = PairConfirmRequest,
    responses((status = 200, body = PairConfirmResponse), (status = 401, body = crate::problem::ProblemDetails))
)]
pub async fn pair_confirm(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    ApiJson(body): ApiJson<PairConfirmRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let client_hint = headers
        .get("x-forwarded-for")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| value.split(',').next())
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .unwrap_or("unknown");
    match auth
        .pair_confirm(&body.code, &body.platform, client_hint)
        .await
    {
        Ok((device_id, pair)) => (
            StatusCode::OK,
            [
                (header::CACHE_CONTROL, "no-store"),
                (header::PRAGMA, "no-cache"),
            ],
            Json(PairConfirmResponse {
                device_id,
                access_token: pair.access_token,
                refresh_token: pair.refresh_token,
                token_type: "Bearer",
                expires_in: pair.expires_in,
            }),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}
