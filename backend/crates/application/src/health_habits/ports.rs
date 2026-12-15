//! Repository ports and the domain-event publisher for Module 3
//! (Doc 06 §2.2 hexagonal boundaries).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::health_habits::{
    AnomalySeverity, AnomalyTrigger, HealthCondition, MetricType, ReadinessWindow,
};
use uuid::Uuid;

use super::error::HealthError;

/// One normalised sample ready for a batch insert.
#[derive(Debug, Clone, PartialEq)]
pub struct NewBiometricSample {
    /// Producer-generated dedup key.
    pub client_event_id: String,
    /// When the measurement happened.
    pub recorded_at: DateTime<Utc>,
    /// Which signal this sample carries.
    pub metric_type: MetricType,
    /// Measured magnitude in `unit`.
    pub value: f64,
    /// Unit label (canonical when the producer omitted it).
    pub unit: String,
    /// Producing platform / device.
    pub source: Option<String>,
}

/// Result of one idempotent batch insert.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct InsertOutcome {
    /// Rows that did not exist before this call.
    pub persisted: u64,
    /// Samples suppressed by the `(user_id, client_event_id, recorded_at)`
    /// unique constraint.
    pub duplicates: u64,
}

/// Input for one `health_conditions` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewHealthCondition {
    /// Human label.
    pub condition_name: String,
    /// chronic | temporary | latent ….
    pub category: Option<String>,
    /// active | recovering ….
    pub severity: Option<String>,
    /// Structured clinical rule keys.
    pub safety_constraints: Vec<String>,
    /// Whether System 2 may evaluate it today.
    pub active: bool,
}

/// Partial update for one `health_conditions` row; `None` leaves a field
/// untouched (matching `PATCH` semantics).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct UpdateHealthCondition {
    /// New human label.
    pub condition_name: Option<String>,
    /// New category; blank clears it.
    pub category: Option<String>,
    /// New severity; blank clears it.
    pub severity: Option<String>,
    /// Replacement constraint keys.
    pub safety_constraints: Option<Vec<String>>,
    /// Activate / deactivate.
    pub active: Option<bool>,
}

/// Persists normalised biometric samples into the TimescaleDB hypertable.
#[async_trait]
pub trait BiometricSampleRepository: Send + Sync {
    /// Inserts one batch idempotently; conflicts never error.
    async fn insert_batch(
        &self,
        user_id: Uuid,
        samples: &[NewBiometricSample],
    ) -> Result<InsertOutcome, HealthError>;
}

/// Persists the medical-conditions graph.
#[async_trait]
pub trait HealthConditionRepository: Send + Sync {
    /// Creates one condition row.
    async fn create(
        &self,
        user_id: Uuid,
        new: &NewHealthCondition,
    ) -> Result<HealthCondition, HealthError>;

    /// Lists every condition for this user, newest first.
    async fn list(&self, user_id: Uuid) -> Result<Vec<HealthCondition>, HealthError>;

    /// Lists only the active conditions System 2 evaluates.
    async fn list_active(&self, user_id: Uuid) -> Result<Vec<HealthCondition>, HealthError>;

    /// Finds one condition by id (tenancy-safe `None`).
    async fn find(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
    ) -> Result<Option<HealthCondition>, HealthError>;

    /// Applies a partial update and returns the stored row.
    async fn update(
        &self,
        user_id: Uuid,
        condition_id: Uuid,
        changes: &UpdateHealthCondition,
    ) -> Result<HealthCondition, HealthError>;

    /// Deletes one condition; `false` when it did not exist.
    async fn delete(&self, user_id: Uuid, condition_id: Uuid) -> Result<bool, HealthError>;
}

/// One `prescription_critical` regimen missed on the evaluated date.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenMiss {
    /// Id of the missed regimen.
    pub regimen_id: Uuid,
    /// Human label of the regimen.
    pub name: String,
}

/// Input row persisted into `daily_readiness`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewDailyReadiness {
    /// Calendar date the score applies to.
    pub date: NaiveDate,
    /// Final 0–100 score.
    pub score: i16,
    /// True while fewer than seven days of biometric history exist.
    pub is_calibrating: bool,
    /// Morning Subjective Energy Slider value (1–5).
    pub subjective_score: i16,
    /// Serialised breakdown JSONB document.
    pub breakdown: String,
}

/// A `daily_readiness` row read back from storage.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StoredDailyReadiness {
    /// Calendar date the score applies to.
    pub date: NaiveDate,
    /// Stored score (`None` only for hand-seeded rows).
    pub score: Option<i16>,
    /// Stored calibration flag.
    pub is_calibrating: bool,
    /// Stored slider value.
    pub subjective_score: Option<i16>,
    /// Stored breakdown JSONB, as text.
    pub breakdown: Option<String>,
}

/// Loads the rolling biometric window the readiness engine scores.
#[async_trait]
pub trait ReadinessWindowPort: Send + Sync {
    /// Returns nights, HRV and RHR for the seven days ending at `as_of`.
    async fn load_window(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
    ) -> Result<ReadinessWindow, HealthError>;
}

/// Reads `prescription_critical` regimen misses for the readiness engine.
#[async_trait]
pub trait RegimenCompliancePort: Send + Sync {
    /// Returns active critical regimens logged as `missed` on `date`.
    async fn missed_critical_regimens(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<RegimenMiss>, HealthError>;
}

/// Persists and reads `daily_readiness` rows, always tenanted by `user_id`.
#[async_trait]
pub trait DailyReadinessRepository: Send + Sync {
    /// Creates or updates the single row for `(user_id, date)`.
    async fn save(&self, user_id: Uuid, record: &NewDailyReadiness) -> Result<(), HealthError>;

    /// Finds the row for `(user_id, date)`, tenancy-safe `None`.
    async fn find(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<StoredDailyReadiness>, HealthError>;
}

/// Domain events emitted by Module 3 (TASK-301 ingestion, TASK-302 readiness).
#[derive(Debug, Clone, PartialEq)]
pub enum HealthEvent {
    /// `biometric.synced` — emitted once per batch that persisted rows.
    BiometricSynced {
        /// Rows inserted by this batch.
        persisted: u64,
        /// Samples suppressed as duplicates.
        duplicates: u64,
    },
    /// `readiness.computed` — emitted after every readiness evaluation.
    ReadinessComputed {
        /// Evaluated calendar date.
        date: NaiveDate,
        /// Final 0–100 score.
        score: u8,
        /// Whether the score came from the calibration equation.
        is_calibrating: bool,
        /// Morning Highlight downscale recommendation (Doc 04 §7 row 1).
        highlight_scale_to_minutes: Option<u16>,
    },
    /// `biometric.anomaly` — Tier 3 Urgent Interrupt contract (Doc 04 §2.2 #3).
    BiometricAnomaly {
        /// Evaluated calendar date.
        date: NaiveDate,
        /// Triggers that fired.
        triggers: Vec<AnomalyTrigger>,
        /// Severity tier carried on the wire.
        severity: AnomalySeverity,
    },
}

/// Publishes health domain events (Doc 03 module ownership).
#[async_trait]
pub trait HealthEventPublisher: Send + Sync {
    /// Publishes one event for `user_id`. Publishing must not fail the
    /// ingest; transports log or retry internally.
    async fn publish(&self, user_id: Uuid, event: HealthEvent);
}
