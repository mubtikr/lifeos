//! `/api/v1/sensory/*` and `/api/v1/people/{id}/brief` handlers (TASK-505A).

use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::extract::{OriginalUri, Query, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, patch, post};
use axum::{Json, Router};
use base64::engine::general_purpose::STANDARD;
use base64::Engine as _;
use serde::Deserialize;
use uuid::Uuid;

use lifeos_application::sensory::ports::IngestUtterance;
use lifeos_application::sensory::service::{
    IngestCommand, PreferencesCommand, RegisterDeviceCommand, SpeakerProfileCommand,
    UpdateDeviceCommand,
};
use lifeos_domain::sensory::{SanctuaryPolicy, SensoryError};

use crate::api_json::ApiJson;
use crate::auth::AuthUser;
use crate::mcp_hub::extract::ApiPath;
use crate::problem::ProblemDetails;
use crate::sensory::dto::{
    BriefDto, CommitmentDto, IngestOutcomeDto, IngestRequest, LiveKitTokenDto, LiveKitTokenRequest,
    PrivacyActionDto, RegisterDeviceRequest, SensoryDashboardDto, SensoryDeviceDto,
    SensoryPreferencesDto, SensoryProposalDto, SpeakerProfileRequest, SpeakerProfileResponse,
    UpdateDeviceRequest, UpdatePreferencesRequest,
};
use crate::sensory::error::{livekit_unavailable, sensory_problem, sensory_unavailable};
use crate::AppState;

/// Builds the sensory sub-router (paths nested under `/api/v1`).
pub fn sensory_routes() -> Router<AppState> {
    Router::new()
        .route("/sensory/dashboard", get(dashboard))
        .route("/sensory/devices", post(register_device))
        .route("/sensory/devices/{id}", patch(update_device))
        .route(
            "/sensory/preferences",
            get(get_preferences).put(update_preferences),
        )
        .route("/sensory/ingest", post(ingest))
        .route("/sensory/ingest/ws", get(ingest_ws))
        .route("/sensory/pause", post(pause_listening))
        .route("/sensory/resume", post(resume_listening))
        .route(
            "/sensory/forget-last-5-minutes",
            post(forget_last_five_minutes),
        )
        .route("/sensory/proposals", get(list_proposals))
        .route("/sensory/proposals/{id}/approve", post(approve_proposal))
        .route("/sensory/commitments", get(list_commitments))
        .route("/sensory/livekit/token", post(livekit_token))
        .route(
            "/sensory/relationships/{id}/voiceprint",
            post(save_voiceprint),
        )
        .route("/people/{id}/brief", get(person_brief))
}

