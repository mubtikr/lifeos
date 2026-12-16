//! Aggregates Module 2 telemetry (`activity_sessions`) into per-provider
//! 30-day usage minutes that feed `subscriptions.last_30d_usage_min`
//! (Doc 03 §5.2-14, AC 2).

use async_trait::async_trait;
use chrono::NaiveDate;
use lifeos_application::knowledge::ports::UsageTelemetryReader;
use lifeos_domain::knowledge::KnowledgeError;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed telemetry usage reader (tenanted on `user_id`).
pub struct PgUsageTelemetryReader {
    pool: PgPool,
}

impl PgUsageTelemetryReader {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl UsageTelemetryReader for PgUsageTelemetryReader {
    async fn usage_minutes_last_30d(
        &self,
        user_id: Uuid,
        provider_key: &str,
        since: NaiveDate,
    ) -> Result<Decimal, KnowledgeError> {
        let key = provider_key.trim().to_ascii_lowercase();
        if key.is_empty() {
            return Ok(Decimal::ZERO);
        }
        let pattern = format!("%{key}%");
        let (minutes,): (Decimal,) = sqlx::query_as(
            "SELECT (COALESCE(SUM(duration_sec), 0)::numeric / 60) AS minutes \
             FROM activity_sessions \
             WHERE user_id = $1::uuid \
               AND started_at >= $3::date::timestamptz \
               AND (COALESCE(sanitized_domain, '') ILIKE $2 \
                    OR COALESCE(app_bundle_id, '') ILIKE $2)",
        )
        .bind(user_id)
        .bind(&pattern)
        .bind(since)
        .fetch_one(&self.pool)
        .await
        .map_err(KnowledgeError::store)?;
        Ok(minutes)
    }
}
