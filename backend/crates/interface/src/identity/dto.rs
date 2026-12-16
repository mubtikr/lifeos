//! Request/response bodies for `/api/v1/identity/*` (TASK-101).
//!
//! Hours travel as **decimal strings** so JSON never passes through a float
//! (Doc 06 §2.3-4).

use lifeos_application::identity::ports::{GoalRecord, IdentityProfile, PillarState};
use lifeos_application::identity::service::{
    PutGoalsCommand, PutProfileCommand, RealityAuditInput,
};
use lifeos_application::identity::{IdentityError, OnboardingCompletion};
use lifeos_domain::identity::{
    BossFightDraft, ChronotypePreset, DailyLeverDraft, HierarchyLevel, PillarKey, PillarVision,
};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use utoipa::ToSchema;
use uuid::Uuid;

/// `GET /api/v1/identity/profile` body.
#[derive(Debug, Serialize, ToSchema)]
pub struct ProfileDto {
    /// Primary key.
    pub id: Uuid,
    /// The failure trajectory narrative.
    pub anti_vision_narrative: Option<String>,
    /// The 3-Year Vision keyed by pillar.
    #[schema(value_type = Object)]
    pub vision_3yr: Value,
    /// Identity invariants.
    pub identity_statements: Vec<String>,
    /// The Active Season name.
    pub active_season_name: Option<String>,
    /// The chronotype preset wire value.
    pub chronotype_preset: Option<String>,
    /// The audited Stage 2 reality.
    #[schema(value_type = Object)]
    pub reality_audit: Option<Value>,
    /// Last write time (RFC 3339).
    pub updated_at: String,
}

impl From<IdentityProfile> for ProfileDto {
    fn from(profile: IdentityProfile) -> Self {
        Self {
            id: profile.id,
            anti_vision_narrative: profile.anti_vision_narrative,
            vision_3yr: profile.vision_3yr,
            identity_statements: profile.identity_statements,
            active_season_name: profile.active_season_name,
            chronotype_preset: profile.chronotype_preset,
            reality_audit: profile.reality_audit,
            updated_at: profile.updated_at.to_rfc3339(),
        }
    }
}

/// One pillar's 3-Year Vision entry.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PillarVisionRequest {
    /// `deen`, `business`, `career`, `health`, `finance`, `family`, `growth`.
    pub pillar: String,
    /// The pillar's ordinary-Tuesday target.
    pub text: String,
}

/// The Stage 2 reality audit.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RealityAuditRequest {
    /// Average weekly sleep hours, decimal string.
    pub sleep_hours: String,
    /// Fixed day-job hours.
    pub job_hours: String,
    /// Weekly commute hours.
    pub commute_hours: String,
    /// Baseline physiology hours.
    pub baseline_physiology_hours: String,
    /// Anchored non-negotiable hours (recorded, not in the formula).
    pub non_negotiables_hours: String,
    /// Free-text health baseline.
    pub health_baseline: Option<String>,
    /// Free-text non-negotiable anchors.
    #[serde(default)]
    pub non_negotiables: Vec<String>,
    /// Free-text fixed job schedule.
    pub fixed_job_schedule: Option<String>,
}

/// `PUT /api/v1/identity/profile` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PutProfileRequest {
    /// The Anti-Vision narrative.
    pub anti_vision_narrative: String,
    /// The 3-Year Vision, one entry per pillar.
    pub vision: Vec<PillarVisionRequest>,
    /// Identity invariants.
    #[serde(default)]
    pub identity_statements: Vec<String>,
    /// The Active Season, once Stage 3 has named it.
    pub active_season_name: Option<String>,
    /// `post_fajr`, `mid_morning` or `evening`.
    pub chronotype_preset: Option<String>,
    /// The Stage 2 reality audit.
    pub reality_audit: RealityAuditRequest,
}