#[derive(Debug, Deserialize)]
pub struct ProposalsQuery {
    status: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct CommitmentsQuery {
    relationship_id: Option<Uuid>,
    direction: Option<String>,
}

/// `GET /api/v1/sensory/dashboard`.
#[utoipa::path(
    get,
    tag = "Sensory",
    operation_id = "sensory_dashboard",
    path = "/api/v1/sensory/dashboard",
    security(("bearer" = [])),
    responses(
        (status = 200, body = SensoryDashboardDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn dashboard(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service.dashboard(user.user_id).await {
        Ok(dashboard) => {
            (StatusCode::OK, Json(SensoryDashboardDto::from(&dashboard))).into_response()
        }
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `POST /api/v1/sensory/devices`.
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_register_device",
    path = "/api/v1/sensory/devices",
    security(("bearer" = [])),
    request_body = RegisterDeviceRequest,
    responses(
        (status = 201, body = SensoryDeviceDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn register_device(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<RegisterDeviceRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    let command = RegisterDeviceCommand {
        device_name: body.device_name,
        modality: body.modality,
        mute_schedules: body
            .mute_schedules
            .iter()
            .map(lifeos_application::sensory::ports::MuteSchedule::from)
            .collect(),
    };
    match service.register_device(user.user_id, command).await {
        Ok(device) => (StatusCode::CREATED, Json(SensoryDeviceDto::from(&device))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `PATCH /api/v1/sensory/devices/{id}`.
#[utoipa::path(
    patch,
    tag = "Sensory",
    operation_id = "sensory_update_device",
    path = "/api/v1/sensory/devices/{id}",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Sensory device id")),
    request_body = UpdateDeviceRequest,
    responses(
        (status = 200, body = SensoryDeviceDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn update_device(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(device_id): ApiPath<Uuid>,
    ApiJson(body): ApiJson<UpdateDeviceRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    let command = UpdateDeviceCommand {
        device_id,
        device_name: body.device_name,
        mute_schedules: body.mute_schedules.map(|schedules| {
            schedules
                .iter()
                .map(lifeos_application::sensory::ports::MuteSchedule::from)
                .collect()
        }),
        status: body.status,
    };
    match service.update_device(user.user_id, command).await {
        Ok(device) => (StatusCode::OK, Json(SensoryDeviceDto::from(&device))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `GET /api/v1/sensory/preferences`.
#[utoipa::path(
    get,
    tag = "Sensory",
    operation_id = "sensory_get_preferences",
    path = "/api/v1/sensory/preferences",
    security(("bearer" = [])),
    responses(
        (status = 200, body = SensoryPreferencesDto),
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
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service.preferences(user.user_id).await {
        Ok(prefs) => (StatusCode::OK, Json(SensoryPreferencesDto::from(&prefs))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `PUT /api/v1/sensory/preferences`.
#[utoipa::path(
    put,
    tag = "Sensory",
    operation_id = "sensory_update_preferences",
    path = "/api/v1/sensory/preferences",
    security(("bearer" = [])),
    request_body = UpdatePreferencesRequest,
    responses(
        (status = 200, body = SensoryPreferencesDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn update_preferences(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<UpdatePreferencesRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    let policy = SanctuaryPolicy::from(&body.policy);
    match service
        .update_preferences(user.user_id, PreferencesCommand { policy })
        .await
    {
        Ok(prefs) => (StatusCode::OK, Json(SensoryPreferencesDto::from(&prefs))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

fn decode_audio(chunks: &[String]) -> Result<Vec<Vec<u8>>, SensoryError> {
    chunks
        .iter()
        .map(|chunk| {
            STANDARD
                .decode(chunk)
                .map_err(|_| SensoryError::Validation("audio chunk is not valid base64".to_owned()))
        })
        .collect()
}

fn ingest_command(body: &IngestRequest) -> Result<IngestCommand, SensoryError> {
    let utterances: Vec<IngestUtterance> =
        body.utterances.iter().map(IngestUtterance::from).collect();
    Ok(IngestCommand {
        device_id: body.device_id,
        sequence_id: body.sequence_id.clone(),
        room: body.room.clone(),
        meeting_title: body.meeting_title.clone(),
        utterances,
        audio_chunks: decode_audio(&body.audio_chunks_base64)?,
    })
}

/// `POST /api/v1/sensory/ingest` (chunked Opus REST ingest, idempotent).
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_ingest",
    path = "/api/v1/sensory/ingest",
    security(("bearer" = [])),
    request_body = IngestRequest,
    responses(
        (status = 200, body = IngestOutcomeDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 409, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn ingest(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<IngestRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    let command = match ingest_command(&body) {
        Ok(command) => command,
        Err(error) => return sensory_problem(&error, instance),
    };
    match service.ingest(user.user_id, command).await {
        Ok(outcome) => (StatusCode::OK, Json(IngestOutcomeDto::from(outcome))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `GET /api/v1/sensory/ingest/ws` (authenticated WS ingest).
#[utoipa::path(
    get,
    tag = "Sensory",
    operation_id = "sensory_ingest_ws",
    path = "/api/v1/sensory/ingest/ws",
    security(("bearer" = [])),
    responses(
        (status = 101, description = "WebSocket upgrade"),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn ingest_ws(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    upgrade: WebSocketUpgrade,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory_arc() else {
        return sensory_unavailable(instance);
    };
    upgrade.on_upgrade(move |socket| run_ingest_socket(socket, service, user.user_id))
}

async fn run_ingest_socket(
    mut socket: WebSocket,
    service: std::sync::Arc<lifeos_application::sensory::SensoryService>,
    user_id: Uuid,
) {
    while let Some(Ok(message)) = socket.recv().await {
        let Message::Text(text) = message else {
            if matches!(message, Message::Close(_)) {
                break;
            }
            continue;
        };
        let reply = match serde_json::from_str::<IngestRequest>(&text) {
            Ok(body) => match ingest_command(&body) {
                Ok(command) => match service.ingest(user_id, command).await {
                    Ok(outcome) => serde_json::to_string(&IngestOutcomeDto::from(outcome)),
                    Err(error) => Ok(error_envelope(&error)),
                },
                Err(error) => Ok(error_envelope(&error)),
            },
            Err(error) => Ok(serde_json::json!({
                "error": {"code": "invalid_request", "detail": error.to_string()}
            })
            .to_string()),
        };
        let Ok(payload) = reply else { break };
        if socket.send(Message::Text(payload.into())).await.is_err() {
            break;
        }
    }
}

fn error_envelope(error: &SensoryError) -> String {
    serde_json::json!({
        "error": {"code": error.code(), "detail": error.to_string()}
    })
    .to_string()
}

/// `POST /api/v1/sensory/pause`.
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_pause_listening",
    path = "/api/v1/sensory/pause",
    security(("bearer" = [])),
    responses(
        (status = 200, body = PrivacyActionDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn pause_listening(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service.pause_listening(user.user_id).await {
        Ok(outcome) => (StatusCode::OK, Json(PrivacyActionDto::from(outcome))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `POST /api/v1/sensory/resume`.
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_resume_listening",
    path = "/api/v1/sensory/resume",
    security(("bearer" = [])),
    responses(
        (status = 200, body = PrivacyActionDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn resume_listening(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service.resume_listening(user.user_id).await {
        Ok(outcome) => (StatusCode::OK, Json(PrivacyActionDto::from(outcome))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `POST /api/v1/sensory/forget-last-5-minutes`.
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_forget_last_five_minutes",
    path = "/api/v1/sensory/forget-last-5-minutes",
    security(("bearer" = [])),
    responses(
        (status = 200, body = PrivacyActionDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn forget_last_five_minutes(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service.forget_last_five_minutes(user.user_id).await {
        Ok(outcome) => (StatusCode::OK, Json(PrivacyActionDto::from(outcome))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `GET /api/v1/sensory/proposals`.
#[utoipa::path(
    get,
    tag = "Sensory",
    operation_id = "sensory_list_proposals",
    path = "/api/v1/sensory/proposals",
    security(("bearer" = [])),
    params(("status" = Option<String>, Query, description = "Filter by status")),
    responses(
        (status = 200, body = Vec<SensoryProposalDto>),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_proposals(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<ProposalsQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service
        .list_proposals(user.user_id, query.status.as_deref())
        .await
    {
        Ok(proposals) => {
            let dtos: Vec<SensoryProposalDto> =
                proposals.iter().map(SensoryProposalDto::from).collect();
            (StatusCode::OK, Json(dtos)).into_response()
        }
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `POST /api/v1/sensory/proposals/{id}/approve`.
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_approve_proposal",
    path = "/api/v1/sensory/proposals/{id}/approve",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Sensory proposal id")),
    responses(
        (status = 200, body = SensoryProposalDto),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn approve_proposal(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(proposal_id): ApiPath<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service.approve_proposal(user.user_id, proposal_id).await {
        Ok(proposal) => (StatusCode::OK, Json(SensoryProposalDto::from(&proposal))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `GET /api/v1/sensory/commitments`.
#[utoipa::path(
    get,
    tag = "Sensory",
    operation_id = "sensory_list_commitments",
    path = "/api/v1/sensory/commitments",
    security(("bearer" = [])),
    params(
        ("relationship_id" = Option<uuid::Uuid>, Query, description = "Filter by person"),
        ("direction" = Option<String>, Query, description = "owed_by_me or waiting_for")
    ),
    responses(
        (status = 200, body = Vec<CommitmentDto>),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn list_commitments(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Query(query): Query<CommitmentsQuery>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service
        .list_commitments(
            user.user_id,
            query.relationship_id,
            query.direction.as_deref(),
        )
        .await
    {
        Ok(commitments) => {
            let dtos: Vec<CommitmentDto> = commitments.iter().map(CommitmentDto::from).collect();
            (StatusCode::OK, Json(dtos)).into_response()
        }
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `GET /api/v1/people/{id}/brief` (5-second pre-meeting recall).
#[utoipa::path(
    get,
    tag = "Sensory",
    operation_id = "person_brief",
    path = "/api/v1/people/{id}/brief",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Relationship id")),
    responses(
        (status = 200, body = BriefDto),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn person_brief(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(relationship_id): ApiPath<Uuid>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    match service.brief(user.user_id, relationship_id).await {
        Ok(brief) => (StatusCode::OK, Json(BriefDto::from(brief))).into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `POST /api/v1/sensory/livekit/token`.
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_livekit_token",
    path = "/api/v1/sensory/livekit/token",
    security(("bearer" = [])),
    request_body = LiveKitTokenRequest,
    responses(
        (status = 200, body = LiveKitTokenDto),
        (status = 401, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn livekit_token(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiJson(body): ApiJson<LiveKitTokenRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(config) = state.livekit() else {
        return livekit_unavailable(instance);
    };
    if let Some(device_id) = body.device_id {
        let Some(service) = state.sensory() else {
            return sensory_unavailable(instance);
        };
        match service.dashboard(user.user_id).await {
            Ok(dashboard) if dashboard.devices.iter().any(|d| d.id == device_id) => {}
            Ok(_) => {
                return sensory_problem(
                    &SensoryError::NotFound("sensory device".to_owned()),
                    instance,
                );
            }
            Err(error) => return sensory_problem(&error, instance),
        }
    }
    let room = body
        .room
        .as_deref()
        .map(str::trim)
        .filter(|room| !room.is_empty())
        .map_or_else(|| format!("sensory-{}", user.user_id), str::to_owned);
    match config.issue_room_token(&user.user_id.to_string(), "LifeOS", &room, 900) {
        Ok(issued) => (
            StatusCode::OK,
            Json(LiveKitTokenDto {
                url: issued.url,
                room: issued.room,
                token: issued.token,
                expires_at: issued.expires_at,
            }),
        )
            .into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}

/// `POST /api/v1/sensory/relationships/{id}/voiceprint`.
#[utoipa::path(
    post,
    tag = "Sensory",
    operation_id = "sensory_save_voiceprint",
    path = "/api/v1/sensory/relationships/{id}/voiceprint",
    security(("bearer" = [])),
    params(("id" = uuid::Uuid, Path, description = "Relationship id")),
    request_body = SpeakerProfileRequest,
    responses(
        (status = 200, body = SpeakerProfileResponse),
        (status = 400, body = ProblemDetails),
        (status = 401, body = ProblemDetails),
        (status = 404, body = ProblemDetails),
        (status = 503, body = ProblemDetails)
    )
)]
pub async fn save_voiceprint(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    ApiPath(relationship_id): ApiPath<Uuid>,
    ApiJson(body): ApiJson<SpeakerProfileRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    let Some(service) = state.sensory() else {
        return sensory_unavailable(instance);
    };
    let Ok(bytes) = STANDARD.decode(body.encrypted_voiceprint_base64) else {
        return sensory_problem(
            &SensoryError::Validation("encrypted_voiceprint_base64 is not valid base64".to_owned()),
            instance,
        );
    };
    let command = SpeakerProfileCommand {
        relationship_id,
        encrypted_voiceprint: bytes,
        opt_in: body.opt_in,
    };
    match service.save_speaker_profile(user.user_id, command).await {
        Ok(id) => (
            StatusCode::OK,
            Json(SpeakerProfileResponse {
                speaker_profile_id: id,
                local_only: true,
            }),
        )
            .into_response(),
        Err(error) => sensory_problem(&error, instance),
    }
}
