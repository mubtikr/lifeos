//! Request/response bodies for `/api/v1/integrations/biometrics/*` and
//! `/api/v1/health/conditions*` (TASK-301).

use lifeos_domain::health_habits::{Contraindication, HealthCondition};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// One authenticated ingest batch from HealthKit or a custom band.
#[derive(Debug, Deserialize, ToSchema)]
pub struct IngestRequest {
    /// Normalised samples produced by the bridge or webhook.
    pub samples: Vec<BiometricSampleRequest>,
}

/// One normalised biometric sample on the wire.
#[derive(Debug, Deserialize, ToSchema)]
pub struct BiometricSampleRequest {
    /// Producer-generated dedup key (HealthKit UUID or ring event id).
    pub client_event_id: String,
    /// ISO-8601 instant of the measurement (parsed at the edge).
    pub recorded_at: String,
    /// `resting_heart_rate` | `hrv_rmssd` | `sleep_stage_deep` | … .
    pub metric_type: String,
    /// Measured magnitude in `unit`.
    pub value: f64,
    /// Optional unit; the canonical unit applies when omitted.
    pub unit: Option<String>,
    /// Producing platform / device.
    pub source: Option<String>,
}

/// Ingest outcome: rows that landed versus suppressed duplicates.
#[derive(Debug, Serialize, ToSchema)]
pub struct IngestResponse {
    /// Samples inserted by this call.
    pub persisted: u64,
    /// Samples suppressed by the idempotency constraint.
    pub duplicates: u64,
}

/// `POST /api/v1/health/conditions` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateConditionRequest {
    /// Human label, e.g. "Patellofemoral knee syndrome".
    pub condition_name: String,
    /// chronic | temporary | latent … .
    pub category: Option<String>,
    /// active | recovering … .
    pub severity: Option<String>,
    /// Structured clinical rules, e.g. `["no_high_impact_running"]`.
    pub safety_constraints: Option<Vec<String>>,
    /// Whether System 2 may evaluate it today (defaults to true).
    pub active: Option<bool>,
}

/// `PATCH /api/v1/health/conditions/{id}` body; omitted fields are unchanged.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateConditionRequest {
    /// New human label.
    pub condition_name: Option<String>,
    /// New category; an empty string clears it.
    pub category: Option<String>,
    /// New severity; an empty string clears it.
    pub severity: Option<String>,
    /// Replacement rule keys.
    pub safety_constraints: Option<Vec<String>>,
    /// Activate / deactivate.
    pub active: Option<bool>,
}

/// Stored condition with its structured rules.
#[derive(Debug, Serialize, ToSchema)]
pub struct ConditionDto {
    /// Primary key.
    pub id: Uuid,
    /// Human label.
    pub condition_name: String,
    /// chronic | temporary | latent … .
    pub category: Option<String>,
    /// active | recovering … .
    pub severity: Option<String>,
    /// Structured clinical rule keys.
    pub safety_constraints: Vec<String>,
    /// Whether System 2 evaluates it today.
    pub active: bool,
}

impl From<&HealthCondition> for ConditionDto {
    fn from(condition: &HealthCondition) -> Self {
        Self {
            id: condition.id,
            condition_name: condition.condition_name.clone(),
            category: condition.category.clone(),
            severity: condition.severity.clone(),
            safety_constraints: condition
                .safety_constraints
                .iter()
                .map(|constraint| constraint.key.clone())
                .collect(),
            active: condition.active,
        }
    }
}

/// One structured rule returned to System 2 suggestion ranking.
#[derive(Debug, Serialize, ToSchema)]
pub struct ContraindicationDto {
    /// Machine key, e.g. `no_high_impact_running`.
    pub key: String,
    /// Originating condition.
    pub condition_id: Uuid,
    /// Human label for the rationale card.
    pub condition_name: String,
    /// Condition severity when known.
    pub severity: Option<String>,
}

impl From<&Contraindication> for ContraindicationDto {
    fn from(rule: &Contraindication) -> Self {
        Self {
            key: rule.key.clone(),
            condition_id: rule.condition_id,
            condition_name: rule.condition_name.clone(),
            severity: rule.severity.clone(),
        }
    }
}
