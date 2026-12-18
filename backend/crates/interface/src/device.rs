//! `/api/v1/devices` handlers: registration, APNs token and Mac pairing-as-sign-in
//! (Doc 07 §6.1, TASK-010: Mac shows the QR, the signed-in phone scans and confirms).

use axum::extract::{OriginalUri, Path, State};
use axum::http::header::HeaderMap;
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, patch, post};
use axum::Json;
use uuid::Uuid;

use crate::account::validation_bad_request;
use crate::api_json::ApiJson;
use crate::auth::dto::{
    DeviceListItem, DeviceListResponse, DeviceRegisterRequest, DeviceResponse, PairConfirmRequest,
    PairConfirmResponse, PairLookupRequest, PairLookupResponse, PairRequestRequest,
    PairRequestResponse, RenameDeviceRequest, RevokeDeviceResponse,
};
use crate::auth::error::{auth_problem, unavailable};
use crate::auth::AuthUser;
use crate::AppState;

/// Builds the `/api/v1/devices` sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/devices/register", post(register))
        .route("/devices", get(list_devices))
        .route("/devices/pair/request", post(pair_request))
        .route("/devices/pair/lookup", post(pair_lookup))
        .route("/devices/pair/confirm", post(pair_confirm))
        .route("/devices/{device_id}", patch(rename_device))
        .route("/devices/{device_id}/revoke", post(revoke_device))
}

fn device_id_from_headers(headers: &HeaderMap) -> Option<Uuid> {
    device_id(headers)
}

fn device_id(headers: &HeaderMap) -> Option<Uuid> {
    headers
        .get("x-device-id")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| Uuid::parse_str(value).ok())
}

fn client_hint(headers: &HeaderMap) -> &str {
    headers
        .get("x-forwarded-for")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| value.split(',').next())
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .unwrap_or("unknown")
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
            &lifeos_application::auth::AuthError::InvalidField {
                field: "X-Device-Id",
                message: "X-Device-Id must be a UUID".to_owned(),
            },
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

/// `POST /api/v1/devices/pair/request`: pre-auth Mac starts a short-lived
/// pairing session and displays the QR (TASK-010 AC1/AC7).
#[utoipa::path(
    post,
    tag = "Devices",
    operation_id = "device_pair_request",
    path = "/api/v1/devices/pair/request",
    request_body = PairRequestRequest,
    responses(
        (status = 200, body = PairRequestResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 429, body = crate::problem::ProblemDetails)
    )
)]
pub async fn pair_request(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    ApiJson(body): ApiJson<PairRequestRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let hint = client_hint(&headers);
    match auth
        .pair_request(
            &body.platform,
            &body.device_name,
            &body.attestation_secret,
            hint,
        )
        .await
    {
        Ok(started) => (
            StatusCode::OK,
            [
                (header::CACHE_CONTROL, "no-store"),
                (header::PRAGMA, "no-cache"),
            ],
            Json(PairRequestResponse {
                session_id: started.session_id,
                code: started.code,
                expires_in: started.expires_in,
                device_name: started.device_name,
            }),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

/// `POST /api/v1/devices/pair/lookup`: resolves a live six-digit pairing code
/// to its session metadata without consuming it (manual pairing fallback).
#[utoipa::path(
    post,
    tag = "Devices",
    operation_id = "device_pair_lookup",
    path = "/api/v1/devices/pair/lookup",
    request_body = PairLookupRequest,
    responses(
        (status = 200, body = PairLookupResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 410, body = crate::problem::ProblemDetails),
        (status = 429, body = crate::problem::ProblemDetails)
    )
)]
pub async fn pair_lookup(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    ApiJson(body): ApiJson<PairLookupRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let hint = client_hint(&headers);
    match auth.pair_lookup(&body.code, hint).await {
        Ok(lookup) => (
            StatusCode::OK,
            [
                (header::CACHE_CONTROL, "no-store"),
                (header::PRAGMA, "no-cache"),
            ],
            Json(PairLookupResponse {
                session_id: lookup.session_id,
                device_name: lookup.device_name,
                platform: lookup.platform,
            }),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

/// `POST /api/v1/devices/pair/confirm`: the signed-in phone approves the
/// scanned session; the Mac receives its token pair over the open pairing
/// WebSocket channel (TASK-010 AC2/AC3/AC7).
#[utoipa::path(
    post,
    tag = "Devices",
    operation_id = "device_pair_confirm",
    path = "/api/v1/devices/pair/confirm",
    request_body = PairConfirmRequest,
    security(("bearer" = [])),
    responses(
        (status = 200, body = PairConfirmResponse),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 410, body = crate::problem::ProblemDetails)
    )
)]
pub async fn pair_confirm(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    user: AuthUser,
    ApiJson(body): ApiJson<PairConfirmRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let hint = client_hint(&headers);
    match auth
        .pair_confirm(
            user.user_id,
            body.session_id,
            &body.code,
            &body.platform,
            &body.device_name,
            hint,
        )
        .await
    {
        Ok(outcome) => {
            let envelope = serde_json::json!({
                "type": "pairing.completed",
                "payload": {
                    "device_id": outcome.device_id,
                    "device_name": outcome.device_name,
                    "access_token": outcome.tokens.access_token,
                    "refresh_token": outcome.tokens.refresh_token,
                    "token_type": "Bearer",
                    "expires_in": outcome.tokens.expires_in,
                    "phone_device_name": outcome.phone_device_name,
                }
            });
            // Realtime hand-off to the Mac waiting on the pairing room; the
            // phone only learns which device joined (AC3).
            // Deferred (not dropped) if the Mac's socket has not subscribed yet.
            let _ = state
                .hub()
                .publish_or_defer(body.session_id, &envelope.to_string());
            (
                StatusCode::OK,
                [
                    (header::CACHE_CONTROL, "no-store"),
                    (header::PRAGMA, "no-cache"),
                ],
                Json(PairConfirmResponse {
                    device_id: outcome.device_id,
                    device_name: outcome.device_name,
                    phone_device_name: outcome.phone_device_name,
                }),
            )
                .into_response()
        }
        Err(error) => auth_problem(&error, instance),
    }
}

/// `GET /api/v1/devices`: the account's devices for the Settings list (AC3).
#[utoipa::path(
    get,
    tag = "Devices",
    operation_id = "device_list",
    path = "/api/v1/devices",
    security(("bearer" = [])),
    responses((status = 200, body = DeviceListResponse), (status = 401, body = crate::problem::ProblemDetails))
)]
pub async fn list_devices(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let current_device_id = device_id(&headers);
    match auth.list_devices(user.user_id).await {
        Ok(devices) => {
            let devices = devices
                .into_iter()
                .map(|device| DeviceListItem {
                    device_id: device.id,
                    device_name: device.device_name,
                    platform: device.platform,
                    last_seen_at: device.last_seen_at.map(|at| at.to_rfc3339()),
                    revoked_at: device.revoked_at.map(|at| at.to_rfc3339()),
                    is_current: current_device_id == Some(device.id),
                })
                .collect();
            (
                StatusCode::OK,
                [
                    (header::CACHE_CONTROL, "no-store"),
                    (header::PRAGMA, "no-cache"),
                ],
                Json(DeviceListResponse {
                    devices,
                    current_device_id,
                }),
            )
                .into_response()
        }
        Err(error) => auth_problem(&error, instance),
    }
}

