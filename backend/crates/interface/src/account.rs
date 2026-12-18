//! `/api/v1/account` and `/api/v1/settings/*` handlers: Apple Guideline
//! 5.1.1(v) data ownership plus T-API-01 summary, export jobs, synced
//! preferences and Grace/focus settings.

use std::collections::BTreeMap;

use axum::body::Bytes;
use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{header, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{delete, get};
use axum::Json;
use chrono::NaiveDate;
use lifeos_application::account::{AccountError, ExportJob, Preferences};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use utoipa::ToSchema;
use uuid::Uuid;

use crate::auth::error::{auth_problem, unavailable};
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::AppState;

/// Builds the `/api/v1` account + settings sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/account", delete(delete_account))
        .route("/account/summary", get(account_summary))
        .route("/account/export", get(export_account).post(create_export))
        .route("/account/export/summary", get(export_summary))
        .route("/account/export/{job_id}", get(get_export_job))
        .route(
            "/account/preferences",
            get(get_preferences).put(put_preferences),
        )
        .route("/settings/focus", get(get_focus).put(put_focus))
}

/// `DELETE /api/v1/account`: cascading full data wipe (Doc 06 §5.3-2).
#[utoipa::path(
    delete,
    tag = "Account",
    operation_id = "account_delete",
    path = "/api/v1/account",
    security(("bearer" = [])),
    responses((status = 204), (status = 401, body = ProblemDetails))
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

/// A 503 envelope used when this instance has no account services wired.
#[must_use]
pub fn account_unavailable(instance: String) -> Response {
    ProblemDetails::new(
        StatusCode::SERVICE_UNAVAILABLE,
        "Service Unavailable",
        "account services are not configured on this instance",
        instance,
        "account_unavailable",
    )
    .into_response()
}

/// Maps typed account failures to RFC 7807 envelopes (with structured fields).
#[must_use]
pub fn account_problem(error: &AccountError, instance: String) -> Response {
    match error {
        AccountError::Validation { message, fields } => {
            let map: serde_json::Map<String, Value> = fields
                .iter()
                .map(|(key, value)| (key.clone(), Value::String(value.clone())))
                .collect();
            ProblemDetails::new(
                StatusCode::UNPROCESSABLE_ENTITY,
                "Unprocessable Entity",
                message.clone(),
                instance,
                "validation_error",
            )
            .with_field("fields", Value::Object(map))
            .into_response()
        }
        AccountError::NotFound => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            "the requested resource was not found",
            instance,
            "not_found",
        )
        .into_response(),
        AccountError::DeviceNotFound => ProblemDetails::new(
            StatusCode::NOT_FOUND,
            "Not Found",
            "device not found",
            instance,
            "device_not_found",
        )
        .into_response(),
        AccountError::Store(_) => {
            tracing::error!(%error, "account persistence failure");
            ProblemDetails::new(
                StatusCode::INTERNAL_SERVER_ERROR,
                "Internal Server Error",
                "the request could not be completed",
                instance,
                "store_failure",
            )
            .into_response()
        }
    }
}

/// A structured 400 `validation_error` with one `fields` member.
#[must_use]
pub fn validation_bad_request(
    instance: String,
    field: &str,
    message: impl Into<String>,
) -> Response {
    let message = message.into();
    let mut fields = serde_json::Map::new();
    fields.insert(field.to_owned(), Value::String(message.clone()));
    ProblemDetails::new(
        StatusCode::BAD_REQUEST,
        "Bad Request",
        message,
        instance,
        "validation_error",
    )
    .with_field("fields", Value::Object(fields))
    .into_response()
}

/// Parses an optional `YYYY-MM-DD` query parameter into a naive date.
pub fn parse_date_param(
    instance: &str,
    field: &str,
    raw: Option<&str>,
) -> Result<Option<NaiveDate>, Response> {
    let Some(raw) = raw else {
        return Ok(None);
    };
    NaiveDate::parse_from_str(raw.trim(), "%Y-%m-%d")
        .map(Some)
        .map_err(|_| {
            validation_bad_request(
                instance.to_owned(),
                field,
                format!("{field} must be a YYYY-MM-DD date"),
            )
        })
}

