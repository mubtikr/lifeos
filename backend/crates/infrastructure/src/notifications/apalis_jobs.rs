//! apalis workers: event consumption, retries, and the maintenance ticker.
//!
//! The Valkey stream is the event source; each entry becomes an apalis job so
//! retries, backoff, and worker shutdown are apalis's job (Doc 06 §2.1 rule 6).

use std::{sync::Arc, time::Duration};

use apalis::prelude::*;
use apalis_redis::RedisStorage;
use chrono::Utc;
use lifeos_application::notifications::{NotificationError, NotificationOrchestratorService};
use lifeos_domain::notifications::NotificationEvent;
use serde::{Deserialize, Serialize};
use tokio::task::JoinHandle;

use super::config::NotificationSettings;
use super::streams::StreamsEventBus;

/// One orchestrator job carried by apalis.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NotificationJob {
    /// The domain event to handle.
    pub event: NotificationEvent,
}

/// Handles one queued event through the orchestrator service.
async fn handle_notification(
    job: NotificationJob,
    service: Data<Arc<NotificationOrchestratorService>>,
) -> Result<(), BoxDynError> {
    service
        .handle_event(Utc::now(), job.event)
        .await
        .map(|_| ())
        .map_err(|error| -> BoxDynError { Box::new(error) })
}

/// Handles running background tasks.
pub struct RuntimeHandles {
    /// Stream consumer loop.
    pub consumer: JoinHandle<()>,
    /// apalis worker processing notification jobs.
    pub worker: JoinHandle<()>,
    /// Digest/Laser self-healing ticker.
    pub maintenance: JoinHandle<()>,
}

impl RuntimeHandles {
    /// Stops every background task (used by tests and graceful shutdown).
    pub fn abort(&self) {
        self.consumer.abort();
        self.worker.abort();
        self.maintenance.abort();
    }
}

/// Spawns the consumer, the apalis worker, and the maintenance ticker.
pub async fn spawn_notification_runtime(
    settings: NotificationSettings,
    valkey_url: &str,
    service: Arc<NotificationOrchestratorService>,
) -> Result<RuntimeHandles, NotificationError> {
    let connection = apalis_redis::connect(valkey_url)
        .await
        .map_err(|error| NotificationError::Stream(error.to_string()))?;
    let storage: RedisStorage<NotificationJob, _> = RedisStorage::new(connection);
    let bus = StreamsEventBus::connect(valkey_url, settings.stream_key.clone()).await?;
    bus.ensure_group(&settings.consumer_group).await?;

    let worker_storage = storage.clone();
    let worker_service = service.clone();
    let retry_attempts = settings.retry_attempts;
    let worker = tokio::spawn(async move {
        let worker = WorkerBuilder::new("notifications-orchestrator")
            .backend(worker_storage)
            .data(worker_service)
            .retry(RetryPolicy::retries(retry_attempts))
            .build(handle_notification);
        if let Err(error) = worker.run().await {
            tracing::error!(%error, "notification apalis worker stopped");
        }
    });

    let consumer_group = settings.consumer_group.clone();
    let consumer_name = settings.consumer_name.clone();
    let consumer = tokio::spawn(async move {
        let mut storage = storage;
        let mut iterations: u64 = 0;
        loop {
            iterations += 1;
            if iterations.is_multiple_of(60) {
                // Recover entries left pending by a dead consumer.
                match bus
                    .claim_stale(&consumer_group, &consumer_name, 60_000, 10)
                    .await
                {
                    Ok(stale) => {
                        for (id, event) in stale {
                            if let Err(error) = storage.push(NotificationJob { event }).await {
                                tracing::error!(%error, "failed to enqueue stale notification job");
                            } else if let Err(error) = bus.ack(&consumer_group, &[id]).await {
                                tracing::warn!(%error, "stale stream ack failed");
                            }
                        }
                    }
                    Err(error) => tracing::warn!(%error, "stale notification claim failed"),
                }
            }
            match bus.read(&consumer_group, &consumer_name, 10, 1_000).await {
                Ok(entries) => {
                    for (id, event) in entries {
                        match storage.push(NotificationJob { event }).await {
                            Ok(()) => {
                                if let Err(error) = bus.ack(&consumer_group, &[id]).await {
                                    tracing::warn!(%error, "stream ack failed");
                                }
                            }
                            Err(error) => {
                                tracing::error!(%error, "failed to enqueue notification job");
                            }
                        }
                    }
                }
                Err(error) => {
                    tracing::warn!(%error, "notification stream read failed");
                    tokio::time::sleep(Duration::from_secs(1)).await;
                }
            }
        }
    });

    let maintenance_interval = settings.maintenance_interval;
    let maintenance = tokio::spawn(async move {
        let mut ticker = tokio::time::interval(maintenance_interval);
        loop {
            ticker.tick().await;
            match service.maintenance_tick(Utc::now()).await {
                Ok(outcome) => {
                    if outcome.digests > 0 || outcome.laser_flushes > 0 {
                        tracing::info!(
                            digests = outcome.digests,
                            laser_flushes = outcome.laser_flushes,
                            "notification maintenance tick"
                        );
                    }
                }
                Err(error) => tracing::warn!(%error, "notification maintenance tick failed"),
            }
        }
    });

    Ok(RuntimeHandles {
        consumer,
        worker,
        maintenance,
    })
}
