//! SQLx-backed identity store (Doc 07 §2 Module 1 tables; every statement is
//! tenanted on `user_id`).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::identity::ports::{
    GoalRecord, IdentityProfile, IdentityStore, NewGoalRecord, NewIdentityProfile, NewPillarFloor,
    PillarState,
};
use lifeos_application::identity::IdentityError;
use lifeos_domain::identity::{HierarchyLevel, PillarKey, WeeklyHours, WeeklyHoursError};
use rust_decimal::Decimal;
use serde_json::Value;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed identity adapter (tenanted on every statement).
pub struct PgIdentityStore {
    pool: PgPool,
}

impl PgIdentityStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct ProfileRow {
    id: Uuid,
    anti_vision_narrative: Option<String>,
    vision_3yr: Option<Value>,
    identity_statements: Vec<String>,
    active_season_name: Option<String>,
    chronotype_preset: Option<String>,
    reality_audit: Option<Value>,
    updated_at: DateTime<Utc>,
}

impl From<ProfileRow> for IdentityProfile {
    fn from(row: ProfileRow) -> Self {
        Self {
            id: row.id,
            anti_vision_narrative: row.anti_vision_narrative,
            vision_3yr: row.vision_3yr.unwrap_or_default(),
            identity_statements: row.identity_statements,
            active_season_name: row.active_season_name,
            chronotype_preset: row.chronotype_preset,
            reality_audit: row.reality_audit,
            updated_at: row.updated_at,
        }
    }
}

#[derive(sqlx::FromRow)]
struct PillarRow {
    id: Uuid,
    pillar_key: String,
    weekly_floor_target: Option<Value>,
    current_floor_status: Option<String>,
}

impl TryFrom<PillarRow> for PillarState {
    type Error = IdentityError;

    fn try_from(row: PillarRow) -> Result<Self, Self::Error> {
        let pillar = PillarKey::parse(&row.pillar_key).ok_or_else(|| {
            IdentityError::store(format!("unknown pillar key: {}", row.pillar_key))
        })?;
        Ok(Self {
            id: row.id,
            pillar,
            weekly_floor: floor_hours(row.weekly_floor_target.as_ref())
                .map_err(IdentityError::store)?,
            current_floor_status: row.current_floor_status,
        })
    }
}

#[derive(sqlx::FromRow)]
struct GoalRow {
    id: Uuid,
    parent_id: Option<Uuid>,
    pillar_key: String,
    hierarchy_level: i16,
    title: String,
    metric_target: Option<Decimal>,
    metric_current: Option<Decimal>,
    metric_source_type: String,
    updated_at: DateTime<Utc>,
}

impl TryFrom<GoalRow> for GoalRecord {
    type Error = IdentityError;

    fn try_from(row: GoalRow) -> Result<Self, Self::Error> {
        let pillar = PillarKey::parse(&row.pillar_key).ok_or_else(|| {
            IdentityError::store(format!("unknown pillar key: {}", row.pillar_key))
        })?;
        let hierarchy_level = HierarchyLevel::from_i16(row.hierarchy_level).ok_or_else(|| {
            IdentityError::store(format!("unknown hierarchy level: {}", row.hierarchy_level))
        })?;
        Ok(Self {
            id: row.id,
            parent_id: row.parent_id,
            pillar,
            hierarchy_level,
            title: row.title,
            metric_target: row.metric_target,
            metric_current: row.metric_current,
            metric_source_type: row.metric_source_type,
            updated_at: row.updated_at,
        })
    }
}

/// Reads the `{"weekly_hours": "<decimal>"}` floor shape, defaulting to zero.
fn floor_hours(target: Option<&Value>) -> Result<WeeklyHours, WeeklyHoursError> {
    let Some(raw) = target
        .and_then(|value| value.get("weekly_hours"))
        .and_then(Value::as_str)
    else {
        return Ok(WeeklyHours::zero());
    };
    raw.parse()
}

const PROFILE_SELECT: &str = "SELECT id, anti_vision_narrative, vision_3yr, identity_statements, \
     active_season_name, chronotype_preset, reality_audit, updated_at \
     FROM identity_profiles WHERE user_id = $1::uuid ORDER BY updated_at DESC LIMIT 1";

