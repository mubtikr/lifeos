//! Module 3 use cases: idempotent biometric ingestion, the medical-conditions
//! CRUD graph and System 2 safety-constraint evaluation (TASK-301).

use std::sync::Arc;

use chrono::NaiveDate;
use lifeos_domain::health_habits::{
    compute, evaluate_contraindications, BiometricSample, Contraindication, HealthCondition,
    ReadinessOutcome, CALIBRATION_SLEEP_WEIGHT, CALIBRATION_SUBJECTIVE_WEIGHT, HRV_WEIGHT,
    MAX_BATCH_SIZE, RHR_WEIGHT, SLEEP_ARCHITECTURE_WEIGHT, SLEEP_DURATION_WEIGHT,
    SUBJECTIVE_WEIGHT,
};
use uuid::Uuid;

use super::error::HealthError;
use super::ports::{
    BiometricSampleRepository, DailyReadinessRepository, HealthConditionRepository, HealthEvent,
    HealthEventPublisher, InsertOutcome, NewBiometricSample, NewDailyReadiness, NewHealthCondition,
    ReadinessWindowPort, RegimenCompliancePort, UpdateHealthCondition,
};

/// Health, biometrics and conditions service shared by every HTTP handler.
pub struct HealthHabitsService {
    samples: Arc<dyn BiometricSampleRepository>,
    conditions: Arc<dyn HealthConditionRepository>,
    events: Arc<dyn HealthEventPublisher>,
}

impl HealthHabitsService {
    /// Builds the service from its ports.
    #[must_use]
    pub const fn new(
        samples: Arc<dyn BiometricSampleRepository>,
        conditions: Arc<dyn HealthConditionRepository>,
        events: Arc<dyn HealthEventPublisher>,
    ) -> Self {
        Self {
            samples,
            conditions,
            events,
        }
    }

    /// Ingests one authenticated batch (AC1): validates, inserts idempotently
    /// and emits `biometric.synced` exactly once when rows landed.
    pub async fn ingest(
        &self,
        user_id: Uuid,
        samples: Vec<NewBiometricSample>,
    ) -> Result<InsertOutcome, HealthError> {
        if samples.is_empty() {
            return Err(HealthError::Validation(
                "at least one biometric sample is required".to_owned(),
            ));
        }
        if samples.len() > MAX_BATCH_SIZE {
            return Err(HealthError::Validation(format!(
                "a batch may carry at most {MAX_BATCH_SIZE} samples"
            )));
        }
        for sample in &samples {
            let domain_sample = BiometricSample {
                client_event_id: sample.client_event_id.clone(),
                recorded_at: sample.recorded_at,
                metric_type: sample.metric_type,
                value: sample.value,
                unit: sample.unit.clone(),
                source: sample.source.clone(),
            };
            domain_sample.validate().map_err(HealthError::Validation)?;
        }
        let outcome = self.samples.insert_batch(user_id, &samples).await?;
        if outcome.persisted > 0 {
            self.events
                .publish(
                    user_id,
                    HealthEvent::BiometricSynced {
                        persisted: outcome.persisted,
                        duplicates: outcome.duplicates,
                    },
                )
                .await;
        }
        Ok(outcome)
    }

    /// Creates one medical condition.
    pub async fn create_condition(
        &self,
        user_id: Uuid,
        new: &NewHealthCondition,
    ) -> Result<HealthCondition, HealthError> {
        validate_condition_name(&new.condition_name)?;
        validate_constraints(&new.safety_constraints)?;
        self.conditions.create(user_id, new).await
    }

