//! Authenticated per-user WebSocket room hub (Doc 07 §3.1-4).
//!
//! Single-node deployment (Doc 06 §6), so an in-process fan-out is the
//! sub-200ms path; payloads stay opaque `{type, payload}` envelopes owned by
//! the feature that emits them.

use std::collections::HashMap;
use std::sync::Mutex;

use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::extract::{OriginalUri, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::Json;
use serde::Deserialize;
use tokio::sync::broadcast;
use uuid::Uuid;

use crate::auth::error::{auth_problem, unavailable};
use crate::auth::AuthUser;
use crate::AppState;

/// Fan-out registry keyed by `user_id`; each socket owns one subscription.
#[derive(Default)]
pub struct WsHub {
    rooms: Mutex<HashMap<Uuid, Vec<broadcast::Sender<String>>>>,
}

impl WsHub {
    /// Subscribes a socket to the user's room.
    pub fn subscribe(&self, user_id: Uuid) -> broadcast::Receiver<String> {
        let mut rooms = self
            .rooms
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        let room = rooms.entry(user_id).or_default();
        room.retain(|sender| sender.receiver_count() > 0);
        let (sender, receiver) = broadcast::channel(64);
        room.push(sender);
        receiver
    }

    /// Publishes an envelope to every live socket of `user_id`.
    pub fn publish(&self, user_id: Uuid, envelope: &str) -> usize {
        let mut rooms = self
            .rooms
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        let Some(room) = rooms.get_mut(&user_id) else {
            return 0;
        };
        room.retain(|sender| sender.receiver_count() > 0);
        for sender in room.iter() {
            let _ = sender.send(envelope.to_owned());
        }
        room.len()
    }
}

/// Builds the `/api/v1/ws` sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new()
        .route("/ws", get(upgrade))
        .route("/ws/publish", post(publish))
}

/// WS publish body.
#[derive(Deserialize, utoipa::ToSchema)]
pub struct PublishRequest {
    /// Envelope type, e.g. `laser.sync`.
    #[serde(rename = "type")]
    pub kind: String,
    /// Opaque payload owned by the emitting feature.
    pub payload: serde_json::Value,
}

async fn upgrade(
    State(state): State<AppState>,
    OriginalUri(_uri): OriginalUri,
    user: AuthUser,
    upgrade: WebSocketUpgrade,
) -> Response {
    let receiver = state.hub().subscribe(user.user_id);
    upgrade.on_upgrade(move |socket| run_socket(socket, receiver))
}

async fn run_socket(mut socket: WebSocket, mut receiver: broadcast::Receiver<String>) {
    loop {
        tokio::select! {
            outgoing = receiver.recv() => match outgoing {
                Ok(envelope) => {
                    if socket.send(Message::Text(envelope.into())).await.is_err() {
                        break;
                    }
                }
                Err(broadcast::error::RecvError::Lagged(_)) => {}
                Err(broadcast::error::RecvError::Closed) => break,
            },
            incoming = socket.recv() => match incoming {
                Some(Ok(Message::Close(_)) | Err(_)) | None => break,
                Some(Ok(_)) => {}
            },
        }
    }
}

#[utoipa::path(
    post,
    tag = "Realtime",
    operation_id = "ws_publish",
    path = "/api/v1/ws/publish",
    request_body = PublishRequest,
    responses((status = 202), (status = 401, body = crate::problem::ProblemDetails))
)]
async fn publish(
    State(state): State<AppState>,
    OriginalUri(uri): OriginalUri,
    user: AuthUser,
    Json(body): Json<PublishRequest>,
) -> Response {
    let instance = uri.path().to_owned();
    if state.auth().is_none() {
        return unavailable(instance);
    }
    if body.kind.is_empty() {
        return auth_problem(
            &lifeos_application::auth::AuthError::InvalidRequest(
                "type must not be empty".to_owned(),
            ),
            instance,
        );
    }
    let envelope = serde_json::json!({"type": body.kind, "payload": body.payload}).to_string();
    state.hub().publish(user.user_id, &envelope);
    StatusCode::ACCEPTED.into_response()
}
