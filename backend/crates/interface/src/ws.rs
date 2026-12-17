//! Authenticated per-user WebSocket room hub (Doc 07 §3.1-4).
//!
//! Single-node deployment (Doc 06 §6), so an in-process fan-out is the
//! sub-200ms path; payloads stay opaque `{type, payload}` envelopes owned by
//! the feature that emits them.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::extract::{Path, State};
use axum::http::HeaderMap;
use axum::response::Response;
use axum::routing::get;
use tokio::sync::broadcast;
use uuid::Uuid;

use crate::auth::error::{auth_problem, unavailable};
use crate::auth::AuthUser;
use crate::AppState;

/// How long an undelivered pairing completion is held for a late-subscribing Mac.
const PAIRING_PENDING_TTL: Duration = Duration::from_secs(120);

/// Fan-out registry keyed by `user_id` (or pairing session id); each socket
/// owns one subscription. Pairing rooms hold a short-lived pending envelope
/// when the Mac's socket has not subscribed yet at confirm time (TASK-010).
///
/// The hub also taps inbound `mcp.stdio_response` envelopes (TASK-504A) so the
/// backend's Mac stdio tunnel (`interface/src/mcp_hub/ws_tunnel.rs`) can
/// correlate companion responses without a second WebSocket endpoint.
pub struct WsHub {
    rooms: Mutex<HashMap<Uuid, Vec<broadcast::Sender<String>>>>,
    pending: Mutex<HashMap<Uuid, (String, Instant)>>,
    mcp_responses: broadcast::Sender<(Uuid, String)>,
}

impl Default for WsHub {
    fn default() -> Self {
        let (mcp_responses, _) = broadcast::channel(64);
        Self {
            rooms: Mutex::new(HashMap::new()),
            pending: Mutex::new(HashMap::new()),
            mcp_responses,
        }
    }
}

impl WsHub {
    /// Subscribes to inbound `mcp.stdio_response` envelopes from clients
    /// (tagged with the socket's tenant id).
    pub fn subscribe_mcp_responses(&self) -> broadcast::Receiver<(Uuid, String)> {
        self.mcp_responses.subscribe()
    }

    /// Feeds an inbound `mcp.stdio_response` envelope to the backend tap.
    pub fn publish_mcp_response(&self, user_id: Uuid, envelope: &str) {
        let _ = self.mcp_responses.send((user_id, envelope.to_owned()));
    }

    /// Subscribes a socket to the user's room (or pairing session room).
    ///
    /// If a pairing completion was deferred while no socket was attached, it
    /// is delivered immediately on subscription and removed from pending.
    pub fn subscribe(&self, user_id: Uuid) -> broadcast::Receiver<String> {
        let mut rooms = self
            .rooms
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        let room = rooms.entry(user_id).or_default();
        room.retain(|sender| sender.receiver_count() > 0);
        let (sender, receiver) = broadcast::channel(64);
        if let Some((envelope, expires_at)) = self
            .pending
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner)
            .remove(&user_id)
        {
            if Instant::now() < expires_at {
                let _ = sender.send(envelope);
            }
        }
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

    /// Publishes a pairing completion to the session room, or holds it for a
    /// short TTL so a reconnecting Mac collects it on subscribe (TASK-010 AC3).
    pub fn publish_or_defer(&self, session_id: Uuid, envelope: &str) -> usize {
        let delivered = self.publish(session_id, envelope);
        if delivered == 0 {
            let now = Instant::now();
            let mut pending = self
                .pending
                .lock()
                .unwrap_or_else(std::sync::PoisonError::into_inner);
            pending.retain(|_, (_, expires_at)| *expires_at > now);
            pending.insert(session_id, (envelope.to_owned(), now + PAIRING_PENDING_TTL));
        }
        delivered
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
    axum::Router::new()
        .route("/ws", get(upgrade))
        // Pre-auth pairing room (TASK-010): the unpaired Mac cannot present a
        // JWT yet, so the socket is authenticated by the session attestation.
        .route("/ws/pair/{session_id}", get(pair_upgrade))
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
    upgrade.on_upgrade(move |socket| run_socket(socket, receiver, hub, user.user_id, true))
}

async fn pair_upgrade(
    State(state): State<AppState>,
    Path(session_id): Path<Uuid>,
    headers: HeaderMap,
    upgrade: WebSocketUpgrade,
) -> Response {
    let instance = format!("/api/v1/ws/pair/{session_id}");
    let Some(auth) = state.auth() else {
        return unavailable(instance);
    };
    let Some(secret) = headers
        .get("x-pairing-secret")
        .and_then(|value| value.to_str().ok())
    else {
        return auth_problem(
            &lifeos_application::auth::AuthError::InvalidRequest(
                "X-Pairing-Secret header is required".to_owned(),
            ),
            instance,
        );
    };
    if let Err(error) = auth.verify_pair_session(session_id, secret).await {
        return auth_problem(&error, instance);
    }
    // Room keyed by the pairing session id (a UUID, same map as user rooms).
    let receiver = state.hub().subscribe(session_id);
    let hub = state.hub_arc();
    upgrade.on_upgrade(move |socket| run_socket(socket, receiver, hub, session_id, false))
}

async fn run_socket(
    mut socket: WebSocket,
    mut receiver: broadcast::Receiver<String>,
    hub: Arc<WsHub>,
    room_id: Uuid,
    relay: bool,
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
                    // Pairing-room sockets are receive-only.
                    if relay {
                        if let Ok(envelope) = serde_json::from_str::<Envelope>(&text) {
                            if ENVELOPE_TYPES.contains(&envelope.kind.as_str()) {
                                if envelope.kind == "mcp.stdio_response" {
                                    // Backend tap (TASK-504A): correlate the
                                    // companion's stdio response with the
                                    // awaiting tunnel request.
                                    hub.publish_mcp_response(room_id, &text);
                                }
                                hub.publish(room_id, &text);
                            }
                        }
                    }
                }
                Some(Ok(Message::Close(_)) | Err(_)) | None => break,
                Some(Ok(_)) => {}
            },
        }
    }
    drop(receiver);
    hub.prune(room_id);
}
