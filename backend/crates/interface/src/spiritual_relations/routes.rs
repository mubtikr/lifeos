//! `/api/v1/spiritual/*` handlers for Module 6 Spiritual & Relations
//! (TASK-401; Doc 02 §6.2–6.3, Doc 07 §3.1): prayer logging + analytics,
//! tiny-habit presets, Silat al-Rahim relationships + 1-tap interactions,
//! Floor Guard cadence and the Zakat Lunar Hawl Calculator.

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use chrono::{DateTime, Duration, NaiveDate, Utc};
use lifeos_application::spiritual_relations::{
    NewInteraction, NewPrayerLog, NewRelationshipInput, SpiritualError, UpdateRelationshipInput,
};
use lifeos_domain::spiritual_relations::{InteractionType, PrayerLogStatus, PrayerName, Ring};
use rust_decimal::Decimal;
use std::str::FromStr;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::spiritual_relations::dto::{
    CadenceEntryDto, CreateRelationshipRequest, FloorCheckResponse, InteractionDto,
    LogInteractionRequest, LogPrayerRequest, LogPrayerResponse, PrayerAnalyticsQuery,
    PrayerAnalyticsResponse, PrayerLogDto, PrayerRangeQuery, PrayerSummaryResponse,
    RelationshipDto, TinyHabitPresetDto, UpdateRelationshipRequest, ZakatHawlQuery,
    ZakatHawlResponse,
};
use crate::spiritual_relations::error::{spiritual_problem, spiritual_unavailable};
use crate::AppState;

/// Builds the `/api/v1` spiritual sub-router.
pub fn spiritual_relations_routes() -> Router<AppState> {
    Router::new()
        .route(
            "/spiritual/prayer-logs",
            get(list_prayer_logs).post(log_prayer),
        )
        .route("/spiritual/prayer-logs/summary", get(prayer_logs_summary))
        .route("/spiritual/prayer-analytics", get(prayer_analytics))
        .route("/spiritual/deen/tiny-habits", get(tiny_habits))
        .route(
            "/spiritual/relationships",
            get(list_relationships).post(create_relationship),
        )
        .route("/spiritual/relationships/cadence", get(cadence_board))
        .route("/spiritual/relationships/floor-check", post(floor_check))
        .route(
            "/spiritual/relationships/{relationship_id}",
            get(get_relationship)
                .patch(update_relationship)
                .delete(delete_relationship),
        )
        .route(
            "/spiritual/relationships/{relationship_id}/interactions",
            get(list_interactions).post(log_interaction),
        )
        .route("/spiritual/zakat/hawl", get(zakat_hawl))
}

fn parse_date(raw: &str, field: &str) -> Result<NaiveDate, SpiritualError> {
    NaiveDate::parse_from_str(raw.trim(), "%Y-%m-%d")
        .map_err(|_| SpiritualError::Validation(format!("{field} must be a YYYY-MM-DD date")))
}

fn parse_instant(raw: &str, field: &str) -> Result<DateTime<Utc>, SpiritualError> {
    DateTime::parse_from_rfc3339(raw.trim())
        .map(|instant| instant.with_timezone(&Utc))
        .map_err(|_| SpiritualError::Validation(format!("{field} must be an ISO-8601 instant")))
}

fn parse_uuid(raw: &str, field: &str) -> Result<Uuid, SpiritualError> {
    Uuid::parse_str(raw.trim())
        .map_err(|_| SpiritualError::Validation(format!("{field} must be a UUID")))
}

fn parse_ring(raw: &str) -> Result<Ring, SpiritualError> {
    Ring::parse(raw).ok_or_else(|| {
        SpiritualError::Validation(format!(
            "unknown ring: {} (accepted: {})",
            raw.trim(),
            Ring::ALL
                .iter()
                .map(|ring| ring.as_str())
                .collect::<Vec<_>>()
                .join(", ")
        ))
    })
}

