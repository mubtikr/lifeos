//! `/api/v1/highlights/*` and `/api/v1/memory-anchors*` handlers
//! (TASK-103A; Doc 07 §3.1).

use std::collections::BTreeMap;

use axum::extract::{OriginalUri, Query, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;
use chrono::NaiveDate;
use lifeos_domain::time_focus::FilmstripRange;

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::problem::ProblemDetails;
use crate::time_focus::dto::{
    AnchorDayResponse, AnchorResponse, FilmstripResponse, HighlightDayResponse, HighlightDto,
    HighlightRangeResponse, HighlightResponse, LockHighlightRequest, MemoryAnchorDto,
    PhotoDownloadResponse, PhotoUploadRequest, PhotoUploadResponse, UpdateAnchorRequest,
    UpdateHighlightRequest, UpsertAnchorRequest,
};
use crate::time_focus::error::{time_focus_problem, time_focus_unavailable};
use crate::AppState;

/// Builds the `/api/v1/highlights` and `/api/v1/memory-anchors` sub-router.
pub fn time_focus_routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route(
            "/highlights/today",
            get(get_highlight_today)
                .post(lock_highlight)
                .patch(update_highlight),
        )
        .route("/highlights/range", get(highlight_range))
        .route("/memory-anchors", post(upsert_anchor).get(list_anchors))
        .route("/memory-anchors/photo-upload", post(photo_upload))
        .route("/memory-anchors/today", get(get_anchor_today))
        .route(
            "/memory-anchors/{anchor_id}",
            get(get_anchor).patch(update_anchor).delete(delete_anchor),
        )
        .route(
            "/memory-anchors/{anchor_id}/photo",
            get(download_anchor_photo),
        )
}

fn parse_query_date(
    params: &BTreeMap<String, String>,
    field: &str,
    instance: &str,
) -> Result<Option<NaiveDate>, Response> {
    match params.get(field) {
        Some(raw) => raw.parse::<NaiveDate>().map(Some).map_err(|_| {
            ProblemDetails::new(
                StatusCode::BAD_REQUEST,
                "Bad Request",
                format!("{field} must be YYYY-MM-DD"),
                instance.to_owned(),
                "invalid_request",
            )
            .into_response()
        }),
        None => Ok(None),
    }
}

fn parse_path_uuid(raw: &str, field: &str, instance: &str) -> Result<uuid::Uuid, Response> {
    uuid::Uuid::parse_str(raw.trim()).map_err(|_| {
        ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            format!("{field} must be a UUID"),
            instance.to_owned(),
            "invalid_request",
        )
        .into_response()
    })
}

