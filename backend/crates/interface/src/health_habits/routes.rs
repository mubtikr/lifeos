//! `/api/v1/integrations/biometrics/*` and `/api/v1/health/conditions*`
//! handlers (TASK-301; Doc 07 §3.1).

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;
use chrono::{NaiveDate, Utc};
use lifeos_application::health_habits::ports::{
    NewBiometricSample, NewHabitLog, NewHealthCondition, UpdateHealthCondition,
};
use lifeos_application::health_habits::{HealthError, NewHabitInput};
use lifeos_domain::health_habits::{HabitLogStatus, MetricType};
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::health_habits::dto::{
    ConditionDto, ContraindicationDto, CreateConditionRequest, CreateHabitRequest, HabitAsOfQuery,
    HabitDto, IngestRequest, IngestResponse, LogHabitRequest, UpdateConditionRequest,
};
use crate::health_habits::error::{
    device_id_required, health_problem, health_unavailable, idempotency_key_required,
};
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
        .route("/habits", get(list_habits).post(create_habit))
        .route("/habits/{habit_id}", get(get_habit))
        .route("/habits/{habit_id}/logs", post(log_habit))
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

/// Resolves the optional `as_of` query parameter (defaults to today UTC).
fn resolve_as_of(raw: Option<&str>) -> Result<NaiveDate, HealthError> {
    match raw {
        None => Ok(Utc::now().date_naive()),
        Some(value) => NaiveDate::parse_from_str(value.trim(), "%Y-%m-%d").map_err(|_| {
            HealthError::Validation("as_of must be an ISO date (YYYY-MM-DD)".to_owned())
        }),
    }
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
    ApiJson(body): ApiJson<CreateHabitRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let input = NewHabitInput {
        pillar_id: body.pillar_id,
        primary_category_id: body.primary_category_id,
        title: body.title,
        anchor_event: body.anchor_event,
        seed_action: body.seed_action,
        target_action: body.target_action,
    };
    match service
        .create_habit(user.user_id, input, Utc::now().date_naive())
        .await
    {
        Ok(snapshot) => Json(HabitDto::from(&snapshot)).into_response(),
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
    Query(query): Query<HabitAsOfQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.habits() else {
        return health_unavailable(instance);
    };
    let as_of = match resolve_as_of(query.as_of.as_deref()) {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .list_habits(user.user_id, as_of, Utc::now().date_naive())
        .await
    {
        Ok(snapshots) => {
            Json(snapshots.iter().map(HabitDto::from).collect::<Vec<_>>()).into_response()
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
    let as_of = match resolve_as_of(query.as_of.as_deref()) {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .get_habit(user.user_id, habit_id, as_of, Utc::now().date_naive())
        .await
    {
        Ok(snapshot) => Json(HabitDto::from(&snapshot)).into_response(),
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
    match service
        .log_habit(user.user_id, habit_id, log, Utc::now().date_naive())
        .await
    {
        Ok(result) => Json(HabitDto::from(&result.snapshot)).into_response(),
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
    let as_of = match resolve_as_of(query.as_of.as_deref()) {
        Ok(date) => date,
        Err(error) => return health_problem(&error, instance),
    };
    match service
        .activate_habit(user.user_id, habit_id, as_of, Utc::now().date_naive())
        .await
    {
        Ok(snapshot) => Json(HabitDto::from(&snapshot)).into_response(),
        Err(error) => health_problem(&error, instance),
    }
}
