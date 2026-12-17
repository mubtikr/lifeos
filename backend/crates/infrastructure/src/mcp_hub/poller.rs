//! Scheduled apalis Goal Metric Polling (TASK-504A; Doc 03 §4.3 mode 1).
//!
//! Mirrors the connector-sync runtime shape: a ticker enqueues one
//! [`MetricPollJob`] per due binding into a Valkey-backed apalis queue, and a
//! worker with retries executes [`McpHubService::poll_binding`].

use std::sync::Arc;
use std::time::Duration;

use apalis::prelude::*;
use apalis_redis::RedisStorage;
use lifeos_application::mcp_hub::McpHubService;
use lifeos_domain::mcp_hub::McpHubError;
use serde::{Deserialize, Serialize};
use tokio::task::JoinHandle;
use uuid::Uuid;

use super::config::McpHubSettings;

/// One scheduled metric poll for a single binding.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MetricPollJob {
    /// Owner account id.
    pub user_id: Uuid,
    /// Binding id.
    pub binding_id: Uuid,
}

async fn handle_metric_poll(
    job: MetricPollJob,
    service: Data<Arc<McpHubService>>,
) -> Result<(), BoxDynError> {
    service
        .poll_binding(job.user_id, job.binding_id)
        .await
        .map(|_| ())
        .map_err(|error| -> BoxDynError { Box::new(error) })
}

/// Handles to the MCP metric polling background tasks.
pub struct McpPollerHandles {
    /// Scheduler loop that enqueues due poll jobs.
    pub scheduler: JoinHandle<()>,
    /// apalis worker processing poll jobs.
    pub worker: JoinHandle<()>,
}

impl McpPollerHandles {
    /// Stops both background tasks (tests and graceful shutdown).
    pub fn abort(&self) {
        self.scheduler.abort();
        self.worker.abort();
    }
}

/// Spawns the apalis MCP metric poller (queue `mcp-metric-poll`).
///
/// # Errors
///
/// [`McpHubError::Store`] when Valkey cannot be reached.
pub async fn spawn_mcp_metric_poller(
    settings: McpHubSettings,
    valkey_url: &str,
    service: Arc<McpHubService>,
) -> Result<McpPollerHandles, McpHubError> {
    let connection = apalis_redis::connect(valkey_url)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
    let tick = settings.poll_tick();
    let heartbeat = tick.min(Duration::from_secs(5));
    let redis_config = apalis_redis::Config::default()
        .queue("mcp-metric-poll")
        .heartbeat_interval(heartbeat);
    let storage: RedisStorage<MetricPollJob, _> =
        RedisStorage::new(connection).with_config(redis_config);

    let worker_storage = storage.clone();
    let worker_service = service.clone();
    let retry_attempts = settings.retry_attempts;
    let worker = tokio::spawn(async move {
        let worker = WorkerBuilder::new("mcp-metric-poll")
            .backend(worker_storage)
            .data(worker_service)
            .retry(RetryPolicy::retries(
                usize::try_from(retry_attempts).unwrap_or(3),
            ))
            .build(handle_metric_poll);
        if let Err(error) = worker.run().await {
            tracing::error!(%error, "MCP metric poll apalis worker stopped");
        }
    });

    let mut scheduler_storage = storage;
    let scheduler = tokio::spawn(async move {
        let mut ticker = tokio::time::interval(tick);
        loop {
            ticker.tick().await;
            match service.due_binding_jobs().await {
                Ok(due) => {
                    for (user_id, binding_id) in due {
                        let job = MetricPollJob {
                            user_id,
                            binding_id,
                        };
                        if let Err(error) = scheduler_storage.push(job).await {
                            tracing::warn!(%error, "failed to enqueue MCP metric poll job");
                        }
                    }
                }
                Err(error) => {
                    tracing::warn!(%error, "failed to list due MCP goal bindings");
                }
            }
        }
    });

    Ok(McpPollerHandles { scheduler, worker })
}
