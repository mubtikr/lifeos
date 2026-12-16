//! Ports for the identity use cases: a tenanted store and the domain-event
//! publisher (the finance/health seam pattern; transport is a follow-up).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_domain::identity::{HierarchyLevel, PillarKey, WeeklyHours};
use rust_decimal::Decimal;
use serde_json::Value;
use uuid::Uuid;

use super::error::IdentityError;
use super::event::IdentityEvent;

/// The stored Module 1 identity profile (`identity_profiles`, Doc 07 §2).
#[derive(Debug, Clone, PartialEq)]
pub struct IdentityProfile {
    /// Primary key.
    pub id: Uuid,
    /// The failure trajectory narrative.
    pub anti_vision_narrative: Option<String>,
    /// The 3-Year Vision keyed by pillar (JSONB).
    pub vision_3yr: Value,
    /// Identity invariants.
    pub identity_statements: Vec<String>,
    /// The Active Season name.
    pub active_season_name: Option<String>,
    /// Chronotype preset wire value.
    pub chronotype_preset: Option<String>,
    /// The audited Stage 2 reality (JSONB), added by TASK-101's migration.
    pub reality_audit: Option<Value>,
    /// Last write time.
    pub updated_at: DateTime<Utc>,
}

/// Writable identity-profile fields.
#[derive(Debug, Clone, PartialEq)]
pub struct NewIdentityProfile {
    /// The failure trajectory narrative.
    pub anti_vision_narrative: String,
    /// The 3-Year Vision keyed by pillar (JSONB).
    pub vision_3yr: Value,
    /// Identity invariants.
    pub identity_statements: Vec<String>,
    /// The Active Season name, when Stage 3 has run.
    pub active_season_name: Option<String>,
    /// Chronotype preset wire value.
    pub chronotype_preset: Option<String>,
    /// The audited Stage 2 reality (JSONB).
    pub reality_audit: Option<Value>,
}

/// One stored pillar row (`life_pillars`, Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PillarState {
    /// Primary key.
    pub id: Uuid,
    /// The pillar.
    pub pillar: PillarKey,
    /// Weekly floor hours (`weekly_floor_target.weekly_hours`).
    pub weekly_floor: WeeklyHours,
    /// Floor status; the Priority Engine owns it (TASK-403).
    pub current_floor_status: Option<String>,
}

/// One floor write for `life_pillars`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct NewPillarFloor {
    /// The pillar.
    pub pillar: PillarKey,
    /// Weekly floor hours.
    pub weekly_floor: WeeklyHours,
}

/// One stored goal row (`goals`, levels 2–3 of the season tree).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GoalRecord {
    /// Primary key.
    pub id: Uuid,
    /// Parent goal id (a Daily Lever's Boss Fight).
    pub parent_id: Option<Uuid>,
    /// The pillar the goal serves.
    pub pillar: PillarKey,
    /// Tree level.
    pub hierarchy_level: HierarchyLevel,
    /// Title.
    pub title: String,
    /// Metric target (`NUMERIC(18,4)`).
    pub metric_target: Option<Decimal>,
    /// Metric current (`NUMERIC(18,4)`).
    pub metric_current: Option<Decimal>,
    /// Metric verification source.
    pub metric_source_type: String,
    /// Last write time.
    pub updated_at: DateTime<Utc>,
}

/// One goal write; the pillar id is resolved by the use case.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewGoalRecord {
    /// Client-generated id (idempotent completion sync, AC2).
    pub id: Uuid,
    /// Parent goal id, for Daily Levers.
    pub parent_id: Option<Uuid>,
    /// The owning pillar's primary key.
    pub pillar_id: Uuid,
    /// Tree level.
    pub hierarchy_level: HierarchyLevel,
    /// Title.
    pub title: String,
    /// Metric target (`NUMERIC(18,4)`).
    pub metric_target: Option<Decimal>,
    /// Metric current (`NUMERIC(18,4)`).
    pub metric_current: Option<Decimal>,
}

/// Tenanted persistence port for Module 1.
#[async_trait]
pub trait IdentityStore: Send + Sync {
    /// The user's profile, when Stage 1–2 have been submitted.
    async fn find_profile(&self, user_id: Uuid) -> Result<Option<IdentityProfile>, IdentityError>;

    /// Upserts the user's profile (one row per user).
    async fn upsert_profile(
        &self,
        user_id: Uuid,
        profile: NewIdentityProfile,
    ) -> Result<IdentityProfile, IdentityError>;

    /// The user's pillar rows.
    async fn list_pillars(&self, user_id: Uuid) -> Result<Vec<PillarState>, IdentityError>;

    /// Upserts the given pillar floors, returning the stored rows.
    async fn upsert_pillars(
        &self,
        user_id: Uuid,
        floors: Vec<NewPillarFloor>,
    ) -> Result<Vec<PillarState>, IdentityError>;

    /// Replaces the user's Boss Fight + Daily Lever goals atomically.
    async fn replace_season_goals(
        &self,
        user_id: Uuid,
        goals: Vec<NewGoalRecord>,
    ) -> Result<Vec<GoalRecord>, IdentityError>;

    /// The user's season goals (levels 2–3).
    async fn list_season_goals(&self, user_id: Uuid) -> Result<Vec<GoalRecord>, IdentityError>;

    /// The account's onboarding completion stamp, when one is recorded
    /// (TASK-013).
    async fn onboarding_completed_at(
        &self,
        user_id: Uuid,
    ) -> Result<Option<DateTime<Utc>>, IdentityError>;

    /// Stamps onboarding completion unless it is already stamped and returns
    /// the stored stamp (idempotent; TASK-013).
    async fn stamp_onboarding_complete(
        &self,
        user_id: Uuid,
        at: DateTime<Utc>,
    ) -> Result<DateTime<Utc>, IdentityError>;
}

/// Domain-event port for Module 1.
#[async_trait]
pub trait IdentityEventPublisher: Send + Sync {
    /// Publishes one event for the given user.
    async fn publish(&self, user_id: Uuid, event: IdentityEvent);
}
