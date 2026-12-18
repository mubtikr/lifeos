//! `/api/v1/spiritual/*` handlers for Module 6 Spiritual & Relations
//! (TASK-401; Doc 02 §6.2–6.3, Doc 07 §3.1): prayer logging + analytics,
//! tiny-habit presets, Silat al-Rahim relationships + 1-tap interactions,
//! Floor Guard cadence and the Zakat Lunar Hawl Calculator.

use axum::extract::{OriginalUri, Path, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post, put};
use axum::{Json, Router};
use chrono::{DateTime, Duration, NaiveDate, NaiveTime, Offset, TimeZone, Utc};
use chrono_tz::Tz;
use lifeos_application::spiritual_relations::{
    NewInteraction, NewPrayerLog, NewRelationshipInput, PrayerSettingsUpdate, SpiritualError,
    SpiritualRelationsService, UpdateRelationshipInput,
};
use lifeos_domain::prayer::{CalculationMethod, Coordinates, PrayerSchedule, UtcOffsetSeconds};
use lifeos_domain::spiritual_relations::{InteractionType, PrayerLogStatus, PrayerName, Ring};
use rust_decimal::Decimal;
use std::str::FromStr;
use uuid::Uuid;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::spiritual_relations::cities;
use crate::spiritual_relations::dto::{
    CadenceEntryDto, CitiesQuery, CityDto, CreateRelationshipRequest, FloorCheckResponse,
    FloorStatusResponse, InteractionDto, LogInteractionRequest, LogPrayerRequest,
    LogPrayerResponse, PrayerAnalyticsQuery, PrayerAnalyticsResponse, PrayerBatchEntryRequest,
    PrayerBatchItemDto, PrayerBatchRequest, PrayerBatchResponse, PrayerDayQuery, PrayerDayResponse,
    PrayerLogDto, PrayerRangeQuery, PrayerSettingsDto, PrayerSettingsUpdateRequest,
    PrayerSummaryQuery, PrayerSummaryResponse, PrayerTimesQuery, PrayerTimesResponse,
    RelationshipDto, TinyHabitPresetDto, UpdateRelationshipRequest, UpsertPrayerRequest,
    ZakatHawlQuery, ZakatHawlResponse, ZakatProfileQuery, ZakatProfileRequest,
    ZakatProfileResponse,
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
        .route("/spiritual/prayer-logs/today", get(prayer_day))
        .route("/spiritual/prayer-logs/batch", post(log_prayer_batch))
        .route("/spiritual/prayer-logs/summary", get(prayer_summary))
        .route(
            "/spiritual/prayer-logs/{date}/{prayer_name}",
            put(upsert_prayer),
        )
        .route("/spiritual/prayer-analytics", get(prayer_analytics))
        .route("/spiritual/cities", get(prayer_cities))
        .route("/prayer/times", get(prayer_times))
        .route(
            "/spiritual/prayer-settings",
            get(get_prayer_settings).put(put_prayer_settings),
        )
        .route("/spiritual/floor-status", get(floor_status))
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
        .route(
            "/spiritual/zakat/profile",
            get(get_zakat_profile).put(put_zakat_profile),
        )
}

/// Resolves the local calendar day for `as_of` (or now) in `tz` when given,
/// otherwise a fixed `tz_offset_minutes` offset, otherwise UTC.
fn resolve_local_today(
    tz: Option<&str>,
    tz_offset_minutes: Option<i32>,
    as_of: Option<&str>,
) -> Result<NaiveDate, SpiritualError> {
    let reference: DateTime<Utc> = match as_of.map(str::trim).filter(|raw| !raw.is_empty()) {
        Some(raw) => {
            if let Ok(date) = NaiveDate::parse_from_str(raw, "%Y-%m-%d") {
                return Ok(date);
            }
            parse_instant(raw, "as_of")?
        }
        None => Utc::now(),
    };
    if let Some(zone_raw) = tz.map(str::trim).filter(|raw| !raw.is_empty()) {
        let zone = zone_raw.parse::<Tz>().map_err(|_| {
            SpiritualError::Validation(format!("tz must be a valid IANA name, got: {zone_raw}"))
        })?;
        return Ok(reference.with_timezone(&zone).date_naive());
    }
    if let Some(minutes) = tz_offset_minutes {
        if !(-840..=840).contains(&minutes) {
            return Err(SpiritualError::Validation(
                "tz_offset_minutes must be in [-840, 840]".to_owned(),
            ));
        }
        return Ok((reference + Duration::minutes(i64::from(minutes))).date_naive());
    }
    Ok(reference.date_naive())
}

