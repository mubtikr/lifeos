//! Request/response bodies for `/api/v1/integrations/biometrics/*` and
//! `/api/v1/health/conditions*` (TASK-301).

use lifeos_application::health_habits::HabitSnapshot;
use lifeos_domain::health_habits::{Contraindication, HealthCondition};
use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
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

/// `POST /api/v1/habits` body (TASK-303A).
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateHabitRequest {
    /// Owning life pillar UUID.
    pub pillar_id: Uuid,
    /// Optional cross-module category tag.
    pub primary_category_id: Option<Uuid>,
    /// Habit name.
    pub title: String,
    /// BJ Fogg anchor event, e.g. "Immediately after Fajr".
    pub anchor_event: String,
    /// Micro-action under 2 minutes (Seed phase).
    pub seed_action: String,
    /// Full operational volume (Rooted / Maintenance).
    pub target_action: String,
}

/// `POST /api/v1/habits/{habit_id}/logs` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct LogHabitRequest {
    /// ISO date `YYYY-MM-DD` being logged.
    pub date: String,
    /// `done` | `skipped` | `grace`.
    pub status: String,
    /// Producer-generated idempotency key (`client_event_id`).
    pub client_event_id: String,
}

/// Optional evaluation-date query parameter (`YYYY-MM-DD`, defaults to today).
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct HabitAsOfQuery {
    /// Evaluation date; defaults to today (UTC).
    pub as_of: Option<String>,
}

/// Explicit unlocking criteria for an incubated habit.
#[derive(Debug, Serialize, ToSchema)]
pub struct UnlockCriteriaDto {
    /// Active building habits occupying the Capacity Cap.
    pub active_building: usize,
    /// Automaticity threshold (%) the criteria refer to.
    pub stability_threshold_pct: u32,
    /// Human-readable unlocking explanation.
    pub criteria: String,
}

/// Progression projection on the habit ladder.
#[derive(Debug, Serialize, ToSchema)]
pub struct ProgressionDto {
    /// Trailing 14-day execution consistency as a decimal string, e.g. `"85.71"`.
    pub consistency_14d_pct: Option<String>,
    /// Consecutive missed days at the evaluation date.
    pub consecutive_misses: u32,
    /// Continuous target-volume days accumulated in Rooted.
    pub continuous_target_days: u32,
    /// Next lifecycle stage the ladder can reach.
    pub next_stage: Option<String>,
    /// Advisory sprout volume expansion lower bound (+25%).
    pub sprout_volume_increase_min_pct: Option<u8>,
    /// Advisory sprout volume expansion upper bound (+50%).
    pub sprout_volume_increase_max_pct: Option<u8>,
}

/// One habit with fresh momentum and progression (TASK-303A).
#[derive(Debug, Serialize, ToSchema)]
pub struct HabitDto {
    /// Primary key.
    pub id: Uuid,
    /// Owning life pillar.
    pub pillar_id: Uuid,
    /// Optional category tag.
    pub primary_category_id: Option<Uuid>,
    /// Habit name.
    pub title: String,
    /// Stored anchor event.
    pub anchor_event: Option<String>,
    /// Stored micro-action.
    pub seed_action: Option<String>,
    /// Stored full operational action.
    pub target_action: Option<String>,
    /// `incubator` | `seed` | `sprout` | `rooted` | `maintenance`.
    pub stage: String,
    /// 0-100 momentum score as a decimal string, e.g. `"81.73"`.
    pub momentum_score: String,
    /// Present when the habit waits in the incubator.
    pub unlock_explanation: Option<UnlockCriteriaDto>,
    /// Progression projection.
    pub progression: ProgressionDto,
}

fn decimal_string(value: Decimal) -> String {
    value.round_dp(2).to_string()
}

impl From<&HabitSnapshot> for HabitDto {
    fn from(snapshot: &HabitSnapshot) -> Self {
        let progression = &snapshot.progression;
        let (sprout_min, sprout_max) = match progression.sprout_volume_increase_pct {
            Some((min, max)) => (Some(min), Some(max)),
            None => (None, None),
        };
        Self {
            id: snapshot.habit.id,
            pillar_id: snapshot.habit.pillar_id,
            primary_category_id: snapshot.habit.primary_category_id,
            title: snapshot.habit.title.clone(),
            anchor_event: snapshot.habit.anchor_event.clone(),
            seed_action: snapshot.habit.seed_action.clone(),
            target_action: snapshot.habit.target_action.clone(),
            stage: snapshot.stage.as_str().to_owned(),
            momentum_score: decimal_string(snapshot.momentum_score),
            unlock_explanation: snapshot.unlock_criteria.as_ref().map(|criteria| {
                UnlockCriteriaDto {
                    active_building: criteria.active_building,
                    stability_threshold_pct: criteria.stability_threshold_pct,
                    criteria: criteria.criteria.clone(),
                }
            }),
            progression: ProgressionDto {
                consistency_14d_pct: progression.consistency_14d_pct.map(decimal_string),
                consecutive_misses: snapshot.consecutive_misses,
                continuous_target_days: progression.continuous_target_days,
                next_stage: progression
                    .next_stage
                    .map(|stage| stage.as_str().to_owned()),
                sprout_volume_increase_min_pct: sprout_min,
                sprout_volume_increase_max_pct: sprout_max,
            },
        }
    }
}
