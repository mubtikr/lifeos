//! WebSocket bridge between the backend and the macOS MCP companion
//! (TASK-504A; Doc 03 §4.2-10).
//!
//! - [`HubMacStdioTunnel`] publishes `mcp.stdio_request` envelopes to the
//!   user's WS room and correlates `mcp.stdio_response` envelopes (tapped by
//!   `WsHub::publish_mcp_response`) via a pending-request map.
//! - [`HubApprovalNotifier`] pushes the Level 1 Approval Card as a
//!   `proposal.new` envelope (`kind: mcp_approval`).
//! - [`spawn_mac_manifest_listener`] indexes companion announce manifests
//!   (`mcp.stdio_response` `{action: "announce"}`) into `mcp_tools_cache`.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::mcp_hub::ports::{
    ApprovalNotifier, MacServerManifest, MacStdioTunnel, McpToolSpec, ServerRef,
};
use lifeos_application::mcp_hub::McpHubService;
use lifeos_domain::mcp_hub::{McpHubError, PendingApproval};
use serde_json::{json, Value};
use tokio::sync::{broadcast, oneshot};
use uuid::Uuid;

use crate::ws::WsHub;

/// Pending tunnel requests keyed by request id.
type PendingKey = (Uuid, Uuid);
type PendingMap = Arc<Mutex<HashMap<PendingKey, oneshot::Sender<Result<Value, String>>>>>;

/// Backend half of the macOS stdio tunnel over the authenticated WS room.
pub struct HubMacStdioTunnel {
    hub: Arc<WsHub>,
    pending: PendingMap,
}

impl HubMacStdioTunnel {
    /// Creates the tunnel and spawns the response-correlation task.
    #[must_use]
    pub fn new(hub: Arc<WsHub>) -> Self {
        let pending: PendingMap = Arc::new(Mutex::new(HashMap::new()));
        let mut responses = hub.subscribe_mcp_responses();
        let reader_pending = Arc::clone(&pending);
        tokio::spawn(async move {
            loop {
                match responses.recv().await {
                    Ok((user_id, text)) => {
                        handle_response(&reader_pending, user_id, &text);
                    }
                    Err(broadcast::error::RecvError::Lagged(_)) => {}
                    Err(broadcast::error::RecvError::Closed) => break,
                }
            }
        });
        Self { hub, pending }
    }

    async fn request(
        &self,
        user_id: Uuid,
        server: &ServerRef,
        action: &str,
        tool: Option<&str>,
        arguments: &Value,
        timeout_secs: u64,
    ) -> Result<Value, McpHubError> {
        let request_id = Uuid::new_v4();
        let (sender, receiver) = oneshot::channel();
        self.pending
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner)
            .insert((user_id, request_id), sender);
        let mut payload = json!({
            "request_id": request_id,
            "server": server.name,
            "action": action,
        });
        if let Some(tool) = tool {
            payload["tool"] = Value::String(tool.to_owned());
        }
        if action == "invoke" {
            payload["arguments"] = arguments.clone();
            payload["timeout_ms"] = json!(timeout_secs.saturating_mul(1000));
        }
        let envelope = json!({ "type": "mcp.stdio_request", "payload": payload }).to_string();
        let delivered = self.hub.publish(user_id, &envelope);
        if delivered == 0 {
            self.pending
                .lock()
                .unwrap_or_else(std::sync::PoisonError::into_inner)
                .remove(&(user_id, request_id));
            return Err(McpHubError::MacOffline);
        }
        let awaited =
            tokio::time::timeout(Duration::from_secs(timeout_secs.max(1)), receiver).await;
        self.pending
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner)
            .remove(&(user_id, request_id));
        match awaited {
            Ok(Ok(Ok(value))) => Ok(value),
            Ok(Ok(Err(message))) => Err(McpHubError::Transport(message)),
            Ok(Err(_)) | Err(_) => Err(McpHubError::MacOffline),
        }
    }
}