fn parse_prayer_name(raw: &str) -> Result<PrayerName, SpiritualError> {
    PrayerName::parse(raw).ok_or_else(|| {
        SpiritualError::Validation(format!(
            "unknown prayer_name: {} (accepted: {})",
            raw.trim(),
            PrayerName::ALL
                .iter()
                .map(|name| name.as_str())
                .collect::<Vec<_>>()
                .join(", ")
        ))
    })
}

fn parse_prayer_status(raw: &str) -> Result<PrayerLogStatus, SpiritualError> {
    PrayerLogStatus::parse(raw).ok_or_else(|| {
        SpiritualError::Validation(format!(
            "unknown status: {} (accepted: {})",
            raw.trim(),
            PrayerLogStatus::ALL
                .iter()
                .map(|state| state.as_str())
                .collect::<Vec<_>>()
                .join(", ")
        ))
    })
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
    let today = match resolve_local_today(
        query.tz.as_deref(),
        query.tz_offset_minutes,
        query.as_of.as_deref(),
    ) {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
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
    let today = match resolve_local_today(query.tz.as_deref(), query.tz_offset_minutes, None) {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service.prayer_analytics(user.user_id, days, today).await {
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
            (code, Json(InteractionDto::from(&outcome.interaction))).into_response()
        }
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
    let anchor_date = match query
        .anchor_date
        .as_deref()
        .map(|raw| parse_date(raw, "anchor_date"))
    {
        Some(Ok(date)) => Some(date),
        Some(Err(error)) => return spiritual_problem(&error, instance),
        None => None,
    };
    let nisab_egp = match query.nisab_egp.as_deref().map(|raw| {
        Decimal::from_str(raw.trim()).map_err(|_| {
            SpiritualError::Validation("nisab_egp must be an exact decimal string".to_owned())
        })
    }) {
        Some(Ok(value)) => Some(value),
        Some(Err(error)) => return spiritual_problem(&error, instance),
        None => None,
    };
    let as_of = match resolve_local_today(
        query.tz.as_deref(),
        query.tz_offset_minutes,
        query.as_of.as_deref(),
    ) {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .zakat_hawl_resolved(user.user_id, anchor_date, nisab_egp, as_of)
        .await
    {
        Ok(report) => Json(ZakatHawlResponse::from(&report)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/prayer-logs/today?date&tz&tz_offset_minutes`: the
/// five-prayer day state for the local day.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "get_prayer_day",
    path = "/api/v1/spiritual/prayer-logs/today",
    security(("bearer" = [])),
    params(PrayerDayQuery),
    responses(
        (status = 200, body = PrayerDayResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn prayer_day(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<PrayerDayQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let date = match query.date.as_deref() {
        Some(raw) => match parse_date(raw, "date") {
            Ok(date) => date,
            Err(error) => return spiritual_problem(&error, instance),
        },
        None => match resolve_local_today(query.tz.as_deref(), query.tz_offset_minutes, None) {
            Ok(date) => date,
            Err(error) => return spiritual_problem(&error, instance),
        },
    };
    match service.prayer_day(user.user_id, date).await {
        Ok(day) => Json(PrayerDayResponse::from(&day)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `PUT /api/v1/spiritual/prayer-logs/{date}/{prayer_name}`: deterministic
/// per-day upsert (one row per user/date/prayer).
#[utoipa::path(
    put,
    tag = "Spiritual",
    operation_id = "upsert_prayer_log",
    path = "/api/v1/spiritual/prayer-logs/{date}/{prayer_name}",
    security(("bearer" = [])),
    params(
        ("date" = String, Path, description = "Calendar day YYYY-MM-DD"),
        ("prayer_name" = String, Path, description = "fajr | dhuhr | asr | maghrib | isha")
    ),
    request_body = UpsertPrayerRequest,
    responses(
        (status = 200, body = PrayerLogDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn upsert_prayer(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Path((date_raw, prayer_name_raw)): Path<(String, String)>,
    ApiJson(body): ApiJson<UpsertPrayerRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let date = match parse_date(&date_raw, "date") {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let prayer_name = match parse_prayer_name(&prayer_name_raw) {
        Ok(name) => name,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let status = match parse_prayer_status(&body.status) {
        Ok(status) => status,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service
        .upsert_prayer(user.user_id, date, prayer_name, status)
        .await
    {
        Ok(log) => Json(PrayerLogDto::from(&log)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `POST /api/v1/spiritual/prayer-logs/batch`: outbox batch with per-entry
/// idempotency (`client_event_id`) or deterministic per-day upsert.
#[utoipa::path(
    post,
    tag = "Spiritual",
    operation_id = "log_prayer_batch",
    path = "/api/v1/spiritual/prayer-logs/batch",
    security(("bearer" = [])),
    request_body = PrayerBatchRequest,
    responses(
        (status = 200, body = PrayerBatchResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn log_prayer_batch(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<PrayerBatchRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    if body.entries.is_empty() {
        return spiritual_problem(
            &SpiritualError::Validation("entries must not be empty".to_owned()),
            instance,
        );
    }
    if body.entries.len() > 500 {
        return spiritual_problem(
            &SpiritualError::Validation("entries may contain at most 500 items".to_owned()),
            instance,
        );
    }
    let mut results = Vec::with_capacity(body.entries.len());
    let mut persisted_count = 0_u32;
    let mut duplicate_count = 0_u32;
    let mut failed_count = 0_u32;
    for (index, entry) in body.entries.into_iter().enumerate() {
        match apply_batch_entry(&service, user.user_id, index, entry).await {
            Ok((persisted, duplicate, log)) => {
                if persisted {
                    persisted_count += 1;
                } else if duplicate {
                    duplicate_count += 1;
                }
                results.push(PrayerBatchItemDto {
                    index,
                    persisted,
                    log: Some(PrayerLogDto::from(&log)),
                    error: None,
                });
            }
            Err(error) => {
                failed_count += 1;
                results.push(PrayerBatchItemDto {
                    index,
                    persisted: false,
                    log: None,
                    error: Some(error.to_string()),
                });
            }
        }
    }
    Json(PrayerBatchResponse {
        results,
        persisted_count,
        duplicate_count,
        failed_count,
    })
    .into_response()
}

async fn apply_batch_entry(
    service: &SpiritualRelationsService,
    user_id: Uuid,
    _index: usize,
    entry: PrayerBatchEntryRequest,
) -> Result<(bool, bool, lifeos_domain::spiritual_relations::PrayerLog), SpiritualError> {
    let date = parse_date(&entry.date, "date")?;
    let prayer_name = parse_prayer_name(&entry.prayer_name)?;
    let status = parse_prayer_status(&entry.status)?;
    match entry.client_event_id.as_deref().map(str::trim) {
        Some(client_event_id) if !client_event_id.is_empty() => {
            let outcome = service
                .log_prayer(
                    user_id,
                    &NewPrayerLog {
                        date,
                        prayer_name,
                        status,
                        client_event_id: client_event_id.to_owned(),
                    },
                )
                .await?;
            Ok((outcome.persisted, !outcome.persisted, outcome.log))
        }
        _ => {
            let log = service
                .upsert_prayer(user_id, date, prayer_name, status)
                .await?;
            Ok((true, false, log))
        }
    }
}

/// `GET /api/v1/spiritual/prayer-logs/summary?from&to`: per-day and total
/// prayer summary over a bounded local range.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "prayer_summary",
    path = "/api/v1/spiritual/prayer-logs/summary",
    security(("bearer" = [])),
    params(PrayerSummaryQuery),
    responses(
        (status = 200, body = PrayerSummaryResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn prayer_summary(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<PrayerSummaryQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let today = match resolve_local_today(query.tz.as_deref(), query.tz_offset_minutes, None) {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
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

/// `GET /api/v1/spiritual/cities?q=`: curated cities with IANA timezones and
/// default regional calculation methods.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "list_prayer_cities",
    path = "/api/v1/spiritual/cities",
    security(("bearer" = [])),
    params(CitiesQuery),
    responses(
        (status = 200, body = Vec<CityDto>),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn prayer_cities(
    OriginalUri(_uri): OriginalUri,
    _user: AuthUser,
    Query(query): Query<CitiesQuery>,
) -> Response {
    let matches: Vec<CityDto> = cities::search(query.q.as_deref())
        .into_iter()
        .map(CityDto::from)
        .collect();
    Json(matches).into_response()
}

fn prayer_instant(
    date: NaiveDate,
    minutes: u16,
    offset_seconds: i32,
) -> Result<String, SpiritualError> {
    let midnight = date.and_time(NaiveTime::MIN);
    let seconds = i64::from(offset_seconds);
    let instant = midnight
        .checked_add_signed(Duration::minutes(i64::from(minutes)))
        .and_then(|local| local.checked_sub_signed(Duration::seconds(seconds)))
        .ok_or_else(|| SpiritualError::Validation("prayer instant overflow".to_owned()))?;
    Ok(DateTime::<Utc>::from_naive_utc_and_offset(instant, Utc).to_rfc3339())
}

/// `GET /api/v1/prayer/times?date&lat&lng&method&tz`: DST-correct local prayer
/// times from explicit coordinates (minutes from local midnight + instants).
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "compute_prayer_times",
    path = "/api/v1/prayer/times",
    security(("bearer" = [])),
    params(PrayerTimesQuery),
    responses(
        (status = 200, body = PrayerTimesResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails)
    )
)]
pub async fn prayer_times(
    OriginalUri(uri): OriginalUri,
    _user: AuthUser,
    Query(query): Query<PrayerTimesQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(latitude) = query.latitude else {
        return spiritual_problem(
            &SpiritualError::Validation("lat is required".to_owned()),
            instance,
        );
    };
    let Some(longitude) = query.longitude else {
        return spiritual_problem(
            &SpiritualError::Validation("lng is required".to_owned()),
            instance,
        );
    };
    let coordinates = match Coordinates::new(latitude, longitude) {
        Ok(coordinates) => coordinates,
        Err(error) => {
            return spiritual_problem(&SpiritualError::Validation(error.to_string()), instance);
        }
    };
    let method = match query.method.as_deref() {
        Some(raw) => match raw.parse::<CalculationMethod>() {
            Ok(method) => method,
            Err(_) => {
                return spiritual_problem(
                    &SpiritualError::Validation(format!(
                        "unknown method: {} (accepted: egyptian, isna, mwl, umm_al_qura)",
                        raw.trim()
                    )),
                    instance,
                );
            }
        },
        None => CalculationMethod::Egyptian,
    };
    let tz_raw = query
        .tz
        .as_deref()
        .map(str::trim)
        .filter(|raw| !raw.is_empty());
    let zone = match tz_raw.map(|raw| raw.parse::<Tz>()) {
        Some(Ok(zone)) => Some(zone),
        Some(Err(_)) => {
            return spiritual_problem(
                &SpiritualError::Validation(format!(
                    "tz must be a valid IANA name, got: {}",
                    tz_raw.unwrap_or_default()
                )),
                instance,
            );
        }
        None => None,
    };
    let date = match query.date.as_deref() {
        Some(raw) => match parse_date(raw, "date") {
            Ok(date) => date,
            Err(error) => return spiritual_problem(&error, instance),
        },
        None => {
            let today = match resolve_local_today(tz_raw, query.tz_offset_minutes, None) {
                Ok(date) => date,
                Err(error) => return spiritual_problem(&error, instance),
            };
            today
        }
    };
    let offset_seconds: i32 = if let Some(zone) = zone {
        let Some(noon) = date.and_hms_opt(12, 0, 0) else {
            return spiritual_problem(
                &SpiritualError::Validation("invalid local date".to_owned()),
                instance,
            );
        };
        let local = zone
            .from_local_datetime(&noon)
            .earliest()
            .ok_or_else(|| SpiritualError::Validation("non-existent local instant".to_owned()));
        match local {
            Ok(local) => local.offset().fix().local_minus_utc(),
            Err(error) => return spiritual_problem(&error, instance),
        }
    } else if let Some(seconds) = query.utc_offset_seconds {
        match i32::try_from(seconds) {
            Ok(value) if (-93_600..=93_600).contains(&value) => value,
            _ => {
                return spiritual_problem(
                    &SpiritualError::Validation(
                        "utc_offset_seconds must be in [-93600, 93600]".to_owned(),
                    ),
                    instance,
                );
            }
        }
    } else if let Some(minutes) = query.tz_offset_minutes {
        if !(-840..=840).contains(&minutes) {
            return spiritual_problem(
                &SpiritualError::Validation("tz_offset_minutes must be in [-840, 840]".to_owned()),
                instance,
            );
        }
        minutes * 60
    } else {
        0
    };
    let offset = match UtcOffsetSeconds::new(i64::from(offset_seconds)) {
        Ok(offset) => offset,
        Err(error) => {
            return spiritual_problem(&SpiritualError::Validation(error.to_string()), instance);
        }
    };
    let schedule = PrayerSchedule::for_date(date);
    let times = match schedule.times(coordinates, date, offset, method) {
        Ok(times) => times,
        Err(error) => {
            return spiritual_problem(&SpiritualError::Validation(error.to_string()), instance);
        }
    };
    let instant = |minutes: u16| prayer_instant(date, minutes, offset_seconds);
    let response = PrayerTimesResponse {
        date,
        method: method.slug().to_owned(),
        timezone: tz_raw.map(str::to_owned),
        utc_offset_seconds: offset_seconds,
        fajr: times.fajr,
        sunrise: times.sunrise,
        dhuhr: times.dhuhr,
        asr: times.asr,
        maghrib: times.maghrib,
        isha: times.isha,
        fajr_at: match instant(times.fajr) {
            Ok(value) => value,
            Err(error) => return spiritual_problem(&error, instance),
        },
        sunrise_at: match instant(times.sunrise) {
            Ok(value) => value,
            Err(error) => return spiritual_problem(&error, instance),
        },
        dhuhr_at: match instant(times.dhuhr) {
            Ok(value) => value,
            Err(error) => return spiritual_problem(&error, instance),
        },
        asr_at: match instant(times.asr) {
            Ok(value) => value,
            Err(error) => return spiritual_problem(&error, instance),
        },
        maghrib_at: match instant(times.maghrib) {
            Ok(value) => value,
            Err(error) => return spiritual_problem(&error, instance),
        },
        isha_at: match instant(times.isha) {
            Ok(value) => value,
            Err(error) => return spiritual_problem(&error, instance),
        },
        is_jumuah: schedule.is_jumuah,
        is_ramadan: schedule.is_ramadan,
    };
    Json(response).into_response()
}

/// `GET /api/v1/spiritual/prayer-settings`: persisted prayer settings
/// (defaults with `saved: false` when nothing is stored yet).
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "get_prayer_settings",
    path = "/api/v1/spiritual/prayer-settings",
    security(("bearer" = [])),
    responses(
        (status = 200, body = PrayerSettingsDto),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_prayer_settings(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    match service.prayer_settings(user.user_id).await {
        Ok(Some(settings)) => Json(PrayerSettingsDto::from(&settings)).into_response(),
        Ok(None) => Json(PrayerSettingsDto::defaults()).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `PUT /api/v1/spiritual/prayer-settings`: validates and persists settings;
/// revoking location consent disables Prayer Auto-Pause.
#[utoipa::path(
    put,
    tag = "Spiritual",
    operation_id = "put_prayer_settings",
    path = "/api/v1/spiritual/prayer-settings",
    security(("bearer" = [])),
    request_body = PrayerSettingsUpdateRequest,
    responses(
        (status = 200, body = PrayerSettingsDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_prayer_settings(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<PrayerSettingsUpdateRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let input = PrayerSettingsUpdate {
        city: body.city,
        country: body.country,
        latitude: body.latitude,
        longitude: body.longitude,
        timezone: body.timezone.unwrap_or_else(|| "Africa/Cairo".to_owned()),
        method: body.method.unwrap_or_else(|| "egyptian".to_owned()),
        location_consent: body.location_consent.unwrap_or(false),
    };
    match service.set_prayer_settings(user.user_id, &input).await {
        Ok(settings) => {
            if !settings.location_consent {
                if let Some(laser) = state.laser() {
                    if let Err(error) = laser.set_prayer_auto_pause(user.user_id, false).await {
                        tracing::warn!(%error, "failed to disable Prayer Auto-Pause after consent revocation");
                    }
                }
            }
            Json(PrayerSettingsDto::from(&settings)).into_response()
        }
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/zakat/profile`: persisted Zakat profile with
/// derived Hawl completion fields.
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "get_zakat_profile",
    path = "/api/v1/spiritual/zakat/profile",
    security(("bearer" = [])),
    params(ZakatProfileQuery),
    responses(
        (status = 200, body = ZakatProfileResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_zakat_profile(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ZakatProfileQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let as_of = match resolve_local_today(
        query.tz.as_deref(),
        query.tz_offset_minutes,
        query.as_of.as_deref(),
    ) {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
    match service.zakat_profile(user.user_id).await {
        Ok(Some(profile)) => {
            Json(ZakatProfileResponse::from_profile(&profile, as_of)).into_response()
        }
        Ok(None) => Json(ZakatProfileResponse::empty(as_of)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `PUT /api/v1/spiritual/zakat/profile`: validates (positive nisab) and
/// persists the Zakat profile.
#[utoipa::path(
    put,
    tag = "Spiritual",
    operation_id = "put_zakat_profile",
    path = "/api/v1/spiritual/zakat/profile",
    security(("bearer" = [])),
    request_body = ZakatProfileRequest,
    responses(
        (status = 200, body = ZakatProfileResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn put_zakat_profile(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<ZakatProfileRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    let anchor_date = match parse_date(&body.anchor_date, "anchor_date") {
        Ok(date) => date,
        Err(error) => return spiritual_problem(&error, instance),
    };
    let Ok(nisab_egp) = Decimal::from_str(body.nisab_egp.trim()) else {
        return spiritual_problem(
            &SpiritualError::Validation("nisab_egp must be an exact decimal string".to_owned()),
            instance,
        );
    };
    match service
        .set_zakat_profile(user.user_id, anchor_date, nisab_egp)
        .await
    {
        Ok(profile) => Json(ZakatProfileResponse::from_profile(
            &profile,
            Utc::now().date_naive(),
        ))
        .into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}

/// `GET /api/v1/spiritual/floor-status`: read-only Floor Guard snapshot
/// (breached / due-soon / ok guarded ties; emits no events).
#[utoipa::path(
    get,
    tag = "Spiritual",
    operation_id = "relationship_floor_status",
    path = "/api/v1/spiritual/floor-status",
    security(("bearer" = [])),
    responses(
        (status = 200, body = FloorStatusResponse),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn floor_status(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.spiritual_relations() else {
        return spiritual_unavailable(instance);
    };
    match service.floor_status(user.user_id, Utc::now()).await {
        Ok(report) => Json(FloorStatusResponse::from(&report)).into_response(),
        Err(error) => spiritual_problem(&error, instance),
    }
}
