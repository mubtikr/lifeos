//! `/api/v1/integrations/biometrics/*` and `/api/v1/health/conditions*`
//! handlers (TASK-301; Doc 07 §3.1).

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;
use chrono::{NaiveDate, Utc};
use lifeos_application::health_habits::ports::{
    NewBiometricSample, NewHabitLog, NewHealthCondition, UpdateHabit, UpdateHealthCondition,
};
use lifeos_application::health_habits::{HealthError, NewHabitInput};
use lifeos_domain::health_habits::{HabitLogStatus, MetricType};
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::health_habits::dto::{
    ArchiveHabitRequest, BiometricPointDto, BiometricSeriesQuery, BiometricSeriesResponse,
    ComputeReadinessRequest, ConditionDto, ConditionSchemaOptionDto, ConditionsSchemaResponse,
    ContraindicationDto, CreateConditionRequest, CreateHabitRequest, CreateIngestTokenRequest,
    HabitAsOfQuery, HabitDto, HabitHistoryDayDto, HabitHistoryResponse, HabitListQuery,
    HealthAlertDto, HealthTodayResponse, IngestRequest, IngestResponse, IngestTokenResponse,
    Language, LogHabitRequest, ReadinessDateQuery, ReadinessResponse, RevokeIngestTokenResponse,
    SubjectiveReadinessRequest, TodayActionDto, UpdateConditionRequest, UpdateHabitRequest,
    WearablesStatusResponse,
};
use crate::health_habits::error::{
    device_id_required, health_problem, health_unavailable, idempotency_key_required,
};
use crate::health_habits::regimen_dto::LabResultDto;
use crate::AppState;

/// Builds the `/api/v1` health sub-router.
pub fn health_habits_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/integrations/biometrics/ingest", post(ingest_biometrics))
        .route(
            "/health/conditions",
            get(list_conditions).post(create_condition),
        )
        .route(
            "/health/conditions/contraindications",
            get(contraindications),
        )
        .route(
            "/health/conditions/{condition_id}",
            get(get_condition)
                .patch(update_condition)
                .delete(delete_condition),
        )
        .route("/health/conditions/schema", get(conditions_schema))
        .route("/health/readiness", get(get_readiness))
        .route(
            "/health/readiness/subjective",
            axum::routing::put(set_subjective),
        )
        .route("/health/readiness/compute", post(compute_readiness))
        .route("/health/wearables/status", get(wearables_status))
        .route(
            "/health/wearables/ingest-token",
            post(create_ingest_token).delete(revoke_ingest_token),
        )
        .route("/health/biometrics/series", get(biometric_series))
        .route("/health/reminders", get(get_reminders).put(put_reminders))
        .route("/health/today", get(health_today))
        .route("/habits", get(list_habits).post(create_habit))
        .route(
            "/habits/{habit_id}",
            get(get_habit).patch(update_habit).delete(delete_habit),
        )
        .route("/habits/{habit_id}/logs", post(log_habit))
        .route(
            "/habits/{habit_id}/logs/{date}",
            axum::routing::delete(delete_habit_log),
        )
        .route("/habits/{habit_id}/history", get(habit_history))
        .route(
            "/habits/{habit_id}/archive",
            post(archive_habit).patch(archive_habit),
        )
        .route("/habits/{habit_id}/activate", post(activate_habit))
        .merge(crate::health_habits::regimen_routes::regimen_routes())
}

fn header_is_present(headers: &HeaderMap, name: &str) -> bool {
    headers
        .get(name)
        .and_then(|value| value.to_str().ok())
        .is_some_and(|value| !value.trim().is_empty())
}

fn parse_condition_id(raw: &str) -> Result<Uuid, HealthError> {
    Uuid::parse_str(raw.trim())
        .map_err(|_| HealthError::Validation("condition id must be a UUID".to_owned()))
}

