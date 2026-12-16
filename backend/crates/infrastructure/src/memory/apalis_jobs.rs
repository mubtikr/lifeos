//! Nightly off-peak Sleep-Time Consolidation runtime (Doc 04 §5.8).
//!
//! An hourly scheduler tick enqueues one `ConsolidationJob` per user with
//! fresh facts when the UTC hour matches the configured off-peak hour
//! (default 03:00 UTC, plan D13); an apalis worker (Redis/Valkey-backed, with
//! retries) executes the consolidation pass — the same shape as the
//! connector-sync and notification runtimes.

use std::sync::Arc;
use std::time::Duration;

use apalis::prelude::*;
use apalis_redis::RedisStorage;
use chrono::{NaiveDate, Timelike, Utc};
use lifeos_application::memory::service::MemoryService;
use lifeos_domain::memory::MemoryError;
use serde::{Deserialize, Serialize};
use tokio::task::JoinHandle;
use uuid::Uuid;

use super::config::MemorySettings;

/// One consolidation job for a single account.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ConsolidationJob {
    /// Owner account id.
    pub user_id: Uuid,
}

/// Handles to the memory background tasks.
pub struct MemoryRuntimeHandles {
    /// Scheduler loop that enqueues consolidation jobs off-peak.
    pub scheduler: JoinHandle<()>,
    /// apalis worker processing consolidation jobs.
    pub worker: JoinHandle<()>,
}

impl MemoryRuntimeHandles {
    /// Stops both background tasks (tests and graceful shutdown).
    pub fn abort(&self) {
        self.scheduler.abort();
        self.worker.abort();
    }
}

async fn handle_consolidation(
    job: ConsolidationJob,
    service: Data<Arc<MemoryService>>,
) -> Result<(), BoxDynError> {
    service
        .consolidate_once(job.user_id, Utc::now())
        .await
        .map(|_| ())
        .map_err(|error| -> BoxDynError { Box::new(error) })
}

/// Spawns the apalis consolidation worker and its off-peak scheduler loop.
///
/// # Errors
///
/// [`MemoryError::Store`] when Valkey cannot be reached.
pub async fn spawn_memory_consolidation_runtime(
    settings: MemorySettings,
    valkey_url: &str,
    service: Arc<MemoryService>,
) -> Result<MemoryRuntimeHandles, MemoryError> {
    let connection = apalis_redis::connect(valkey_url)
        .await
        .map_err(|error| MemoryError::Store(error.to_string()))?;
    let heartbeat = settings.tick_interval.min(Duration::from_secs(5));
    let redis_config = apalis_redis::Config::default()
        .queue(&settings.queue_name)
        .heartbeat_interval(heartbeat);
    let storage: RedisStorage<ConsolidationJob, _> =
        RedisStorage::new(connection).with_config(redis_config);

    let worker_storage = storage.clone();
    let worker_service = service.clone();
    let retry_attempts = settings.retry_attempts;
    let worker = tokio::spawn(async move {
        let worker = WorkerBuilder::new("memory-consolidation")
            .backend(worker_storage)
            .data(worker_service)
            .retry(RetryPolicy::retries(retry_attempts))
            .build(handle_consolidation);
        if let Err(error) = worker.run().await {
            tracing::error!(%error, "memory consolidation apalis worker stopped");
        }
    });

    let mut scheduler_storage = storage;
    let interval = settings.tick_interval;
    let hour = settings.consolidation_hour;
    let scheduler = tokio::spawn(async move {
        let mut ticker = tokio::time::interval(interval);
        // Fire the nightly fan-out once per UTC day (not once per tick inside
        // the off-peak hour): consolidation is not idempotent for REINFORCE.
        let mut last_enqueued_day: Option<NaiveDate> = None;
        loop {
            ticker.tick().await;
            let now = Utc::now();
            if now.hour() != hour {
                continue;
            }
            let today = now.date_naive();
            if last_enqueued_day == Some(today) {
                continue;
            }
            last_enqueued_day = Some(today);
            match service.users_for_consolidation(now).await {
                Ok(users) => {
                    for user_id in users {
                        if let Err(error) =
                            scheduler_storage.push(ConsolidationJob { user_id }).await
                        {
                            tracing::warn!(%error, "failed to enqueue memory consolidation job");
                        }
                    }
                }
                Err(error) => {
                    tracing::warn!(%error, "failed to list users for memory consolidation");
                }
            }
        }
    });

    Ok(MemoryRuntimeHandles { scheduler, worker })
}
