//! `daily_readiness` repository: atomic upsert on `(user_id, date)`
//! (TASK-302, Doc 07 §2; T-API-03 unique index).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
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
    sleep_hours: Option<f64>,
    computed_at: DateTime<Utc>,
}

impl From<ReadinessRow> for StoredDailyReadiness {
    fn from(row: ReadinessRow) -> Self {
        Self {
            date: row.date,
            score: row.score,
            is_calibrating: row.is_calibrating,
            subjective_score: row.subjective_score,
            breakdown: row.breakdown,
            sleep_hours: row.sleep_hours,
            computed_at: row.computed_at,
        }
    }
}

#[async_trait]
impl DailyReadinessRepository for PgDailyReadinessRepository {
    async fn save(&self, user_id: Uuid, record: &NewDailyReadiness) -> Result<(), HealthError> {
        sqlx::query(
            "INSERT INTO daily_readiness \
             (user_id, date, score, is_calibrating, subjective_score, breakdown, \
              sleep_hours, computed_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6::jsonb, $7, $8) \
             ON CONFLICT (user_id, date) DO UPDATE SET \
               score = EXCLUDED.score, \
               is_calibrating = EXCLUDED.is_calibrating, \
               subjective_score = EXCLUDED.subjective_score, \
               breakdown = EXCLUDED.breakdown, \
               sleep_hours = EXCLUDED.sleep_hours, \
               computed_at = EXCLUDED.computed_at, \
               updated_at = NOW()",
        )
        .bind(user_id)
        .bind(record.date)
        .bind(record.score)
        .bind(record.is_calibrating)
        .bind(record.subjective_score)
        .bind(&record.breakdown)
        .bind(record.sleep_hours)
        .bind(record.computed_at)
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
                    breakdown::text AS breakdown, sleep_hours, computed_at \
             FROM daily_readiness \
             WHERE user_id = $1::uuid AND date = $2 \
             LIMIT 1",
        )
        .bind(user_id)
        .bind(date)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(row.map(StoredDailyReadiness::from))
    }
}
