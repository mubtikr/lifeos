//! `habits` repository for the Gradual Habit Engine (TASK-303A, Doc 07 §2).
//!
//! Every statement is tenanted on `user_id`. Capacity Cap mutations run
//! inside one transaction holding a per-user transaction-scoped advisory
//! lock (`pg_advisory_xact_lock`), so concurrent requests serialize per user
//! and the strict two-slot ceiling holds under concurrency (Doc 03 §3.3).
//! History reads inside those transactions and in the daily scan are bounded
//! by a replay-floor date.

use std::collections::HashMap;

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::health_habits::ports::{
    HabitActivationOutcome, HabitRepository, HabitRoutingPlan, NewHabit, RoutingDecider,
    ScheduledHabit, StoredHabit, UpdateHabit, UserHabitState,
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
    user_id: Uuid,
    pillar_id: Uuid,
    primary_category_id: Option<Uuid>,
    title: String,
    anchor_event: Option<String>,
    seed_action: Option<String>,
    target_action: Option<String>,
    stage: String,
    momentum_score: Decimal,
    created_on: NaiveDate,
    missed_streak_notified_on: Option<NaiveDate>,
    archived_at: Option<DateTime<Utc>>,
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
            missed_streak_notified_on: self.missed_streak_notified_on,
            archived_at: self.archived_at,
        })
    }
}

#[derive(sqlx::FromRow)]
struct HabitHistoryRow {
    user_id: Uuid,
    habit_id: Uuid,
    date: NaiveDate,
    status: String,
}

