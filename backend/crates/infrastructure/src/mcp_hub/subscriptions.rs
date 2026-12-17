//! Opt-in `subscriptions/listen` runtime for remote MCP servers
//! (`subscriptions_enabled = TRUE`; SEP-2575, Doc 03 §4.2-9.3).
//!
//! One listener per opted-in server. On a `toolsListChanged` /
//! `resourcesListChanged` notification the cached tool index is re-discovered
//! (missed notifications are not replayed by the spec, so a reconnect always
//! re-discovers). Disconnects are retried with exponential backoff under a
//! bounded budget ([`ReconnectBudget`]); once exhausted the listener stops
//! cleanly — it never crashes the runtime.

use std::sync::Arc;
use std::time::Duration;

use lifeos_application::mcp_hub::ports::{McpCredentialVault, McpServerStore};
use lifeos_application::mcp_hub::McpHubService;
use lifeos_domain::mcp_hub::McpHubError;
use tokio::sync::mpsc;
use tokio::task::JoinHandle;

use super::config::McpHubSettings;
use super::http_transport::RmcpHttpTransport;

/// Bounded reconnect budget with exponential backoff (1 s, 2 s, 4 s, … capped
/// at 30 s). Pure, clock-free state machine so it is unit-testable.
#[derive(Debug, Clone)]
pub struct ReconnectBudget {
    max_attempts: u32,
    attempts: u32,
    base_delay: Duration,
    max_delay: Duration,
}

impl ReconnectBudget {
    /// Creates a budget permitting at most `max_attempts` reconnects.
    #[must_use]
    pub fn new(max_attempts: u32) -> Self {
        Self {
            max_attempts,
            attempts: 0,
            base_delay: Duration::from_secs(1),
            max_delay: Duration::from_secs(30),
        }
    }

    /// Returns the delay before the next reconnect, or `None` once exhausted.
    pub fn next_delay(&mut self) -> Option<Duration> {
        if self.attempts >= self.max_attempts {
            return None;
        }
        let shift = self.attempts.min(16);
        let delay = self
            .base_delay
            .saturating_mul(1u32 << shift)
            .min(self.max_delay);
        self.attempts += 1;
        Some(delay)
    }

    /// Remaining reconnect attempts.
    #[must_use]
    pub const fn remaining(&self) -> u32 {
        self.max_attempts.saturating_sub(self.attempts)
    }

    /// Resets the attempt counter after a healthy session.
    pub fn reset(&mut self) {
        self.attempts = 0;
    }
}

/// Spawns the subscription manager: a periodic scan starts one listener task
/// per opted-in server (idempotent — a server with a live task is skipped).
///
/// Returns the manager task handle; abort it to stop all listeners.
pub fn spawn_mcp_subscription_runtime(
    settings: McpHubSettings,
    service: Arc<McpHubService>,
    servers: Arc<dyn McpServerStore>,
    transport: Arc<RmcpHttpTransport>,
    credentials: Arc<dyn McpCredentialVault>,
) -> JoinHandle<()> {
    tokio::spawn(async move {
        let mut active: std::collections::HashSet<uuid::Uuid> = std::collections::HashSet::new();
        let mut handles: Vec<(uuid::Uuid, JoinHandle<()>)> = Vec::new();
        let mut scan = tokio::time::interval(Duration::from_secs(60));
        loop {
            scan.tick().await;
            handles.retain(|(server_id, handle)| {
                if handle.is_finished() {
                    active.remove(server_id);
                    false
                } else {
                    true
                }
            });
            let opted_in = match servers.list_subscription_servers().await {
                Ok(list) => list,
                Err(error) => {
                    tracing::warn!(%error, "failed to scan MCP subscription servers");
                    continue;
                }
            };
            for server in opted_in {
                if !active.insert(server.id) {
                    continue;
                }
                let task = tokio::spawn(run_server_listener(
                    server.clone(),
                    settings.clone(),
                    Arc::clone(&service),
                    Arc::clone(&transport),
                    Arc::clone(&credentials),
                ));
                handles.push((server.id, task));
            }
        }
    })
}

async fn run_server_listener(
    server: lifeos_application::mcp_hub::ports::ServerRef,
    settings: McpHubSettings,
    service: Arc<McpHubService>,
    transport: Arc<RmcpHttpTransport>,
    credentials: Arc<dyn McpCredentialVault>,
) {
    let mut budget = ReconnectBudget::new(settings.subscription_max_reconnects);
    loop {
        let auth = match credentials.load(server.user_id, server.id).await {
            Ok(auth) => auth,
            Err(error) => {
                tracing::warn!(%error, server = %server.name, "failed to load MCP auth for listener");
                return;
            }
        };
        let (sender, mut receiver) = mpsc::channel::<()>(8);
        let timeout = settings.tool_timeout();
        let listen_transport = Arc::clone(&transport);
        let listen_server = server.clone();
        let listen_auth = auth.clone();
        let mut listen_task = tokio::spawn(async move {
            listen_transport
                .listen_tools_changed(&listen_server, listen_auth.as_ref(), timeout, sender)
                .await
        });
        // Healthy session: the transport stays connected until cancellation or
        // disconnect. Re-discover whenever a change notification arrives.
        let session_result: Result<(), McpHubError> = loop {
            tokio::select! {
                change = receiver.recv() => match change {
                    Some(()) => {
                        budget.reset();
                        if let Err(error) = service.discover_tools(server.user_id, server.id).await {
                            tracing::warn!(%error, server = %server.name, "MCP re-discover after change failed");
                        }
                    }
                    None => break Ok(()),
                },
                joined = &mut listen_task => {
                    break match joined {
                        Ok(Ok(())) => Ok(()),
                        Ok(Err(error)) => Err(error),
                        Err(error) => Err(McpHubError::Transport(error.to_string())),
                    };
                }
            }
        };
        if let Err(error) = session_result {
            tracing::warn!(%error, server = %server.name, "MCP subscription session ended");
        }
        // Missed notifications are never replayed — re-discover on reconnect.
        let _ = service.discover_tools(server.user_id, server.id).await;
        let Some(delay) = budget.next_delay() else {
            tracing::warn!(
                server = %server.name,
                "MCP subscription reconnect budget exhausted; listener stopped"
            );
            return;
        };
        tokio::time::sleep(delay).await;
    }
}
