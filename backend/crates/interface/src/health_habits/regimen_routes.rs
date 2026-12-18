//! `/api/v1/health/regimens*` and `/api/v1/health/labs/*` handlers
//! (TASK-304A; Doc 03 §3.4, Doc 07 §3.1).

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::health_habits::ports::{
    NewLabResult, NewRegimen, NewRegimenLog, UpdateLabResult, UpdateRegimen,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::{
    FoodRule, RegimenLogStatus, RegimenType, TimingAnchor, EDUCATIONAL_DISCLAIMER,
};
use rust_decimal::Decimal;
use std::fmt::Write as _;
use std::str::FromStr;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::health_habits::dto::Language;
use crate::health_habits::error::{health_problem, health_unavailable};
use crate::health_habits::regimen_dto::{
    CreateLabResultRequest, CreateRegimenRequest, DayStackResponse, LabListQuery, LabResultDto,
    LabSummaryBiomarkerDto, LabSummaryPatientDto, LabSummaryQuery, LabSummaryResponse,
    ListLabResultsResponse, LogDoseRequest, LogDoseResponse, RamadanModeRequest,
    RamadanModeResponse, RegimenDto, RegimenListQuery, RegimenLogDto, RegimenMutationResponse,
    RestockRequest, StackDateQuery, UpdateLabResultRequest, UpdateRegimenRequest,
};
use crate::AppState;

/// Builds the medication/lab sub-router merged into the health routes.
pub fn regimen_routes() -> Router<AppState> {
    Router::new()
        .route("/health/regimens", get(list_regimens).post(create_regimen))
        .route("/health/regimens/stack", get(day_stack))
        .route("/health/regimens/logs", get(list_logs))
        .route("/health/regimens/ramadan-mode", post(ramadan_mode))
        .route(
            "/health/regimens/{regimen_id}",
            get(get_regimen)
                .patch(update_regimen)
                .delete(delete_regimen),
        )
        .route("/health/regimens/{regimen_id}/logs", post(log_dose))
        .route(
            "/health/regimens/{regimen_id}/logs/{log_id}",
            axum::routing::delete(delete_log),
        )
        .route("/health/regimens/{regimen_id}/restock", post(restock))
        .route(
            "/health/labs/results",
            get(list_lab_results).post(create_lab_result),
        )
        .route(
            "/health/labs/results/{lab_id}",
            get(get_lab_result)
                .patch(update_lab_result)
                .delete(delete_lab_result),
        )
        .route("/health/labs/summary", get(lab_summary))
}

#[allow(clippy::option_option)] // PATCH tri-state: absent, clear, set
fn parse_optional_decimal_change(
    field: &str,
    raw: Option<String>,
) -> Result<Option<Option<Decimal>>, HealthError> {
    match raw {
        None => Ok(None),
        Some(value) if value.trim().is_empty() => Ok(Some(None)),
        Some(value) => parse_decimal(field, Some(value)).map(Some),
    }
}

#[allow(clippy::option_option)] // PATCH tri-state: absent, clear, set
fn parse_optional_text_change(raw: Option<String>) -> Option<Option<String>> {
    raw.map(|value| {
        let trimmed = value.trim();
        (!trimmed.is_empty()).then(|| trimmed.to_owned())
    })
}

fn parse_regimen_id(raw: &str) -> Result<Uuid, HealthError> {
    Uuid::parse_str(raw.trim())
        .map_err(|_| HealthError::Validation("regimen id must be a UUID".to_owned()))
}

fn parse_decimal(field: &str, raw: Option<String>) -> Result<Option<Decimal>, HealthError> {
    match raw {
        None => Ok(None),
        Some(value) if value.trim().is_empty() => Ok(None),
        Some(value) => Decimal::from_str(value.trim().replace(',', "").as_str())
            .map(Some)
            .map_err(|_| HealthError::Validation(format!("{field} must be a decimal string"))),
    }
}

fn parse_instant(field: &str, raw: &str) -> Result<DateTime<Utc>, HealthError> {
    DateTime::parse_from_rfc3339(raw.trim())
        .map(|instant| instant.with_timezone(&Utc))
        .map_err(|_| HealthError::Validation(format!("{field} must be an ISO-8601 instant")))
}

fn parse_date(field: &str, raw: &str) -> Result<NaiveDate, HealthError> {
    NaiveDate::parse_from_str(raw.trim(), "%Y-%m-%d")
        .map_err(|_| HealthError::Validation(format!("{field} must be an ISO date (YYYY-MM-DD)")))
}

fn parse_regimen_type(raw: &str) -> Result<RegimenType, HealthError> {
    RegimenType::parse(raw).ok_or_else(|| {
        HealthError::Validation(format!(
            "unknown regimen_type: {raw} (accepted: {})",
            RegimenType::ALL
                .iter()
                .map(|variant| variant.as_str())
                .collect::<Vec<_>>()
                .join(", ")
        ))
    })
}

fn parse_timing_anchor(raw: &str) -> Result<TimingAnchor, HealthError> {
    TimingAnchor::parse(raw).ok_or_else(|| {
        HealthError::Validation(format!(
            "unknown timing_anchor: {raw} (accepted: {})",
            TimingAnchor::ALL
                .iter()
                .map(|variant| variant.as_str())
                .collect::<Vec<_>>()
                .join(", ")
        ))
    })
}

fn parse_food_rule(raw: &str) -> Result<FoodRule, HealthError> {
    FoodRule::parse(raw).ok_or_else(|| {
        HealthError::Validation(format!(
            "unknown food_rule: {raw} (accepted: {})",
            FoodRule::ALL
                .iter()
                .map(|variant| variant.as_str())
                .collect::<Vec<_>>()
                .join(", ")
        ))
    })
}

fn parse_optional_anchor(raw: Option<String>) -> Result<Option<TimingAnchor>, HealthError> {
    match raw {
        None => Ok(None),
        Some(value) if value.trim().is_empty() => Ok(None),
        Some(value) => parse_timing_anchor(&value).map(Some),
    }
}

fn parse_optional_food_rule(raw: Option<String>) -> Result<Option<FoodRule>, HealthError> {
    match raw {
        None => Ok(None),
        Some(value) if value.trim().is_empty() => Ok(None),
        Some(value) => parse_food_rule(&value).map(Some),
    }
}

/// `POST /api/v1/health/regimens`: create one regimen and run the
/// deterministic interaction guard (Doc 03 §3.4-10; fixture #34).
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "create_health_regimen",
    path = "/api/v1/health/regimens",
    security(("bearer" = [])),
    request_body = CreateRegimenRequest,
    responses(
        (status = 201, body = RegimenMutationResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_regimen(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateRegimenRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let parsed = (|| -> Result<NewRegimen, HealthError> {
        Ok(NewRegimen {
            name: body.name,
            regimen_type: parse_regimen_type(&body.regimen_type)?,
            active_ingredients: body.active_ingredients.unwrap_or_default(),
            dosage_amount: parse_decimal("dosage_amount", body.dosage_amount)?,
            dosage_unit: body.dosage_unit,
            timing_anchor: parse_optional_anchor(body.timing_anchor)?,
            food_rule: parse_optional_food_rule(body.food_rule)?,
            fasted_buffer_min: body.fasted_buffer_min,
            brand_consistency_required: body.brand_consistency_required.unwrap_or(false),
            pills_remaining: body.pills_remaining,
            pack_size: body.pack_size,
            refill_threshold_days: body.refill_threshold_days,
            estimated_pack_cost_egp: parse_decimal(
                "estimated_pack_cost_egp",
                body.estimated_pack_cost_egp,
            )?,
            primary_category_id: body.primary_category_id,
            active: body.active.unwrap_or(true),
        })
    })();
    let new = match parsed {
        Ok(new) => new,
        Err(error) => return health_problem(&error, instance),
    };
    match service.create_regimen(user.user_id, new).await {
        Ok(result) => (
            StatusCode::CREATED,
            Json(RegimenMutationResponse::from(result)),
        )
            .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/regimens`: this user's regimens.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "list_health_regimens",
    path = "/api/v1/health/regimens",
    security(("bearer" = [])),
    params(RegimenListQuery),
    responses(
        (status = 200, body = Vec<RegimenDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_regimens(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<RegimenListQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let active_only = query.active.unwrap_or(false);
    match service.list_regimens(user.user_id, active_only).await {
        Ok(regimens) => {
            Json(regimens.iter().map(RegimenDto::from).collect::<Vec<_>>()).into_response()
        }
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/regimens/{regimen_id}`: one regimen.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_health_regimen",
    path = "/api/v1/health/regimens/{regimen_id}",
    security(("bearer" = [])),
    params(("regimen_id" = String, Path, description = "Regimen UUID")),
    responses(
        (status = 200, body = RegimenDto),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_regimen(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(regimen_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let regimen_id = match parse_regimen_id(&regimen_id) {
        Ok(id) => id,
        Err(error) => return health_problem(&error, instance),
    };
    match service.get_regimen(user.user_id, regimen_id).await {
        Ok(regimen) => Json(RegimenDto::from(&regimen)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `PATCH /api/v1/health/regimens/{regimen_id}`: partial update and re-run
/// the interaction guard.
#[utoipa::path(
    patch,
    tag = "Health",
    operation_id = "update_health_regimen",
    path = "/api/v1/health/regimens/{regimen_id}",
    security(("bearer" = [])),
    request_body = UpdateRegimenRequest,
    params(("regimen_id" = String, Path, description = "Regimen UUID")),
    responses(
        (status = 200, body = RegimenMutationResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_regimen(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(regimen_id): Path<String>,
    ApiJson(body): ApiJson<UpdateRegimenRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let regimen_id = match parse_regimen_id(&regimen_id) {
        Ok(id) => id,
        Err(error) => return health_problem(&error, instance),
    };
    let parsed = (|| -> Result<UpdateRegimen, HealthError> {
        let timing_anchor = match body.timing_anchor {
            None => None,
            Some(value) if value.trim().is_empty() => Some(None),
            Some(value) => Some(Some(parse_timing_anchor(&value)?)),
        };
        let food_rule = match body.food_rule {
            None => None,
            Some(value) if value.trim().is_empty() => Some(None),
            Some(value) => Some(Some(parse_food_rule(&value)?)),
        };
        let dosage_amount = match body.dosage_amount {
            None => None,
            Some(value) if value.trim().is_empty() => Some(None),
            Some(value) => Some(parse_decimal("dosage_amount", Some(value))?),
        };
        let estimated_pack_cost_egp = match body.estimated_pack_cost_egp {
            None => None,
            Some(value) if value.trim().is_empty() => Some(None),
            Some(value) => Some(parse_decimal("estimated_pack_cost_egp", Some(value))?),
        };
        let dosage_unit = body.dosage_unit.map(|value| {
            let trimmed = value.trim();
            (!trimmed.is_empty()).then(|| trimmed.to_owned())
        });
        let fasted_buffer_min =
            body.fasted_buffer_min
                .map(|value| if value == 0 { None } else { Some(value) });
        Ok(UpdateRegimen {
            name: body.name,
            regimen_type: body
                .regimen_type
                .as_deref()
                .map(parse_regimen_type)
                .transpose()?,
            active_ingredients: body.active_ingredients,
            dosage_amount,
            dosage_unit,
            timing_anchor,
            food_rule,
            fasted_buffer_min,
            brand_consistency_required: body.brand_consistency_required,
            pills_remaining: body.pills_remaining.map(Some),
            pack_size: body.pack_size.map(Some),
            refill_threshold_days: body.refill_threshold_days.map(Some),
            estimated_pack_cost_egp,
            primary_category_id: body.primary_category_id.map(Some),
            active: body.active,
        })
    })();
    let changes = match parsed {
        Ok(changes) => changes,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .update_regimen(user.user_id, regimen_id, &changes)
        .await
    {
        Ok(result) => Json(RegimenMutationResponse::from(result)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `DELETE /api/v1/health/regimens/{regimen_id}`: deactivate one regimen.
#[utoipa::path(
    delete,
    tag = "Health",
    operation_id = "delete_health_regimen",
    path = "/api/v1/health/regimens/{regimen_id}",
    security(("bearer" = [])),
    params(("regimen_id" = String, Path, description = "Regimen UUID")),
    responses(
        (status = 204, description = "Deactivated"),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_regimen(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(regimen_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let regimen_id = match parse_regimen_id(&regimen_id) {
        Ok(id) => id,
        Err(error) => return health_problem(&error, instance),
    };
    match service.delete_regimen(user.user_id, regimen_id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/health/regimens/{regimen_id}/logs`: idempotent dose log
/// with stock decrement, fasted buffer target and late-dose ripple shift
/// (fixtures #33, #35, #36).
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "log_health_regimen_dose",
    path = "/api/v1/health/regimens/{regimen_id}/logs",
    security(("bearer" = [])),
    request_body = LogDoseRequest,
    params(("regimen_id" = String, Path, description = "Regimen UUID")),
    responses(
        (status = 200, body = LogDoseResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn log_dose(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(regimen_id): Path<String>,
    ApiJson(body): ApiJson<LogDoseRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let regimen_id = match parse_regimen_id(&regimen_id) {
        Ok(id) => id,
        Err(error) => return health_problem(&error, instance),
    };
    let parsed = (|| -> Result<NewRegimenLog, HealthError> {
        let scheduled_for = parse_instant("scheduled_for", &body.scheduled_for)?;
        let taken_at = body
            .taken_at
            .as_deref()
            .map(|raw| parse_instant("taken_at", raw))
            .transpose()?;
        let status = match body.action.trim().to_ascii_lowercase().as_str() {
            "taken" => RegimenLogStatus::Taken,
            "skipped" => RegimenLogStatus::Skipped,
            other => {
                return Err(HealthError::Validation(format!(
                    "unknown action: {other} (accepted: taken, skipped)"
                )));
            }
        };
        Ok(NewRegimenLog {
            regimen_id,
            scheduled_for,
            taken_at,
            status,
            shifted_by_conflict: false,
            notes: body.notes,
            client_event_id: body.client_event_id,
        })
    })();
    let log = match parsed {
        Ok(log) => log,
        Err(error) => return health_problem(&error, instance),
    };
    match service.log_dose(user.user_id, regimen_id, log).await {
        Ok(result) => Json(LogDoseResponse::from(result)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/regimens/logs?date=`: this user's logs for one day.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "list_health_regimen_logs",
    path = "/api/v1/health/regimens/logs",
    security(("bearer" = [])),
    params(StackDateQuery),
    responses(
        (status = 200, body = Vec<RegimenLogDto>),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_logs(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<StackDateQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let date = match query.date.as_deref() {
        Some(raw) => match parse_date("date", raw) {
            Ok(date) => date,
            Err(error) => return health_problem(&error, instance),
        },
        None => Utc::now().date_naive(),
    };
    match service.list_logs(user.user_id, date).await {
        Ok(logs) => Json(logs.iter().map(RegimenLogDto::from).collect::<Vec<_>>()).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/regimens/stack?date=`: deterministic daily stack,
/// conflicts, proposals, ripple shifts and buffer countdown data.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_health_regimen_stack",
    path = "/api/v1/health/regimens/stack",
    security(("bearer" = [])),
    params(StackDateQuery),
    responses(
        (status = 200, body = DayStackResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn day_stack(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<StackDateQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let date = match query.date.as_deref() {
        Some(raw) => match parse_date("date", raw) {
            Ok(date) => date,
            Err(error) => return health_problem(&error, instance),
        },
        None => Utc::now().date_naive(),
    };
    match service.day_stack(user.user_id, date).await {
        Ok(stack) => Json(DayStackResponse::from(stack)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/health/regimens/{regimen_id}/restock`: 1-tap pharmacy
/// restock (fixture #36).
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "restock_health_regimen",
    path = "/api/v1/health/regimens/{regimen_id}/restock",
    security(("bearer" = [])),
    request_body = RestockRequest,
    params(("regimen_id" = String, Path, description = "Regimen UUID")),
    responses(
        (status = 200, body = RegimenDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn restock(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(regimen_id): Path<String>,
    ApiJson(body): ApiJson<RestockRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let regimen_id = match parse_regimen_id(&regimen_id) {
        Ok(id) => id,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .restock(user.user_id, regimen_id, body.pills_added)
        .await
    {
        Ok(regimen) => Json(RegimenDto::from(&regimen)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/health/regimens/ramadan-mode`: preview or apply the Ramadan
/// fasting timing template (Doc 03 §3.4-12).
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "apply_ramadan_regimen_mode",
    path = "/api/v1/health/regimens/ramadan-mode",
    security(("bearer" = [])),
    request_body = RamadanModeRequest,
    responses(
        (status = 200, body = RamadanModeResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn ramadan_mode(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<RamadanModeRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let date = match parse_date("date", &body.date) {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .ramadan_mode(user.user_id, date, body.apply.unwrap_or(false))
        .await
    {
        Ok(result) => Json(RamadanModeResponse::from(result)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/health/labs/results`: store one lab biomarker result.
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "create_lab_result",
    path = "/api/v1/health/labs/results",
    security(("bearer" = [])),
    request_body = CreateLabResultRequest,
    responses(
        (status = 201, body = LabResultDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_lab_result(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateLabResultRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let parsed = (|| -> Result<NewLabResult, HealthError> {
        Ok(NewLabResult {
            panel_name: body.panel_name,
            biomarker_key: body.biomarker_key,
            value: parse_decimal("value", body.value)?,
            unit: body.unit,
            ref_low: parse_decimal("ref_low", body.ref_low)?,
            ref_high: parse_decimal("ref_high", body.ref_high)?,
            tested_at: body
                .tested_at
                .as_deref()
                .map(|raw| parse_instant("tested_at", raw))
                .transpose()?,
            next_due_date: body
                .next_due_date
                .as_deref()
                .map(|raw| parse_date("next_due_date", raw))
                .transpose()?,
            notes: body.notes,
        })
    })();
    let new = match parsed {
        Ok(new) => new,
        Err(error) => return health_problem(&error, instance),
    };
    match service.create_lab_result(user.user_id, new).await {
        Ok(result) => (StatusCode::CREATED, Json(LabResultDto::from(&result))).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/labs/results`: list lab results with optional
/// biomarker/panel filters.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "list_lab_results",
    path = "/api/v1/health/labs/results",
    security(("bearer" = [])),
    params(LabListQuery),
    responses(
        (status = 200, body = ListLabResultsResponse),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_lab_results(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<LabListQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    match service
        .list_lab_results(
            user.user_id,
            query.biomarker.as_deref(),
            query.panel.as_deref(),
        )
        .await
    {
        Ok(results) => Json(ListLabResultsResponse {
            results: results.iter().map(LabResultDto::from).collect(),
        })
        .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/labs/summary`: doctor-ready Markdown summary.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_lab_summary",
    path = "/api/v1/health/labs/summary",
    security(("bearer" = [])),
    params(LabSummaryQuery),
    responses(
        (status = 200, body = LabSummaryResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn lab_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    Query(query): Query<LabSummaryQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let format = match query.format.as_deref().map_or("markdown", str::trim) {
        "" | "markdown" | "md" => "markdown",
        "json" => "json",
        other => {
            return health_problem(
                &HealthError::Validation(format!(
                    "unknown format: {other} (accepted: markdown, json)"
                )),
                instance,
            );
        }
    };
    let header_lang = headers
        .get("accept-language")
        .and_then(|value| value.to_str().ok());
    let lang = Language::parse(query.lang.as_deref().or(header_lang));
    match service.list_lab_results(user.user_id, None, None).await {
        Ok(results) => {
            let (markdown, disclaimer, patient) = render_lab_summary(user.user_id, &results, lang);
            Json(LabSummaryResponse {
                format: format.to_owned(),
                lang: if lang == Language::Ar { "ar" } else { "en" }.to_owned(),
                markdown,
                disclaimer,
                patient,
                biomarkers: results.iter().map(summary_biomarker).collect(),
            })
            .into_response()
        }
        Err(error) => health_problem(&error, instance),
    }
}

const ARABIC_DISCLAIMER: &str =
    "هذا الملخص لأغراض تعليمية فقط ولا يُعد نصيحة طبية؛ راجع الطبيب دائمًا قبل أي تغيير في الجرعات.";

fn summary_biomarker(result: &lifeos_domain::health_habits::LabResult) -> LabSummaryBiomarkerDto {
    let dto = LabResultDto::from(result);
    LabSummaryBiomarkerDto {
        biomarker_key: dto.biomarker_key,
        panel_name: dto.panel_name,
        value: dto.value,
        unit: dto.unit,
        ref_low: dto.ref_low,
        ref_high: dto.ref_high,
        tested_at: dto.tested_at,
        next_due_date: dto.next_due_date,
        notes: dto.notes,
    }
}

#[allow(clippy::too_many_lines)]
fn render_lab_summary(
    user_id: Uuid,
    results: &[lifeos_domain::health_habits::LabResult],
    lang: Language,
) -> (String, String, LabSummaryPatientDto) {
    let disclaimer = if lang == Language::Ar {
        ARABIC_DISCLAIMER.to_owned()
    } else {
        EDUCATIONAL_DISCLAIMER.to_owned()
    };
    let mut out = String::new();
    if lang == Language::Ar {
        out.push_str("# ملخص نتائج التحاليل — نسخة للطبيب\n\n");
        if results.is_empty() {
            out.push_str("لا توجد نتائج تحاليل مسجلة بعد.\n\n");
        } else {
            out.push_str(
                "| المؤشر | اللوحة | القيمة | الوحدة | المرجع | تاريخ التحليل | الفحص القادم |\n",
            );
            out.push_str("| --- | --- | --- | --- | --- | --- | --- |\n");
            for result in results {
                let value = result
                    .value
                    .map_or_else(|| "—".to_owned(), |value| value.normalize().to_string());
                let reference = match (result.ref_low, result.ref_high) {
                    (Some(low), Some(high)) => {
                        format!("{} – {}", low.normalize(), high.normalize())
                    }
                    (Some(low), None) => format!(">= {}", low.normalize()),
                    (None, Some(high)) => format!("<= {}", high.normalize()),
                    (None, None) => "—".to_owned(),
                };
                let tested = result.tested_at.map_or_else(
                    || "—".to_owned(),
                    |instant| instant.date_naive().to_string(),
                );
                let due = result
                    .next_due_date
                    .map_or_else(|| "—".to_owned(), |date| date.to_string());
                let _ = writeln!(
                    out,
                    "| {} | {} | {} | {} | {} | {} | {} |",
                    result.biomarker_key.replace('|', "\\|"),
                    result
                        .panel_name
                        .as_deref()
                        .unwrap_or("—")
                        .replace('|', "\\|"),
                    value,
                    result.unit.as_deref().unwrap_or("—").replace('|', "\\|"),
                    reference,
                    tested,
                    due,
                );
            }
            out.push('\n');
            for result in results.iter().filter(|result| result.notes.is_some()) {
                let note = result
                    .notes
                    .as_deref()
                    .unwrap_or_default()
                    .replace(['\n', '\r'], " ");
                let _ = writeln!(
                    out,
                    "- **{}**: {note}",
                    result.biomarker_key.replace('|', "\\|")
                );
            }
            out.push('\n');
        }
    } else {
        out.push_str("# Lab Results — Doctor Summary\n\n");
        if results.is_empty() {
            out.push_str("No lab results recorded yet.\n\n");
        } else {
            out.push_str("| Biomarker | Panel | Value | Unit | Reference | Tested | Next due |\n");
            out.push_str("| --- | --- | --- | --- | --- | --- | --- |\n");
            for result in results {
                let value = result
                    .value
                    .map_or_else(|| "—".to_owned(), |value| value.normalize().to_string());
                let reference = match (result.ref_low, result.ref_high) {
                    (Some(low), Some(high)) => {
                        format!("{} – {}", low.normalize(), high.normalize())
                    }
                    (Some(low), None) => format!(">= {}", low.normalize()),
                    (None, Some(high)) => format!("<= {}", high.normalize()),
                    (None, None) => "—".to_owned(),
                };
                let tested = result.tested_at.map_or_else(
                    || "—".to_owned(),
                    |instant| instant.date_naive().to_string(),
                );
                let due = result
                    .next_due_date
                    .map_or_else(|| "—".to_owned(), |date| date.to_string());
                let _ = writeln!(
                    out,
                    "| {} | {} | {} | {} | {} | {} | {} |",
                    result.biomarker_key.replace('|', "\\|"),
                    result
                        .panel_name
                        .as_deref()
                        .unwrap_or("—")
                        .replace('|', "\\|"),
                    value,
                    result.unit.as_deref().unwrap_or("—").replace('|', "\\|"),
                    reference,
                    tested,
                    due,
                );
            }
            out.push('\n');
            for result in results.iter().filter(|result| result.notes.is_some()) {
                let note = result
                    .notes
                    .as_deref()
                    .unwrap_or_default()
                    .replace(['\n', '\r'], " ");
                let _ = writeln!(
                    out,
                    "- **{}**: {note}",
                    result.biomarker_key.replace('|', "\\|")
                );
            }
            out.push('\n');
        }
    }
    let _ = writeln!(out, "> {disclaimer}");
    (
        out,
        disclaimer,
        LabSummaryPatientDto {
            user_id,
            name: None,
        },
    )
}

/// `DELETE /api/v1/health/regimens/{regimen_id}/logs/{log_id}`: adherence
/// correction; tenancy-safe 404.
#[utoipa::path(
    delete,
    tag = "Health",
    operation_id = "delete_health_regimen_log",
    path = "/api/v1/health/regimens/{regimen_id}/logs/{log_id}",
    security(("bearer" = [])),
    params(
        ("regimen_id" = String, Path, description = "Regimen UUID"),
        ("log_id" = String, Path, description = "Regimen log UUID")
    ),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_log(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path((regimen_id, log_id)): Path<(String, String)>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let regimen_id = match parse_regimen_id(&regimen_id) {
        Ok(id) => id,
        Err(error) => return health_problem(&error, instance),
    };
    let Ok(log_id) = Uuid::parse_str(log_id.trim()) else {
        return health_problem(
            &HealthError::Validation("log id must be a UUID".to_owned()),
            instance,
        );
    };
    match service.delete_log(user.user_id, regimen_id, log_id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/labs/results/{lab_id}`: one lab result.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_lab_result",
    path = "/api/v1/health/labs/results/{lab_id}",
    security(("bearer" = [])),
    params(("lab_id" = String, Path, description = "Lab result UUID")),
    responses(
        (status = 200, body = LabResultDto),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_lab_result(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(lab_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let Ok(lab_id) = Uuid::parse_str(lab_id.trim()) else {
        return health_problem(
            &HealthError::Validation("lab id must be a UUID".to_owned()),
            instance,
        );
    };
    match service.get_lab_result(user.user_id, lab_id).await {
        Ok(result) => Json(LabResultDto::from(&result)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `PATCH /api/v1/health/labs/results/{lab_id}`: partial lab-result update.
#[utoipa::path(
    patch,
    tag = "Health",
    operation_id = "update_lab_result",
    path = "/api/v1/health/labs/results/{lab_id}",
    security(("bearer" = [])),
    request_body = UpdateLabResultRequest,
    params(("lab_id" = String, Path, description = "Lab result UUID")),
    responses(
        (status = 200, body = LabResultDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_lab_result(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(lab_id): Path<String>,
    ApiJson(body): ApiJson<UpdateLabResultRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let Ok(lab_id) = Uuid::parse_str(lab_id.trim()) else {
        return health_problem(
            &HealthError::Validation("lab id must be a UUID".to_owned()),
            instance,
        );
    };
    let parsed = (|| -> Result<UpdateLabResult, HealthError> {
        let tested_at = match body.tested_at {
            None => None,
            Some(value) if value.trim().is_empty() => Some(None),
            Some(value) => Some(Some(parse_instant("tested_at", &value)?)),
        };
        let next_due_date = match body.next_due_date {
            None => None,
            Some(value) if value.trim().is_empty() => Some(None),
            Some(value) => Some(Some(parse_date("next_due_date", &value)?)),
        };
        Ok(UpdateLabResult {
            panel_name: parse_optional_text_change(body.panel_name),
            biomarker_key: body.biomarker_key,
            value: parse_optional_decimal_change("value", body.value)?,
            unit: parse_optional_text_change(body.unit),
            ref_low: parse_optional_decimal_change("ref_low", body.ref_low)?,
            ref_high: parse_optional_decimal_change("ref_high", body.ref_high)?,
            tested_at,
            next_due_date,
            notes: parse_optional_text_change(body.notes),
        })
    })();
    let changes = match parsed {
        Ok(changes) => changes,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .update_lab_result(user.user_id, lab_id, &changes)
        .await
    {
        Ok(result) => Json(LabResultDto::from(&result)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `DELETE /api/v1/health/labs/results/{lab_id}`: delete one lab result.
#[utoipa::path(
    delete,
    tag = "Health",
    operation_id = "delete_lab_result",
    path = "/api/v1/health/labs/results/{lab_id}",
    security(("bearer" = [])),
    params(("lab_id" = String, Path, description = "Lab result UUID")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_lab_result(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(lab_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.regimens() else {
        return health_unavailable(instance);
    };
    let Ok(lab_id) = Uuid::parse_str(lab_id.trim()) else {
        return health_problem(
            &HealthError::Validation("lab id must be a UUID".to_owned()),
            instance,
        );
    };
    match service.delete_lab_result(user.user_id, lab_id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => health_problem(&error, instance),
    }
}
