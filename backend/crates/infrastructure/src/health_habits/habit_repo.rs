//! `habits` repository for the Gradual Habit Engine (TASK-303A, Doc 07 §2).
//!
//! Every statement is tenanted on `user_id`. Capacity Cap mutations run
//! inside one transaction holding a per-user transaction-scoped advisory
//! lock (`pg_advisory_xact_lock`), so concurrent requests serialize per user
//! and the strict two-slot ceiling holds under concurrency (Doc 03 §3.3).

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::health_habits::ports::{
    HabitActivationOutcome, HabitRepository, HabitRoutingPlan, NewHabit, RoutingDecider,
    StoredHabit, UserHabitState,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::{HabitLogStatus, HabitStage, RoutingDecision};
use rust_decimal::Decimal;
use sqlx::{PgConnection, PgPool};
use uuid::Uuid;

/// SQLx-backed habit adapter, tenanted on every statement.
pub struct PgHabitRepository {
    pool: PgPool,
}

impl PgHabitRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct HabitRow {
    id: Uuid,
    pillar_id: Uuid,
    primary_category_id: Option<Uuid>,
    title: String,
    anchor_event: Option<String>,
    seed_action: Option<String>,
    target_action: Option<String>,
    stage: String,
    momentum_score: Decimal,
    created_on: NaiveDate,
}

impl HabitRow {
    fn into_stored(self) -> Result<StoredHabit, HealthError> {
        let stage = HabitStage::parse(&self.stage).ok_or_else(|| {
            HealthError::store(format!("unknown habit stage in storage: {}", self.stage))
        })?;
        Ok(StoredHabit {
            id: self.id,
            pillar_id: self.pillar_id,
            primary_category_id: self.primary_category_id,
            title: self.title,
            anchor_event: self.anchor_event,
            seed_action: self.seed_action,
            target_action: self.target_action,
            stage,
            momentum_score: self.momentum_score,
            created_on: self.created_on,
        })
    }
}

#[derive(sqlx::FromRow)]
struct HabitHistoryRow {
    habit_id: Uuid,
    date: NaiveDate,
    status: String,
}

/// Serializes Capacity Cap mutations for one user inside the transaction.
async fn acquire_cap_lock(conn: &mut PgConnection, user_id: Uuid) -> Result<(), HealthError> {
    let key = format!("habits_cap:{user_id}");
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(key)
        .execute(&mut *conn)
        .await
        .map_err(HealthError::store)?;
    Ok(())
}

/// Loads the user's habits and logged histories inside the locked transaction.
async fn load_state_tx(
    conn: &mut PgConnection,
    user_id: Uuid,
) -> Result<UserHabitState, HealthError> {
    let rows: Vec<HabitRow> = sqlx::query_as(
        "SELECT id, pillar_id, primary_category_id, title, anchor_event, \
         seed_action, target_action, stage, momentum_score, \
         (created_at AT TIME ZONE 'UTC')::date AS created_on \
         FROM habits \
         WHERE user_id = $1::uuid \
         ORDER BY created_at ASC, id ASC",
    )
    .bind(user_id)
    .fetch_all(&mut *conn)
    .await
    .map_err(HealthError::store)?;
    let mut habits = Vec::with_capacity(rows.len());
    for row in rows {
        habits.push(row.into_stored()?);
    }
    let history_rows: Vec<HabitHistoryRow> = sqlx::query_as(
        "SELECT DISTINCT ON (habit_id, date) habit_id, date, status \
         FROM habit_logs \
         WHERE user_id = $1::uuid \
         ORDER BY habit_id, date ASC, created_at DESC, id DESC",
    )
    .bind(user_id)
    .fetch_all(&mut *conn)
    .await
    .map_err(HealthError::store)?;
    let histories = history_rows
        .iter()
        .map(parse_history_row)
        .collect::<Result<Vec<_>, HealthError>>()?;
    Ok(UserHabitState { habits, histories })
}

fn parse_history_row(
    row: &HabitHistoryRow,
) -> Result<(Uuid, NaiveDate, HabitLogStatus), HealthError> {
    let status = HabitLogStatus::parse(&row.status).ok_or_else(|| {
        HealthError::store(format!(
            "unknown habit log status in storage: {}",
            row.status
        ))
    })?;
    Ok((row.habit_id, row.date, status))
}

#[async_trait]
impl HabitRepository for PgHabitRepository {
    async fn pillar_owned(&self, user_id: Uuid, pillar_id: Uuid) -> Result<bool, HealthError> {
        sqlx::query_scalar(
            "SELECT EXISTS(SELECT 1 FROM life_pillars \
             WHERE user_id = $1::uuid AND id = $2::uuid)",
        )
        .bind(user_id)
        .bind(pillar_id)
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)
    }

    async fn category_owned(&self, user_id: Uuid, category_id: Uuid) -> Result<bool, HealthError> {
        sqlx::query_scalar(
            "SELECT EXISTS(SELECT 1 FROM life_categories \
             WHERE user_id = $1::uuid AND id = $2::uuid)",
        )
        .bind(user_id)
        .bind(category_id)
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)
    }

    async fn create_routed(
        &self,
        user_id: Uuid,
        new: &NewHabit,
        decide: &RoutingDecider,
    ) -> Result<(StoredHabit, HabitRoutingPlan), HealthError> {
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_cap_lock(&mut tx, user_id).await?;
        let state = load_state_tx(&mut tx, user_id).await?;
        let plan = decide(&state);
        let routed_stage = match plan.decision {
            RoutingDecision::ActivateSeed => HabitStage::Seed,
            RoutingDecision::RouteToIncubator(_) => HabitStage::Incubator,
        };
        let row: HabitRow = sqlx::query_as(
            "INSERT INTO habits \
             (user_id, pillar_id, primary_category_id, title, anchor_event, seed_action, \
              target_action, stage, momentum_score) \
             VALUES ($1::uuid, $2::uuid, $3::uuid, $4, $5, $6, $7, $8, $9) \
             RETURNING id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on",
        )
        .bind(user_id)
        .bind(new.pillar_id)
        .bind(new.primary_category_id)
        .bind(&new.title)
        .bind(&new.anchor_event)
        .bind(&new.seed_action)
        .bind(&new.target_action)
        .bind(routed_stage.as_str())
        .bind(plan.momentum_score)
        .fetch_one(&mut *tx)
        .await
        .map_err(HealthError::store)?;
        tx.commit().await.map_err(HealthError::store)?;
        Ok((row.into_stored()?, plan))
    }

    async fn activate_routed(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        decide: &RoutingDecider,
    ) -> Result<HabitActivationOutcome, HealthError> {
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_cap_lock(&mut tx, user_id).await?;
        let target: Option<HabitRow> = sqlx::query_as(
            "SELECT id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on \
             FROM habits \
             WHERE user_id = $1::uuid AND id = $2::uuid \
             LIMIT 1",
        )
        .bind(user_id)
        .bind(habit_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(HealthError::store)?;
        let Some(target_row) = target else {
            return Err(HealthError::NotFound("habit"));
        };
        let stored = target_row.into_stored()?;
        if stored.stage != HabitStage::Incubator {
            tx.commit().await.map_err(HealthError::store)?;
            return Ok(HabitActivationOutcome {
                habit: stored,
                activated: false,
                decision: None,
            });
        }
        let state = load_state_tx(&mut tx, user_id).await?;
        let plan = decide(&state);
        match plan.decision {
            RoutingDecision::ActivateSeed => {
                let updated: HabitRow = sqlx::query_as(
                    "UPDATE habits \
                     SET stage = 'seed', momentum_score = $3, updated_at = NOW() \
                     WHERE user_id = $1::uuid AND id = $2::uuid \
                     RETURNING id, pillar_id, primary_category_id, title, anchor_event, \
                     seed_action, target_action, stage, momentum_score, \
                     (created_at AT TIME ZONE 'UTC')::date AS created_on",
                )
                .bind(user_id)
                .bind(habit_id)
                .bind(plan.momentum_score)
                .fetch_one(&mut *tx)
                .await
                .map_err(HealthError::store)?;
                tx.commit().await.map_err(HealthError::store)?;
                Ok(HabitActivationOutcome {
                    habit: updated.into_stored()?,
                    activated: true,
                    decision: Some(RoutingDecision::ActivateSeed),
                })
            }
            RoutingDecision::RouteToIncubator(criteria) => {
                tx.commit().await.map_err(HealthError::store)?;
                Ok(HabitActivationOutcome {
                    habit: stored,
                    activated: false,
                    decision: Some(RoutingDecision::RouteToIncubator(criteria)),
                })
            }
        }
    }

    async fn list_scheduled(&self) -> Result<Vec<(Uuid, Uuid)>, HealthError> {
        sqlx::query_as(
            "SELECT user_id, id FROM habits \
             WHERE stage <> 'incubator' \
             ORDER BY user_id, id",
        )
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)
    }

    async fn find(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
    ) -> Result<Option<StoredHabit>, HealthError> {
        let row: Option<HabitRow> = sqlx::query_as(
            "SELECT id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on \
             FROM habits \
             WHERE user_id = $1::uuid AND id = $2::uuid \
             LIMIT 1",
        )
        .bind(user_id)
        .bind(habit_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        row.map(HabitRow::into_stored).transpose()
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<StoredHabit>, HealthError> {
        let rows: Vec<HabitRow> = sqlx::query_as(
            "SELECT id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on \
             FROM habits \
             WHERE user_id = $1::uuid \
             ORDER BY created_at ASC, id ASC",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter().map(HabitRow::into_stored).collect()
    }

    async fn update_projection(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        stage: HabitStage,
        momentum_score: Decimal,
    ) -> Result<(), HealthError> {
        let updated: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE habits SET stage = $3, momentum_score = $4, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid \
             RETURNING id",
        )
        .bind(user_id)
        .bind(habit_id)
        .bind(stage.as_str())
        .bind(momentum_score)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        if updated.is_some() {
            Ok(())
        } else {
            Err(HealthError::NotFound("habit"))
        }
    }
}