impl PutProfileRequest {
    /// Converts the wire body into the use-case command.
    pub fn into_command(self) -> Result<PutProfileCommand, IdentityError> {
        let vision = self
            .vision
            .into_iter()
            .map(|entry| {
                let pillar = PillarKey::parse(&entry.pillar).ok_or_else(|| {
                    IdentityError::Validation(format!("unknown pillar key: {}", entry.pillar))
                })?;
                Ok(PillarVision {
                    pillar,
                    text: entry.text,
                })
            })
            .collect::<Result<Vec<_>, IdentityError>>()?;
        let chronotype_preset = self
            .chronotype_preset
            .as_deref()
            .map(|value| ChronotypePreset::parse(value).ok_or_else(|| unknown_chronotype(value)))
            .transpose()?;
        Ok(PutProfileCommand {
            anti_vision_narrative: self.anti_vision_narrative,
            vision,
            identity_statements: self.identity_statements,
            active_season_name: self.active_season_name,
            chronotype_preset,
            reality_audit: RealityAuditInput {
                sleep_hours: self.reality_audit.sleep_hours,
                job_hours: self.reality_audit.job_hours,
                commute_hours: self.reality_audit.commute_hours,
                baseline_physiology_hours: self.reality_audit.baseline_physiology_hours,
                non_negotiables_hours: self.reality_audit.non_negotiables_hours,
                health_baseline: self.reality_audit.health_baseline,
                non_negotiables: self.reality_audit.non_negotiables,
                fixed_job_schedule: self.reality_audit.fixed_job_schedule,
            },
        })
    }
}

fn unknown_chronotype(value: &str) -> IdentityError {
    IdentityError::Validation(format!(
        "unknown chronotype preset: {value} (expected post_fajr, mid_morning or evening)"
    ))
}

/// `GET /api/v1/identity/onboarding-status` and
/// `POST /api/v1/identity/onboarding/complete` body (TASK-013).
#[derive(Debug, Serialize, ToSchema)]
pub struct OnboardingStatusDto {
    /// True once the account has completed all three onboarding stages.
    pub completed: bool,
    /// When completion was stamped (RFC 3339), when known.
    pub completed_at: Option<String>,
}

impl From<OnboardingCompletion> for OnboardingStatusDto {
    fn from(completion: OnboardingCompletion) -> Self {
        Self {
            completed: completion.completed,
            completed_at: completion.completed_at.map(|at| at.to_rfc3339()),
        }
    }
}

/// One pillar row.
#[derive(Debug, Serialize, ToSchema)]
pub struct PillarDto {
    /// Primary key.
    pub id: Uuid,
    /// The pillar key.
    pub pillar_key: String,
    /// Weekly floor hours, decimal string.
    pub weekly_floor_hours: String,
    /// Floor status; owned by the Priority Engine (TASK-403).
    pub current_floor_status: Option<String>,
}

impl From<PillarState> for PillarDto {
    fn from(state: PillarState) -> Self {
        Self {
            id: state.id,
            pillar_key: state.pillar.as_str().to_owned(),
            weekly_floor_hours: state.weekly_floor.to_string(),
            current_floor_status: state.current_floor_status,
        }
    }
}

/// One pillar floor submission.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PillarFloorRequest {
    /// The pillar key.
    pub pillar_key: String,
    /// Weekly floor hours, decimal string.
    pub weekly_floor_hours: String,
}

/// `PUT /api/v1/identity/pillars` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PutPillarsRequest {
    /// The floors to upsert.
    pub pillars: Vec<PillarFloorRequest>,
}

impl PutPillarsRequest {
    /// Converts the wire body into `(pillar, hours)` pairs.
    pub fn into_floors(self) -> Result<Vec<(PillarKey, String)>, IdentityError> {
        self.pillars
            .into_iter()
            .map(|entry| {
                let pillar = PillarKey::parse(&entry.pillar_key).ok_or_else(|| {
                    IdentityError::Validation(format!("unknown pillar key: {}", entry.pillar_key))
                })?;
                Ok((pillar, entry.weekly_floor_hours))
            })
            .collect()
    }
}

