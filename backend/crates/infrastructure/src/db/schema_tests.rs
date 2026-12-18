//! TASK-002 acceptance proofs: migration apply, revert roundtrip, and schema inspection.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, time::Duration};

use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};

use super::public_table_names;

/// Doc 07 §2 authoritative table manifest (54 tables) plus the TASK-203A
/// `finance_recurring_schedules` table and the TASK-202 notification tables.
const TABLE_MANIFEST: &str = "\
account_preferences accounts acquisition_recommendations activity_sessions ambient_sessions asset_goals \
asset_maintenance_schedules asset_valuations assets biometric_samples budgets \
calendar_auto_rules calendar_proposals commitments daily_highlights daily_readiness \
devices entity_categories export_jobs external_tasks goals habit_logs habits health_conditions \
health_lab_results health_regimens identity_profiles knowledge_chunks knowledge_experiments \
knowledge_items laser_sessions laya_feedback_samples life_categories life_pillars \
finance_recurring_schedules finance_shortcut_events \
mcp_goal_bindings mcp_metric_snapshots mcp_servers mcp_tool_approvals mcp_tools_cache meeting_transcripts \
memory_anchors memory_core_blocks memory_edges memory_episodes memory_facts \
ai_briefings ai_quota_usage ai_weekly_reviews coach_messages coach_threads \
google_calendar_connections google_oauth_states \
notification_nudge_state notifications \
password_reset_codes prayer_logs quick_captures refresh_tokens regimen_logs relationship_interactions \
relationships sensory_devices speaker_profiles subscription_catalog_items subscriptions \
transactions users";

const FINANCE_TABLES: &str = "accounts asset_goals asset_maintenance_schedules asset_valuations \
assets budgets finance_recurring_schedules finance_shortcut_events transactions";

/// `table.column` pairs that must be `NUMERIC(18,4)` (Doc 07 §2 Module 4 and
/// the health_regimens pack cost added for TASK-304A).
const MONEY_COLUMNS: &str =
    "accounts.balance transactions.amount transactions.egp_equivalent transactions.balance_amount \
budgets.monthly_limit assets.purchase_price assets.market_value_low assets.market_value_median \
assets.market_value_high asset_valuations.low asset_valuations.median asset_valuations.high \
asset_goals.target_median_price finance_recurring_schedules.amount \
health_regimens.estimated_pack_cost_egp";

fn names(manifest: &str) -> Vec<String> {
    manifest.split_whitespace().map(str::to_owned).collect()
}

async fn start_pg() -> (ContainerAsync<GenericImage>, String) {
    let container = GenericImage::new("timescale/timescaledb-ha", "pg16")
        .with_exposed_port(5432_u16.tcp())
        .with_wait_for(WaitFor::seconds(8))
        .with_env_var("POSTGRES_USER", "lifeos")
        .with_env_var("POSTGRES_PASSWORD", "lifeos")
        .with_env_var("POSTGRES_DB", "lifeos")
        .with_cmd(vec![
            "postgres",
            "-c",
            "shared_preload_libraries=timescaledb,pg_stat_statements,vector",
        ])
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(5432).await.unwrap();
    (
        container,
        format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos"),
    )
}

async fn connect(url: &str) -> PgPool {
    loop {
        match PgPoolOptions::new().max_connections(2).connect(url).await {
            Ok(pool) => break pool,
            Err(_) => tokio::time::sleep(Duration::from_millis(500)).await,
        }
    }
}

fn migrations_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations")
}

fn migration_files(suffix: &str) -> Vec<PathBuf> {
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations_dir())
        .unwrap()
        .filter_map(|entry| entry.ok().map(|entry| entry.path()))
        .filter(|path| {
            path.file_name()
                .is_some_and(|name| name.to_string_lossy().ends_with(suffix))
        })
        .collect();
    files.sort();
    files
}

/// Applies the standard SQLx migrations in order — the same SQL that
/// `sqlx migrate run` executes (verified against a live instance).
async fn apply_up_migrations(pool: &PgPool) {
    for path in migration_files(".up.sql") {
        let sql = std::fs::read_to_string(&path).unwrap();
        if let Err(error) = sqlx::raw_sql(sqlx::AssertSqlSafe(sql)).execute(pool).await {
            panic!("migration {} failed: {error}", path.display());
        }
    }
}

async fn public_tables(pool: &PgPool) -> Vec<String> {
    sqlx::query_scalar(
        "SELECT table_name::text FROM information_schema.tables \
         WHERE table_schema = 'public' AND table_type = 'BASE TABLE' \
         AND table_name <> '_sqlx_migrations' ORDER BY table_name",
    )
    .fetch_all(pool)
    .await
    .unwrap()
}

fn expected_tables() -> Vec<String> {
    let mut expected = names(TABLE_MANIFEST);
    assert_eq!(
        expected.len(),
        69,
        "Doc 07 §2 manifest (54) plus finance_recurring_schedules, finance_shortcut_events, the TASK-202 notification tables, the TASK-404 System 2 quota tables, the TASK-504A mcp_tool_approvals table, the T-API-05 ai_briefings table, the T-API-01 account_preferences/export_jobs/quick_captures tables, the T-P4-01 Google OAuth tables and the T-P2-01 coach thread tables"
    );
    expected.sort();
    expected
}