/// `POST /api/v1/integrations/biometrics/ingest`: idempotent batch ingest
/// (AC1). Emits `biometric.synced` once per batch that persists rows.
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "ingest_biometrics",
    path = "/api/v1/integrations/biometrics/ingest",
    security(("bearer" = [])),
    request_body = IngestRequest,
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 06 §2.3-5)"),
        ("X-Device-Id" = String, Header, description = "Mandatory originating device UUID (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 200, body = IngestResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn ingest_biometrics(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<IngestRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(health) = state.health_habits() else {
        return health_unavailable(instance);
    };
    if !header_is_present(&headers, "idempotency-key") {
        return idempotency_key_required(instance);
    }
    let device_ok = headers
        .get("x-device-id")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| Uuid::parse_str(value.trim()).ok())
        .is_some();
    if !device_ok {
        return device_id_required(instance);
    }

    let mut samples = Vec::with_capacity(body.samples.len());
    for sample in body.samples {
        let Some(metric_type) = MetricType::parse(&sample.metric_type) else {
            return health_problem(
                &HealthError::Validation(format!(
                    "unknown metric_type: {} (accepted: {})",
                    sample.metric_type,
                    MetricType::ALL
                        .iter()
                        .map(|metric| metric.as_str())
                        .collect::<Vec<_>>()
                        .join(", ")
                )),
                instance,
            );
        };
        let Some(recorded_at) = chrono::DateTime::parse_from_rfc3339(sample.recorded_at.trim())
            .map(|instant| instant.with_timezone(&chrono::Utc))
            .ok()
        else {
            return health_problem(
                &HealthError::Validation("recorded_at must be an ISO-8601 instant".to_owned()),
                instance,
            );
        };
        let unit = sample
            .unit
            .unwrap_or_else(|| metric_type.canonical_unit().to_owned());
        samples.push(NewBiometricSample {
            client_event_id: sample.client_event_id.trim().to_owned(),
            recorded_at,
            metric_type,
            value: sample.value,
            unit: unit.trim().to_owned(),
            source: sample.source,
        });
    }

    match health.ingest(user.user_id, samples).await {
        Ok(outcome) => Json(IngestResponse {
            persisted: outcome.persisted,
            duplicates: outcome.duplicates,
        })
        .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/conditions`: this user's conditions, newest first.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "list_health_conditions",
    path = "/api/v1/health/conditions",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<ConditionDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_conditions(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(health) = state.health_habits() else {
        return health_unavailable(instance);
    };
    match health.list_conditions(user.user_id).await {
        Ok(conditions) => Json(
            conditions
                .iter()
                .map(ConditionDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/health/conditions`: store one chronic/temporary condition.
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "create_health_condition",
    path = "/api/v1/health/conditions",
    security(("bearer" = [])),
    request_body = CreateConditionRequest,
    responses(
        (status = 201, body = ConditionDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_condition(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateConditionRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(health) = state.health_habits() else {
        return health_unavailable(instance);
    };
    let new = NewHealthCondition {
        condition_name: body.condition_name,
        category: body.category,
        severity: body.severity,
        safety_constraints: body.safety_constraints.unwrap_or_default(),
        active: body.active.unwrap_or(true),
    };
    match health.create_condition(user.user_id, &new).await {
        Ok(condition) => {
            (StatusCode::CREATED, Json(ConditionDto::from(&condition))).into_response()
        }
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/conditions/{id}`: one stored condition.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_health_condition",
    path = "/api/v1/health/conditions/{condition_id}",
    security(("bearer" = [])),
    params(("condition_id" = String, Path, description = "Condition UUID")),
    responses(
        (status = 200, body = ConditionDto),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_condition(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(condition_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(health) = state.health_habits() else {
        return health_unavailable(instance);
    };
    let condition_id = match parse_condition_id(&condition_id) {
        Ok(condition_id) => condition_id,
        Err(error) => return health_problem(&error, instance),
    };
    match health.get_condition(user.user_id, condition_id).await {
        Ok(condition) => Json(ConditionDto::from(&condition)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `PATCH /api/v1/health/conditions/{id}`: partial update.
#[utoipa::path(
    patch,
    tag = "Health",
    operation_id = "update_health_condition",
    path = "/api/v1/health/conditions/{condition_id}",
    security(("bearer" = [])),
    request_body = UpdateConditionRequest,
    params(("condition_id" = String, Path, description = "Condition UUID")),
    responses(
        (status = 200, body = ConditionDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_condition(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(condition_id): Path<String>,
    ApiJson(body): ApiJson<UpdateConditionRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(health) = state.health_habits() else {
        return health_unavailable(instance);
    };
    let condition_id = match parse_condition_id(&condition_id) {
        Ok(condition_id) => condition_id,
        Err(error) => return health_problem(&error, instance),
    };
    let changes = UpdateHealthCondition {
        condition_name: body.condition_name,
        category: body.category,
        severity: body.severity,
        safety_constraints: body.safety_constraints,
        active: body.active,
    };
    match health
        .update_condition(user.user_id, condition_id, &changes)
        .await
    {
        Ok(condition) => Json(ConditionDto::from(&condition)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `DELETE /api/v1/health/conditions/{id}`: remove one condition.
#[utoipa::path(
    delete,
    tag = "Health",
    operation_id = "delete_health_condition",
    path = "/api/v1/health/conditions/{condition_id}",
    security(("bearer" = [])),
    params(("condition_id" = String, Path, description = "Condition UUID")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_condition(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(condition_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(health) = state.health_habits() else {
        return health_unavailable(instance);
    };
    let condition_id = match parse_condition_id(&condition_id) {
        Ok(condition_id) => condition_id,
        Err(error) => return health_problem(&error, instance),
    };
    match health.delete_condition(user.user_id, condition_id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/conditions/contraindications`: structured safety rules
/// for System 2 ranking (AC2).
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "health_contraindications",
    path = "/api/v1/health/conditions/contraindications",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<ContraindicationDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn contraindications(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(health) = state.health_habits() else {
        return health_unavailable(instance);
    };
    match health.contraindications(user.user_id).await {
        Ok(rules) => Json(
            rules
                .iter()
                .map(ContraindicationDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

fn parse_habit_id(raw: &str) -> Result<Uuid, HealthError> {
    Uuid::parse_str(raw.trim())
        .map_err(|_| HealthError::Validation("habit id must be a UUID".to_owned()))
}

/// Resolves an optional ISO date query parameter against a fallback day.
fn resolve_date(
    raw: Option<&str>,
    fallback: NaiveDate,
    field: &str,
) -> Result<NaiveDate, HealthError> {
    match raw {
        None => Ok(fallback),
        Some(value) => NaiveDate::parse_from_str(value.trim(), "%Y-%m-%d").map_err(|_| {
            HealthError::Validation(format!("{field} must be an ISO date (YYYY-MM-DD)"))
        }),
    }
}

fn language_from(headers: &HeaderMap, explicit: Option<&str>) -> Language {
    let header = headers
        .get("accept-language")
        .and_then(|value| value.to_str().ok());
    Language::parse(explicit.or(header))
}

async fn habit_local_today(
    service: &lifeos_application::health_habits::HabitService,
    user_id: Uuid,
) -> Result<NaiveDate, HealthError> {
    service.local_today(user_id).await
}

/// `POST /api/v1/habits`: create a BJ Fogg tiny habit; the Capacity Cap
/// routes it to `seed` or `incubator` with unlock criteria (AC1).
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "create_habit",
    path = "/api/v1/habits",
    security(("bearer" = [])),
    request_body = CreateHabitRequest,
    responses(
        (status = 200, body = HabitDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_habit(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    Query(query): Query<HabitAsOfQuery>,
    ApiJson(body): ApiJson<CreateHabitRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, query.lang.as_deref());
    let input = NewHabitInput {
        pillar_id: body.pillar_id,
        primary_category_id: body.primary_category_id,
        title: body.title,
        anchor_event: body.anchor_event,
        seed_action: body.seed_action,
        target_action: body.target_action,
    };
    match service.create_habit(user.user_id, input, today).await {
        Ok(snapshot) => Json(HabitDto::localized(&snapshot, lang)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/habits`: every habit with fresh in-memory snapshots.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "list_habits",
    path = "/api/v1/habits",
    security(("bearer" = [])),
    params(HabitAsOfQuery),
    responses(
        (status = 200, body = Vec<HabitDto>),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_habits(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    Query(query): Query<HabitListQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let as_of = match resolve_date(query.as_of.as_deref(), today, "as_of") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let status = query
        .status
        .as_deref()
        .map(str::trim)
        .filter(|value| !value.is_empty());
    if let Some(status) = status {
        if !matches!(status, "active" | "archived") {
            return health_problem(
                &HealthError::Validation("status must be one of: active, archived".to_owned()),
                instance,
            );
        }
    }
    let include_archived = query.include_archived.unwrap_or(false) || status == Some("archived");
    let lang = language_from(&headers, query.lang.as_deref());
    match service
        .list_habits_with_archived(user.user_id, as_of, today, include_archived)
        .await
    {
        Ok(snapshots) => {
            let mapped = snapshots
                .iter()
                .filter(|snapshot| match status {
                    Some("active") => snapshot.habit.archived_at.is_none(),
                    Some("archived") => snapshot.habit.archived_at.is_some(),
                    _ => true,
                })
                .map(|snapshot| HabitDto::localized(snapshot, lang))
                .collect::<Vec<_>>();
            Json(mapped).into_response()
        }
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/habits/{habit_id}`: one habit with its fresh snapshot.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_habit",
    path = "/api/v1/habits/{habit_id}",
    security(("bearer" = [])),
    params(
        ("habit_id" = String, Path, description = "Habit UUID"),
        HabitAsOfQuery
    ),
    responses(
        (status = 200, body = HabitDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_habit(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(habit_id): Path<String>,
    headers: HeaderMap,
    Query(query): Query<HabitAsOfQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let as_of = match resolve_date(query.as_of.as_deref(), today, "as_of") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, query.lang.as_deref());
    match service
        .get_habit(user.user_id, habit_id, as_of, today)
        .await
    {
        Ok(snapshot) => Json(HabitDto::localized(&snapshot, lang)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/habits/{habit_id}/logs`: idempotent check-in; replays the
/// 21-day exponential momentum and emits `habit.missed_consecutive` (AC2).
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "log_habit",
    path = "/api/v1/habits/{habit_id}/logs",
    security(("bearer" = [])),
    request_body = LogHabitRequest,
    params(("habit_id" = String, Path, description = "Habit UUID")),
    responses(
        (status = 200, body = HabitDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn log_habit(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(habit_id): Path<String>,
    headers: HeaderMap,
    Query(query): Query<HabitAsOfQuery>,
    ApiJson(body): ApiJson<LogHabitRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, query.lang.as_deref());
    let Ok(date) = NaiveDate::parse_from_str(body.date.trim(), "%Y-%m-%d") else {
        return health_problem(
            &HealthError::Validation("date must be an ISO date (YYYY-MM-DD)".to_owned()),
            instance,
        );
    };
    let Some(status) = HabitLogStatus::parse(&body.status) else {
        return health_problem(
            &HealthError::Validation(format!(
                "unknown status: {} (accepted: done, skipped, grace)",
                body.status
            )),
            instance,
        );
    };
    let log = NewHabitLog {
        habit_id,
        date,
        status,
        client_event_id: body.client_event_id,
    };
    match service.log_habit(user.user_id, habit_id, log, today).await {
        Ok(result) => Json(HabitDto::localized(&result.snapshot, lang)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/habits/{habit_id}/activate`: move an incubated habit into
/// `seed` when a Capacity Cap slot is free; otherwise returns the unchanged
/// incubator snapshot with its unlock explanation.
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "activate_habit",
    path = "/api/v1/habits/{habit_id}/activate",
    security(("bearer" = [])),
    params(
        ("habit_id" = String, Path, description = "Habit UUID"),
        HabitAsOfQuery
    ),
    responses(
        (status = 200, body = HabitDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn activate_habit(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(habit_id): Path<String>,
    headers: HeaderMap,
    Query(query): Query<HabitAsOfQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let as_of = match resolve_date(query.as_of.as_deref(), today, "as_of") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, query.lang.as_deref());
    match service
        .activate_habit(user.user_id, habit_id, as_of, today)
        .await
    {
        Ok(snapshot) => Json(HabitDto::localized(&snapshot, lang)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/readiness`: persisted readiness for a local day.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_health_readiness",
    path = "/api/v1/health/readiness",
    security(("bearer" = [])),
    params(ReadinessDateQuery),
    responses(
        (status = 200, body = ReadinessResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_readiness(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ReadinessDateQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.readiness() else {
        return health_unavailable(instance);
    };
    let today = match service.local_today(user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let date = match resolve_date(query.date.as_deref(), today, "date") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    match service.readiness_for(user.user_id, date).await {
        Ok(Some(view)) => Json(ReadinessResponse::from(view)).into_response(),
        Ok(None) => health_problem(&HealthError::NotFound("readiness"), instance),
        Err(error) => health_problem(&error, instance),
    }
}

/// `PUT /api/v1/health/readiness/subjective`: persist the energy slider and
/// recompute readiness.
#[utoipa::path(
    put,
    tag = "Health",
    operation_id = "put_readiness_subjective",
    path = "/api/v1/health/readiness/subjective",
    security(("bearer" = [])),
    request_body = SubjectiveReadinessRequest,
    responses(
        (status = 200, body = ReadinessResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn set_subjective(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<SubjectiveReadinessRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.readiness() else {
        return health_unavailable(instance);
    };
    let today = match service.local_today(user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let date = match resolve_date(body.date.as_deref(), today, "date") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .set_subjective(user.user_id, date, body.subjective, body.sleep_hours)
        .await
    {
        Ok(view) => Json(ReadinessResponse::from(view)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/health/readiness/compute`: recompute readiness for a day.
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "compute_health_readiness",
    path = "/api/v1/health/readiness/compute",
    security(("bearer" = [])),
    request_body = ComputeReadinessRequest,
    responses(
        (status = 200, body = ReadinessResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn compute_readiness(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<ComputeReadinessRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.readiness() else {
        return health_unavailable(instance);
    };
    let today = match service.local_today(user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let date = match resolve_date(body.date.as_deref(), today, "date") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let existing = match service.readiness_for(user.user_id, date).await {
        Ok(existing) => existing,
        Err(error) => return health_problem(&error, instance),
    };
    let some_subjective = body
        .subjective
        .or_else(|| existing.as_ref().and_then(|view| view.subjective_score));
    let Some(subjective) = some_subjective else {
        return health_problem(
            &HealthError::Validation(
                "subjective energy (1-5) is required when no prior readiness exists".to_owned(),
            ),
            instance,
        );
    };
    let sleep_hours = body
        .sleep_hours
        .or_else(|| existing.as_ref().and_then(|view| view.sleep_hours));
    match service
        .set_subjective(user.user_id, date, subjective, sleep_hours)
        .await
    {
        Ok(view) => Json(ReadinessResponse::from(view)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/wearables/status`: ingest connection health.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_wearables_status",
    path = "/api/v1/health/wearables/status",
    security(("bearer" = [])),
    responses(
        (status = 200, body = WearablesStatusResponse),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn wearables_status(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.health_habits() else {
        return health_unavailable(instance);
    };
    match service.wearables_status(user.user_id).await {
        Ok(status) => Json(WearablesStatusResponse {
            timezone: status.timezone,
            connected: status.connected,
            token_prefix: status.token_prefix,
            token_label: status.token_label,
            token_created_at: status.token_created_at,
            token_last_used_at: status.token_last_used_at,
            last_sample_at: status.last_sample_at,
            sample_count: status.sample_count,
        })
        .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST /api/v1/health/wearables/ingest-token`: mint a one-time token.
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "create_wearable_ingest_token",
    path = "/api/v1/health/wearables/ingest-token",
    security(("bearer" = [])),
    request_body = CreateIngestTokenRequest,
    responses(
        (status = 201, body = IngestTokenResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_ingest_token(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateIngestTokenRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.health_habits() else {
        return health_unavailable(instance);
    };
    match service.create_ingest_token(user.user_id, body.label).await {
        Ok(minted) => (
            StatusCode::CREATED,
            Json(IngestTokenResponse {
                id: minted.record.id,
                token: minted.token,
                token_prefix: minted.record.token_prefix,
                label: minted.record.label,
                created_at: minted.record.created_at,
            }),
        )
            .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `DELETE /api/v1/health/wearables/ingest-token`: revoke active tokens.
#[utoipa::path(
    delete,
    tag = "Health",
    operation_id = "revoke_wearable_ingest_token",
    path = "/api/v1/health/wearables/ingest-token",
    security(("bearer" = [])),
    responses(
        (status = 200, body = RevokeIngestTokenResponse),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn revoke_ingest_token(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.health_habits() else {
        return health_unavailable(instance);
    };
    match service.revoke_ingest_tokens(user.user_id).await {
        Ok(revoked) => Json(RevokeIngestTokenResponse {
            revoked,
            connected: false,
        })
        .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/biometrics/series`: local-day biometric series.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_biometric_series",
    path = "/api/v1/health/biometrics/series",
    security(("bearer" = [])),
    params(BiometricSeriesQuery),
    responses(
        (status = 200, body = BiometricSeriesResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn biometric_series(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<BiometricSeriesQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.health_habits() else {
        return health_unavailable(instance);
    };
    let metric = match query.metric.as_deref().map(str::trim) {
        Some(value) if !value.is_empty() => value,
        _ => {
            return health_problem(
                &HealthError::Validation("metric is required (sleep, hrv, rhr)".to_owned()),
                instance,
            );
        }
    };
    let bucket = query.bucket.as_deref().map(str::trim).unwrap_or("day");
    if bucket != "day" && !bucket.is_empty() {
        return health_problem(
            &HealthError::Validation(format!("unknown bucket: {bucket} (accepted: day)")),
            instance,
        );
    }
    let parse_required = |raw: Option<&str>, field: &str| -> Result<NaiveDate, HealthError> {
        let Some(value) = raw.map(str::trim).filter(|value| !value.is_empty()) else {
            return Err(HealthError::Validation(format!("{field} is required")));
        };
        NaiveDate::parse_from_str(value, "%Y-%m-%d")
            .map_err(|_| HealthError::Validation(format!("{field} must be YYYY-MM-DD")))
    };
    let from = match parse_required(query.from.as_deref(), "from") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let to = match parse_required(query.to.as_deref(), "to") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .biometric_series(user.user_id, metric, from, to)
        .await
    {
        Ok(series) => Json(BiometricSeriesResponse {
            metric: series.metric,
            unit: series.unit,
            from: series.from,
            to: series.to,
            bucket: "day".to_owned(),
            timezone: series.timezone,
            points: series
                .points
                .into_iter()
                .map(|point| BiometricPointDto {
                    date: point.date,
                    value: point.value,
                })
                .collect(),
        })
        .into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/reminders`: stored reminder configuration.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_health_reminders",
    path = "/api/v1/health/reminders",
    security(("bearer" = [])),
    responses(
        (status = 200, body = serde_json::Value),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_reminders(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.health_habits() else {
        return health_unavailable(instance);
    };
    match service.get_reminders(user.user_id).await {
        Ok(config) => Json(config).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `PUT /api/v1/health/reminders`: replace the reminder configuration.
#[utoipa::path(
    put,
    tag = "Health",
    operation_id = "put_health_reminders",
    path = "/api/v1/health/reminders",
    security(("bearer" = [])),
    request_body = serde_json::Value,
    responses(
        (status = 200, body = serde_json::Value),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_reminders(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<serde_json::Value>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.health_habits() else {
        return health_unavailable(instance);
    };
    match service.put_reminders(user.user_id, &body).await {
        Ok(config) => Json(config).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/health/conditions/schema`: localized condition catalog.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_conditions_schema",
    path = "/api/v1/health/conditions/schema",
    security(("bearer" = [])),
    responses(
        (status = 200, body = ConditionsSchemaResponse),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn conditions_schema() -> Response {
    let option = |value: &str, label_en: &str, label_ar: &str| ConditionSchemaOptionDto {
        value: value.to_owned(),
        label_en: label_en.to_owned(),
        label_ar: label_ar.to_owned(),
    };
    Json(ConditionsSchemaResponse {
        categories: vec![
            option("chronic", "Chronic", "مزمن"),
            option("temporary", "Temporary", "مؤقت"),
            option("latent", "Latent", "كامن"),
            option("musculoskeletal", "Musculoskeletal", "عضلي هيكلي"),
            option("metabolic", "Metabolic", "أيضي"),
            option("cardiovascular", "Cardiovascular", "قلبي وعائي"),
            option("respiratory", "Respiratory", "تنفسي"),
            option("digestive", "Digestive", "هضمي"),
            option("neurological", "Neurological", "عصبي"),
            option("other", "Other", "أخرى"),
        ],
        severities: vec![
            option("active", "Active", "نشط"),
            option("mild", "Mild", "خفيف"),
            option("moderate", "Moderate", "متوسط"),
            option("severe", "Severe", "شديد"),
            option("resolved", "Resolved", "تم الشفاء"),
        ],
        safety_constraints: vec![
            option("avoid_ingredient", "Avoid ingredient", "تجنب مكونًا"),
            option("avoid_category", "Avoid category", "تجنب فئة"),
            option("max_intensity", "Max intensity", "أقصى شدة"),
            option(
                "require_clearance",
                "Require medical clearance",
                "يتطلب موافقة طبية",
            ),
        ],
        fields: vec![
            "condition_name".to_owned(),
            "category".to_owned(),
            "severity".to_owned(),
            "safety_constraints".to_owned(),
            "active".to_owned(),
        ],
    })
    .into_response()
}

/// `GET /api/v1/health/today`: aggregate Today screen payload.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_health_today",
    path = "/api/v1/health/today",
    security(("bearer" = [])),
    params(ReadinessDateQuery),
    responses(
        (status = 200, body = HealthTodayResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn health_today(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    Query(query): Query<ReadinessDateQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let today = if let Some(habits) = state.habits() {
        habits.local_today(user.user_id).await
    } else if let Some(readiness) = state.readiness() {
        readiness.local_today(user.user_id).await
    } else if let Some(health) = state.health_habits() {
        health.local_today(user.user_id).await
    } else {
        Ok(Utc::now().date_naive())
    };
    let today = match today {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let date = match resolve_date(query.date.as_deref(), today, "date") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, None);

    let readiness = if let Some(service) = state.readiness() {
        match service.readiness_for(user.user_id, date).await {
            Ok(view) => view,
            Err(error) => return health_problem(&error, instance),
        }
    } else {
        None
    };

    let mut actions: Vec<TodayActionDto> = Vec::new();
    let mut alerts: Vec<HealthAlertDto> = Vec::new();
    let mut labs: Vec<LabResultDto> = Vec::new();
    let mut stock_due_count = 0usize;
    if let Some(service) = state.regimens() {
        let stack = match service.day_stack(user.user_id, date).await {
            Ok(stack) => stack,
            Err(error) => return health_problem(&error, instance),
        };
        for slot in &stack.slots {
            actions.push(TodayActionDto {
                kind: "regimen".to_owned(),
                id: slot.regimen_id,
                title: slot.name.clone(),
                scheduled_for: stack
                    .ripple_shifts
                    .iter()
                    .find(|shift| shift.regimen_id == slot.regimen_id)
                    .map(|shift| shift.new_scheduled_for)
                    .or(slot.scheduled_for),
                status: slot
                    .status
                    .map_or_else(|| "pending".to_owned(), |status| status.as_str().to_owned()),
            });
        }
        for warning in &stack.conflicts {
            alerts.push(HealthAlertDto {
                code: "regimen_absorption_conflict".to_owned(),
                severity: "warning".to_owned(),
                params: serde_json::json!({
                    "warning_code": warning.code,
                    "fasted_regimen_id": warning.fasted_regimen_id,
                    "conflicting_regimen_id": warning.conflicting_regimen_id,
                    "conflicting_ingredients": warning.conflicting_ingredients,
                    "required_gap_minutes": warning.required_gap_minutes,
                    "safe_from": warning.safe_from.to_rfc3339(),
                }),
            });
        }
        let regimens_list = match service.list_regimens(user.user_id, true).await {
            Ok(list) => list,
            Err(error) => return health_problem(&error, instance),
        };
        stock_due_count = match service.stock_due_count(user.user_id).await {
            Ok(count) => count,
            Err(error) => return health_problem(&error, instance),
        };
        let default_threshold = 7i16;
        for regimen in &regimens_list {
            if let Some(pills) = regimen.pills_remaining {
                let threshold = regimen.refill_threshold_days.unwrap_or(default_threshold);
                if pills <= threshold {
                    alerts.push(HealthAlertDto {
                        code: "regimen_refill_due".to_owned(),
                        severity: if pills <= 0 { "critical" } else { "warning" }.to_owned(),
                        params: serde_json::json!({
                            "regimen_id": regimen.id,
                            "regimen_name": regimen.name,
                            "pills_remaining": pills,
                            "refill_threshold_days": threshold,
                        }),
                    });
                }
            }
        }
        labs = match service.list_lab_results(user.user_id, None, None).await {
            Ok(results) => {
                for result in &results {
                    if let Some(due) = result.next_due_date {
                        if due <= date {
                            alerts.push(HealthAlertDto {
                                code: "lab_due".to_owned(),
                                severity: "info".to_owned(),
                                params: serde_json::json!({
                                    "lab_id": result.id,
                                    "biomarker_key": result.biomarker_key,
                                    "next_due_date": due,
                                }),
                            });
                        }
                    }
                }
                results.iter().map(LabResultDto::from).collect()
            }
            Err(error) => return health_problem(&error, instance),
        };
    }

    let habits = if let Some(service) = state.habits() {
        match service.list_habits(user.user_id, date, today).await {
            Ok(snapshots) => snapshots
                .iter()
                .map(|snapshot| {
                    let dto = HabitDto::localized(snapshot, lang);
                    actions.push(TodayActionDto {
                        kind: "habit".to_owned(),
                        id: snapshot.habit.id,
                        title: snapshot.habit.title.clone(),
                        scheduled_for: snapshot.today.logged_at,
                        status: dto
                            .today
                            .status
                            .clone()
                            .unwrap_or_else(|| "pending".to_owned()),
                    });
                    dto
                })
                .collect(),
            Err(error) => return health_problem(&error, instance),
        }
    } else {
        Vec::new()
    };

    if let Some(view) = readiness.as_ref() {
        for anomaly in &view.anomalies {
            alerts.push(HealthAlertDto {
                code: anomaly.code.clone(),
                severity: "warning".to_owned(),
                params: anomaly.params.clone(),
            });
        }
    }
    let readiness_response = readiness.map(ReadinessResponse::from);

    Json(HealthTodayResponse {
        date,
        readiness: readiness_response,
        actions,
        habits,
        alerts,
        labs,
        stock_due_count,
    })
    .into_response()
}

/// `PATCH /api/v1/habits/{habit_id}`: partial habit update.
#[utoipa::path(
    patch,
    tag = "Health",
    operation_id = "update_habit",
    path = "/api/v1/habits/{habit_id}",
    security(("bearer" = [])),
    request_body = UpdateHabitRequest,
    params(
        ("habit_id" = String, Path, description = "Habit UUID"),
        HabitAsOfQuery
    ),
    responses(
        (status = 200, body = HabitDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
#[allow(clippy::too_many_arguments)]
pub async fn update_habit(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(habit_id): Path<String>,
    headers: HeaderMap,
    Query(query): Query<HabitAsOfQuery>,
    ApiJson(body): ApiJson<UpdateHabitRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let as_of = match resolve_date(query.as_of.as_deref(), today, "as_of") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, query.lang.as_deref());
    let changes = UpdateHabit {
        title: body.title,
        anchor_event: body.anchor_event,
        seed_action: body.seed_action,
        target_action: body.target_action,
        primary_category_id: body.primary_category_id,
        archived: body.archived,
    };
    let updated = if changes.archived.is_some() {
        service
            .update_habit(user.user_id, habit_id, &changes, as_of, today)
            .await
    } else {
        service
            .update_habit(user.user_id, habit_id, &changes, as_of, today)
            .await
    };
    match updated {
        Ok(snapshot) => Json(HabitDto::localized(&snapshot, lang)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `POST|PATCH /api/v1/habits/{habit_id}/archive`: archive or restore.
#[utoipa::path(
    post,
    tag = "Health",
    operation_id = "archive_habit",
    path = "/api/v1/habits/{habit_id}/archive",
    security(("bearer" = [])),
    request_body = ArchiveHabitRequest,
    params(
        ("habit_id" = String, Path, description = "Habit UUID"),
        HabitAsOfQuery
    ),
    responses(
        (status = 200, body = HabitDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn archive_habit(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(habit_id): Path<String>,
    headers: HeaderMap,
    Query(query): Query<HabitAsOfQuery>,
    ApiJson(body): ApiJson<ArchiveHabitRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let as_of = match resolve_date(query.as_of.as_deref(), today, "as_of") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, query.lang.as_deref());
    match service
        .set_habit_archived(user.user_id, habit_id, body.archived, as_of, today)
        .await
    {
        Ok(snapshot) => Json(HabitDto::localized(&snapshot, lang)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `DELETE /api/v1/habits/{habit_id}`: delete a habit and its logs.
#[utoipa::path(
    delete,
    tag = "Health",
    operation_id = "delete_habit",
    path = "/api/v1/habits/{habit_id}",
    security(("bearer" = [])),
    params(("habit_id" = String, Path, description = "Habit UUID")),
    responses(
        (status = 204, description = "Deleted"),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_habit(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(habit_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    match service.delete_habit(user.user_id, habit_id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `DELETE /api/v1/habits/{habit_id}/logs/{date}`: undo one day's log.
#[utoipa::path(
    delete,
    tag = "Health",
    operation_id = "delete_habit_log",
    path = "/api/v1/habits/{habit_id}/logs/{date}",
    security(("bearer" = [])),
    params(
        ("habit_id" = String, Path, description = "Habit UUID"),
        ("date" = String, Path, description = "Local ISO date (YYYY-MM-DD)")
    ),
    responses(
        (status = 200, body = HabitDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_habit_log(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path((habit_id, date)): Path<(String, String)>,
    headers: HeaderMap,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    let date = match NaiveDate::parse_from_str(date.trim(), "%Y-%m-%d") {
        Ok(date) => date,
        Err(_) => {
            return health_problem(
                &HealthError::Validation("date must be an ISO date (YYYY-MM-DD)".to_owned()),
                instance,
            );
        }
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, None);
    match service
        .delete_log(user.user_id, habit_id, date, today, today)
        .await
    {
        Ok(snapshot) => Json(HabitDto::localized(&snapshot, lang)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}

/// `GET /api/v1/habits/{habit_id}/history`: 14-day daily status window.
#[utoipa::path(
    get,
    tag = "Health",
    operation_id = "get_habit_history",
    path = "/api/v1/habits/{habit_id}/history",
    security(("bearer" = [])),
    params(
        ("habit_id" = String, Path, description = "Habit UUID"),
        HabitAsOfQuery
    ),
    responses(
        (status = 200, body = HabitHistoryResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn habit_history(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(habit_id): Path<String>,
    headers: HeaderMap,
    Query(query): Query<HabitAsOfQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let habit_id = match parse_habit_id(&habit_id) {
        Ok(habit_id) => habit_id,
        Err(error) => return health_problem(&error, instance),
    };
    let today = match habit_local_today(service, user.user_id).await {
        Ok(today) => today,
        Err(error) => return health_problem(&error, instance),
    };
    let as_of = match resolve_date(query.as_of.as_deref(), today, "as_of") {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    let lang = language_from(&headers, query.lang.as_deref());
    match service
        .habit_history(user.user_id, habit_id, as_of, today)
        .await
    {
        Ok((snapshot, history)) => {
            let mut days = Vec::new();
            let mut cursor = as_of - chrono::Duration::days(13);
            while cursor <= as_of {
                let status = history
                    .iter()
                    .find(|(date, _)| *date == cursor)
                    .map(|(_, status)| status.as_str().to_owned());
                days.push(HabitHistoryDayDto {
                    date: cursor,
                    status,
                });
                let Some(next) = cursor.succ_opt() else {
                    break;
                };
                cursor = next;
            }
            Json(HabitHistoryResponse {
                habit: HabitDto::localized(&snapshot, lang),
                from: as_of - chrono::Duration::days(13),
                to: as_of,
                days,
            })
            .into_response()
        }
        Err(error) => health_problem(&error, instance),
    }
}
