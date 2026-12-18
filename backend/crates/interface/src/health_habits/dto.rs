//! Request/response bodies for `/api/v1/integrations/biometrics/*` and
//! `/api/v1/health/conditions*` (TASK-301).

use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::health_habits::{HabitSnapshot, ReadinessView};
use lifeos_domain::health_habits::{Contraindication, HealthCondition};

use crate::health_habits::regimen_dto::LabResultDto;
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
    /// Evaluation date; defaults to the user's local today.
    pub as_of: Option<String>,
    /// Response language (`ar` | `en`); falls back to Accept-Language.
    pub lang: Option<String>,
}

/// One structured blocker keeping a habit in the incubator.
#[derive(Debug, Serialize, ToSchema)]
pub struct UnlockBlockerDto {
    /// Machine code (`capacity_cap`, `continuous_target_days`).
    pub code: String,
    /// Current observed value.
    pub current: u32,
    /// Required threshold value.
    pub target: u32,
}

/// Explicit unlocking criteria for an incubated habit.
#[derive(Debug, Serialize, ToSchema)]
pub struct UnlockCriteriaDto {
    /// Stable machine code (`incubator_capacity_cap`).
    pub code: String,
    /// Active building habits occupying the Capacity Cap.
    pub active_building: usize,
    /// Automaticity threshold (%) the criteria refer to.
    pub stability_threshold_pct: u32,
    /// Continuous target-volume days accumulated by the waiting habit.
    pub continuous_target_days: u32,
    /// Human-readable unlocking explanation.
    pub criteria: String,
    /// Structured blocking conditions (localized client-side).
    pub blocking: Vec<UnlockBlockerDto>,
}

/// Today's rolled-up check-in state on one habit.
#[derive(Debug, Serialize, ToSchema)]
pub struct HabitTodayDto {
    /// Local calendar day reported.
    pub date: NaiveDate,
    /// `done` | `skipped` | `grace` when logged.
    pub status: Option<String>,
    /// Last write instant of that day's log.
    pub logged_at: Option<DateTime<Utc>>,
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
    /// Whether the habit is active (not archived).
    pub active: bool,
    /// Whether the habit has been archived.
    pub archived: bool,
    /// Archive instant, when archived.
    pub archived_at: Option<DateTime<Utc>>,
    /// Today's check-in state.
    pub today: HabitTodayDto,
}

fn decimal_string(value: Decimal) -> String {
    value.round_dp(2).to_string()
}

impl HabitDto {
    /// Builds the wire view, localizing the explanation when `lang` is Arabic.
    #[must_use]
    pub fn localized(snapshot: &HabitSnapshot, lang: Language) -> Self {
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
                let continuous_target_days = progression.continuous_target_days;
                let blocking = vec![
                    UnlockBlockerDto {
                        code: "capacity_cap".to_owned(),
                        current: u32::try_from(criteria.active_building).unwrap_or(u32::MAX),
                        target: 2,
                    },
                    UnlockBlockerDto {
                        code: "continuous_target_days".to_owned(),
                        current: continuous_target_days,
                        target: 14,
                    },
                ];
                let criteria_text = if lang == Language::Ar {
                    format!(
                        "ستُفتح عادة جديدة تلقائيًا عندما ينخفض عدد العادات النشطة إلى أقل من سنتين أو يصل التزام إحدى العادات إلى {}% لمدة 14 يومًا متواصلة.",
                        criteria.stability_threshold_pct
                    )
                } else {
                    criteria.criteria.clone()
                };
                UnlockCriteriaDto {
                    code: "incubator_capacity_cap".to_owned(),
                    active_building: criteria.active_building,
                    stability_threshold_pct: criteria.stability_threshold_pct,
                    continuous_target_days,
                    criteria: criteria_text,
                    blocking,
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
            active: snapshot.habit.archived_at.is_none(),
            archived: snapshot.habit.archived_at.is_some(),
            archived_at: snapshot.habit.archived_at,
            today: HabitTodayDto {
                date: snapshot.today.date,
                status: snapshot.today.status.map(|status| status.as_str().to_owned()),
                logged_at: snapshot.today.logged_at,
            },
        }
    }
}

