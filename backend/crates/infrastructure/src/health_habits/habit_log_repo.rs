//! `habit_logs` repository for the Gradual Habit Engine (TASK-303A,
//! Doc 07 §2); every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::health_habits::ports::{
    HabitLogInsertOutcome, HabitLogRepository, NewHabitLog,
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
        let inserted: Option<(Uuid,)> = sqlx::query_as(
            "INSERT INTO habit_logs (user_id, habit_id, date, status, client_event_id) \
             VALUES ($1::uuid, $2::uuid, $3, $4, $5) \
             ON CONFLICT (user_id, client_event_id) DO NOTHING \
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
            persisted: inserted.is_some(),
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
             ORDER BY habit_id, date ASC, created_at DESC, id DESC",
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
}
