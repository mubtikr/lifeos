//! `/api/v1/auth/*` handlers: register, login, refresh, logout.

use axum::extract::{OriginalUri, State};
use axum::http::header::{CACHE_CONTROL, PRAGMA};
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;

use super::dto::{
    ForgotPasswordRequest, LoginRequest, MeResponse, RefreshRequest, RegisterRequest,
    ResetPasswordRequest, TokenResponse,
};
use super::error::{auth_problem, unavailable};
use super::AuthUser;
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
        .route("/auth/forgot-password", post(forgot_password))
        .route("/auth/reset-password", post(reset_password))
        .route("/auth/me", get(me))
}

/// `GET /api/v1/auth/me`: the signed-in account's login email.
#[utoipa::path(
    get,
    tag = "Auth",
    operation_id = "auth_me",
    path = "/api/v1/auth/me",
    security(("bearer" = [])),
    responses((status = 200, body = MeResponse), (status = 401, body = crate::problem::ProblemDetails))
)]
async fn me(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.account_email(user.user_id).await {
        Ok(email) => (
            StatusCode::OK,
            [(CACHE_CONTROL, "no-store"), (PRAGMA, "no-cache")],
            Json(MeResponse { email }),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

#[utoipa::path(
    post,
    tag = "Auth",
    operation_id = "auth_register",
    path = "/api/v1/auth/register",
    request_body = RegisterRequest,
    responses((status = 201, body = TokenResponse), (status = 400, body = crate::problem::ProblemDetails), (status = 409, body = crate::problem::ProblemDetails))
)]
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

#[utoipa::path(
    post,
    tag = "Auth",
    operation_id = "auth_login",
    path = "/api/v1/auth/login",
    request_body = LoginRequest,
    responses((status = 200, body = TokenResponse), (status = 401, body = crate::problem::ProblemDetails))
)]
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

#[utoipa::path(
    post,
    tag = "Auth",
    operation_id = "auth_refresh",
    path = "/api/v1/auth/refresh",
    request_body = RefreshRequest,
    responses((status = 200, body = TokenResponse), (status = 401, body = crate::problem::ProblemDetails))
)]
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

#[utoipa::path(
    post,
    tag = "Auth",
    operation_id = "auth_logout",
    path = "/api/v1/auth/logout",
    request_body = RefreshRequest,
    responses((status = 204), (status = 401, body = crate::problem::ProblemDetails))
)]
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

#[utoipa::path(
    post,
    tag = "Auth",
    operation_id = "auth_forgot_password",
    path = "/api/v1/auth/forgot-password",
    request_body = ForgotPasswordRequest,
    responses((status = 204), (status = 429, body = crate::problem::ProblemDetails))
)]
async fn forgot_password(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    ApiJson(body): ApiJson<ForgotPasswordRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.forgot_password(&body.email).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

#[utoipa::path(
    post,
    tag = "Auth",
    operation_id = "auth_reset_password",
    path = "/api/v1/auth/reset-password",
    request_body = ResetPasswordRequest,
    responses((status = 204), (status = 401, body = crate::problem::ProblemDetails))
)]
async fn reset_password(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    ApiJson(body): ApiJson<ResetPasswordRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth
        .reset_password(&body.email, &body.code, &body.new_password)
        .await
    {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}