    /// Lists every condition for this user.
    pub async fn list_conditions(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<HealthCondition>, HealthError> {
        self.conditions.list(user_id).await
    }

    /// Reads one condition (tenancy-safe 404).
    pub async fn get_condition(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
    ) -> Result<HealthCondition, HealthError> {
        self.conditions
            .find(user_id, condition_id)
            .await?
            .ok_or(HealthError::NotFound("health condition"))
    }

    /// Applies one partial update.
    pub async fn update_condition(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
        changes: &UpdateHealthCondition,
    ) -> Result<HealthCondition, HealthError> {
        if let Some(name) = changes.condition_name.as_deref() {
            validate_condition_name(name)?;
        }
        if let Some(constraints) = changes.safety_constraints.as_deref() {
            validate_constraints(constraints)?;
        }
        self.conditions
            .find(user_id, condition_id)
            .await?
            .ok_or(HealthError::NotFound("health condition"))?;
        self.conditions.update(user_id, condition_id, changes).await
    }

    /// Deletes one condition.
    pub async fn delete_condition(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
    ) -> Result<(), HealthError> {
        if !self.conditions.delete(user_id, condition_id).await? {
            return Err(HealthError::NotFound("health condition"));
        }
        Ok(())
    }

    /// Evaluates active conditions into structured contraindications (AC2).
    pub async fn contraindications(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<Contraindication>, HealthError> {
        let active = self.conditions.list_active(user_id).await?;
        Ok(evaluate_contraindications(&active))
    }
}

/// Daily Energy Readiness use case (TASK-302, Doc 03 §3.2).
///
/// Separate from [`HealthHabitsService`] so its existing constructor callers
/// stay untouched; it composes the same [`HealthEventPublisher`] port.
pub struct ReadinessService {
    window: Arc<dyn ReadinessWindowPort>,
    regimens: Arc<dyn RegimenCompliancePort>,
    readiness: Arc<dyn DailyReadinessRepository>,
    events: Arc<dyn HealthEventPublisher>,
}

impl ReadinessService {
    /// Builds the readiness use case from its ports.
    #[must_use]
    pub const fn new(
        window: Arc<dyn ReadinessWindowPort>,
        regimens: Arc<dyn RegimenCompliancePort>,
        readiness: Arc<dyn DailyReadinessRepository>,
        events: Arc<dyn HealthEventPublisher>,
    ) -> Self {
        Self {
            window,
            regimens,
            readiness,
            events,
        }
    }

    /// Computes, persists and publishes one day's readiness score.
    ///
    /// `subjective` is the 1–5 Morning Subjective Energy Slider;
    /// `manual_sleep_hours` is the optional zero-wearable sleep entry.
    pub async fn compute_readiness(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        subjective: u8,
        manual_sleep_hours: Option<f64>,
    ) -> Result<ReadinessOutcome, HealthError> {
        if !(1..=5).contains(&subjective) {
            return Err(HealthError::Validation(
                "subjective energy must be between 1 and 5".to_owned(),
            ));
        }
        if let Some(hours) = manual_sleep_hours {
            if !hours.is_finite() || !(0.0..=24.0).contains(&hours) {
                return Err(HealthError::Validation(
                    "manual_sleep_hours must be a finite value between 0 and 24".to_owned(),
                ));
            }
        }
        let window = self.window.load_window(user_id, date).await?;
        let missed = self
            .regimens
            .missed_critical_regimens(user_id, date)
            .await?;
        let missed_ids: Vec<Uuid> = missed.iter().map(|miss| miss.regimen_id).collect();
        let outcome = compute(date, &window, &missed_ids, subjective, manual_sleep_hours);
        let weights = if outcome.is_calibrating {
            serde_json::json!({
                "sleep_duration": CALIBRATION_SLEEP_WEIGHT,
                "sleep_architecture": 0,
                "hrv": 0,
                "rhr": 0,
                "subjective": CALIBRATION_SUBJECTIVE_WEIGHT,
            })
        } else {
            serde_json::json!({
                "sleep_duration": SLEEP_DURATION_WEIGHT,
                "sleep_architecture": SLEEP_ARCHITECTURE_WEIGHT,
                "hrv": HRV_WEIGHT,
                "rhr": RHR_WEIGHT,
                "subjective": SUBJECTIVE_WEIGHT,
            })
        };
        let breakdown = serde_json::json!({
            "mode": if outcome.is_calibrating { "calibrating" } else { "full" },
            "calibrating_day": outcome.calibrating_day,
            "components": {
                "sleep_duration": outcome.components.sleep_duration,
                "sleep_architecture": outcome.components.sleep_architecture,
                "hrv": outcome.components.hrv,
                "rhr": outcome.components.rhr,
                "subjective": outcome.components.subjective,
            },
            "weights": weights,
            "anomalies": outcome.anomalies.iter().map(anomaly_label).collect::<Vec<_>>(),
            "highlight_scale_to_minutes": outcome.highlight_scale_to_minutes,
        })
        .to_string();
        let record = NewDailyReadiness {
            date,
            score: i16::from(outcome.score),
            is_calibrating: outcome.is_calibrating,
            subjective_score: i16::from(subjective),
            breakdown,
        };
        self.readiness.save(user_id, &record).await?;
        self.events
            .publish(
                user_id,
                HealthEvent::ReadinessComputed {
                    date,
                    score: outcome.score,
                    is_calibrating: outcome.is_calibrating,
                    highlight_scale_to_minutes: outcome.highlight_scale_to_minutes,
                },
            )
            .await;
        if let Some(severity) = outcome.severity {
            self.events
                .publish(
                    user_id,
                    HealthEvent::BiometricAnomaly {
                        date,
                        triggers: outcome.anomalies.clone(),
                        severity,
                    },
                )
                .await;
        }
        Ok(outcome)
    }
}

/// Stable wire label for one anomaly trigger in the breakdown JSONB.
fn anomaly_label(trigger: &lifeos_domain::health_habits::AnomalyTrigger) -> &'static str {
    use lifeos_domain::health_habits::AnomalyTrigger;
    match trigger {
        AnomalyTrigger::SleepDeprivation { .. } => "sleep_deprivation",
        AnomalyTrigger::RhrSpike { .. } => "rhr_spike",
        AnomalyTrigger::MissedCriticalRegimen { .. } => "missed_critical_regimen",
    }
}

/// Rejects blank condition labels before they reach SQL.
fn validate_condition_name(name: &str) -> Result<(), HealthError> {
    let trimmed = name.trim();
    if trimmed.is_empty() {
        return Err(HealthError::Validation(
            "condition_name is required".to_owned(),
        ));
    }
    if trimmed.chars().count() > 200 {
        return Err(HealthError::Validation(
            "condition_name must be at most 200 characters".to_owned(),
        ));
    }
    Ok(())
}

/// Rejects blank constraint keys so System 2 never sees an empty rule.
fn validate_constraints(constraints: &[String]) -> Result<(), HealthError> {
    if constraints.iter().any(|key| key.trim().is_empty()) {
        return Err(HealthError::Validation(
            "safety_constraints entries must be non-empty keys".to_owned(),
        ));
    }
    Ok(())
}
