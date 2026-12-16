//! Read-only sleep-stage telemetry source for the non-judgmental
//! bedtime/Fajr correlation (TASK-401, Doc 02 §6.2-4). Reads the
//! `biometric_samples` hypertable tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::spiritual_relations::ports::SleepSamplePort;
use lifeos_application::spiritual_relations::SpiritualError;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed sleep-stage reader.
pub struct PgSleepSampleRepository {
    pool: PgPool,
}

impl PgSleepSampleRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl SleepSamplePort for PgSleepSampleRepository {
    async fn sleep_stage_instants(
        &self,
        user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<DateTime<Utc>>, SpiritualError> {
        let rows: Vec<(DateTime<Utc>,)> = sqlx::query_as(
            "SELECT recorded_at FROM biometric_samples \
             WHERE user_id = $1::uuid \
               AND metric_type IN ('sleep_stage_core', 'sleep_stage_deep', 'sleep_stage_rem') \
               AND recorded_at >= $2 AND recorded_at < $3 \
             ORDER BY recorded_at ASC",
        )
        .bind(user_id)
        .bind(from)
        .bind(to)
        .fetch_all(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        Ok(rows.into_iter().map(|(recorded_at,)| recorded_at).collect())
    }
}
