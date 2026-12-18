//! `biometric_samples` repository: idempotent multi-row ingest into the
//! TimescaleDB hypertable (Doc 06 §2.3-5, Doc 07 §2).

use async_trait::async_trait;
use lifeos_application::health_habits::ports::{
    BiometricSampleRepository, BiometricSeriesPoint, IngestTokenRecord, InsertOutcome,
    NewBiometricSample,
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

    async fn user_timezone(&self, user_id: Uuid) -> Result<String, HealthError> {
        let timezone: Option<String> =
            sqlx::query_scalar("SELECT timezone FROM users WHERE id = $1::uuid")
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(HealthError::store)?;
        Ok(timezone
            .filter(|value| !value.trim().is_empty())
            .unwrap_or_else(|| "UTC".to_owned()))
    }

    async fn get_reminders(&self, user_id: Uuid) -> Result<Option<String>, HealthError> {
        sqlx::query_scalar("SELECT config::text FROM health_reminders WHERE user_id = $1::uuid")
            .bind(user_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(HealthError::store)
    }

    async fn put_reminders(&self, user_id: Uuid, config: &str) -> Result<(), HealthError> {
        sqlx::query(
            "INSERT INTO health_reminders (user_id, config, updated_at) \
             VALUES ($1::uuid, $2::jsonb, NOW()) \
             ON CONFLICT (user_id) DO UPDATE SET config = EXCLUDED.config, updated_at = NOW()",
        )
        .bind(user_id)
        .bind(config)
        .execute(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(())
    }

    async fn create_ingest_token(
        &self,
        user_id: Uuid,
        token_hash: &str,
        token_prefix: &str,
        label: Option<&str>,
    ) -> Result<IngestTokenRecord, HealthError> {
        #[derive(sqlx::FromRow)]
        struct Row {
            id: Uuid,
            token_prefix: String,
            label: Option<String>,
            created_at: chrono::DateTime<chrono::Utc>,
            last_used_at: Option<chrono::DateTime<chrono::Utc>>,
        }
        let row: Row = sqlx::query_as(
            "INSERT INTO wearable_ingest_tokens \
             (id, user_id, token_hash, token_prefix, label) \
             VALUES ($1, $2::uuid, $3, $4, $5) \
             RETURNING id, token_prefix, label, created_at, last_used_at",
        )
        .bind(Uuid::new_v4())
        .bind(user_id)
        .bind(token_hash)
        .bind(token_prefix)
        .bind(label)
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(IngestTokenRecord {
            id: row.id,
            token_prefix: row.token_prefix,
            label: row.label,
            created_at: row.created_at,
            last_used_at: row.last_used_at,
        })
    }

    async fn revoke_ingest_tokens(&self, user_id: Uuid) -> Result<u64, HealthError> {
        let result = sqlx::query(
            "UPDATE wearable_ingest_tokens \
             SET revoked_at = NOW() \
             WHERE user_id = $1::uuid AND revoked_at IS NULL",
        )
        .bind(user_id)
        .execute(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(result.rows_affected())
    }

    async fn active_ingest_token(
        &self,
        user_id: Uuid,
    ) -> Result<Option<IngestTokenRecord>, HealthError> {
        #[derive(sqlx::FromRow)]
        struct Row {
            id: Uuid,
            token_prefix: String,
            label: Option<String>,
            created_at: chrono::DateTime<chrono::Utc>,
            last_used_at: Option<chrono::DateTime<chrono::Utc>>,
        }
        let row: Option<Row> = sqlx::query_as(
            "SELECT id, token_prefix, label, created_at, last_used_at \
             FROM wearable_ingest_tokens \
             WHERE user_id = $1::uuid AND revoked_at IS NULL \
             ORDER BY created_at DESC, id DESC \
             LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(row.map(|row| IngestTokenRecord {
            id: row.id,
            token_prefix: row.token_prefix,
            label: row.label,
            created_at: row.created_at,
            last_used_at: row.last_used_at,
        }))
    }

    async fn biometric_stats(
        &self,
        user_id: Uuid,
    ) -> Result<(Option<chrono::DateTime<chrono::Utc>>, i64), HealthError> {
        let row: (Option<chrono::DateTime<chrono::Utc>>, i64) = sqlx::query_as(
            "SELECT MAX(recorded_at), COUNT(*)::bigint \
             FROM biometric_samples \
             WHERE user_id = $1::uuid",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(row)
    }

    async fn biometric_series(
        &self,
        user_id: Uuid,
        metric: &str,
        from: chrono::NaiveDate,
        to: chrono::NaiveDate,
        timezone: &str,
    ) -> Result<Vec<BiometricSeriesPoint>, HealthError> {
        #[derive(sqlx::FromRow)]
        struct PointRow {
            day: chrono::NaiveDate,
            value: f64,
        }
        let rows: Vec<PointRow> = match metric {
            "sleep" => {
                sqlx::query_as(
                    "SELECT ((recorded_at AT TIME ZONE $2)::date) AS day, \
                            COALESCE(SUM(value), 0)::double precision AS value \
                     FROM biometric_samples \
                     WHERE user_id = $1::uuid \
                       AND metric_type IN ('sleep_stage_core', 'sleep_stage_deep', 'sleep_stage_rem') \
                       AND ((recorded_at AT TIME ZONE $2)::date) BETWEEN $3 AND $4 \
                     GROUP BY 1 \
                     ORDER BY 1 ASC",
                )
                .bind(user_id)
                .bind(timezone)
                .bind(from)
                .bind(to)
                .fetch_all(&self.pool)
                .await
                .map_err(HealthError::store)?
            }
            "hrv" => {
                sqlx::query_as(
                    "SELECT ((recorded_at AT TIME ZONE $2)::date) AS day, \
                            COALESCE(AVG(value), 0)::double precision AS value \
                     FROM biometric_samples \
                     WHERE user_id = $1::uuid \
                       AND metric_type IN ('hrv_rmssd', 'hrv_sdnn') \
                       AND ((recorded_at AT TIME ZONE $2)::date) BETWEEN $3 AND $4 \
                     GROUP BY 1 \
                     ORDER BY 1 ASC",
                )
                .bind(user_id)
                .bind(timezone)
                .bind(from)
                .bind(to)
                .fetch_all(&self.pool)
                .await
                .map_err(HealthError::store)?
            }
            "rhr" => {
                sqlx::query_as(
                    "SELECT ((recorded_at AT TIME ZONE $2)::date) AS day, \
                            COALESCE(AVG(value), 0)::double precision AS value \
                     FROM biometric_samples \
                     WHERE user_id = $1::uuid \
                       AND metric_type = 'resting_heart_rate' \
                       AND ((recorded_at AT TIME ZONE $2)::date) BETWEEN $3 AND $4 \
                     GROUP BY 1 \
                     ORDER BY 1 ASC",
                )
                .bind(user_id)
                .bind(timezone)
                .bind(from)
                .bind(to)
                .fetch_all(&self.pool)
                .await
                .map_err(HealthError::store)?
            }
            other => {
                return Err(HealthError::Validation(format!(
                    "unknown biometric series metric: {other}"
                )));
            }
        };
        Ok(rows
            .into_iter()
            .map(|row| BiometricSeriesPoint {
                date: row.day,
                value: row.value,
            })
            .collect())
    }
}
