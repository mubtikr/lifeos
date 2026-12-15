//! apalis sync workers for the connector SDK (Doc 06 §2.1-6, Doc 03 §1).
//!
//! A scheduler tick enqueues one `ConnectorSyncJob` per registered workspace;
//! an apalis worker (Redis/Valkey-backed, with retries) runs the delta sync so
//! retries, backoff, and shutdown are apalis's job — the same shape as the
//! notifications runtime.

use std::sync::Arc;
use std::time::Duration;

use apalis::prelude::*;
use apalis_redis::RedisStorage;
use lifeos_application::connectors::{
    ConnectorRegistrationRepository, ConnectorService, ConnectorServiceError,
};
use serde::{Deserialize, Serialize};
use tokio::task::JoinHandle;
use uuid::Uuid;

use super::config::ConnectorSettings;

/// One delta-sync job for a single registered workspace.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConnectorSyncJob {
    /// Owner account id.
    pub user_id: Uuid,
    /// Connector registration id.
    pub connector_id: Uuid,
}

async fn handle_connector_sync(
    job: ConnectorSyncJob,
    service: Data<Arc<ConnectorService>>,
) -> Result<(), BoxDynError> {
    service
        .sync_workspace(job.user_id, job.connector_id)
        .await
        .map(|_| ())
        .map_err(|error| -> BoxDynError { Box::new(error) })
}

/// Handles to the connector background tasks.
pub struct ConnectorRuntimeHandles {
    /// Scheduler loop that enqueues sync jobs on a cadence.
    pub scheduler: JoinHandle<()>,
    /// apalis worker processing sync jobs.
    pub worker: JoinHandle<()>,
}

impl ConnectorRuntimeHandles {
    /// Stops both background tasks (used by tests and graceful shutdown).
    pub fn abort(&self) {
        self.scheduler.abort();
        self.worker.abort();
    }
}

/// Spawns the apalis connector-sync worker and its scheduler loop.
pub async fn spawn_connector_sync_runtime(
    settings: ConnectorSettings,
    valkey_url: &str,
    service: Arc<ConnectorService>,
    registrations: Arc<dyn ConnectorRegistrationRepository>,
) -> Result<ConnectorRuntimeHandles, ConnectorServiceError> {
    let connection = apalis_redis::connect(valkey_url)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
    // The Redis backend parks after an empty fetch and wakes on its heartbeat
    // poll, so bound the heartbeat by the sync cadence (default 30s is too
    // slow for a 200ms test cadence) and keep a dedicated queue name.
    let heartbeat = settings.sync_interval.min(Duration::from_secs(5));
    let redis_config = apalis_redis::Config::default()
        .queue("connectors-sync")
        .heartbeat_interval(heartbeat);
    let storage: RedisStorage<ConnectorSyncJob, _> =
        RedisStorage::new(connection).with_config(redis_config);

    let worker_storage = storage.clone();
    let worker_service = service.clone();
    let retry_attempts = settings.retry_attempts;
    let worker = tokio::spawn(async move {
        let worker = WorkerBuilder::new("connectors-sync")
            .backend(worker_storage)
            .data(worker_service)
            .retry(RetryPolicy::retries(retry_attempts))
            .build(handle_connector_sync);
        if let Err(error) = worker.run().await {
            tracing::error!(%error, "connector sync apalis worker stopped");
        }
    });

    let mut scheduler_storage = storage;
    let interval = settings.sync_interval;
    let scheduler = tokio::spawn(async move {
        let mut ticker = tokio::time::interval(interval);
        loop {
            ticker.tick().await;
            match registrations.list_all().await {
                Ok(references) => {
                    for reference in references {
                        let job = ConnectorSyncJob {
                            user_id: reference.user_id,
                            connector_id: reference.connector_id,
                        };
                        if let Err(error) = scheduler_storage.push(job).await {
                            tracing::warn!(%error, "failed to enqueue connector sync job");
                        }
                    }
                }
                Err(error) => {
                    tracing::warn!(%error, "failed to list connector registrations");
                }
            }
        }
    });

    Ok(ConnectorRuntimeHandles { scheduler, worker })
}