/// `GET /api/v1/highlights/today?date=`: the day's Highlight, when locked.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "highlights_get_today",
    path = "/api/v1/highlights/today",
    security(("bearer" = [])),
    params(
        ("date" = Option<String>, Query, description = "Day YYYY-MM-DD; defaults to today in the user's timezone")
    ),
    responses(
        (status = 200, body = HighlightDayResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_highlight_today(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let date = match parse_query_date(&params, "date", &instance) {
        Ok(date) => date,
        Err(response) => return response,
    };
    match time_focus.highlight_day(user.user_id, date).await {
        Ok((date, highlight)) => Json(HighlightDayResponse {
            date,
            highlight: highlight.map(HighlightDto::from),
        })
        .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/highlights/range?from&to`: Highlights in a bounded range.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "highlights_range",
    path = "/api/v1/highlights/range",
    security(("bearer" = [])),
    params(
        ("from" = String, Query, description = "Inclusive start day YYYY-MM-DD"),
        ("to" = String, Query, description = "Inclusive end day YYYY-MM-DD")
    ),
    responses(
        (status = 200, body = HighlightRangeResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn highlight_range(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let Some(from) = params.get("from") else {
        return ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            "from is required (YYYY-MM-DD)",
            instance,
            "invalid_request",
        )
        .into_response();
    };
    let Some(to) = params.get("to") else {
        return ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            "to is required (YYYY-MM-DD)",
            instance,
            "invalid_request",
        )
        .into_response();
    };
    let from = match from.parse::<NaiveDate>() {
        Ok(date) => date,
        Err(_) => {
            return ProblemDetails::new(
                StatusCode::BAD_REQUEST,
                "Bad Request",
                "from must be YYYY-MM-DD",
                instance,
                "invalid_request",
            )
            .into_response();
        }
    };
    let to = match to.parse::<NaiveDate>() {
        Ok(date) => date,
        Err(_) => {
            return ProblemDetails::new(
                StatusCode::BAD_REQUEST,
                "Bad Request",
                "to must be YYYY-MM-DD",
                instance,
                "invalid_request",
            )
            .into_response();
        }
    };
    match time_focus.highlights_in_range(user.user_id, from, to).await {
        Ok(highlights) => Json(HighlightRangeResponse {
            from,
            to,
            highlights: highlights.into_iter().map(HighlightDto::from).collect(),
        })
        .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/memory-anchors/today?date=`: the day's Memory Anchor.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "memory_anchors_today",
    path = "/api/v1/memory-anchors/today",
    security(("bearer" = [])),
    params(
        ("date" = Option<String>, Query, description = "Day YYYY-MM-DD; defaults to today in the user's timezone")
    ),
    responses(
        (status = 200, body = AnchorDayResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_anchor_today(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let date = match parse_query_date(&params, "date", &instance) {
        Ok(date) => date,
        Err(response) => return response,
    };
    match time_focus.anchor_day(user.user_id, date).await {
        Ok((date, anchor)) => Json(AnchorDayResponse {
            date,
            anchor: anchor.map(MemoryAnchorDto::from),
        })
        .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/memory-anchors/{anchor_id}`: one owned Memory Anchor.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "memory_anchors_get",
    path = "/api/v1/memory-anchors/{anchor_id}",
    security(("bearer" = [])),
    params(("anchor_id" = Uuid, Path, description = "Memory Anchor UUID")),
    responses(
        (status = 200, body = MemoryAnchorDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn get_anchor(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    axum::extract::Path(anchor_id): axum::extract::Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let anchor_id = match parse_path_uuid(&anchor_id, "anchor_id", &instance) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match time_focus.get_anchor(user.user_id, anchor_id).await {
        Ok(anchor) => Json(MemoryAnchorDto::from(anchor)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `PATCH /api/v1/memory-anchors/{anchor_id}`: replace anchor content.
#[utoipa::path(
    patch,
    tag = "Time & Focus",
    operation_id = "memory_anchors_update",
    path = "/api/v1/memory-anchors/{anchor_id}",
    security(("bearer" = [])),
    params(("anchor_id" = Uuid, Path, description = "Memory Anchor UUID")),
    request_body = UpdateAnchorRequest,
    responses(
        (status = 200, body = MemoryAnchorDto),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_anchor(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    axum::extract::Path(anchor_id): axum::extract::Path<String>,
    ApiJson(body): ApiJson<UpdateAnchorRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let anchor_id = match parse_path_uuid(&anchor_id, "anchor_id", &instance) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match time_focus
        .update_anchor(user.user_id, anchor_id, body.into_command())
        .await
    {
        Ok(anchor) => Json(MemoryAnchorDto::from(anchor)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `DELETE /api/v1/memory-anchors/{anchor_id}`: delete one owned anchor.
#[utoipa::path(
    delete,
    tag = "Time & Focus",
    operation_id = "memory_anchors_delete",
    path = "/api/v1/memory-anchors/{anchor_id}",
    security(("bearer" = [])),
    params(("anchor_id" = Uuid, Path, description = "Memory Anchor UUID")),
    responses(
        (status = 204),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn delete_anchor(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    axum::extract::Path(anchor_id): axum::extract::Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let anchor_id = match parse_path_uuid(&anchor_id, "anchor_id", &instance) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match time_focus.delete_anchor(user.user_id, anchor_id).await {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/memory-anchors/{anchor_id}/photo`: signed `GET` URL for the
/// stored photo (short-lived, direct-to-storage).
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "memory_anchors_photo_download",
    path = "/api/v1/memory-anchors/{anchor_id}/photo",
    security(("bearer" = [])),
    params(("anchor_id" = Uuid, Path, description = "Memory Anchor UUID")),
    responses(
        (status = 200, body = PhotoDownloadResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn download_anchor_photo(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    axum::extract::Path(anchor_id): axum::extract::Path<String>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let anchor_id = match parse_path_uuid(&anchor_id, "anchor_id", &instance) {
        Ok(id) => id,
        Err(response) => return response,
    };
    match time_focus
        .anchor_photo_download(user.user_id, anchor_id)
        .await
    {
        Ok(download) => Json(PhotoDownloadResponse::from(download)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// Reads the mandatory `X-Device-Id` header (Doc 07 §3.1-3) or answers
/// 400 RFC 7807 `device_id_required`.
pub(crate) fn device_id(headers: &HeaderMap, instance: &str) -> Result<uuid::Uuid, Response> {
    headers
        .get("x-device-id")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| uuid::Uuid::parse_str(value.trim()).ok())
        .ok_or_else(|| {
            ProblemDetails::new(
                StatusCode::BAD_REQUEST,
                "Bad Request",
                "an X-Device-Id header with a device uuid is required for capture writes",
                instance.to_owned(),
                "device_id_required",
            )
            .into_response()
        })
}

/// Reads the mandatory `Idempotency-Key` header (Doc 07 §3.1-3)
/// or answers 400 RFC 7807 `idempotency_key_required`.
pub(crate) fn idempotency_key(headers: &HeaderMap, instance: &str) -> Result<String, Response> {
    headers
        .get("idempotency-key")
        .and_then(|value| value.to_str().ok())
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_owned)
        .ok_or_else(|| {
            ProblemDetails::new(
                StatusCode::BAD_REQUEST,
                "Bad Request",
                "an Idempotency-Key header is required for capture writes",
                instance.to_owned(),
                "idempotency_key_required",
            )
            .into_response()
        })
}

/// `POST /api/v1/highlights/today`: locks (or re-locks) the day's single
/// Highlight and emits `highlight.locked`.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "highlights_lock_today",
    path = "/api/v1/highlights/today",
    security(("bearer" = [])),
    request_body = LockHighlightRequest,
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)"),
        ("X-Device-Id" = String, Header, description = "Mandatory originating device UUID (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 201, body = HighlightResponse),
        (status = 200, description = "Idempotent replay of a previous lock", body = HighlightResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn lock_highlight(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<LockHighlightRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let key = match idempotency_key(&headers, &instance) {
        Ok(key) => key,
        Err(response) => return response,
    };
    if let Err(response) = device_id(&headers, &instance) {
        return response;
    }
    let command = match body.into_command() {
        Ok(command) => command,
        Err(error) => return time_focus_problem(&error, instance),
    };
    match time_focus.lock_highlight(user.user_id, &key, command).await {
        Ok((highlight, replayed)) => {
            let status = if replayed {
                StatusCode::OK
            } else {
                StatusCode::CREATED
            };
            (
                status,
                Json(HighlightResponse {
                    highlight: highlight.into(),
                    replayed,
                }),
            )
                .into_response()
        }
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `PATCH /api/v1/highlights/today`: optimistic-version edit; completing the
/// Highlight emits `highlight.completed`.
#[utoipa::path(
    patch,
    tag = "Time & Focus",
    operation_id = "highlights_update_today",
    path = "/api/v1/highlights/today",
    security(("bearer" = [])),
    request_body = UpdateHighlightRequest,
    responses(
        (status = 200, body = HighlightResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 404, body = crate::problem::ProblemDetails),
        (status = 409, description = "A newer version exists; `latest` carries the server row", body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn update_highlight(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<UpdateHighlightRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let command = match body.into_command() {
        Ok(command) => command,
        Err(error) => return time_focus_problem(&error, instance),
    };
    match time_focus.update_highlight(user.user_id, command).await {
        Ok(highlight) => Json(HighlightResponse {
            highlight: highlight.into(),
            replayed: false,
        })
        .into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `POST /api/v1/memory-anchors`: upserts the Evening Memory Anchor.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "memory_anchors_upsert",
    path = "/api/v1/memory-anchors",
    security(("bearer" = [])),
    request_body = UpsertAnchorRequest,
    params(
        ("Idempotency-Key" = String, Header, description = "Mandatory deduplication key (Doc 07 §3.1-3)"),
        ("X-Device-Id" = String, Header, description = "Mandatory originating device UUID (Doc 07 §3.1-3)")
    ),
    responses(
        (status = 201, body = AnchorResponse),
        (status = 200, description = "Idempotent replay of a previous anchor", body = AnchorResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn upsert_anchor(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    headers: HeaderMap,
    ApiJson(body): ApiJson<UpsertAnchorRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let key = match idempotency_key(&headers, &instance) {
        Ok(key) => key,
        Err(response) => return response,
    };
    if let Err(response) = device_id(&headers, &instance) {
        return response;
    }
    match time_focus
        .upsert_anchor(user.user_id, &key, body.into_command())
        .await
    {
        Ok((anchor, replayed)) => {
            let status = if replayed {
                StatusCode::OK
            } else {
                StatusCode::CREATED
            };
            (
                status,
                Json(AnchorResponse {
                    anchor: anchor.into(),
                    replayed,
                }),
            )
                .into_response()
        }
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `GET /api/v1/memory-anchors?range=week|month`: the ordered life filmstrip.
#[utoipa::path(
    get,
    tag = "Time & Focus",
    operation_id = "memory_anchors_filmstrip",
    path = "/api/v1/memory-anchors",
    security(("bearer" = [])),
    params(
        ("range" = String, Query, description = "week or month"),
        ("date" = Option<String>, Query, description = "Window end day (YYYY-MM-DD); defaults to today")
    ),
    responses(
        (status = 200, body = FilmstripResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn list_anchors(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(params): Query<BTreeMap<String, String>>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    let Some(range) = params
        .get("range")
        .and_then(|raw| FilmstripRange::parse(raw))
    else {
        return ProblemDetails::new(
            StatusCode::BAD_REQUEST,
            "Bad Request",
            "range must be week or month",
            instance,
            "invalid_request",
        )
        .into_response();
    };
    let date = match params.get("date") {
        Some(raw) => match raw.parse::<NaiveDate>() {
            Ok(date) => Some(date),
            Err(_) => {
                return ProblemDetails::new(
                    StatusCode::BAD_REQUEST,
                    "Bad Request",
                    "date must be YYYY-MM-DD",
                    instance,
                    "invalid_request",
                )
                .into_response();
            }
        },
        None => None,
    };
    match time_focus.filmstrip(user.user_id, range, date).await {
        Ok(strip) => Json(FilmstripResponse::from(strip)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}

/// `POST /api/v1/memory-anchors/photo-upload`: presigned R2/Garage `PUT`.
#[utoipa::path(
    post,
    tag = "Time & Focus",
    operation_id = "memory_anchors_photo_upload",
    path = "/api/v1/memory-anchors/photo-upload",
    security(("bearer" = [])),
    request_body = PhotoUploadRequest,
    responses(
        (status = 200, body = PhotoUploadResponse),
        (status = 400, body = crate::problem::ProblemDetails),
        (status = 401, body = crate::problem::ProblemDetails),
        (status = 503, body = crate::problem::ProblemDetails)
    )
)]
pub async fn photo_upload(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<PhotoUploadRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(time_focus) = state.time_focus() else {
        return time_focus_unavailable(instance);
    };
    match time_focus
        .photo_upload(user.user_id, body.into_command())
        .await
    {
        Ok(upload) => Json(PhotoUploadResponse::from(upload)).into_response(),
        Err(error) => time_focus_problem(&error, instance),
    }
}