impl From<&HabitSnapshot> for HabitDto {
    fn from(snapshot: &HabitSnapshot) -> Self {
        Self::localized(snapshot, Language::En)
    }
}

/// Supported response language for localized server content.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Language {
    /// English (default).
    En,
    /// Arabic.
    Ar,
}

impl Language {
    /// Parses an `Accept-Language` / `lang` value; unknown values fall back to English.
    #[must_use]
    pub fn parse(raw: Option<&str>) -> Self {
        let Some(raw) = raw else {
            return Self::En;
        };
        let primary = raw
            .split(',')
            .next()
            .unwrap_or(raw)
            .split([';', '-', '_'])
            .next()
            .unwrap_or("")
            .trim();
        if primary.eq_ignore_ascii_case("ar") {
            Self::Ar
        } else {
            Self::En
        }
    }
}

/// Optional evaluation-date query for habit listing/history.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct HabitListQuery {
    /// Evaluation date (`YYYY-MM-DD`), defaults to the user's local today.
    pub as_of: Option<String>,
    /// Include archived habits when true.
    pub include_archived: Option<bool>,
    /// Optional status filter (`active` | `archived`).
    pub status: Option<String>,
    /// Response language (`ar` | `en`); falls back to Accept-Language.
    pub lang: Option<String>,
}

/// `PATCH /api/v1/habits/{habit_id}` body; omitted fields stay unchanged.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateHabitRequest {
    /// New habit name.
    pub title: Option<String>,
    /// New BJ Fogg anchor event.
    pub anchor_event: Option<String>,
    /// New micro-action.
    pub seed_action: Option<String>,
    /// New target action.
    pub target_action: Option<String>,
    /// New category tag (null clears it when explicitly provided).
    #[allow(clippy::option_option)] // PATCH tri-state: absent, clear, set
    #[serde(default, deserialize_with = "deserialize_optional_uuid")]
    #[schema(value_type = Option<Uuid>)]
    pub primary_category_id: Option<Option<Uuid>>,
    /// Archive (`true`) or restore (`false`).
    pub archived: Option<bool>,
}

#[allow(clippy::option_option)] // PATCH tri-state: absent, clear, set
fn deserialize_optional_uuid<'de, D>(deserializer: D) -> Result<Option<Option<Uuid>>, D::Error>
where
    D: serde::Deserializer<'de>,
{
    Option::<Uuid>::deserialize(deserializer).map(Some)
}

/// `PATCH /api/v1/habits/{habit_id}/archive` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ArchiveHabitRequest {
    /// Archive (`true`) or restore (`false`).
    pub archived: bool,
}

/// One day within a habit's 14-day history window.
#[derive(Debug, Serialize, ToSchema)]
pub struct HabitHistoryDayDto {
    /// Calendar date.
    pub date: NaiveDate,
    /// Logged status, or null for an unlogged day.
    pub status: Option<String>,
}

/// `GET /api/v1/habits/{habit_id}/history` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct HabitHistoryResponse {
    /// The habit snapshot.
    pub habit: HabitDto,
    /// First day of the 14-day window.
    pub from: NaiveDate,
    /// Last day of the 14-day window.
    pub to: NaiveDate,
    /// Ordered daily states.
    pub days: Vec<HabitHistoryDayDto>,
}

/// One readiness component on the wire.
#[derive(Debug, Serialize, ToSchema)]
pub struct ReadinessComponentDto {
    /// Component kind.
    pub kind: String,
    /// Weight percentage in the active mode.
    pub weight_pct: u32,
    /// Component score 0–100.
    pub score: u8,
    /// Weighted contribution to the final score.
    pub contribution: f64,
}

/// One structured anomaly on the wire.
#[derive(Debug, Serialize, ToSchema)]
pub struct ReadinessAnomalyDto {
    /// Machine code.
    pub code: String,
    /// Structured parameters for localized rendering.
    pub params: serde_json::Value,
}

