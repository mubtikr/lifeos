//! Authenticated per-user WebSocket room hub (Doc 07 §3.1-4).
//!
//! Single-node deployment (Doc 06 §6), so an in-process fan-out is the
//! sub-200ms path; payloads stay opaque `{type, payload}` envelopes owned by
//! the feature that emits them.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::extract::State;
use axum::response::Response;
use axum::routing::get;
use tokio::sync::broadcast;
use uuid::Uuid;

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

    /// Removes a user's room once no socket holds a subscription.
    pub fn prune(&self, user_id: Uuid) {
        let mut rooms = self
            .rooms
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        if let Some(room) = rooms.get_mut(&user_id) {
            room.retain(|sender| sender.receiver_count() > 0);
            if room.is_empty() {
                rooms.remove(&user_id);
            }
        }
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
        let live = room.len();
        if live == 0 {
            rooms.remove(&user_id);
        }
        live
    }
}

/// Builds the `/api/v1/ws` sub-router.
pub fn routes() -> axum::Router<AppState> {
    axum::Router::new().route("/ws", get(upgrade))
}

/// Envelope set the room relay accepts (Doc 07 §3.1-4).
const ENVELOPE_TYPES: [&str; 6] = [
    "laser.sync",
    "triage.new",
    "proposal.new",
    "mcp.stdio_request",
    "mcp.stdio_response",
    "sensory.status_changed",
];

/// Envelope the room relay accepts from a client socket.
#[derive(serde::Deserialize)]
struct Envelope {
    #[serde(rename = "type")]
    kind: String,
}

async fn upgrade(
    State(state): State<AppState>,
    user: AuthUser,
    upgrade: WebSocketUpgrade,
) -> Response {
    let receiver = state.hub().subscribe(user.user_id);
    let hub = state.hub_arc();
    upgrade.on_upgrade(move |socket| run_socket(socket, receiver, hub, user.user_id))
}

async fn run_socket(
    mut socket: WebSocket,
    mut receiver: broadcast::Receiver<String>,
    hub: Arc<WsHub>,
    user_id: Uuid,
) {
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
                Some(Ok(Message::Text(text))) => {
                    // Relay only well-formed typed envelopes inside the caller's
                    // own room; the client can never publish to another user.
                    if let Ok(envelope) = serde_json::from_str::<Envelope>(&text) {
                        if ENVELOPE_TYPES.contains(&envelope.kind.as_str()) {
                            hub.publish(user_id, &text);
                        }
                    }
                }
                Some(Ok(Message::Close(_)) | Err(_)) | None => break,
                Some(Ok(_)) => {}
            },
        }
    }
    drop(receiver);
    hub.prune(user_id);
}
