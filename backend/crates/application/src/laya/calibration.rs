//! Weekly Laya calibration ports + orchestration (TASK-405, Doc 04 §2.1(4-5)).
//!
//! AC1: *Given* >=150 confirmed feedback samples, *when* the weekly calibration
//! job runs, *then* laya-service updates the checkpoint safely, marks samples
//! `used_in_training = true`, and passes smoke classification before promoting.

use async_trait::async_trait;
use lifeos_domain::laya::{
    is_calibration_ready, CalibrationSample, LayaCalibrationError, TrainingOutcome,
    CALIBRATION_MAX_ROWS, CALIBRATION_MIN_CONFIRMED_ROWS,
};
use uuid::Uuid;

/// Persistence port for `laya_feedback_samples` training rows.
#[async_trait]
pub trait CalibrationSampleStore: Send + Sync {
    /// Users whose untrained confirmed rows meet `min_rows` (tenancy: per user).
    async fn users_ready_for_calibration(
        &self,
        min_rows: i64,
    ) -> Result<Vec<Uuid>, LayaCalibrationError>;

    /// Loads up to `limit` untrained confirmed rows for one user, tenanted.
    async fn load_untrained_samples(
        &self,
        user_id: Uuid,
        limit: i64,
    ) -> Result<Vec<CalibrationSample>, LayaCalibrationError>;

    /// Marks the given sample ids as used in training for one user, tenanted.
    async fn mark_used_in_training(
        &self,
        user_id: Uuid,
        sample_ids: &[Uuid],
    ) -> Result<u64, LayaCalibrationError>;
}

/// Port to the local Laya training pipeline (`POST /v1/train`).
#[async_trait]
pub trait LayaTrainer: Send + Sync {
    /// Fits heads + conformal calibration, runs the smoke gate and promotes
    /// atomically (rollback safety lives inside laya-service).
    async fn train(
        &self,
        samples: &[CalibrationSample],
    ) -> Result<TrainingOutcome, LayaCalibrationError>;
}

/// What happened when one user's weekly calibration ran.
#[derive(Debug, Clone, PartialEq)]
pub enum CalibrationRun {
    /// Fewer than 150 confirmed rows: the job skips, nothing is marked.
    Skipped {
        /// Number of untrained confirmed rows found for the user.
        confirmed_rows: i64,
    },
    /// The checkpoint was promoted and the samples marked `used_in_training`.
    Promoted {
        /// Training/smoke outcome from laya-service.
        outcome: TrainingOutcome,
        /// Rows whose `used_in_training` flipped to true in this run.
        marked_rows: u64,
    },
    /// The service declined to promote (e.g. smoke failed): nothing is marked.
    NotPromoted {
        /// Why the service declined, from the training report.
        outcome: TrainingOutcome,
    },
}

/// Orchestrates one user's weekly Laya CPU calibration.
pub struct WeeklyCalibrationService<S, T> {
    store: S,
    trainer: T,
}

impl<S: CalibrationSampleStore, T: LayaTrainer> WeeklyCalibrationService<S, T> {
    /// Wraps the sample store and the training port.
    pub const fn new(store: S, trainer: T) -> Self {
        Self { store, trainer }
    }

    /// Users that should receive a weekly calibration job right now.
    pub async fn ready_users(&self) -> Result<Vec<Uuid>, LayaCalibrationError> {
        self.store
            .users_ready_for_calibration(CALIBRATION_MIN_CONFIRMED_ROWS)
            .await
    }

