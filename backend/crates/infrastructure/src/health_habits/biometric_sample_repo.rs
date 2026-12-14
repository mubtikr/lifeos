//! `biometric_samples` repository: idempotent multi-row ingest into the
//! TimescaleDB hypertable (Doc 06 §2.3-5, Doc 07 §2).

use async_trait::async_trait;
use lifeos_application::health_habits::ports::{
    BiometricSampleRepository, InsertOutcome, NewBiometricSample,
};
use lifeos_application::health_habits::HealthError;
use sqlx::{PgPool, QueryBuilder};
use uuid::Uuid;

/// SQLx-backed biometric ingest adapter (tenanted on every statement).
pub struct PgBiometricSampleRepository {
    pool: PgPool,
}

impl PgBiometricSampleRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl BiometricSampleRepository for PgBiometricSampleRepository {
    async fn insert_batch(
        &self,
        user_id: Uuid,
        samples: &[NewBiometricSample],
    ) -> Result<InsertOutcome, HealthError> {
        let mut builder: QueryBuilder<sqlx::Postgres> = QueryBuilder::new(
            "INSERT INTO biometric_samples \
             (user_id, recorded_at, metric_type, value, unit, source, client_event_id) ",
        );
        builder.push_values(samples, |mut row, sample| {
            row.push_bind(user_id)
                .push_bind(sample.recorded_at)
                .push_bind(sample.metric_type.as_str())
                .push_bind(sample.value)
                .push_bind(sample.unit.trim())
                .push_bind(sample.source.as_deref())
                .push_bind(sample.client_event_id.trim());
        });
        // TimescaleDB requires the partition column (`recorded_at`) in every
        // unique constraint, so the conflict target carries all three columns.
        builder.push(
            " ON CONFLICT (user_id, client_event_id, recorded_at) DO NOTHING \
             RETURNING client_event_id",
        );
        let rows: Vec<(String,)> = builder
            .build_query_as()
            .fetch_all(&self.pool)
            .await
            .map_err(HealthError::store)?;
        let persisted = u64::try_from(rows.len()).unwrap_or(u64::MAX);
        let total = u64::try_from(samples.len()).unwrap_or(u64::MAX);
        Ok(InsertOutcome {
            persisted,
            duplicates: total.saturating_sub(persisted),
        })
    }
}