/// `GET /api/v1/health/readiness` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ReadinessResponse {
    /// Evaluated day.
    pub date: NaiveDate,
    /// `calibrating` or `full`.
    pub mode: String,
    /// Final score 0–100.
    pub score: Option<u8>,
    /// True while fewer than seven days of history exist.
    pub is_calibrating: bool,
    /// Day X of 7 while calibrating.
    pub calibrating_day: Option<u8>,
    /// Component breakdown with weights and contributions.
    pub components: Vec<ReadinessComponentDto>,
    /// Structured anomalies.
    pub anomalies: Vec<ReadinessAnomalyDto>,
    /// Stored subjective slider 1–5.
    pub subjective_score: Option<u8>,
    /// Manual sleep hours captured with the slider.
    pub sleep_hours: Option<f64>,
    /// Compute instant.
    pub computed_at: DateTime<Utc>,
    /// Morning Highlight downscale recommendation.
    pub highlight_scale_to_minutes: Option<u16>,
}

impl From<ReadinessView> for ReadinessResponse {
    fn from(view: ReadinessView) -> Self {
        Self {
            date: view.date,
            mode: view.mode,
            score: view.score,
            is_calibrating: view.is_calibrating,
            calibrating_day: view.calibrating_day,
            components: view
                .components
                .into_iter()
                .map(|component| ReadinessComponentDto {
                    kind: component.kind,
                    weight_pct: component.weight_pct,
                    score: component.score,
                    contribution: component.contribution,
                })
                .collect(),
            anomalies: view
                .anomalies
                .into_iter()
                .map(|anomaly| ReadinessAnomalyDto {
                    code: anomaly.code,
                    params: anomaly.params,
                })
                .collect(),
            subjective_score: view.subjective_score,
            sleep_hours: view.sleep_hours,
            computed_at: view.computed_at,
            highlight_scale_to_minutes: view.highlight_scale_to_minutes,
        }
    }
}

/// Query for `GET /api/v1/health/readiness`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct ReadinessDateQuery {
    /// Evaluation date (`YYYY-MM-DD`), defaults to user's local today.
    pub date: Option<String>,
}

/// `PUT /api/v1/health/readiness/subjective` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct SubjectiveReadinessRequest {
    /// Calendar day (`YYYY-MM-DD`); defaults to local today when omitted.
    pub date: Option<String>,
    /// Morning Subjective Energy Slider (1–5).
    #[serde(alias = "subjective_score")]
    pub subjective: u8,
    /// Optional manual sleep hours (zero-wearable path).
    #[serde(alias = "manual_sleep_hours")]
    pub sleep_hours: Option<f64>,
}

/// `POST /api/v1/health/readiness/compute` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ComputeReadinessRequest {
    /// Calendar day (`YYYY-MM-DD`); defaults to local today when omitted.
    pub date: Option<String>,
    /// Optional slider value; defaults to the stored day value.
    pub subjective: Option<u8>,
    /// Optional manual sleep hours.
    #[serde(alias = "manual_sleep_hours")]
    pub sleep_hours: Option<f64>,
}

/// `POST /api/v1/health/wearables/ingest-token` body.
#[derive(Debug, Deserialize, Default, ToSchema)]
pub struct CreateIngestTokenRequest {
    /// Optional device/service label.
    pub label: Option<String>,
}

/// `POST /api/v1/health/wearables/ingest-token` response (secret returned once).
#[derive(Debug, Serialize, ToSchema)]
pub struct IngestTokenResponse {
    /// Token primary key.
    pub id: Uuid,
    /// Secret token value, shown exactly once.
    pub token: String,
    /// Non-secret token prefix.
    pub token_prefix: String,
    /// Optional label.
    pub label: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// `GET /api/v1/health/wearables/status` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct WearablesStatusResponse {
    /// Timezone used for local-day grouping.
    pub timezone: String,
    /// True when an active ingest token exists.
    pub connected: bool,
    /// Non-secret active token prefix.
    pub token_prefix: Option<String>,
    /// Active token label.
    pub token_label: Option<String>,
    /// Active token creation instant.
    pub token_created_at: Option<DateTime<Utc>>,
    /// Last use instant of the active token.
    pub token_last_used_at: Option<DateTime<Utc>>,
    /// Latest biometric sample instant.
    pub last_sample_at: Option<DateTime<Utc>>,
    /// Total stored samples.
    pub sample_count: i64,
}

