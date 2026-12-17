//! Weekly Laya CPU fine-tuning & conformal calibration apalis runtime
//! (TASK-405 AC1; Doc 04 §2.1(4-5); same shape as the System 2 weekly
//! review runtime).
//!
//! An hourly scheduler tick fans out one `WeeklyCalibrationJob` per user whose
//! untrained confirmed rows meet the 150-row cold-start threshold, once per
//! UTC day at the configured off-peak hour (default 03:00 UTC). The apalis
//! worker calls `POST /v1/train` on laya-service; the service runs
//! `agent.fit` / `agent.calibrate`, smoke-classifies, and atomically promotes
//! the calibrated checkpoint. Only after a promotion does the worker mark the
//! training rows `used_in_training = true`.

use std::sync::Arc;
use std::time::Duration;

use apalis::prelude::*;
use apalis_redis::RedisStorage;
use chrono::{NaiveDate, Timelike, Utc};
use lifeos_application::laya::calibration::{
    CalibrationRun, CalibrationSampleStore, LayaTrainer, WeeklyCalibrationService,
};
use lifeos_domain::laya::LayaCalibrationError;
use serde::{Deserialize, Serialize};
use tokio::task::JoinHandle;
use uuid::Uuid;

use super::calibration_config::LayaCalibrationSettings;
use super::calibration_repo::PgCalibrationSampleStore;
use super::client::LayaClient;

/// One weekly calibration job for a single account.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WeeklyCalibrationJob {
    /// Owner account id.
    pub user_id: Uuid,
}

/// Handles to the weekly calibration background tasks.
pub struct LayaCalibrationHandles {
    /// Scheduler loop that enqueues weekly calibration jobs off-peak.
    pub scheduler: JoinHandle<()>,
    /// apalis worker processing weekly calibration jobs.
    pub worker: JoinHandle<()>,
}

impl LayaCalibrationHandles {
    /// Stops both background tasks (tests and graceful shutdown).
    pub fn abort(&self) {
        self.scheduler.abort();
        self.worker.abort();
    }
}

/// Concrete production wiring for the weekly calibration service.
pub type ProductionCalibrationService =
    WeeklyCalibrationService<PgCalibrationSampleStore, LayaClient>;

async fn handle_weekly_calibration(
    job: WeeklyCalibrationJob,
    service: Data<Arc<ProductionCalibrationService>>,
) -> Result<(), BoxDynError> {
    run_weekly_calibration(&service, job)
        .await
        .map(|_| ())
        .map_err(|error| -> BoxDynError { Box::new(error) })
}

/// Executes one calibration job and records its outcome (testable worker body).
///
/// The rows are marked `used_in_training` only when laya-service promoted the
/// checkpoint after its smoke gate; a declined or failed run leaves them
/// untrained so the next retry/tick can pick them up.
pub async fn run_weekly_calibration<S, T>(
    service: &WeeklyCalibrationService<S, T>,
    job: WeeklyCalibrationJob,
) -> Result<CalibrationRun, LayaCalibrationError>
where
    S: CalibrationSampleStore,
    T: LayaTrainer,
{
    let run = service.calibrate_user(job.user_id).await?;
    match &run {
        CalibrationRun::Skipped { confirmed_rows } => {
            tracing::info!(
                user_id = %job.user_id,
                confirmed_rows,
                "laya weekly calibration skipped: below 150 confirmed rows"
            );
        }
        CalibrationRun::Promoted {
            outcome,
            marked_rows,
        } => {
            tracing::info!(
                user_id = %job.user_id,
                checkpoint_version = ?outcome.checkpoint_version,
                marked_rows,
                "laya weekly calibration promoted checkpoint"
            );
        }
        CalibrationRun::NotPromoted { outcome } => {
            tracing::warn!(
                user_id = %job.user_id,
                reason = ?outcome.reason,
                "laya weekly calibration not promoted; samples stay untrained"
            );
        }
    }
    Ok(run)
}

