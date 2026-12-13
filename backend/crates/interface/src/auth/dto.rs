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

/// `POST /api/v1/devices/pair/start` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PairStartResponse {
    /// Six-digit pairing code.
    pub code: String,
    /// Code lifetime in seconds.
    pub expires_in: u64,
}

/// `POST /api/v1/devices/pair/confirm` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PairConfirmRequest {
    /// Six-digit pairing code from the signed-in device.
    pub code: String,
    /// `ios`, `macos` or `android`.
    pub platform: String,
}

/// `POST /api/v1/devices/register` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct DeviceRegisterRequest {
    /// `ios`, `macos` or `android`.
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

/// `POST /api/v1/devices/pair/confirm` response: the new device + its session.
#[derive(Debug, Serialize, ToSchema)]
pub struct PairConfirmResponse {
    /// Created device id.
    pub device_id: uuid::Uuid,
    /// Access JWT for the paired device.
    pub access_token: String,
    /// Rotating refresh secret for the paired device.
    pub refresh_token: String,
    /// Always `Bearer`.
    pub token_type: &'static str,
    /// Access-token lifetime in seconds.
    pub expires_in: i64,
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