/// `DELETE /api/v1/health/wearables/ingest-token` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct RevokeIngestTokenResponse {
    /// Number of active tokens revoked.
    pub revoked: u64,
    /// Always false after revocation.
    pub connected: bool,
}

/// Query for `GET /api/v1/health/biometrics/series`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct BiometricSeriesQuery {
    /// `sleep` | `hrv` | `rhr`.
    pub metric: Option<String>,
    /// Inclusive start date (`YYYY-MM-DD`).
    pub from: Option<String>,
    /// Inclusive end date (`YYYY-MM-DD`).
    pub to: Option<String>,
    /// Aggregation bucket; only `day` is supported.
    pub bucket: Option<String>,
}

/// One aggregated local-day point.
#[derive(Debug, Serialize, ToSchema)]
pub struct BiometricPointDto {
    /// Local calendar day.
    pub date: NaiveDate,
    /// Aggregated value.
    pub value: f64,
}

/// `GET /api/v1/health/biometrics/series` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct BiometricSeriesResponse {
    /// Requested metric alias.
    pub metric: String,
    /// Canonical unit.
    pub unit: String,
    /// First local day.
    pub from: NaiveDate,
    /// Last local day.
    pub to: NaiveDate,
    /// Aggregation bucket (`day`).
    pub bucket: String,
    /// Timezone used for local-day grouping.
    pub timezone: String,
    /// Ordered points.
    pub points: Vec<BiometricPointDto>,
}

/// Structured conditions catalog entry.
#[derive(Debug, Serialize, ToSchema)]
pub struct ConditionSchemaOptionDto {
    /// Machine value stored on the condition.
    pub value: String,
    /// English label.
    pub label_en: String,
    /// Arabic label.
    pub label_ar: String,
}

/// `GET /api/v1/health/conditions/schema` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct ConditionsSchemaResponse {
    /// Accepted categories.
    pub categories: Vec<ConditionSchemaOptionDto>,
    /// Accepted severities.
    pub severities: Vec<ConditionSchemaOptionDto>,
    /// Known structured safety constraints.
    pub safety_constraints: Vec<ConditionSchemaOptionDto>,
    /// Editable fields.
    pub fields: Vec<String>,
}

/// One structured alert in the health Today aggregate.
#[derive(Debug, Serialize, ToSchema)]
pub struct HealthAlertDto {
    /// Machine code.
    pub code: String,
    /// Severity (`info` | `warning` | `critical`).
    pub severity: String,
    /// Structured rendering parameters.
    pub params: serde_json::Value,
}

/// One Today action item derived from today's medication/habit plan.
#[derive(Debug, Serialize, ToSchema)]
pub struct TodayActionDto {
    /// Source kind (`regimen` | `habit`).
    pub kind: String,
    /// Source entity id.
    pub id: Uuid,
    /// Human label.
    pub title: String,
    /// Local scheduled instant, when known.
    pub scheduled_for: Option<DateTime<Utc>>,
    /// Current status (`pending` | `taken` | ...).
    pub status: String,
}

/// `GET /api/v1/health/today` aggregate response.
#[derive(Debug, Serialize, ToSchema)]
pub struct HealthTodayResponse {
    /// Local calendar day.
    pub date: NaiveDate,
    /// Persisted readiness, when available.
    pub readiness: Option<ReadinessResponse>,
    /// Today's actionable plan items.
    pub actions: Vec<TodayActionDto>,
    /// Active habits with today's check-in state.
    pub habits: Vec<HabitDto>,
    /// Alerts (conflicts, refills, anomalies).
    pub alerts: Vec<HealthAlertDto>,
    /// Lab results available to the Today cards.
    pub labs: Vec<LabResultDto>,
    /// Active regimens at or below their refill threshold.
    pub stock_due_count: usize,
}
