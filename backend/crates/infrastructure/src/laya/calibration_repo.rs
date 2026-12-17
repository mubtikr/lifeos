//! `laya_feedback_samples` calibration store: weekly readiness, row loading
//! and `used_in_training` marking (TASK-405 AC1; tenancy bound per user).

use async_trait::async_trait;
use lifeos_application::laya::calibration::CalibrationSampleStore;
use lifeos_domain::laya::{CalibrationSample, LayaCalibrationError};
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

/// SQLx-backed calibration sample store.
pub struct PgCalibrationSampleStore {
    pool: PgPool,
}

impl PgCalibrationSampleStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

fn store_error(error: &sqlx::Error) -> LayaCalibrationError {
    LayaCalibrationError::Store(error.to_string())
}

#[derive(FromRow)]
struct SampleRow {
    id: Uuid,
    schema_name: String,
    state_json: serde_json::Value,
    predicted_label: Option<String>,
    confirmed_label: Option<String>,
}

#[async_trait]
impl CalibrationSampleStore for PgCalibrationSampleStore {
    async fn users_ready_for_calibration(
        &self,
        min_rows: i64,
    ) -> Result<Vec<Uuid>, LayaCalibrationError> {
        // System-scheduler discovery (Doc 06 §2.4): this aggregation returns
        // only distinct user IDs whose OWN rows meet the threshold — the same
        // pattern as the weekly-review scheduler's `SELECT id FROM users`.
        // Every row read/write that follows binds `user_id = $1::uuid`
        // (`load_untrained_samples`, `mark_used_in_training`), so no tenant
        // can ever see or mutate another tenant's samples.
        sqlx::query_scalar::<_, Uuid>(
            "SELECT user_id FROM laya_feedback_samples \
             WHERE confirmed_label IS NOT NULL AND NOT used_in_training \
             GROUP BY user_id \
             HAVING COUNT(*) >= $1 \
             ORDER BY user_id",
        )
        .bind(min_rows)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| store_error(&error))
    }

    async fn load_untrained_samples(
        &self,
        user_id: Uuid,
        limit: i64,
    ) -> Result<Vec<CalibrationSample>, LayaCalibrationError> {
        let rows = sqlx::query_as::<_, SampleRow>(
            "SELECT id, schema_name, state_json, predicted_label, confirmed_label \
             FROM laya_feedback_samples \
             WHERE user_id = $1::uuid \
               AND confirmed_label IS NOT NULL \
               AND NOT used_in_training \
             ORDER BY created_at, id \
             LIMIT $2",
        )
        .bind(user_id)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        Ok(rows
            .into_iter()
            .map(|row| CalibrationSample {
                id: row.id,
                schema_name: row.schema_name,
                state_json: row.state_json,
                predicted_label: row.predicted_label,
                confirmed_label: row.confirmed_label,
            })
            .collect())
    }

    async fn mark_used_in_training(
        &self,
        user_id: Uuid,
        sample_ids: &[Uuid],
    ) -> Result<u64, LayaCalibrationError> {
        if sample_ids.is_empty() {
            return Ok(0);
        }
        let result = sqlx::query(
            "UPDATE laya_feedback_samples \
             SET used_in_training = TRUE, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = ANY($2) AND NOT used_in_training",
        )
        .bind(user_id)
        .bind(sample_ids)
        .execute(&self.pool)
        .await
        .map_err(|error| store_error(&error))?;
        Ok(result.rows_affected())
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::{path::PathBuf, time::Duration};

    use sqlx::{postgres::PgPoolOptions, PgPool};
    use testcontainers::{
        core::{IntoContainerPort, WaitFor},
        runners::AsyncRunner,
        ContainerAsync, GenericImage, ImageExt,
    };

    use super::PgCalibrationSampleStore;
    use lifeos_application::laya::calibration::CalibrationSampleStore;
    use uuid::Uuid;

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

    async fn seed_user(pool: &PgPool, user_id: Uuid) {
        sqlx::query(
            "INSERT INTO users (id, email, password_hash_argon2id) VALUES ($1, $2, 'hash')",
        )
        .bind(user_id)
        .bind(format!("{user_id}@lifeos.local"))
        .execute(pool)
        .await
        .unwrap();
    }

    async fn seed_rows(pool: &PgPool, user_id: Uuid, count: i32, confirmed: bool) {
        sqlx::query(
            "INSERT INTO laya_feedback_samples \
             (user_id, schema_name, state_json, predicted_label, confirmed_label) \
             SELECT $1, 'finance_triage', jsonb_build_object('merchant', 'MERCHANT ' || g), \
             'lifestyle_want', \
             CASE WHEN $3 THEN 'essential_need' ELSE NULL END \
             FROM generate_series(1, $2) AS g",
        )
        .bind(user_id)
        .bind(count)
        .bind(confirmed)
        .execute(pool)
        .await
        .unwrap();
    }

    #[tokio::test]
    async fn readiness_threshold_is_150_untrained_confirmed_rows_per_user() {
        let (_container, pool) = start_pg().await;
        let user_below = Uuid::new_v4();
        let user_ready = Uuid::new_v4();
        for user in [user_below, user_ready] {
            seed_user(&pool, user).await;
        }
        // 149 confirmed rows -> below threshold.
        seed_rows(&pool, user_below, 149, true).await;
        // 150 confirmed + 10 already trained -> ready.
        seed_rows(&pool, user_ready, 150, true).await;
        seed_rows(&pool, user_ready, 10, true).await;
        sqlx::query(
            "UPDATE laya_feedback_samples SET used_in_training = TRUE \
             WHERE user_id = $1 AND id IN \
             (SELECT id FROM laya_feedback_samples WHERE user_id = $1 ORDER BY id DESC LIMIT 10)",
        )
        .bind(user_ready)
        .execute(&pool)
        .await
        .unwrap();

        let store = PgCalibrationSampleStore::new(pool.clone());
        assert_eq!(
            store.users_ready_for_calibration(150).await.unwrap(),
            vec![user_ready],
            "exactly 150 untrained confirmed rows unlock the weekly pass"
        );
        assert_eq!(
            store.users_ready_for_calibration(149).await.unwrap().len(),
            2
        );

        let loaded = store.load_untrained_samples(user_ready, 500).await.unwrap();
        assert_eq!(loaded.len(), 150);
        assert!(loaded.iter().all(|row| row.confirmed_label.is_some()));
        assert_eq!(
            store
                .load_untrained_samples(user_below, 500)
                .await
                .unwrap()
                .len(),
            149,
            "tenancy: user_below only ever sees their own rows"
        );

        // Unconfirmed rows never count toward readiness.
        let user_unconfirmed = Uuid::new_v4();
        seed_user(&pool, user_unconfirmed).await;
        seed_rows(&pool, user_unconfirmed, 200, false).await;
        assert!(!store
            .users_ready_for_calibration(150)
            .await
            .unwrap()
            .contains(&user_unconfirmed));
    }

    #[tokio::test]
    async fn marking_is_tenanted_and_idempotent() {
        let (_container, pool) = start_pg().await;
        let user_a = Uuid::new_v4();
        let user_b = Uuid::new_v4();
        seed_user(&pool, user_a).await;
        seed_user(&pool, user_b).await;
        seed_rows(&pool, user_a, 150, true).await;
        seed_rows(&pool, user_b, 150, true).await;

        let store = PgCalibrationSampleStore::new(pool.clone());
        let rows_b = store.load_untrained_samples(user_b, 500).await.unwrap();
        let ids_b: Vec<Uuid> = rows_b.iter().map(|row| row.id).collect();

        // Cross-tenant: user_a cannot mark user_b's rows.
        assert_eq!(
            store.mark_used_in_training(user_a, &ids_b).await.unwrap(),
            0,
            "tenancy: WHERE user_id guards the UPDATE"
        );
        assert_eq!(
            store
                .load_untrained_samples(user_b, 500)
                .await
                .unwrap()
                .len(),
            150
        );

        // Owner marks once -> 150 flipped; second call is a no-op.
        assert_eq!(
            store.mark_used_in_training(user_b, &ids_b).await.unwrap(),
            150
        );
        assert_eq!(
            store.mark_used_in_training(user_b, &ids_b).await.unwrap(),
            0
        );
        assert!(store
            .load_untrained_samples(user_b, 500)
            .await
            .unwrap()
            .is_empty());
        let remaining: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM laya_feedback_samples \
             WHERE user_id = $1 AND used_in_training AND confirmed_label IS NOT NULL",
        )
        .bind(user_b)
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(remaining, 150);
        let untouched: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM laya_feedback_samples \
             WHERE user_id = $1 AND NOT used_in_training",
        )
        .bind(user_a)
        .fetch_one(&pool)
        .await
        .unwrap();
        assert_eq!(untouched, 150, "user_a's rows are untouched");
    }
}