/// Spawns the apalis weekly calibration worker and its off-peak scheduler.
///
/// # Errors
///
/// [`LayaCalibrationError::Store`] when Valkey cannot be reached.
pub async fn spawn_laya_calibration_runtime(
    settings: LayaCalibrationSettings,
    valkey_url: &str,
    service: Arc<ProductionCalibrationService>,
) -> Result<LayaCalibrationHandles, LayaCalibrationError> {
    let connection = apalis_redis::connect(valkey_url)
        .await
        .map_err(|error| LayaCalibrationError::Store(error.to_string()))?;
    let heartbeat = settings.tick_interval.min(Duration::from_secs(5));
    let redis_config = apalis_redis::Config::default()
        .queue(&settings.queue_name)
        .heartbeat_interval(heartbeat);
    let storage: RedisStorage<WeeklyCalibrationJob, _> =
        RedisStorage::new(connection).with_config(redis_config);

    let worker_storage = storage.clone();
    let worker_service = Arc::clone(&service);
    let retry_attempts = usize::try_from(settings.retry_attempts).unwrap_or(0);
    let worker = tokio::spawn(async move {
        let worker = WorkerBuilder::new("laya-weekly-calibration")
            .backend(worker_storage)
            .data(worker_service)
            .retry(RetryPolicy::retries(retry_attempts))
            .build(handle_weekly_calibration);
        if let Err(error) = worker.run().await {
            tracing::error!(%error, "Laya weekly calibration apalis worker stopped");
        }
    });

    let mut scheduler_storage = storage;
    let interval = settings.tick_interval;
    let hour = settings.hour_utc;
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
            match service.ready_users().await {
                Ok(users) => {
                    for user_id in users {
                        if let Err(error) = scheduler_storage
                            .push(WeeklyCalibrationJob { user_id })
                            .await
                        {
                            tracing::warn!(
                                %error,
                                "failed to enqueue weekly Laya calibration job"
                            );
                        }
                    }
                }
                Err(error) => {
                    tracing::warn!(
                        %error,
                        "failed to list users ready for weekly Laya calibration"
                    );
                }
            }
        }
    });

    Ok(LayaCalibrationHandles { scheduler, worker })
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::{
        path::PathBuf,
        sync::{Arc, Mutex},
        time::Duration,
    };

    use async_trait::async_trait;
    use lifeos_application::laya::calibration::{
        CalibrationRun, LayaTrainer, WeeklyCalibrationService,
    };
    use lifeos_domain::laya::{
        CalibrationSample, LayaCalibrationError, SmokeReport, TrainingOutcome,
    };
    use sqlx::{postgres::PgPoolOptions, PgPool};
    use testcontainers::{
        core::{IntoContainerPort, WaitFor},
        runners::AsyncRunner,
        ContainerAsync, GenericImage, ImageExt,
    };
    use uuid::Uuid;

    use super::{run_weekly_calibration, PgCalibrationSampleStore, WeeklyCalibrationJob};

    async fn start_pg() -> (ContainerAsync<GenericImage>, PgPool) {
        let container = GenericImage::new("timescale/timescaledb-ha", "pg16")
            .with_exposed_port(5432_u16.tcp())
            .with_wait_for(WaitFor::seconds(8))
            .with_env_var("POSTGRES_USER", "lifeos")
            .with_env_var("POSTGRES_PASSWORD", "lifeos")
            .with_env_var("POSTGRES_DB", "lifeos")
            .start()
            .await
            .unwrap();
        let port = container.get_host_port_ipv4(5432).await.unwrap();
        let url = format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos");
        let pool = loop {
            match PgPoolOptions::new().max_connections(3).connect(&url).await {
                Ok(pool) => break pool,
                Err(_) => tokio::time::sleep(Duration::from_millis(500)).await,
            }
        };
        let mut files: Vec<PathBuf> =
            std::fs::read_dir(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations"))
                .unwrap()
                .filter_map(|entry| entry.ok().map(|entry| entry.path()))
                .filter(|path| path.to_string_lossy().ends_with(".up.sql"))
                .collect();
        files.sort();
        for path in files {
            sqlx::raw_sql(sqlx::AssertSqlSafe(std::fs::read_to_string(&path).unwrap()))
                .execute(&pool)
                .await
                .unwrap();
        }
        (container, pool)
    }

    async fn seed_user_with_rows(pool: &PgPool, user_id: Uuid, rows: i32) {
        sqlx::query(
            "INSERT INTO users (id, email, password_hash_argon2id) VALUES ($1, $2, 'hash')",
        )
        .bind(user_id)
        .bind(format!("{user_id}@lifeos.local"))
        .execute(pool)
        .await
        .unwrap();
        sqlx::query(
            "INSERT INTO laya_feedback_samples \
             (user_id, schema_name, state_json, predicted_label, confirmed_label) \
             SELECT $1, 'finance_triage', \
             jsonb_build_object('merchant', 'MERCHANT ' || g, 'amount_egp', '450.00'), \
             'lifestyle_want', 'essential_need' \
             FROM generate_series(1, $2) AS g",
        )
        .bind(user_id)
        .bind(rows)
        .execute(pool)
        .await
        .unwrap();
    }

    struct RecordingTrainer {
        outcome: Result<TrainingOutcome, LayaCalibrationError>,
        received: Arc<Mutex<Vec<CalibrationSample>>>,
    }

    #[async_trait]
    impl LayaTrainer for RecordingTrainer {
        async fn train(
            &self,
            samples: &[CalibrationSample],
        ) -> Result<TrainingOutcome, LayaCalibrationError> {
            *self.received.lock().unwrap() = samples.to_vec();
            self.outcome.clone()
        }
    }

    fn promoted() -> TrainingOutcome {
        TrainingOutcome {
            promoted: true,
            checkpoint_version: Some("v0001".to_owned()),
            reason: None,
            report: serde_json::json!({"n_fit": 150, "n_calibrate": 30, "kept": 5,
                                       "serving": ["finance_triage"]}),
            smoke: SmokeReport {
                passed: true,
                checked: 10,
            },
        }
    }

    async fn marked_count(pool: &PgPool, user_id: Uuid) -> i64 {
        sqlx::query_scalar(
            "SELECT COUNT(*) FROM laya_feedback_samples \
             WHERE user_id = $1 AND used_in_training AND confirmed_label IS NOT NULL",
        )
        .bind(user_id)
        .fetch_one(pool)
        .await
        .unwrap()
    }

    #[tokio::test]
    async fn weekly_job_promotes_at_150_marks_rows_and_is_tenanted() {
        let (_container, pool) = start_pg().await;
        let user_a = Uuid::new_v4();
        let user_b = Uuid::new_v4();
        seed_user_with_rows(&pool, user_a, 150).await;
        seed_user_with_rows(&pool, user_b, 149).await;

        let received = Arc::new(Mutex::new(Vec::new()));
        let trainer = RecordingTrainer {
            outcome: Ok(promoted()),
            received: Arc::clone(&received),
        };
        let service =
            WeeklyCalibrationService::new(PgCalibrationSampleStore::new(pool.clone()), trainer);

        // Only the user at/above 150 untrained confirmed rows is scheduled.
        assert_eq!(service.ready_users().await.unwrap(), vec![user_a]);

        let run = run_weekly_calibration(&service, WeeklyCalibrationJob { user_id: user_a })
            .await
            .unwrap();
        match run {
            CalibrationRun::Promoted {
                outcome,
                marked_rows,
            } => {
                assert!(outcome.promoted);
                assert_eq!(outcome.checkpoint_version.as_deref(), Some("v0001"));
                assert!(outcome.smoke.passed, "smoke classification passed");
                assert_eq!(marked_rows, 150);
            }
            other => panic!("expected promoted calibration, got {other:?}"),
        }
        assert_eq!(
            received.lock().unwrap().len(),
            150,
            "the job sent exactly the 150 confirmed rows to training"
        );
        assert!(received
            .lock()
            .unwrap()
            .iter()
            .all(|sample| sample.confirmed_label.as_deref() == Some("essential_need")));
        assert_eq!(marked_count(&pool, user_a).await, 150);
        assert_eq!(
            marked_count(&pool, user_b).await,
            0,
            "tenancy: user_b's 149 rows are untouched"
        );

        // Idempotent re-run: nothing left untrained -> skipped.
        let rerun = run_weekly_calibration(&service, WeeklyCalibrationJob { user_id: user_a })
            .await
            .unwrap();
        assert!(matches!(rerun, CalibrationRun::Skipped { .. }));
        assert!(service.ready_users().await.unwrap().is_empty());
    }

    #[tokio::test]
    async fn declined_or_failed_promotion_leaves_samples_untrained() {
        let (_container, pool) = start_pg().await;
        let user_smoke = Uuid::new_v4();
        let user_error = Uuid::new_v4();
        seed_user_with_rows(&pool, user_smoke, 150).await;
        seed_user_with_rows(&pool, user_error, 150).await;

        // Smoke gate declined -> NotPromoted -> nothing marked.
        let smoke_service = WeeklyCalibrationService::new(
            PgCalibrationSampleStore::new(pool.clone()),
            RecordingTrainer {
                outcome: Ok(TrainingOutcome {
                    promoted: false,
                    reason: Some("smoke_failed".to_owned()),
                    ..TrainingOutcome::default()
                }),
                received: Arc::new(Mutex::new(Vec::new())),
            },
        );
        let run = run_weekly_calibration(
            &smoke_service,
            WeeklyCalibrationJob {
                user_id: user_smoke,
            },
        )
        .await
        .unwrap();
        assert!(matches!(run, CalibrationRun::NotPromoted { .. }));
        assert_eq!(
            marked_count(&pool, user_smoke).await,
            0,
            "declined promotion leaves rows untrained for the next run"
        );

        // Transport failure -> Err propagates, nothing marked.
        let error_service = WeeklyCalibrationService::new(
            PgCalibrationSampleStore::new(pool.clone()),
            RecordingTrainer {
                outcome: Err(LayaCalibrationError::Transport("500".to_owned())),
                received: Arc::new(Mutex::new(Vec::new())),
            },
        );
        let error = run_weekly_calibration(
            &error_service,
            WeeklyCalibrationJob {
                user_id: user_error,
            },
        )
        .await
        .unwrap_err();
        assert!(matches!(error, LayaCalibrationError::Transport(_)));
        assert_eq!(marked_count(&pool, user_error).await, 0);
    }
}