const PROFILE_UPSERT: &str = "INSERT INTO identity_profiles \
     (id, user_id, anti_vision_narrative, vision_3yr, identity_statements, \
      active_season_name, chronotype_preset, reality_audit) \
     VALUES ($8::uuid, $1::uuid, $2, $3, $4, $5, $6, $7) \
     ON CONFLICT (user_id) DO UPDATE SET \
      anti_vision_narrative = EXCLUDED.anti_vision_narrative, \
      vision_3yr = EXCLUDED.vision_3yr, \
      identity_statements = EXCLUDED.identity_statements, \
      active_season_name = COALESCE(EXCLUDED.active_season_name, identity_profiles.active_season_name), \
      chronotype_preset = EXCLUDED.chronotype_preset, \
      reality_audit = EXCLUDED.reality_audit, \
      updated_at = NOW() \
     RETURNING id, anti_vision_narrative, vision_3yr, identity_statements, \
     active_season_name, chronotype_preset, reality_audit, updated_at";

const GOAL_SELECT: &str = "SELECT g.id, g.parent_id, p.pillar_key, g.hierarchy_level, g.title, \
     g.metric_target, g.metric_current, g.metric_source_type, g.updated_at \
     FROM goals g \
     JOIN life_pillars p ON p.id = g.pillar_id AND p.user_id = g.user_id \
     WHERE g.user_id = $1::uuid AND g.hierarchy_level IN (2, 3) \
     ORDER BY g.hierarchy_level, g.title";

