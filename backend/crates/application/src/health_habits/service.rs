//! Module 3 use cases: idempotent biometric ingestion, the medical-conditions
//! CRUD graph and System 2 safety-constraint evaluation (TASK-301).

use std::sync::Arc;

use lifeos_domain::health_habits::{
    evaluate_contraindications, BiometricSample, Contraindication, HealthCondition, MAX_BATCH_SIZE,
};
use uuid::Uuid;

use super::error::HealthError;
use super::ports::{
    BiometricSampleRepository, HealthConditionRepository, HealthEvent, HealthEventPublisher,
    InsertOutcome, NewBiometricSample, NewHealthCondition, UpdateHealthCondition,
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