fn parse_status(raw: &str) -> Result<HabitLogStatus, HealthError> {
    HabitLogStatus::parse(raw)
        .ok_or_else(|| HealthError::store(format!("unknown habit log status in storage: {raw}")))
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

/// Loads the user's habits and bounded logged histories inside the locked
/// transaction, starting at `replay_floor`.
async fn load_state_tx(
    conn: &mut PgConnection,
    user_id: Uuid,
    replay_floor: NaiveDate,
) -> Result<UserHabitState, HealthError> {
    let rows: Vec<HabitRow> = sqlx::query_as(
        "SELECT id, user_id, pillar_id, primary_category_id, title, anchor_event, \
         seed_action, target_action, stage, momentum_score, \
         (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, archived_at \
         FROM habits \
         WHERE user_id = $1::uuid AND archived_at IS NULL \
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
        "SELECT DISTINCT ON (habit_id, date) user_id, habit_id, date, status \
         FROM habit_logs \
         WHERE user_id = $1::uuid AND date >= $2 \
         ORDER BY habit_id, date ASC, created_at DESC, id DESC",
    )
    .bind(user_id)
    .bind(replay_floor)
    .fetch_all(&mut *conn)
    .await
    .map_err(HealthError::store)?;
    let mut histories = Vec::with_capacity(history_rows.len());
    for row in history_rows {
        histories.push((row.habit_id, row.date, parse_status(&row.status)?));
    }
    Ok(UserHabitState { habits, histories })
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
        replay_floor: NaiveDate,
        decide: &RoutingDecider,
    ) -> Result<(StoredHabit, HabitRoutingPlan), HealthError> {
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_cap_lock(&mut tx, user_id).await?;
        let state = load_state_tx(&mut tx, user_id, replay_floor).await?;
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
             RETURNING id, user_id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, archived_at",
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
        replay_floor: NaiveDate,
        decide: &RoutingDecider,
    ) -> Result<HabitActivationOutcome, HealthError> {
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_cap_lock(&mut tx, user_id).await?;
        let target: Option<HabitRow> = sqlx::query_as(
            "SELECT id, user_id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, archived_at \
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
        let state = load_state_tx(&mut tx, user_id, replay_floor).await?;
        let plan = decide(&state);
        match plan.decision {
            RoutingDecision::ActivateSeed => {
                let updated: HabitRow = sqlx::query_as(
                    "UPDATE habits \
                     SET stage = 'seed', momentum_score = $3, updated_at = NOW() \
                     WHERE user_id = $1::uuid AND id = $2::uuid \
                     RETURNING id, user_id, pillar_id, primary_category_id, title, anchor_event, \
                     seed_action, target_action, stage, momentum_score, \
                     (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, archived_at",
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

    async fn list_scheduled_page(
        &self,
        after: Option<(Uuid, Uuid)>,
        limit: usize,
    ) -> Result<Vec<(Uuid, Uuid)>, HealthError> {
        let limit = i64::try_from(limit)
            .map_err(|_| HealthError::Validation("page size too large".to_owned()))?;
        let (after_user, after_habit) = match after {
            Some((user_id, habit_id)) => (Some(user_id), Some(habit_id)),
            None => (None, None),
        };
        sqlx::query_as(
            "SELECT user_id, id FROM habits \
             WHERE stage <> 'incubator' AND archived_at IS NULL \
               AND ($1::uuid IS NULL OR (user_id, id) > ($1::uuid, $2::uuid)) \
             ORDER BY user_id, id \
             LIMIT $3",
        )
        .bind(after_user)
        .bind(after_habit)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)
    }

    async fn load_scheduled_page(
        &self,
        pairs: &[(Uuid, Uuid)],
        replay_floor: NaiveDate,
    ) -> Result<Vec<ScheduledHabit>, HealthError> {
        if pairs.is_empty() {
            return Ok(Vec::new());
        }
        let users: Vec<Uuid> = pairs.iter().map(|(user_id, _)| *user_id).collect();
        let habits_ids: Vec<Uuid> = pairs.iter().map(|(_, habit_id)| *habit_id).collect();
        let habit_rows: Vec<HabitRow> = sqlx::query_as(
            "SELECT h.id, h.user_id, h.pillar_id, h.primary_category_id, h.title, \
             h.anchor_event, h.seed_action, h.target_action, h.stage, h.momentum_score, \
             (h.created_at AT TIME ZONE 'UTC')::date AS created_on, h.missed_streak_notified_on, h.archived_at \
             FROM habits h \
             WHERE h.archived_at IS NULL AND (h.user_id, h.id) IN (SELECT * FROM UNNEST($1::uuid[], $2::uuid[])) \
             ORDER BY h.user_id, h.id",
        )
        .bind(&users)
        .bind(&habits_ids)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        let history_rows: Vec<HabitHistoryRow> = sqlx::query_as(
            "SELECT DISTINCT ON (user_id, habit_id, date) user_id, habit_id, date, status \
             FROM habit_logs \
             WHERE (user_id, habit_id) IN (SELECT * FROM UNNEST($1::uuid[], $2::uuid[])) \
               AND date >= $3 \
             ORDER BY user_id, habit_id, date ASC, created_at DESC, id DESC",
        )
        .bind(&users)
        .bind(&habits_ids)
        .bind(replay_floor)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        let mut histories: HashMap<(Uuid, Uuid), Vec<(NaiveDate, HabitLogStatus)>> = HashMap::new();
        for row in history_rows {
            histories
                .entry((row.user_id, row.habit_id))
                .or_default()
                .push((row.date, parse_status(&row.status)?));
        }
        let mut scheduled = Vec::with_capacity(habit_rows.len());
        for row in habit_rows {
            let key = (row.user_id, row.id);
            let habit = row.into_stored()?;
            let history = histories.remove(&key).unwrap_or_default();
            scheduled.push(ScheduledHabit {
                user_id: key.0,
                habit,
                history,
            });
        }
        Ok(scheduled)
    }

    async fn claim_missed_streak(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        streak_date: NaiveDate,
    ) -> Result<bool, HealthError> {
        let claimed: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE habits SET missed_streak_notified_on = $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid \
               AND (missed_streak_notified_on IS NULL OR missed_streak_notified_on <> $3) \
             RETURNING id",
        )
        .bind(user_id)
        .bind(habit_id)
        .bind(streak_date)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(claimed.is_some())
    }

    async fn find(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
    ) -> Result<Option<StoredHabit>, HealthError> {
        let row: Option<HabitRow> = sqlx::query_as(
            "SELECT id, user_id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, archived_at \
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
            "SELECT id, user_id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, archived_at \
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

    async fn user_timezone(&self, user_id: Uuid) -> Result<String, HealthError> {
        let timezone: Option<String> = sqlx::query_scalar(
            "SELECT timezone FROM users WHERE id = $1::uuid AND timezone IS NOT NULL \
             AND timezone <> '' LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(timezone.unwrap_or_else(|| "UTC".to_owned()))
    }

    async fn list_with_archived(&self, user_id: Uuid) -> Result<Vec<StoredHabit>, HealthError> {
        let rows: Vec<HabitRow> = sqlx::query_as(
            "SELECT id, user_id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, \
             archived_at \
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

    async fn update_habit(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        changes: &UpdateHabit,
    ) -> Result<Option<StoredHabit>, HealthError> {
        let existing = self.find(user_id, habit_id).await?;
        let Some(existing) = existing else {
            return Ok(None);
        };
        let title = changes.title.clone().unwrap_or(existing.title);
        let anchor_event = changes.anchor_event.clone().or(existing.anchor_event);
        let seed_action = changes.seed_action.clone().or(existing.seed_action);
        let target_action = changes.target_action.clone().or(existing.target_action);
        let primary_category_id = match changes.primary_category_id {
            Some(value) => value,
            None => existing.primary_category_id,
        };
        let archived_at = match changes.archived {
            Some(true) => Some(existing.archived_at.unwrap_or_else(Utc::now)),
            Some(false) => None,
            None => existing.archived_at,
        };
        let row: Option<HabitRow> = sqlx::query_as(
            "UPDATE habits \
             SET title = $3, anchor_event = $4, seed_action = $5, target_action = $6, \
                 primary_category_id = $7::uuid, archived_at = $8, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid \
             RETURNING id, user_id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, \
             archived_at",
        )
        .bind(user_id)
        .bind(habit_id)
        .bind(&title)
        .bind(&anchor_event)
        .bind(&seed_action)
        .bind(&target_action)
        .bind(primary_category_id)
        .bind(archived_at)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        row.map(HabitRow::into_stored).transpose()
    }

    async fn set_archived(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        archived: bool,
    ) -> Result<Option<StoredHabit>, HealthError> {
        let row: Option<HabitRow> = sqlx::query_as(
            "UPDATE habits \
             SET archived_at = CASE WHEN $3 THEN COALESCE(archived_at, NOW()) ELSE NULL END, \
                 updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid \
             RETURNING id, user_id, pillar_id, primary_category_id, title, anchor_event, \
             seed_action, target_action, stage, momentum_score, \
             (created_at AT TIME ZONE 'UTC')::date AS created_on, missed_streak_notified_on, \
             archived_at",
        )
        .bind(user_id)
        .bind(habit_id)
        .bind(archived)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        row.map(HabitRow::into_stored).transpose()
    }

    async fn delete_habit(&self, user_id: Uuid, habit_id: Uuid) -> Result<bool, HealthError> {
        let deleted: Option<(Uuid,)> = sqlx::query_as(
            "DELETE FROM habits WHERE user_id = $1::uuid AND id = $2::uuid RETURNING id",
        )
        .bind(user_id)
        .bind(habit_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(deleted.is_some())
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
