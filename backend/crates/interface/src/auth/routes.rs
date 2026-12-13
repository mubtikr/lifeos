//! `/api/v1/auth/*` handlers: register, login, refresh, logout.

use axum::extract::{OriginalUri, State};
use axum::http::header::{CACHE_CONTROL, PRAGMA};
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::post;
use axum::Json;

use super::dto::{LoginRequest, RefreshRequest, RegisterRequest, TokenResponse};
use super::error::{auth_problem, unavailable};
use crate::api_json::ApiJson;
use crate::AppState;

fn token_body(pair: lifeos_application::auth::TokenPair) -> TokenResponse {
    TokenResponse {
        access_token: pair.access_token,
        refresh_token: pair.refresh_token,
        token_type: "Bearer",
        expires_in: pair.expires_in,
    }
}

/// Token responses must never be stored by shared caches (RFC 6749 §5.1).
fn token_response(status: StatusCode, body: TokenResponse) -> Response {
    (
        status,
        [(CACHE_CONTROL, "no-store"), (PRAGMA, "no-cache")],
        Json(body),
    )
        .into_response()
}

/// Builds the `/api/v1` auth sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/auth/register", post(register))
        .route("/auth/login", post(login))
        .route("/auth/refresh", post(refresh))
        .route("/auth/logout", post(logout))
}

async fn register(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    ApiJson(body): ApiJson<RegisterRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth
        .register(&body.email, &body.password, body.display_name.as_deref())
        .await
    {
        Ok((_user, pair)) => token_response(StatusCode::CREATED, token_body(pair)),
        Err(error) => auth_problem(&error, instance),
    }
}

async fn login(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    ApiJson(body): ApiJson<LoginRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.login(&body.email, &body.password).await {
        Ok(pair) => token_response(StatusCode::OK, token_body(pair)),
        Err(error) => auth_problem(&error, instance),
    }
}

async fn refresh(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    ApiJson(body): ApiJson<RefreshRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.refresh(&body.refresh_token).await {
        Ok(pair) => token_response(StatusCode::OK, token_body(pair)),
        Err(error) => auth_problem(&error, instance),
    }
}

async fn logout(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    ApiJson(body): ApiJson<RefreshRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.logout(&body.refresh_token).await {
        Ok(()) => (
            StatusCode::NO_CONTENT,
            [(header::CACHE_CONTROL, "no-store")],
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}