/// One stored goal row.
#[derive(Debug, Serialize, ToSchema)]
pub struct GoalDto {
    /// Primary key (client-generated on creation).
    pub id: Uuid,
    /// Parent goal id, for Daily Levers.
    pub parent_id: Option<Uuid>,
    /// The owning pillar.
    pub pillar_key: String,
    /// `0` vision, `1` mission, `2` Boss Fight, `3` Daily Lever.
    pub hierarchy_level: i16,
    /// Title.
    pub title: String,
    /// Metric target, decimal string.
    pub metric_target: Option<String>,
    /// Metric current, decimal string.
    pub metric_current: Option<String>,
    /// Metric verification source.
    pub metric_source_type: String,
}

impl From<GoalRecord> for GoalDto {
    fn from(record: GoalRecord) -> Self {
        Self {
            id: record.id,
            parent_id: record.parent_id,
            pillar_key: record.pillar.as_str().to_owned(),
            hierarchy_level: record.hierarchy_level.as_i16(),
            title: record.title,
            metric_target: record.metric_target.map(|value| value.to_string()),
            metric_current: record.metric_current.map(|value| value.to_string()),
            metric_source_type: record.metric_source_type,
        }
    }
}

/// One Boss Fight submission.
#[derive(Debug, Deserialize, ToSchema)]
pub struct BossFightRequest {
    /// Client-generated id (idempotent completion sync).
    pub id: Uuid,
    /// The pillar the outcome serves.
    pub pillar_key: String,
    /// The measurable 30-day outcome.
    pub title: String,
}

/// One starter micro-habit submission.
#[derive(Debug, Deserialize, ToSchema)]
pub struct DailyLeverRequest {
    /// Client-generated id (idempotent completion sync).
    pub id: Uuid,
    /// The Boss Fight this lever supports.
    pub parent_id: Uuid,
    /// The gradual micro-habit.
    pub title: String,
}

/// `PUT /api/v1/identity/goals` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct PutGoalsRequest {
    /// 1–3 Boss Fights.
    pub boss_fights: Vec<BossFightRequest>,
    /// At most two starter micro-habits.
    #[serde(default)]
    pub daily_levers: Vec<DailyLeverRequest>,
}

impl PutGoalsRequest {
    /// Converts the wire body into the use-case command.
    pub fn into_command(self) -> Result<PutGoalsCommand, IdentityError> {
        let boss_fights = self
            .boss_fights
            .into_iter()
            .map(|fight| {
                let pillar = PillarKey::parse(&fight.pillar_key).ok_or_else(|| {
                    IdentityError::Validation(format!("unknown pillar key: {}", fight.pillar_key))
                })?;
                Ok(BossFightDraft {
                    id: fight.id,
                    pillar,
                    title: fight.title,
                })
            })
            .collect::<Result<Vec<_>, IdentityError>>()?;
        let daily_levers = self
            .daily_levers
            .into_iter()
            .map(|lever| DailyLeverDraft {
                id: lever.id,
                parent_id: lever.parent_id,
                title: lever.title,
            })
            .collect();
        Ok(PutGoalsCommand {
            boss_fights,
            daily_levers,
        })
    }
}

/// Number of the Boss Fight level, exposed for clients that filter by level.
pub const BOSS_FIGHT_LEVEL: i16 = 2;

/// Number of the Daily Lever level, exposed for clients that filter by level.
pub const DAILY_LEVER_LEVEL: i16 = 3;

/// Level constants are derived from the domain enum so they cannot drift.
const _: () = assert!(
    BOSS_FIGHT_LEVEL == HierarchyLevel::BossFight1mo as i16
        && DAILY_LEVER_LEVEL == HierarchyLevel::DailyLever as i16
);