impl PgIdentityStore {
    async fn read_profile(&self, user_id: Uuid) -> Result<Option<IdentityProfile>, IdentityError> {
        let row: Option<ProfileRow> = sqlx::query_as(PROFILE_SELECT)
            .bind(user_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(IdentityError::store)?;
        Ok(row.map(IdentityProfile::from))
    }

    async fn read_pillars(&self, user_id: Uuid) -> Result<Vec<PillarState>, IdentityError> {
        let rows: Vec<PillarRow> = sqlx::query_as(
            "SELECT id, pillar_key, weekly_floor_target, current_floor_status \
             FROM life_pillars WHERE user_id = $1::uuid ORDER BY pillar_key",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(IdentityError::store)?;
        rows.into_iter().map(PillarState::try_from).collect()
    }

    async fn read_goals(&self, user_id: Uuid) -> Result<Vec<GoalRecord>, IdentityError> {
        let rows: Vec<GoalRow> = sqlx::query_as(GOAL_SELECT)
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
            .map_err(IdentityError::store)?;
        rows.into_iter().map(GoalRecord::try_from).collect()
    }
}

#[async_trait]
impl IdentityStore for PgIdentityStore {
    async fn find_profile(&self, user_id: Uuid) -> Result<Option<IdentityProfile>, IdentityError> {
        self.read_profile(user_id).await
    }

    async fn upsert_profile(
        &self,
        user_id: Uuid,
        profile: NewIdentityProfile,
    ) -> Result<IdentityProfile, IdentityError> {
        let row: ProfileRow = sqlx::query_as(PROFILE_UPSERT)
            .bind(user_id)
            .bind(&profile.anti_vision_narrative)
            .bind(&profile.vision_3yr)
            .bind(&profile.identity_statements)
            .bind(&profile.active_season_name)
            .bind(&profile.chronotype_preset)
            .bind(&profile.reality_audit)
            .bind(Uuid::new_v4())
            .fetch_one(&self.pool)
            .await
            .map_err(IdentityError::store)?;
        Ok(IdentityProfile::from(row))
    }

    async fn list_pillars(&self, user_id: Uuid) -> Result<Vec<PillarState>, IdentityError> {
        self.read_pillars(user_id).await
    }

    async fn upsert_pillars(
        &self,
        user_id: Uuid,
        floors: Vec<NewPillarFloor>,
    ) -> Result<Vec<PillarState>, IdentityError> {
        let mut transaction = self.pool.begin().await.map_err(IdentityError::store)?;
        for floor in floors {
            let target = serde_json::json!({ "weekly_hours": floor.weekly_floor.to_string() });
            sqlx::query(
                "INSERT INTO life_pillars (user_id, pillar_key, weekly_floor_target) \
                 VALUES ($1::uuid, $2, $3) \
                 ON CONFLICT (user_id, pillar_key) DO UPDATE \
                 SET weekly_floor_target = EXCLUDED.weekly_floor_target, updated_at = NOW()",
            )
            .bind(user_id)
            .bind(floor.pillar.as_str())
            .bind(&target)
            .execute(&mut *transaction)
            .await
            .map_err(IdentityError::store)?;
        }
        transaction.commit().await.map_err(IdentityError::store)?;
        self.read_pillars(user_id).await
    }

    async fn replace_season_goals(
        &self,
        user_id: Uuid,
        goals: Vec<NewGoalRecord>,
    ) -> Result<Vec<GoalRecord>, IdentityError> {
        let mut transaction = self.pool.begin().await.map_err(IdentityError::store)?;
        sqlx::query("DELETE FROM goals WHERE user_id = $1::uuid AND hierarchy_level IN (2, 3)")
            .bind(user_id)
            .execute(&mut *transaction)
            .await
            .map_err(IdentityError::store)?;
        for goal in goals {
            let row: Option<(Uuid,)> = sqlx::query_as(
                "INSERT INTO goals \
                 (id, user_id, parent_id, pillar_id, hierarchy_level, title, metric_target, \
                  metric_current, metric_source_type) \
                 VALUES ($1::uuid, $2::uuid, $3, $4, $5, $6, $7, $8, 'manual') \
                 ON CONFLICT (id) DO UPDATE SET parent_id = EXCLUDED.parent_id, \
                  pillar_id = EXCLUDED.pillar_id, hierarchy_level = EXCLUDED.hierarchy_level, \
                  title = EXCLUDED.title, updated_at = NOW() \
                 WHERE goals.user_id = $2::uuid \
                  AND goals.hierarchy_level IN ($9, $10) \
                 RETURNING id",
            )
            .bind(goal.id)
            .bind(user_id)
            .bind(goal.parent_id)
            .bind(goal.pillar_id)
            .bind(goal.hierarchy_level.as_i16())
            .bind(&goal.title)
            .bind(goal.metric_target)
            .bind(goal.metric_current)
            .bind(HierarchyLevel::BossFight1mo.as_i16())
            .bind(HierarchyLevel::DailyLever.as_i16())
            .fetch_optional(&mut *transaction)
            .await
            .map_err(IdentityError::store)?;
            if row.is_none() {
                return Err(IdentityError::Validation(format!(
                    "goal id {} is already in use",
                    goal.id
                )));
            }
        }
        transaction.commit().await.map_err(IdentityError::store)?;
        self.read_goals(user_id).await
    }

    async fn list_season_goals(&self, user_id: Uuid) -> Result<Vec<GoalRecord>, IdentityError> {
        self.read_goals(user_id).await
    }

    async fn onboarding_completed_at(
        &self,
        user_id: Uuid,
    ) -> Result<Option<DateTime<Utc>>, IdentityError> {
        let row: Option<(Option<DateTime<Utc>>,)> =
            sqlx::query_as("SELECT onboarding_completed_at FROM users WHERE id = $1::uuid")
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(IdentityError::store)?;
        // An unknown account has no stamp (tenancy-safe: never leaks whether
        // the id exists).
        Ok(row.and_then(|(stamp,)| stamp))
    }

    async fn stamp_onboarding_complete(
        &self,
        user_id: Uuid,
        at: DateTime<Utc>,
    ) -> Result<DateTime<Utc>, IdentityError> {
        let row: Option<(DateTime<Utc>,)> = sqlx::query_as(
            "UPDATE users SET onboarding_completed_at = COALESCE(onboarding_completed_at, $2) \
             WHERE id = $1::uuid RETURNING onboarding_completed_at",
        )
        .bind(user_id)
        .bind(at)
        .fetch_optional(&self.pool)
        .await
        .map_err(IdentityError::store)?;
        row.map(|(stamp,)| stamp)
            .ok_or(IdentityError::NotFound("user account"))
    }
}