    /// Runs one user's weekly calibration.
    ///
    /// Rows are marked `used_in_training` only after laya-service reports a
    /// promotion, so a failed or smoke-rejected run stays retry-eligible.
    pub async fn calibrate_user(
        &self,
        user_id: Uuid,
    ) -> Result<CalibrationRun, LayaCalibrationError> {
        let samples = self
            .store
            .load_untrained_samples(user_id, CALIBRATION_MAX_ROWS)
            .await?;
        let trainable: Vec<CalibrationSample> = samples
            .into_iter()
            .filter(|sample| sample.confirmed_label.is_some())
            .collect();
        let confirmed_rows = i64::try_from(trainable.len()).unwrap_or(i64::MAX);
        if !is_calibration_ready(confirmed_rows) {
            return Ok(CalibrationRun::Skipped { confirmed_rows });
        }
        let outcome = self.trainer.train(&trainable).await?;
        if !outcome.promoted {
            return Ok(CalibrationRun::NotPromoted { outcome });
        }
        let ids: Vec<Uuid> = trainable.iter().map(|sample| sample.id).collect();
        let marked_rows = self.store.mark_used_in_training(user_id, &ids).await?;
        Ok(CalibrationRun::Promoted {
            outcome,
            marked_rows,
        })
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::sync::{Arc, Mutex};

    use serde_json::json;

    use super::*;

    struct FakeStore {
        users: Vec<(Uuid, Vec<CalibrationSample>)>,
        marked: Arc<Mutex<Vec<(Uuid, Vec<Uuid>)>>>,
    }

    #[async_trait]
    impl CalibrationSampleStore for FakeStore {
        async fn users_ready_for_calibration(
            &self,
            min_rows: i64,
        ) -> Result<Vec<Uuid>, LayaCalibrationError> {
            Ok(self
                .users
                .iter()
                .filter(|(_, rows)| {
                    let confirmed = rows.iter().filter(|r| r.confirmed_label.is_some()).count();
                    i64::try_from(confirmed).unwrap_or(0) >= min_rows
                })
                .map(|(user, _)| *user)
                .collect())
        }

        async fn load_untrained_samples(
            &self,
            user_id: Uuid,
            _limit: i64,
        ) -> Result<Vec<CalibrationSample>, LayaCalibrationError> {
            Ok(self
                .users
                .iter()
                .find(|(user, _)| *user == user_id)
                .map(|(_, rows)| rows.clone())
                .unwrap_or_default())
        }

        async fn mark_used_in_training(
            &self,
            user_id: Uuid,
            sample_ids: &[Uuid],
        ) -> Result<u64, LayaCalibrationError> {
            self.marked
                .lock()
                .unwrap()
                .push((user_id, sample_ids.to_vec()));
            Ok(u64::try_from(sample_ids.len()).unwrap_or(0))
        }
    }

    struct FakeTrainer {
        outcome: Result<TrainingOutcome, LayaCalibrationError>,
        seen: Arc<Mutex<Vec<CalibrationSample>>>,
    }

    #[async_trait]
    impl LayaTrainer for FakeTrainer {
        async fn train(
            &self,
            samples: &[CalibrationSample],
        ) -> Result<TrainingOutcome, LayaCalibrationError> {
            *self.seen.lock().unwrap() = samples.to_vec();
            self.outcome.clone()
        }
    }

    fn samples(count: usize) -> Vec<CalibrationSample> {
        (0..count)
            .map(|index| CalibrationSample {
                id: Uuid::new_v4(),
                schema_name: "finance_triage".to_owned(),
                state_json: json!({"merchant": format!("MERCHANT {index}")}),
                predicted_label: Some("lifestyle_want".to_owned()),
                confirmed_label: Some("essential_need".to_owned()),
            })
            .collect()
    }

    fn promoted() -> TrainingOutcome {
        TrainingOutcome {
            promoted: true,
            checkpoint_version: Some("v0001".to_owned()),
            reason: None,
            report: json!({"n_fit": 150}),
            smoke: lifeos_domain::laya::SmokeReport {
                passed: true,
                checked: 10,
            },
        }
    }

    #[tokio::test]
    async fn skips_below_threshold_and_promotes_at_150() {
        let user_below = Uuid::new_v4();
        let user_ready = Uuid::new_v4();
        let store = FakeStore {
            users: vec![(user_below, samples(149)), (user_ready, samples(150))],
            marked: Arc::new(Mutex::new(Vec::new())),
        };
        let seen = Arc::new(Mutex::new(Vec::new()));
        let trainer = FakeTrainer {
            outcome: Ok(promoted()),
            seen: Arc::clone(&seen),
        };
        let service = WeeklyCalibrationService::new(store, trainer);

        assert_eq!(service.ready_users().await.unwrap(), vec![user_ready]);

        let skipped = service.calibrate_user(user_below).await.unwrap();
        assert!(matches!(
            skipped,
            CalibrationRun::Skipped {
                confirmed_rows: 149
            }
        ));
        assert!(
            seen.lock().unwrap().is_empty(),
            "149 rows must not trigger training"
        );

        let run = service.calibrate_user(user_ready).await.unwrap();
        match run {
            CalibrationRun::Promoted {
                outcome,
                marked_rows,
            } => {
                assert!(outcome.promoted);
                assert_eq!(marked_rows, 150);
            }
            other => panic!("expected promoted run, got {other:?}"),
        }
        assert_eq!(seen.lock().unwrap().len(), 150);
    }

    #[tokio::test]
    async fn not_promoted_leaves_rows_unmarked_and_unconfirmed_rows_are_ignored() {
        let user = Uuid::new_v4();
        let mut rows = samples(150);
        rows.push(CalibrationSample {
            id: Uuid::new_v4(),
            schema_name: "finance_triage".to_owned(),
            state_json: json!({}),
            predicted_label: None,
            confirmed_label: None,
        });
        let marked = Arc::new(Mutex::new(Vec::new()));
        let store = FakeStore {
            users: vec![(user, rows)],
            marked: Arc::clone(&marked),
        };
        let seen = Arc::new(Mutex::new(Vec::new()));
        let trainer = FakeTrainer {
            outcome: Ok(TrainingOutcome {
                promoted: false,
                reason: Some("smoke_failed".to_owned()),
                ..TrainingOutcome::default()
            }),
            seen: Arc::clone(&seen),
        };
        let service = WeeklyCalibrationService::new(store, trainer);
        let run = service.calibrate_user(user).await.unwrap();
        assert!(matches!(run, CalibrationRun::NotPromoted { .. }));
        assert!(
            marked.lock().unwrap().is_empty(),
            "unpromoted runs must never mark samples"
        );
        assert_eq!(
            seen.lock().unwrap().len(),
            150,
            "unconfirmed rows never travel to training"
        );
    }

    #[tokio::test]
    async fn trainer_failure_propagates_without_marking() {
        let user = Uuid::new_v4();
        let marked = Arc::new(Mutex::new(Vec::new()));
        let store = FakeStore {
            users: vec![(user, samples(150))],
            marked: Arc::clone(&marked),
        };
        let trainer = FakeTrainer {
            outcome: Err(LayaCalibrationError::Timeout),
            seen: Arc::new(Mutex::new(Vec::new())),
        };
        let service = WeeklyCalibrationService::new(store, trainer);
        let error = service.calibrate_user(user).await.unwrap_err();
        assert_eq!(error, LayaCalibrationError::Timeout);
        assert!(marked.lock().unwrap().is_empty());
    }

    #[test]
    fn threshold_helper_matches_doc04() {
        assert!(!is_calibration_ready(149));
        assert!(is_calibration_ready(150));
    }
}