/// `POST /api/v1/spiritual/prayer-logs`: idempotent prayer log on
/// `client_event_id`. 201 when persisted, 200 when a replay returned the
/// stored row.
#[utoipa::path(
    post,
    tag = "Spiritual",
    operation_id = "log_prayer",
    path = "/api/v1/spiritual/prayer-logs",
    security(("bearer" = [])),
    request_body = LogPrayerRequest,
    responses(
        (status = 201, body = LogPrayerResponse),
        (status = 200, body = LogPrayerResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn log_prayer(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<LogPrayerRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let date = match parse_date(&body.date, "date") {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let Some(prayer_name) = PrayerName::parse(&body.prayer_name) else {
        return spiritual_problem(
            &SpiritualError::Validation(format!(
                "unknown prayer_name: {} (accepted: {})",
                body.prayer_name.trim(),
                PrayerName::ALL
                    .iter()
                    .map(|name| name.as_str())
                    .collect::<Vec<_>>()
                    .join(", ")
            )),
            instance,
        );
    };
    let Some(status) = PrayerLogStatus::parse(&body.status) else {
        return spiritual_problem(
            &SpiritualError::Validation(format!(
                "unknown status: {} (accepted: {})",
                body.status.trim(),
                PrayerLogStatus::ALL
                    .iter()
                    .map(|state| state.as_str())
                    .collect::<Vec<_>>()
                    .join(", ")
            )),
            instance,
        );
    };
    match service
        .log_prayer(
            user.user_id,
            &NewPrayerLog {
                date,
                prayer_name,
                status,
                client_event_id: body.client_event_id,
            },
        )
        .await
    {
        Ok(outcome) => {
            let code = if outcome.persisted {
                StatusCode::CREATED
            } else {
                StatusCode::OK
            };
            let payload = LogPrayerResponse {
                log: PrayerLogDto::from(&outcome.log),
                persisted: outcome.persisted,
            };
            (code, Json(payload)).into_response()
        }
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/prayer-logs`: this user's logs in `[from, to]`
/// (defaults: last 30 days ending today UTC).
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "list_prayer_logs",
    path = "/api/v1/spiritual/prayer-logs",
    security(("bearer" = [])),
    params(PrayerRangeQuery),
    responses(
        (status = 200, body = Vec<PrayerLogDto>),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_prayer_logs(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<PrayerRangeQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let today = Utc::now().date_naive();
    let to = match query.to.as_deref() {
        Some(raw) => match parse_date(raw, "to") {
            Ok(date) => date,
            Err(error) => return spiritual_problem(&error, instance),
        },
        None => today,
    };
    let from = match query.from.as_deref() {
        Some(raw) => match parse_date(raw, "from") {
            Ok(date) => date,
            Err(error) => return spiritual_problem(&error, instance),
        },
        None => to - Duration::days(29),
    };
    match service.prayer_range(user.user_id, from, to).await {
        Ok(logs) => Json(logs.iter().map(PrayerLogDto::from).collect::<Vec<_>>()).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/prayer-logs/summary`: performed/missed totals per
/// prayer over `[from, to]` (latest log per day wins; defaults: last 30 days
/// ending today UTC).
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "prayer_logs_summary",
    path = "/api/v1/spiritual/prayer-logs/summary",
    security(("bearer" = [])),
    params(PrayerRangeQuery),
    responses(
        (status = 200, body = PrayerSummaryResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn prayer_logs_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<PrayerRangeQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let today = Utc::now().date_naive();
    let to = match query.to.as_deref() {
        Some(raw) => match parse_date(raw, "to") {
            Ok(date) => date,
            Err(error) => return spiritual_problem(&error, instance),
        },
        None => today,
    };
    let from = match query.from.as_deref() {
        Some(raw) => match parse_date(raw, "from") {
            Ok(date) => date,
            Err(error) => return spiritual_problem(&error, instance),
        },
        None => to - Duration::days(29),
    };
    match service.prayer_summary(user.user_id, from, to).await {
        Ok(summary) => Json(PrayerSummaryResponse::from(&summary)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/prayer-analytics`: weekly consistency heat-strip
/// plus the non-judgmental bedtime (> 01:00) vs missed Fajr rates.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "prayer_analytics",
    path = "/api/v1/spiritual/prayer-analytics",
    security(("bearer" = [])),
    params(PrayerAnalyticsQuery),
    responses(
        (status = 200, body = PrayerAnalyticsResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn prayer_analytics(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<PrayerAnalyticsQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let days = query.days.unwrap_or(7);
    match service
        .prayer_analytics(user.user_id, days, Utc::now().date_naive())
        .await
    {
        Ok(analytics) => Json(PrayerAnalyticsResponse::from(&analytics)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/deen/tiny-habits`: Quran/Adhkar micro-habit
/// presets (Doc 02 §6.2-5).
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "list_tiny_habits",
    path = "/api/v1/spiritual/deen/tiny-habits",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<TinyHabitPresetDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn tiny_habits(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    _user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let presets: Vec<TinyHabitPresetDto> = service
        .tiny_habits()
        .iter()
        .map(TinyHabitPresetDto::from)
        .collect();
    Json(presets).into_response()
}

/// `POST /api/v1/spiritual/relationships`: create one relative (care notes
/// encrypted at rest).
#[utoipa::path(
    post,
    tag = "Spiritual",
    operation_id = "create_relationship",
    path = "/api/v1/spiritual/relationships",
    security(("bearer" = [])),
    request_body = CreateRelationshipRequest,
    responses(
        (status = 201, body = RelationshipDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn create_relationship(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<CreateRelationshipRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let ring = match parse_ring(&body.ring) {
        Ok(ring) => ring,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .create_relationship(
            user.user_id,
            &NewRelationshipInput {
                name: body.name,
                ring,
                cadence_days: body.cadence_days,
                notes: body.notes,
                communication_style: body.communication_style,
            },
        )
        .await
    {
        Ok(relationship) => (
            StatusCode::CREATED,
            Json(RelationshipDto::from(&relationship)),
        )
            .into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/relationships`: this user's relationships with
/// decrypted care notes.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "list_relationships",
    path = "/api/v1/spiritual/relationships",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<RelationshipDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_relationships(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    match service.list_relationships(user.user_id).await {
        Ok(relationships) => Json(
            relationships
                .iter()
                .map(RelationshipDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/relationships/cadence`: cadence board with computed
/// floor status per contact.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "relationship_cadence_board",
    path = "/api/v1/spiritual/relationships/cadence",
    security(("bearer" = [])),
    responses(
        (status = 200, body = Vec<CadenceEntryDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn cadence_board(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    match service.cadence_board(user.user_id, Utc::now()).await {
        Ok(entries) => Json(
            entries
                .iter()
                .map(CadenceEntryDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `POST /api/v1/spiritual/relationships/floor-check`: run the Floor Guard
/// for this user's guarded ties now (mirrors the daily runtime).
#[utoipa::path(
    post,
    tag = "Spiritual",
    operation_id = "relationship_floor_check",
    path = "/api/v1/spiritual/relationships/floor-check",
    security(("bearer" = [])),
    responses(
        (status = 200, body = FloorCheckResponse),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn floor_check(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    match service
        .run_floor_check_for_user(user.user_id, Utc::now())
        .await
    {
        Ok(outcome) => Json(FloorCheckResponse::from(&outcome)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/relationships/{relationship_id}`: one relationship.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "get_relationship",
    path = "/api/v1/spiritual/relationships/{relationship_id}",
    security(("bearer" = [])),
    params(
        ("relationship_id" = Uuid, Path, description = "Relationship UUID")
    ),
    responses(
        (status = 200, body = RelationshipDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_relationship(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(relationship_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let relationship_id = match parse_uuid(&relationship_id, "relationship_id") {
        Ok(id) => id,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .get_relationship(user.user_id, relationship_id)
        .await
    {
        Ok(relationship) => Json(RelationshipDto::from(&relationship)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `PATCH /api/v1/spiritual/relationships/{relationship_id}`: partial update.
#[utoipa::path(
    patch,
    tag = "Spiritual",
    operation_id = "update_relationship",
    path = "/api/v1/spiritual/relationships/{relationship_id}",
    security(("bearer" = [])),
    params(
        ("relationship_id" = Uuid, Path, description = "Relationship UUID")
    ),
    request_body = UpdateRelationshipRequest,
    responses(
        (status = 200, body = RelationshipDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_relationship(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(relationship_id): Path<String>,
    ApiJson(body): ApiJson<UpdateRelationshipRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let relationship_id = match parse_uuid(&relationship_id, "relationship_id") {
        Ok(id) => id,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let ring = match body.ring.as_deref().map(parse_ring).transpose() {
        Ok(ring) => ring,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .update_relationship(
            user.user_id,
            relationship_id,
            &UpdateRelationshipInput {
                name: body.name,
                ring,
                cadence_days: body.cadence_days,
                notes: body.notes,
                communication_style: body.communication_style,
            },
        )
        .await
    {
        Ok(relationship) => Json(RelationshipDto::from(&relationship)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `DELETE /api/v1/spiritual/relationships/{relationship_id}`: delete one
/// relationship and its interaction history (ON DELETE CASCADE).
#[utoipa::path(
    delete,
    tag = "Spiritual",
    operation_id = "delete_relationship",
    path = "/api/v1/spiritual/relationships/{relationship_id}",
    security(("bearer" = [])),
    params(
        ("relationship_id" = Uuid, Path, description = "Relationship UUID")
    ),
    responses(
        (status = 204),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_relationship(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(relationship_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let relationship_id = match parse_uuid(&relationship_id, "relationship_id") {
        Ok(id) => id,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .delete_relationship(user.user_id, relationship_id)
        .await
    {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `POST /api/v1/spiritual/relationships/{relationship_id}/interactions`:
/// 1-tap interaction logging (visit / call / message / gift); bumps
/// `last_contact_at` monotonically.
#[utoipa::path(
    post,
    tag = "Spiritual",
    operation_id = "log_relationship_interaction",
    path = "/api/v1/spiritual/relationships/{relationship_id}/interactions",
    security(("bearer" = [])),
    params(
        ("relationship_id" = Uuid, Path, description = "Relationship UUID")
    ),
    request_body = LogInteractionRequest,
    responses(
        (status = 201, body = InteractionDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn log_interaction(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(relationship_id): Path<String>,
    ApiJson(body): ApiJson<LogInteractionRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let relationship_id = match parse_uuid(&relationship_id, "relationship_id") {
        Ok(id) => id,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let Some(interaction_type) = InteractionType::parse(&body.interaction_type) else {
        return spiritual_problem(
            &SpiritualError::Validation(format!(
                "unknown interaction_type: {} (accepted: {})",
                body.interaction_type.trim(),
                InteractionType::ALL
                    .iter()
                    .map(|kind| kind.as_str())
                    .collect::<Vec<_>>()
                    .join(", ")
            )),
            instance,
        );
    };
    let occurred_at = match parse_instant(&body.occurred_at, "occurred_at") {
        Ok(instant) => instant,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .log_interaction(
            user.user_id,
            &NewInteraction {
                relationship_id,
                interaction_type,
                occurred_at,
                summary: body.summary,
            },
        )
        .await
    {
        Ok(interaction) => (
            StatusCode::CREATED,
            Json(InteractionDto::from(&interaction)),
        )
            .into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/relationships/{relationship_id}/interactions`:
/// interaction history, newest first.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "list_relationship_interactions",
    path = "/api/v1/spiritual/relationships/{relationship_id}/interactions",
    security(("bearer" = [])),
    params(
        ("relationship_id" = Uuid, Path, description = "Relationship UUID")
    ),
    responses(
        (status = 200, body = Vec<InteractionDto>),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_interactions(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path(relationship_id): Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let relationship_id = match parse_uuid(&relationship_id, "relationship_id") {
        Ok(id) => id,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .list_interactions(user.user_id, relationship_id)
        .await
    {
        Ok(interactions) => Json(
            interactions
                .iter()
                .map(InteractionDto::from)
                .collect::<Vec<_>>(),
        )
        .into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/zakat/hawl`: stateless Zakat Lunar Hawl Calculator
/// over exact `NUMERIC(18,4)` liquid zakatable assets from Module 4 Finance.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "zakat_hawl_report",
    path = "/api/v1/spiritual/zakat/hawl",
    security(("bearer" = [])),
    params(ZakatHawlQuery),
    responses(
        (status = 200, body = ZakatHawlResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn zakat_hawl(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ZakatHawlQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let anchor_date = match parse_date(&query.anchor_date, "anchor_date") {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let Ok(nisab_egp) = Decimal::from_str(query.nisab_egp.trim()) else {
        return spiritual_problem(
            &SpiritualError::Validation("nisab_egp must be an exact decimal string".to_owned()),
            instance,
        );
    };
    match service
        .zakat_hawl(
            user.user_id,
            anchor_date,
            nisab_egp,
            Utc::now().date_naive(),
        )
        .await
    {
        Ok(report) => Json(ZakatHawlResponse::from(&report)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}
