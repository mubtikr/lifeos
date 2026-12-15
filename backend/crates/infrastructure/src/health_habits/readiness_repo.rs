//! `daily_readiness` repository: find-then-upsert on `(user_id, date)`
//! (TASK-302, Doc 07 §2; decision D9 — no UNIQUE constraint exists yet).

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::health_habits::ports::{
    DailyReadinessRepository, NewDailyReadiness, StoredDailyReadiness,
};
use lifeos_application::health_habits::HealthError;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed readiness adapter, tenanted on every statement.
pub struct PgDailyReadinessRepository {
    pool: PgPool,
}

impl PgDailyReadinessRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct ReadinessRow {
    date: NaiveDate,
    score: Option<i16>,
    is_calibrating: bool,
    subjective_score: Option<i16>,
    breakdown: Option<String>,
}

impl From<ReadinessRow> for StoredDailyReadiness {
    fn from(row: ReadinessRow) -> Self {
        Self {
            date: row.date,
            score: row.score,
            is_calibrating: row.is_calibrating,
            subjective_score: row.subjective_score,
            breakdown: row.breakdown,
        }
    }
}

#[async_trait]
impl DailyReadinessRepository for PgDailyReadinessRepository {
    async fn save(&self, user_id: Uuid, record: &NewDailyReadiness) -> Result<(), HealthError> {
        let updated: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE daily_readiness SET \
             score = $3, is_calibrating = $4, subjective_score = $5, \
             breakdown = $6::jsonb, updated_at = NOW() \
             WHERE user_id = $1::uuid AND date = $2 \
             RETURNING id",
        )
        .bind(user_id)
        .bind(record.date)
        .bind(record.score)
        .bind(record.is_calibrating)
        .bind(record.subjective_score)
        .bind(&record.breakdown)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        if updated.is_some() {
            return Ok(());
        }
        sqlx::query(
            "INSERT INTO daily_readiness \
             (user_id, date, score, is_calibrating, subjective_score, breakdown) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6::jsonb)",
        )
        .bind(user_id)
        .bind(record.date)
        .bind(record.score)
        .bind(record.is_calibrating)
        .bind(record.subjective_score)
        .bind(&record.breakdown)
        .execute(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(())
    }

    async fn find(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<StoredDailyReadiness>, HealthError> {
        let row: Option<ReadinessRow> = sqlx::query_as(
            "SELECT date, score, is_calibrating, subjective_score, \
                    breakdown::text AS breakdown \
             FROM daily_readiness \
             WHERE user_id = $1::uuid AND date = $2 \
             ORDER BY updated_at DESC LIMIT 1",
        )
        .bind(user_id)
        .bind(date)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(row.map(StoredDailyReadiness::from))
    }
}
