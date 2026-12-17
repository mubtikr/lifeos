//! Off-peak Weekly Life Review runtime (TASK-404; Doc 04 §3.1-24; same shape
//! as the memory consolidation runtime).
//!
//! An hourly scheduler tick fans out one `WeeklyReviewJob` per user when the
//! UTC hour matches the configured off-peak hour (default 03:00 UTC), once
//! per UTC day. The apalis worker executes the heavy-tier review; jobs that
//! find quota above 85% of the 5-hour window are deferred automatically by
//! the orchestrator and retried on the next off-peak tick (TASK-404 AC2).

use std::sync::Arc;
use std::time::Duration;

use apalis::prelude::*;
use apalis_redis::RedisStorage;
use chrono::{NaiveDate, Timelike, Utc};
use lifeos_application::ai_orchestrator::service::OrchestratorService;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use serde::{Deserialize, Serialize};
use sqlx::PgPool;
use tokio::task::JoinHandle;
use uuid::Uuid;

use super::config::System2Settings;

/// One weekly review job for a single account.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WeeklyReviewJob {
    /// Owner account id.
    pub user_id: Uuid,
}

/// Handles to the System 2 background tasks.
pub struct AiRuntimeHandles {
    /// Scheduler loop that enqueues weekly review jobs off-peak.
    pub scheduler: JoinHandle<()>,
    /// apalis worker processing weekly review jobs.
    pub worker: JoinHandle<()>,
}

impl AiRuntimeHandles {
    /// Stops both background tasks (tests and graceful shutdown).
    pub fn abort(&self) {
        self.scheduler.abort();
        self.worker.abort();
    }
}

async fn handle_weekly_review(
    job: WeeklyReviewJob,
    service: Data<Arc<OrchestratorService>>,
) -> Result<(), BoxDynError> {
    // `run_weekly_review` returns `Deferred` above 85% of the 5-hour window
    // and completes the heavy-tier review otherwise (AC2).
    service
        .run_weekly_review(job.user_id, Utc::now())
        .await
        .map(|_| ())
        .map_err(|error| -> BoxDynError { Box::new(error) })
}

/// Spawns the apalis weekly review worker and its off-peak scheduler loop.
///
/// # Errors
///
/// [`AiOrchestratorError::Store`] when Valkey cannot be reached.
pub async fn spawn_ai_orchestrator_runtime(
    settings: System2Settings,
    valkey_url: &str,
    service: Arc<OrchestratorService>,
    pool: PgPool,
) -> Result<AiRuntimeHandles, AiOrchestratorError> {
    let connection = apalis_redis::connect(valkey_url)
        .await
        .map_err(|error| AiOrchestratorError::Store(error.to_string()))?;
    let heartbeat = settings.tick_interval.min(Duration::from_secs(5));
    let redis_config = apalis_redis::Config::default()
        .queue(&settings.queue_name)
        .heartbeat_interval(heartbeat);
    let storage: RedisStorage<WeeklyReviewJob, _> =
        RedisStorage::new(connection).with_config(redis_config);

    let worker_storage = storage.clone();
    let worker_service = service.clone();
    let retry_attempts = settings.retry_attempts as usize;
    let worker = tokio::spawn(async move {
        let worker = WorkerBuilder::new("ai-weekly-review")
            .backend(worker_storage)
            .data(worker_service)
            .retry(RetryPolicy::retries(retry_attempts))
            .build(handle_weekly_review);
        if let Err(error) = worker.run().await {
            tracing::error!(%error, "AI weekly review apalis worker stopped");
        }
    });

    let mut scheduler_storage = storage;
    let interval = settings.tick_interval;
    let hour = settings.weekly_review_hour_utc;
    let scheduler = tokio::spawn(async move {
        let mut ticker = tokio::time::interval(interval);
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
            match sqlx::query_scalar::<_, Uuid>("SELECT id FROM users ORDER BY id")
                .fetch_all(&pool)
                .await
            {
                Ok(users) => {
                    for user_id in users {
                        if let Err(error) =
                            scheduler_storage.push(WeeklyReviewJob { user_id }).await
                        {
                            tracing::warn!(%error, "failed to enqueue weekly review job");
                        }
                    }
                }
                Err(error) => {
                    tracing::warn!(%error, "failed to list users for weekly review");
                }
            }
        }
    });

    Ok(AiRuntimeHandles { scheduler, worker })
}
