//! `laya_feedback_samples` repository: confirmed-row counts + confirmations.

use async_trait::async_trait;
use lifeos_application::laya::{FeedbackStore, LayaError, LayaSchema};
use sqlx::PgPool;

/// SQLx-backed feedback store (tenancy bound on every statement).
pub struct LayaFeedbackRepository {
    pool: PgPool,
}

impl LayaFeedbackRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl FeedbackStore for LayaFeedbackRepository {
    async fn count_samples(&self, user_id: &str) -> Result<i64, LayaError> {
        // Only user-confirmed rows may unlock automatic routing (Doc 04 §2.1(5)).
        sqlx::query_scalar::<_, i64>(
            "SELECT COUNT(*) FROM laya_feedback_samples \
             WHERE user_id = $1::uuid AND confirmed_label IS NOT NULL",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| LayaError::Store(error.to_string()))
    }

    async fn record_confirmation(
        &self,
        user_id: &str,
        schema: LayaSchema,
        state: &serde_json::Value,
        predicted: Option<&str>,
        confirmed: Option<&str>,
    ) -> Result<(), LayaError> {
        let state_json = serde_json::to_string(state)
            .map_err(|error| LayaError::Store(format!("state_json: {error}")))?;
        sqlx::query(
            "INSERT INTO laya_feedback_samples \
             (user_id, schema_name, state_json, predicted_label, confirmed_label) \
             VALUES ($1::uuid, $2, $3::jsonb, $4, $5)",
        )
        .bind(user_id)
        .bind(schema.as_str())
        .bind(state_json)
        .bind(predicted)
        .bind(confirmed)
        .execute(&self.pool)
        .await
        .map(|_| ())
        .map_err(|error| LayaError::Store(error.to_string()))
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::{path::PathBuf, time::Duration};

    use serde_json::json;
    use sqlx::{postgres::PgPoolOptions, PgPool};
    use testcontainers::{
        core::{IntoContainerPort, WaitFor},
        runners::AsyncRunner,
        ContainerAsync, GenericImage, ImageExt,
    };

    use super::LayaFeedbackRepository;
    use lifeos_application::laya::{FeedbackStore, LayaSchema};

    async fn start_pg() -> (ContainerAsync<GenericImage>, PgPool) {
        let container = GenericImage::new("timescale/timescaledb-ha", "pg16")
            .with_exposed_port(5432_u16.tcp())
            .with_wait_for(WaitFor::seconds(8))
            .with_env_var("POSTGRES_USER", "lifeos")
            .with_env_var("POSTGRES_PASSWORD", "lifeos")
            .with_env_var("POSTGRES_DB", "lifeos")
            .start()
            .await
            .unwrap();
        let port = container.get_host_port_ipv4(5432).await.unwrap();
        let url = format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos");
        let pool = loop {
            match PgPoolOptions::new().max_connections(2).connect(&url).await {
                Ok(pool) => break pool,
                Err(_) => tokio::time::sleep(Duration::from_millis(500)).await,
            }
        };
        let mut files: Vec<PathBuf> =
            std::fs::read_dir(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations"))
                .unwrap()
                .filter_map(|entry| entry.ok().map(|entry| entry.path()))
                .filter(|path| path.to_string_lossy().ends_with(".up.sql"))
                .collect();
        files.sort();
        for path in files {
            sqlx::raw_sql(sqlx::AssertSqlSafe(std::fs::read_to_string(&path).unwrap()))
                .execute(&pool)
                .await
                .unwrap();
        }
        (container, pool)
    }

    async fn seed_user(pool: &PgPool, user_id: &str) {
        sqlx::query(
            "INSERT INTO users (id, email, password_hash_argon2id) VALUES ($1::uuid, $2, 'hash')",
        )
        .bind(user_id)
        .bind(format!("{user_id}@lifeos.local"))
        .execute(pool)
        .await
        .unwrap();
    }

    #[tokio::test]
    async fn counts_only_confirmed_rows_and_is_tenanted() {
        let (_container, pool) = start_pg().await;
        let user_a = "11111111-1111-1111-1111-111111111111";
        let user_b = "22222222-2222-2222-2222-222222222222";
        seed_user(&pool, user_a).await;
        seed_user(&pool, user_b).await;
        sqlx::query(
            "INSERT INTO laya_feedback_samples (user_id, schema_name, state_json, confirmed_label) \
             SELECT $1::uuid, 'finance_triage', '{}'::jsonb, \
             CASE WHEN g % 2 = 0 THEN 'essential_need' ELSE NULL END \
             FROM generate_series(1, 20) AS g",
        )
        .bind(user_a)
        .execute(&pool)
        .await
        .unwrap();

        let repository = LayaFeedbackRepository::new(pool.clone());
        assert_eq!(
            repository.count_samples(user_a).await.unwrap(),
            10,
            "unconfirmed predictions must not unlock auto routing"
        );
        assert_eq!(
            repository.count_samples(user_b).await.unwrap(),
            0,
            "tenancy"
        );

        repository
            .record_confirmation(
                user_a,
                LayaSchema::FinanceTriage,
                &json!({"merchant": "ZAYED COFFEE", "amount_egp": "450.00"}),
                Some("lifestyle_want"),
                Some("essential_need"),
            )
            .await
            .unwrap();
        assert_eq!(repository.count_samples(user_a).await.unwrap(), 11);

        let (predicted, confirmed): (Option<String>, Option<String>) = sqlx::query_as(
            "SELECT predicted_label, confirmed_label FROM laya_feedback_samples \
             WHERE user_id = $1::uuid AND predicted_label IS NOT NULL \
             ORDER BY created_at DESC LIMIT 1",
        )
        .bind(user_a)
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(predicted.as_deref(), Some("lifestyle_want"));
        assert_eq!(confirmed.as_deref(), Some("essential_need"));
    }
}
