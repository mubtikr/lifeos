//! `habit_logs` repository for the Gradual Habit Engine (TASK-303A,
//! Doc 07 §2; T-API-03 one-log-per-day upsert); every statement is tenanted
//! on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::health_habits::ports::{
    HabitDayLog, HabitLogInsertOutcome, HabitLogRepository, NewHabitLog,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::HabitLogStatus;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed habit-log adapter, tenanted on every statement.
pub struct PgHabitLogRepository {
    pool: PgPool,
}

impl PgHabitLogRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct HabitHistoryRow {
    habit_id: Uuid,
    date: NaiveDate,
    status: String,
}

#[async_trait]
impl HabitLogRepository for PgHabitLogRepository {
    async fn insert(
        &self,
        user_id: Uuid,
        log: &NewHabitLog,
    ) -> Result<HabitLogInsertOutcome, HealthError> {
        // Replay of the same producer event id is always a no-op, even when
        // the day was later updated by another event.
        let existing: Option<(Uuid,)> = sqlx::query_as(
            "SELECT id FROM habit_logs \
             WHERE user_id = $1::uuid AND client_event_id = $2 \
             LIMIT 1",
        )
        .bind(user_id)
        .bind(&log.client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        if existing.is_some() {
            return Ok(HabitLogInsertOutcome { persisted: false });
        }
        let written: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO habit_logs \
             (user_id, habit_id, date, status, client_event_id, updated_at) \
             VALUES ($1::uuid, $2::uuid, $3, $4, $5, NOW()) \
             ON CONFLICT (user_id, habit_id, date) DO UPDATE SET \
               status = EXCLUDED.status, \
               client_event_id = EXCLUDED.client_event_id, \
               updated_at = NOW() \
             RETURNING id",
        )
        .bind(user_id)
        .bind(log.habit_id)
        .bind(log.date)
        .bind(log.status.as_str())
        .bind(&log.client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(HabitLogInsertOutcome {
            persisted: written.is_some(),
        })
    }

    async fn histories(
        &self,
        user_id: Uuid,
        habit_ids: &[Uuid],
        from: NaiveDate,
    ) -> Result<Vec<(Uuid, NaiveDate, HabitLogStatus)>, HealthError> {
        if habit_ids.is_empty() {
            return Ok(Vec::new());
        }
        let rows: Vec<HabitHistoryRow> = sqlx::query_as(
            "SELECT DISTINCT ON (habit_id, date) habit_id, date, status \
             FROM habit_logs \
             WHERE user_id = $1::uuid AND habit_id = ANY($2::uuid[]) AND date >= $3 \
             ORDER BY habit_id, date ASC, updated_at DESC, id DESC",
        )
        .bind(user_id)
        .bind(habit_ids)
        .bind(from)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter()
            .map(|row| {
                let status = HabitLogStatus::parse(&row.status).ok_or_else(|| {
                    HealthError::store(format!(
                        "unknown habit log status in storage: {}",
                        row.status
                    ))
                })?;
                Ok((row.habit_id, row.date, status))
            })
            .collect()
    }

    async fn delete_for_date(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        date: NaiveDate,
    ) -> Result<bool, HealthError> {
        let deleted: Option<(Uuid,)> = sqlx::query_as(
            "DELETE FROM habit_logs \
             WHERE user_id = $1::uuid AND habit_id = $2::uuid AND date = $3 \
             RETURNING id",
        )
        .bind(user_id)
        .bind(habit_id)
        .bind(date)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(deleted.is_some())
    }

    async fn day_logs(
        &self,
        user_id: Uuid,
        habit_ids: &[Uuid],
        date: NaiveDate,
    ) -> Result<Vec<HabitDayLog>, HealthError> {
        #[derive(sqlx::FromRow)]
        struct DayRow {
            habit_id: Uuid,
            status: String,
            updated_at: DateTime<Utc>,
        }
        if habit_ids.is_empty() {
            return Ok(Vec::new());
        }
        let rows: Vec<DayRow> = sqlx::query_as(
            "SELECT DISTINCT ON (habit_id) habit_id, status, updated_at \
             FROM habit_logs \
             WHERE user_id = $1::uuid AND habit_id = ANY($2::uuid[]) AND date = $3 \
             ORDER BY habit_id, updated_at DESC, id DESC",
        )
        .bind(user_id)
        .bind(habit_ids)
        .bind(date)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter()
            .map(|row| {
                let status = HabitLogStatus::parse(&row.status).ok_or_else(|| {
                    HealthError::store(format!(
                        "unknown habit log status in storage: {}",
                        row.status
                    ))
                })?;
                Ok(HabitDayLog {
                    habit_id: row.habit_id,
                    status,
                    logged_at: row.updated_at,
                })
            })
            .collect()
    }
}
