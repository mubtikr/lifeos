//! Request/response bodies for `/api/v1/auth/*`.

use serde::{Deserialize, Serialize};
use utoipa::ToSchema;

/// `POST /api/v1/auth/register` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RegisterRequest {
    /// Login email.
    pub email: String,
    /// Plaintext password (hashed before storage).
    pub password: String,
    /// Optional display name.
    pub display_name: Option<String>,
}

/// `POST /api/v1/auth/login` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct LoginRequest {
    /// Login email.
    pub email: String,
    /// Plaintext password.
    pub password: String,
}

/// `POST /api/v1/auth/refresh` and `/logout` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RefreshRequest {
    /// Opaque refresh secret issued by login/refresh.
    pub refresh_token: String,
}

/// `POST /api/v1/auth/forgot-password` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ForgotPasswordRequest {
    /// Account email.
    pub email: String,
}

/// `POST /api/v1/auth/reset-password` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ResetPasswordRequest {
    /// Account email.
    pub email: String,
    /// Six-digit code from the email.
    pub code: String,
    /// New password (8-128 characters).
    pub new_password: String,
}

/// `POST /api/v1/devices/pair/request` body (pre-auth, TASK-010).
#[derive(Debug, Deserialize, ToSchema)]
pub struct PairRequestRequest {
    /// Must be `macos`: only the desktop companion starts a session.
    pub platform: String,
    /// Human-readable Mac name shown on the phone's confirm sheet.
    pub device_name: String,
    /// Client-generated secret only the Mac holds; binds the WS socket.
    pub attestation_secret: String,
}

/// `POST /api/v1/devices/pair/request` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PairRequestResponse {
    /// Session id carried in the QR alongside the code.
    pub session_id: uuid::Uuid,
    /// Single-use six-digit fallback code.
    pub code: String,
    /// Session lifetime in seconds.
    pub expires_in: u64,
    /// Echo of the Mac's device name.
    pub device_name: String,
}

/// `POST /api/v1/devices/pair/lookup` body (manual code fallback).
#[derive(Debug, Deserialize, ToSchema)]
pub struct PairLookupRequest {
    /// Six-digit fallback code shown on the Mac.
    pub code: String,
}

/// `POST /api/v1/devices/pair/lookup` response (session metadata only).
#[derive(Debug, Serialize, ToSchema)]
pub struct PairLookupResponse {
    /// Session id to submit with `pair/confirm`.
    pub session_id: uuid::Uuid,
    /// Mac's device name shown on the confirm sheet.
    pub device_name: String,
    /// Initiating platform (`macos`).
    pub platform: String,
}

/// `PATCH /api/v1/devices/{device_id}` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RenameDeviceRequest {
    /// New display name (1..=64 characters).
    pub device_name: String,
}

/// `POST /api/v1/devices/pair/confirm` body (signed-in phone).
#[derive(Debug, Deserialize, ToSchema)]
pub struct PairConfirmRequest {
    /// Session id parsed from the scanned QR.
    pub session_id: uuid::Uuid,
    /// Single-use six-digit code parsed from the scanned QR.
    pub code: String,
    /// `ios` or `android` — the phone doing the confirming.
    pub platform: String,
    /// The phone's display name, echoed to the Mac.
    pub device_name: String,
}

/// `POST /api/v1/devices/register` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct DeviceRegisterRequest {
    /// `ios`, `macos`, `android` or `windows`.
    pub platform: String,
    /// APNs a2 device token, when available.
    pub apns_token: Option<String>,
}

/// Device acknowledgement.
#[derive(Debug, Serialize, ToSchema)]
pub struct DeviceResponse {
    /// Device id (`X-Device-Id`).
    pub device_id: uuid::Uuid,
}

/// `POST /api/v1/devices/pair/confirm` response: the Mac that joined the account.
#[derive(Debug, Serialize, ToSchema)]
pub struct PairConfirmResponse {
    /// Created Mac device id.
    pub device_id: uuid::Uuid,
    /// Mac device name (from the scanned session).
    pub device_name: String,
    /// Confirming phone's device name, echoed to the Mac.
    pub phone_device_name: String,
}

/// One device row in the Settings device list.
#[derive(Debug, Serialize, ToSchema)]
pub struct DeviceListItem {
    /// Device id.
    pub device_id: uuid::Uuid,
    /// Display name captured at pairing/registration time.
    pub device_name: Option<String>,
    /// `ios`, `macos`, `android` or `windows`.
    pub platform: String,
    /// Last time the device was seen (ISO-8601), when known.
    pub last_seen_at: Option<String>,
    /// ISO-8601 revocation time; absent while the device is live.
    pub revoked_at: Option<String>,
    /// True when the request's `X-Device-Id` header matches this device.
    pub is_current: bool,
}

/// `GET /api/v1/devices` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct DeviceListResponse {
    /// The account's devices, newest seen first.
    pub devices: Vec<DeviceListItem>,
    /// Device id echoed from the request's `X-Device-Id` header, when valid.
    pub current_device_id: Option<uuid::Uuid>,
}

/// `POST /api/v1/devices/{id}/revoke` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct RevokeDeviceResponse {
    /// Revoked device id.
    pub device_id: uuid::Uuid,
    /// Always true on success (absence is a 404 Problem Details).
    pub revoked: bool,
}

/// `GET /api/v1/auth/me` response: the signed-in account identity.
#[derive(Debug, Serialize, ToSchema)]
pub struct MeResponse {
    /// Login email of the authenticated account.
    pub email: String,
}

/// Issued session pair.
#[derive(Debug, Serialize, ToSchema)]
pub struct TokenResponse {
    /// Ed25519 access JWT.
    pub access_token: String,
    /// Rotating opaque refresh secret.
    pub refresh_token: String,
    /// Always `Bearer`.
    pub token_type: &'static str,
    /// Access-token lifetime in seconds.
    pub expires_in: i64,
}
