//! `AuthUser` extractor: Bearer JWT plus a live account-existence probe.

use axum::extract::{FromRequestParts, OriginalUri};
use axum::http::header::AUTHORIZATION;
use axum::http::request::Parts;
use axum::response::Response;
use uuid::Uuid;

use crate::auth::error::{auth_problem, unauthorized, unavailable};
use crate::AppState;

/// Authenticated caller resolved from the `Authorization: Bearer` header.
#[derive(Debug, Clone, Copy)]
pub struct AuthUser {
    /// Verified account id (JWT subject, still present in `users`).
    pub user_id: Uuid,
}

/// Extracts the first whitespace-delimited pair of the authorization header.
fn bearer_token(header: &str) -> Option<&str> {
    let (scheme, token) = header.split_once(char::is_whitespace)?;
    if !scheme.eq_ignore_ascii_case("bearer") {
        return None;
    }
    let token = token.trim();
    (!token.is_empty()).then_some(token)
}

impl FromRequestParts<AppState> for AuthUser {
    type Rejection = Response;

    async fn from_request_parts(
        parts: &mut Parts,
        state: &AppState,
    ) -> Result<Self, Self::Rejection> {
        let instance = parts.extensions.get::<OriginalUri>().map_or_else(
            || parts.uri.path().to_owned(),
            |uri| uri.0.path().to_owned(),
        );
        let auth = state.auth().ok_or_else(|| unavailable(instance.clone()))?;
        let header = parts
            .headers
            .get(AUTHORIZATION)
            .and_then(|value| value.to_str().ok())
            .ok_or_else(|| {
                unauthorized(
                    instance.clone(),
                    "a valid Bearer access token is required",
                    "invalid_token",
                )
            })?;
        let token = bearer_token(header).ok_or_else(|| {
            unauthorized(
                instance.clone(),
                "a valid Bearer access token is required",
                "invalid_token",
            )
        })?;
        let user_id = auth
            .authenticate(token)
            .await
            .map_err(|error| auth_problem(&error, instance))?;
        Ok(Self { user_id })
    }
}