#[tokio::test]
async fn migrations_apply_clean_on_fresh_testcontainer() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let expected = expected_tables();
    assert_eq!(public_tables(&pool).await, expected);

    let extensions: Vec<String> =
        sqlx::query_scalar("SELECT extname::text FROM pg_extension ORDER BY extname")
            .fetch_all(&pool)
            .await
            .unwrap();
    for required in ["pgcrypto", "timescaledb", "vector"] {
        assert!(
            extensions.iter().any(|name| name == required),
            "{extensions:?}"
        );
    }

    let hypertables: Vec<String> = sqlx::query_scalar(
        "SELECT hypertable_name::text FROM timescaledb_information.hypertables \
         ORDER BY hypertable_name",
    )
    .fetch_all(&pool)
    .await
    .unwrap();
    assert_eq!(hypertables, ["activity_sessions", "biometric_samples"]);

    let hnsw: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'public' \
         AND indexdef ILIKE '%USING hnsw%' AND indexdef ILIKE '%vector_cosine_ops%'",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(hnsw, 7, "one HNSW cosine index per VECTOR(1024) column");

    let gin: Vec<String> = sqlx::query_scalar(
        "SELECT tablename::text FROM pg_indexes WHERE schemaname = 'public' \
         AND indexdef ILIKE '%USING gin%' ORDER BY tablename",
    )
    .fetch_all(&pool)
    .await
    .unwrap();
    assert_eq!(
        gin,
        ["knowledge_chunks", "memory_facts", "memory_facts"],
        "one GIN search index on knowledge_chunks and both tsvector GIN indexes on memory_facts"
    );

    let floats: Vec<(String, String)> = sqlx::query_as(
        "SELECT table_name::text, column_name::text FROM information_schema.columns \
         WHERE table_schema = 'public' AND table_name::text = ANY($1) \
         AND data_type IN ('real', 'double precision')",
    )
    .bind(names(FINANCE_TABLES))
    .fetch_all(&pool)
    .await
    .unwrap();
    assert!(floats.is_empty(), "FLOAT/DOUBLE on finance: {floats:?}");

    for pair in MONEY_COLUMNS.split_whitespace() {
        let (table, column) = pair.split_once('.').unwrap();
        let precision: Option<(i32, i32)> = sqlx::query_as(
            "SELECT numeric_precision::int, numeric_scale::int FROM information_schema.columns \
             WHERE table_schema = 'public' AND table_name = $1 AND column_name = $2",
        )
        .bind(table)
        .bind(column)
        .fetch_optional(&pool)
        .await
        .unwrap();
        assert_eq!(precision, Some((18, 4)), "{pair} must be NUMERIC(18,4)");
    }

    let scoped: Vec<String> = sqlx::query_scalar(
        "SELECT table_name::text FROM information_schema.columns WHERE table_schema = 'public' \
         AND column_name = 'user_id' AND is_nullable = 'NO' ORDER BY table_name",
    )
    .fetch_all(&pool)
    .await
    .unwrap();
    let scoped_expected: Vec<String> = expected
        .iter()
        .filter(|name| *name != "users")
        .cloned()
        .collect();
    assert_eq!(
        scoped, scoped_expected,
        "user_id NOT NULL everywhere but users"
    );

    let indexed: Vec<String> = sqlx::query_scalar(
        "SELECT DISTINCT tablename::text FROM pg_indexes WHERE schemaname = 'public' \
         AND indexdef LIKE '%(user_id,%' ORDER BY tablename",
    )
    .fetch_all(&pool)
    .await
    .unwrap();
    assert_eq!(
        indexed, scoped_expected,
        "leading (user_id, ...) index per table"
    );

    assert_eq!(public_table_names(&pool).await.unwrap(), expected);
}

#[tokio::test]
async fn migrations_revert_and_reapply_roundtrip() {
    let (_pg, url) = start_pg().await;

    let up_pool = connect(&url).await;
    apply_up_migrations(&up_pool).await;
    assert_eq!(public_tables(&up_pool).await, expected_tables());
    up_pool.close().await;

    // `sqlx migrate revert` runs on its own connection, so each phase gets a
    // fresh session: the extension drop leaves TimescaleDB executor hooks
    // installed in that backend, poisoning any later statement on it.
    let revert_pool = connect(&url).await;
    {
        let mut conn = revert_pool.acquire().await.unwrap();
        for path in migration_files(".down.sql").iter().rev() {
            let sql = std::fs::read_to_string(path).unwrap();
            if let Err(error) = sqlx::raw_sql(sqlx::AssertSqlSafe(sql))
                .execute(&mut *conn)
                .await
            {
                panic!("down migration {} failed: {error}", path.display());
            }
        }
    }
    revert_pool.close().await;

    let baseline_pool = connect(&url).await;
    assert_eq!(public_tables(&baseline_pool).await, Vec::<String>::new());
    baseline_pool.close().await;

    let reapply_pool = connect(&url).await;
    apply_up_migrations(&reapply_pool).await;
    assert_eq!(public_tables(&reapply_pool).await, expected_tables());
}