/// `GET /api/v1/account/summary`: account identity, plan and export metadata.
#[utoipa::path(
    get,
    tag = "Account",
    operation_id = "account_summary",
    path = "/api/v1/account/summary",
    security(("bearer" = [])),
    responses(
        (status = 200, body = AccountSummaryDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn account_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    match account.summary(user.user_id).await {
        Ok(view) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(AccountSummaryDto {
                email: view.email,
                display_name: view.display_name,
                plan: view.plan.to_owned(),
                timezone: view.timezone,
                locale: view.locale,
                created_at: view.created_at.to_rfc3339(),
                latest_export: view.latest_export.map(ExportJobSummaryDto::from),
            }),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `GET /api/v1/account/export?format=json`: full JSON export, secrets excluded.
#[utoipa::path(
    get,
    tag = "Account",
    operation_id = "account_export",
    path = "/api/v1/account/export",
    security(("bearer" = [])),
    params(("format" = Option<String>, Query, description = "Only `json` is supported")),
    responses(
        (status = 200, body = serde_json::Value),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn export_account(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    Query(query): Query<ExportFormatQuery>,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    if let Some(format) = query.format.as_deref() {
        if format.trim() != "json" {
            return validation_bad_request(instance, "format", "format must be json");
        }
    }
    match account.export_document_for(user.user_id, None).await {
        Ok(document) => (
            StatusCode::OK,
            [
                (header::CONTENT_TYPE, "application/json"),
                (header::CACHE_CONTROL, "no-store"),
            ],
            Json(document),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `GET /api/v1/account/export/summary`: size and per-table row counts.
#[utoipa::path(
    get,
    tag = "Account",
    operation_id = "account_export_summary",
    path = "/api/v1/account/export/summary",
    security(("bearer" = [])),
    responses(
        (status = 200, body = ExportSummaryDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn export_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    match account.export_summary(user.user_id).await {
        Ok(view) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(ExportSummaryDto {
                format: view.format.to_owned(),
                schema_version: view.schema_version,
                generated_at: view.generated_at.to_rfc3339(),
                size_bytes: view.size_bytes,
                counts: view
                    .counts
                    .into_iter()
                    .map(|(key, count)| (key, u64::try_from(count).unwrap_or(u64::MAX)))
                    .collect(),
            }),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `POST /api/v1/account/export`: creates a ready export job (owner-scoped).
#[utoipa::path(
    post,
    tag = "Account",
    operation_id = "account_export_create",
    path = "/api/v1/account/export",
    security(("bearer" = [])),
    request_body = CreateExportRequest,
    responses(
        (status = 201, body = ExportJobDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 422, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn create_export(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    body: Bytes,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    let format = if body.is_empty() {
        None
    } else {
        match serde_json::from_slice::<CreateExportRequest>(&body) {
            Ok(request) => request.format,
            Err(_) => {
                return validation_bad_request(
                    instance,
                    "format",
                    "request body must be valid JSON",
                );
            }
        }
    };
    match account.create_export(user.user_id, format.as_deref()).await {
        Ok(job) => (
            StatusCode::CREATED,
            [(header::CACHE_CONTROL, "no-store")],
            Json(ExportJobDto::from(job)),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `GET /api/v1/account/export/{job_id}`: export job status and payload.
#[utoipa::path(
    get,
    tag = "Account",
    operation_id = "account_export_job",
    path = "/api/v1/account/export/{job_id}",
    security(("bearer" = [])),
    params(("job_id" = String, Path, description = "Export job id (UUID)")),
    responses(
        (status = 200, body = ExportJobDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn get_export_job(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(job_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    let Ok(job_id) = Uuid::parse_str(job_id.trim()) else {
        return validation_bad_request(instance, "job_id", "job_id must be a UUID");
    };
    match account.export_job(user.user_id, job_id).await {
        Ok(job) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(ExportJobDto::from(job)),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `GET /api/v1/account/preferences`: synced theme/locale/notifications/grace.
#[utoipa::path(
    get,
    tag = "Account",
    operation_id = "account_preferences_get",
    path = "/api/v1/account/preferences",
    security(("bearer" = [])),
    responses(
        (status = 200, body = PreferencesDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn get_preferences(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    match account.preferences(user.user_id).await {
        Ok(preferences) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(PreferencesDto::from(preferences)),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `PUT /api/v1/account/preferences`: full-snapshot sync of preferences.
#[utoipa::path(
    put,
    tag = "Account",
    operation_id = "account_preferences_put",
    path = "/api/v1/account/preferences",
    security(("bearer" = [])),
    request_body = PutPreferencesRequest,
    responses(
        (status = 200, body = PreferencesDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 422, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn put_preferences(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    payload: Result<Json<PutPreferencesRequest>, axum::extract::rejection::JsonRejection>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    let Ok(Json(request)) = payload else {
        return validation_bad_request(instance, "body", "request body must be valid JSON");
    };
    let preferences = Preferences {
        theme_mode: request.theme_mode,
        locale: request.locale,
        notifications: request.notifications,
        grace_mode: request.grace_mode,
    };
    match account.put_preferences(user.user_id, preferences).await {
        Ok(stored) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(PreferencesDto::from(stored)),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `GET /api/v1/settings/focus`: current Grace/focus settings.
#[utoipa::path(
    get,
    tag = "Settings",
    operation_id = "settings_focus_get",
    path = "/api/v1/settings/focus",
    security(("bearer" = [])),
    responses(
        (status = 200, body = FocusSettingsDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn get_focus(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    match account.focus_settings(user.user_id).await {
        Ok(settings) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(FocusSettingsDto {
                grace_mode: settings.grace_mode,
                until: settings
                    .until
                    .map(|date| date.format("%Y-%m-%d").to_string()),
                active: settings.active,
            }),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

/// `PUT /api/v1/settings/focus`: enables/disables Grace mode.
#[utoipa::path(
    put,
    tag = "Settings",
    operation_id = "settings_focus_put",
    path = "/api/v1/settings/focus",
    security(("bearer" = [])),
    request_body = PutFocusRequest,
    responses(
        (status = 200, body = FocusSettingsDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 422, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn put_focus(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    payload: Result<Json<PutFocusRequest>, axum::extract::rejection::JsonRejection>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(account) = state.account() else {
        return account_unavailable(instance);
    };
    let Ok(Json(request)) = payload else {
        return validation_bad_request(instance, "body", "request body must be valid JSON");
    };
    let until = match request.until.as_deref() {
        Some(raw) => match NaiveDate::parse_from_str(raw.trim(), "%Y-%m-%d") {
            Ok(date) => Some(date),
            Err(_) => {
                return validation_bad_request(
                    instance,
                    "until",
                    "until must be a YYYY-MM-DD date",
                );
            }
        },
        None => None,
    };
    match account
        .set_focus(user.user_id, request.grace_mode, until)
        .await
    {
        Ok(settings) => (
            StatusCode::OK,
            [(header::CACHE_CONTROL, "no-store")],
            Json(FocusSettingsDto {
                grace_mode: settings.grace_mode,
                until: settings
                    .until
                    .map(|date| date.format("%Y-%m-%d").to_string()),
                active: settings.active,
            }),
        )
            .into_response(),
        Err(error) => account_problem(&error, instance),
    }
}

fn default_theme_mode() -> String {
    "system".to_owned()
}

fn default_notifications() -> Value {
    serde_json::json!({})
}

/// Optional `format` query parameter on the export download.
#[derive(Debug, Deserialize)]
pub struct ExportFormatQuery {
    /// Only `json` is supported.
    pub format: Option<String>,
}

/// `POST /api/v1/account/export` request body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateExportRequest {
    /// Export format; only `json` is supported.
    #[serde(default)]
    pub format: Option<String>,
}

/// One export job in responses.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExportJobDto {
    /// Job id (pollable at `GET /account/export/{job_id}`).
    pub job_id: Uuid,
    /// `ready`, `queued`, `processing` or `failed`.
    pub status: String,
    /// `json`.
    pub format: String,
    /// Export schema version.
    pub schema_version: i32,
    /// Serialized payload size in bytes.
    pub size_bytes: Option<i64>,
    /// ISO-8601 generation timestamp.
    pub generated_at: Option<String>,
    /// Machine-readable failure code, when failed.
    pub error_code: Option<String>,
    /// ISO-8601 creation timestamp.
    pub created_at: String,
    /// Full export document (included once ready).
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(value_type = Option<Object>)]
    pub payload: Option<Value>,
}

impl From<ExportJob> for ExportJobDto {
    fn from(job: ExportJob) -> Self {
        Self {
            job_id: job.id,
            status: job.status,
            format: job.format,
            schema_version: job.schema_version,
            size_bytes: job.size_bytes,
            generated_at: job.generated_at.map(|at| at.to_rfc3339()),
            error_code: job.error_code,
            created_at: job.created_at.to_rfc3339(),
            payload: job.payload,
        }
    }
}

/// Latest ready export metadata embedded in the account summary.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExportJobSummaryDto {
    /// Export job id.
    pub job_id: Uuid,
    /// `json`.
    pub format: String,
    /// Export schema version.
    pub schema_version: i32,
    /// Serialized payload size in bytes.
    pub size_bytes: i64,
    /// ISO-8601 generation timestamp.
    pub generated_at: String,
}

impl From<lifeos_application::account::LatestExport> for ExportJobSummaryDto {
    fn from(export: lifeos_application::account::LatestExport) -> Self {
        Self {
            job_id: export.job_id,
            format: export.format,
            schema_version: export.schema_version,
            size_bytes: export.size_bytes,
            generated_at: export.generated_at.to_rfc3339(),
        }
    }
}

/// `GET /api/v1/account/export/summary` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ExportSummaryDto {
    /// `json`.
    pub format: String,
    /// Export schema version.
    pub schema_version: i32,
    /// ISO-8601 computation timestamp.
    pub generated_at: String,
    /// Serialized full export size in bytes.
    pub size_bytes: usize,
    /// Row counts per exported table.
    pub counts: BTreeMap<String, u64>,
}

/// `GET /api/v1/account/summary` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct AccountSummaryDto {
    /// Login email.
    pub email: String,
    /// Optional display name.
    pub display_name: Option<String>,
    /// Subscription plan (`free`).
    pub plan: String,
    /// IANA timezone.
    pub timezone: String,
    /// UI locale.
    pub locale: String,
    /// ISO-8601 account creation timestamp.
    pub created_at: String,
    /// Latest ready export metadata, when one exists.
    pub latest_export: Option<ExportJobSummaryDto>,
}

/// `GET/PUT /api/v1/account/preferences` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct PreferencesDto {
    /// `system`, `light` or `dark`.
    pub theme_mode: String,
    /// Locale tag.
    pub locale: Option<String>,
    /// Notification preferences object.
    #[schema(value_type = Object)]
    pub notifications: Value,
    /// Optional synced grace-mode payload.
    #[serde(skip_serializing_if = "Option::is_none")]
    #[schema(value_type = Option<Object>)]
    pub grace_mode: Option<Value>,
}

impl From<Preferences> for PreferencesDto {
    fn from(preferences: Preferences) -> Self {
        Self {
            theme_mode: preferences.theme_mode,
            locale: preferences.locale,
            notifications: preferences.notifications,
            grace_mode: preferences.grace_mode,
        }
    }
}

/// `PUT /api/v1/account/preferences` request body (full snapshot).
#[derive(Debug, Deserialize, ToSchema)]
pub struct PutPreferencesRequest {
    /// `system`, `light` or `dark`.
    #[serde(default = "default_theme_mode")]
    pub theme_mode: String,
    /// Locale tag (defaults to the account locale when omitted).
    #[serde(default)]
    pub locale: Option<String>,
    /// Notification preferences object (defaults to `{}`).
    #[serde(default = "default_notifications")]
    #[schema(value_type = Object)]
    pub notifications: Value,
    /// Optional grace-mode sync payload.
    #[serde(default)]
    #[schema(value_type = Option<Object>)]
    pub grace_mode: Option<Value>,
}

/// `GET/PUT /api/v1/settings/focus` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct FocusSettingsDto {
    /// Whether Grace mode is enabled.
    pub grace_mode: bool,
    /// Inclusive last day of Grace mode (`YYYY-MM-DD`), when enabled.
    pub until: Option<String>,
    /// True while Grace mode is enabled and not past `until`.
    pub active: bool,
}

/// `PUT /api/v1/settings/focus` request body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PutFocusRequest {
    /// Enable or disable Grace mode.
    pub grace_mode: bool,
    /// Inclusive last day (`YYYY-MM-DD`); defaults to 7 days ahead.
    #[serde(default)]
    pub until: Option<String>,
}