/// `PATCH /api/v1/devices/{device_id}`: rename a paired device.
#[utoipa::path(
    patch,
    tag = "Devices",
    operation_id = "device_rename",
    path = "/api/v1/devices/{device_id}",
    security(("bearer" = [])),
    params(("device_id" = uuid::Uuid, Path, description = "Device to rename")),
    request_body = RenameDeviceRequest,
    responses(
        (status = 200, body = DeviceListItem),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn rename_device(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    headers: HeaderMap,
    user: AuthUser,
    Path(device_id): Path<String>,
    ApiJson(body): ApiJson<RenameDeviceRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let Ok(device_id) = Uuid::parse_str(device_id.trim()) else {
        return validation_bad_request(instance, "device_id", "device_id must be a UUID");
    };
    let current_device_id = device_id_from_headers(&headers);
    match auth
        .rename_device(user.user_id, device_id, &body.device_name)
        .await
    {
        Ok(device) => (
            StatusCode::OK,
            [
                (header::CACHE_CONTROL, "no-store"),
                (header::PRAGMA, "no-cache"),
            ],
            Json(DeviceListItem {
                device_id: device.id,
                device_name: device.device_name,
                platform: device.platform,
                last_seen_at: device.last_seen_at.map(|at| at.to_rfc3339()),
                revoked_at: device.revoked_at.map(|at| at.to_rfc3339()),
                is_current: current_device_id == Some(device.id),
            }),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

/// `POST /api/v1/devices/{device_id}/revoke`: remote revocation of a paired Mac
/// (TASK-010 Edit 1): kills its refresh sessions and notifies it in realtime.
#[utoipa::path(
    post,
    tag = "Devices",
    operation_id = "device_revoke",
    path = "/api/v1/devices/{device_id}/revoke",
    security(("bearer" = [])),
    params(("device_id" = uuid::Uuid, Path, description = "Device to revoke")),
    responses(
        (status = 200, body = RevokeDeviceResponse),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn revoke_device(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(device_id): Path<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.revoke_device(user.user_id, device_id).await {
        Ok(()) => {
            let envelope = serde_json::json!({
                "type": "device.revoked",
                "payload": { "device_id": device_id }
            });
            let _ = state.hub().publish(user.user_id, &envelope.to_string());
            (
                StatusCode::OK,
                [(header::CACHE_CONTROL, "no-store")],
                Json(RevokeDeviceResponse {
                    device_id,
                    revoked: true,
                }),
            )
                .into_response()
        }
        Err(error) => auth_problem(&error, instance),
    }
}
