//! Request/response bodies for `/api/v1/auth/*`.

use serde::{Deserialize, Serialize};

/// `POST /api/v1/auth/register` body.
#[derive(Debug, Deserialize)]
pub struct RegisterRequest {
    /// Login email.
    pub email: String,
    /// Plaintext password (hashed before storage).
    pub password: String,
    /// Optional display name.
    pub display_name: Option<String>,
}

/// `POST /api/v1/auth/login` body.
#[derive(Debug, Deserialize)]
pub struct LoginRequest {
    /// Login email.
    pub email: String,
    /// Plaintext password.
    pub password: String,
}

/// `POST /api/v1/auth/refresh` and `/logout` body.
#[derive(Debug, Deserialize)]
pub struct RefreshRequest {
    /// Opaque refresh secret issued by login/refresh.
    pub refresh_token: String,
}

/// Issued session pair.
#[derive(Debug, Serialize)]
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