fn handle_response(
    pending: &Mutex<HashMap<PendingKey, oneshot::Sender<Result<Value, String>>>>,
    user_id: Uuid,
    text: &str,
) {
    let Ok(envelope) = serde_json::from_str::<Value>(text) else {
        return;
    };
    let Some(payload) = envelope.get("payload") else {
        return;
    };
    let Some(request_id) = payload
        .get("request_id")
        .and_then(Value::as_str)
        .and_then(|value| Uuid::parse_str(value).ok())
    else {
        return;
    };
    let Some(sender) = pending
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner)
        .remove(&(user_id, request_id))
    else {
        return;
    };
    let ok = payload.get("ok").and_then(Value::as_bool).unwrap_or(false);
    if ok {
        let result = payload.get("result").cloned().unwrap_or(Value::Null);
        let _ = sender.send(Ok(result));
    } else {
        let message = payload
            .get("error")
            .and_then(|error| error.get("message"))
            .and_then(Value::as_str)
            .unwrap_or("companion returned an error")
            .to_owned();
        let _ = sender.send(Err(message));
    }
}

#[async_trait]
impl MacStdioTunnel for HubMacStdioTunnel {
    async fn call_tool(
        &self,
        user_id: Uuid,
        server: &ServerRef,
        tool: &str,
        arguments: &Value,
        timeout_secs: u64,
    ) -> Result<Value, McpHubError> {
        self.request(
            user_id,
            server,
            "invoke",
            Some(tool),
            arguments,
            timeout_secs,
        )
        .await
    }

    async fn list_tools(
        &self,
        user_id: Uuid,
        server: &ServerRef,
        timeout_secs: u64,
    ) -> Result<Vec<McpToolSpec>, McpHubError> {
        let value = self
            .request(user_id, server, "manifest", None, &json!({}), timeout_secs)
            .await?;
        serde_json::from_value::<Vec<McpToolSpec>>(
            value
                .get("tools")
                .cloned()
                .unwrap_or(Value::Array(Vec::new())),
        )
        .map_err(|error| McpHubError::Transport(format!("malformed manifest: {error}")))
    }
}

/// Publishes the Level 1 Approval Card to the user's WS room as a
/// `proposal.new` envelope (`kind: mcp_approval`).
pub struct HubApprovalNotifier {
    hub: Arc<WsHub>,
}

impl HubApprovalNotifier {
    /// Wraps the shared WS hub.
    #[must_use]
    pub fn new(hub: Arc<WsHub>) -> Self {
        Self { hub }
    }
}

#[async_trait]
impl ApprovalNotifier for HubApprovalNotifier {
    async fn approval_requested(
        &self,
        user_id: Uuid,
        approval: &PendingApproval,
    ) -> Result<(), McpHubError> {
        let envelope = json!({
            "type": "proposal.new",
            "payload": {
                "kind": "mcp_approval",
                "approval_id": approval.id,
                "server": approval.server,
                "tool": approval.tool,
                "arguments": approval.arguments,
                "read_only": false,
            },
        })
        .to_string();
        self.hub.publish(user_id, &envelope);
        Ok(())
    }
}

/// Spawns the listener that indexes companion announce manifests
/// (`mcp.stdio_response` with `payload.action == "announce"`).
pub fn spawn_mac_manifest_listener(
    hub: &WsHub,
    service: Arc<McpHubService>,
) -> tokio::task::JoinHandle<()> {
    let mut responses = hub.subscribe_mcp_responses();
    tokio::spawn(async move {
        loop {
            match responses.recv().await {
                Ok((user_id, text)) => {
                    let Ok(envelope) = serde_json::from_str::<Value>(&text) else {
                        continue;
                    };
                    let Some(payload) = envelope.get("payload") else {
                        continue;
                    };
                    if payload.get("action").and_then(Value::as_str) != Some("announce") {
                        continue;
                    }
                    let Some(servers) = payload.get("servers") else {
                        continue;
                    };
                    let Ok(manifest) =
                        serde_json::from_value::<Vec<MacServerManifest>>(servers.clone())
                    else {
                        tracing::warn!("malformed MCP companion announce manifest");
                        continue;
                    };
                    if let Err(error) = service.index_mac_manifest(user_id, &manifest).await {
                        tracing::warn!(%error, "failed to index MCP companion manifest");
                    }
                }
                Err(broadcast::error::RecvError::Lagged(_)) => {}
                Err(broadcast::error::RecvError::Closed) => break,
            }
        }
    })
}
