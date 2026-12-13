//! `/api/v1/account` handlers: Apple Guideline 5.1.1(v) data ownership.

use axum::extract::{OriginalUri, State};
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{delete, get};
use axum::Json;

use crate::auth::error::{auth_problem, unavailable};
use crate::auth::AuthUser;
use crate::AppState;

/// Builds the `/api/v1` account sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/account", delete(delete_account))
        .route("/account/export", get(export_account))
}

/// `GET /api/v1/account/export`: full JSON export, secrets excluded.
#[utoipa::path(
    get,
    tag = "Account",
    operation_id = "account_export",
    path = "/api/v1/account/export",
    security(("bearer" = [])),
    responses((status = 200, body = serde_json::Value), (status = 401, body = crate::problem::ProblemDetails))
)]
pub async fn export_account(
    State(state): State<AppState>,
    OriginalUri(_uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = "/api/v1/account/export".to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.export_account(user.user_id).await {
        Ok(export) => (
            StatusCode::OK,
            [
                (header::CONTENT_TYPE, "application/json"),
                (header::CACHE_CONTROL, "no-store"),
            ],
            Json(export),
        )
            .into_response(),
        Err(error) => auth_problem(&error, instance),
    }
}

/// `DELETE /api/v1/account`: cascading full data wipe (Doc 06 §5.3-2).
#[utoipa::path(
    delete,
    tag = "Account",
    operation_id = "account_delete",
    path = "/api/v1/account",
    security(("bearer" = [])),
    responses((status = 204), (status = 401, body = crate::problem::ProblemDetails))
)]
pub async fn delete_account(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    match auth.delete_account(user.user_id).await {
        Ok(()) => {
            tracing::info!(user_id = %user.user_id, "account deleted (Apple 5.1.1(v))");
            (
                StatusCode::NO_CONTENT,
                [(header::CACHE_CONTROL, "no-store")],
            )
                .into_response()
        }
        Err(error) => auth_problem(&error, instance),
    }
}
