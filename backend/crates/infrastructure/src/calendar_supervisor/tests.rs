//! Testcontainers integration tests for the Calendar Supervisor adapters
//! (TASK-501): tenanted proposal repository, transitions, focus-curve
//! aggregation, rules reader and identity profile source.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, time::Duration};

use chrono::{DateTime, NaiveDate, TimeZone, Utc};
use lifeos_application::calendar_supervisor::{
    FocusCurveSource, NewSupervisorProposal, SupervisorProfilePort, SupervisorProposalRepository,
    SupervisorRulesPort,
};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::focus_curve_repo::PgFocusCurveSource;
use super::proposal_repo::PgSupervisorProposalRepository;
use super::rules_repo::PgSupervisorRulesRepository;
use crate::identity::PgIdentityStore;

fn migrations_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations")
}

async fn start_pg() -> (ContainerAsync<GenericImage>, PgPool) {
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
    let url = format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos");
    let pool = loop {
        match PgPoolOptions::new().max_connections(5).connect(&url).await {
            Ok(pool) => break pool,
            Err(_) => tokio::time::sleep(Duration::from_millis(300)).await,
        }
    };
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations_dir())
        .unwrap()
        .filter_map(|entry| entry.ok().map(|entry| entry.path()))
        .filter(|path| path.to_string_lossy().ends_with(".up.sql"))
        .collect();
    files.sort();
    for path in files {
        let sql = std::fs::read_to_string(&path).unwrap();
        sqlx::raw_sql(sqlx::AssertSqlSafe(sql))
            .execute(&pool)
            .await
            .unwrap();
    }
    (container, pool)
}

async fn insert_user(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO users (email, password_hash_argon2id, timezone) \
         VALUES ($1, 'hash', 'UTC') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

fn at(hour: u32) -> DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 12, 15, hour, 0, 0).unwrap()
}

fn draft(title: &str, start: DateTime<Utc>, end: DateTime<Utc>) -> NewSupervisorProposal {
    NewSupervisorProposal {
        id: Uuid::new_v4(),
        source_module: "time_focus".to_owned(),
        title: title.to_owned(),
        cognitive_profile: "deep_creative".to_owned(),
        proposed_start: start,
        proposed_end: end,
        rationale: "scorer rationale".to_owned(),
        status: "pending".to_owned(),
        source_title: None,
        candidates: Vec::new(),
        conflict: None,
    }
}

#[tokio::test]
async fn proposal_repo_is_user_scoped_and_transitions_are_conditional() {
    let (_pg, pool) = start_pg().await;
    let user_a = insert_user(&pool, "a@example.com").await;
    let user_b = insert_user(&pool, "b@example.com").await;
    let repo = PgSupervisorProposalRepository::new(pool.clone());

    let created = repo
        .create(user_a, &draft("Deep work", at(8), at(9)))
        .await
        .unwrap();
    assert_eq!(created.status, "pending");
    assert_eq!(created.cognitive_profile.as_deref(), Some("deep_creative"));
    let second = repo
        .create(user_a, &draft("Errand", at(14), at(15)))
        .await
        .unwrap();

    // Tenancy: user B cannot read, list or transition user A's rows.
    assert!(repo.find(user_b, created.id).await.unwrap().is_none());
    assert!(repo.list_by_status(user_b, None).await.unwrap().is_empty());
    assert!(!repo
        .transition_status(user_b, created.id, "pending", "approved")
        .await
        .unwrap());

    // User A sees both rows in start order and can filter by status.
    let all = repo.list_by_status(user_a, None).await.unwrap();
    assert_eq!(all.len(), 2);
    assert_eq!(all[0].id, created.id);
    assert_eq!(all[1].id, second.id);
    assert_eq!(
        repo.list_by_status(user_a, Some("pending"))
            .await
            .unwrap()
            .len(),
        2
    );
    assert!(repo
        .list_by_status(user_a, Some("approved"))
        .await
        .unwrap()
        .is_empty());

    // Conditional transition: pending → approved succeeds exactly once.
    assert!(repo
        .transition_status(user_a, created.id, "pending", "approved")
        .await
        .unwrap());
    assert!(!repo
        .transition_status(user_a, created.id, "pending", "approved")
        .await
        .unwrap());
    assert!(!repo
        .transition_status(user_a, created.id, "pending", "dismissed")
        .await
        .unwrap());
    let reloaded = repo.find(user_a, created.id).await.unwrap().unwrap();
    assert_eq!(reloaded.status, "approved");
}

#[tokio::test]
async fn focus_curve_source_aggregates_weighted_local_hours_and_days() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "focus@example.com").await;
    let other = insert_user(&pool, "other@example.com").await;
    let source = PgFocusCurveSource::new(pool.clone());

    // 10:00 UTC = 12:00 local Cairo; 18:00 UTC = 20:00 local.
    async fn insert(
        pool: &PgPool,
        user_id: Uuid,
        started: DateTime<Utc>,
        secs: i32,
        class: &str,
        key: &str,
    ) {
        sqlx::query(
            "INSERT INTO activity_sessions \
             (user_id, started_at, duration_sec, focus_class, client_event_id) \
             VALUES ($1, $2, $3, $4, $5)",
        )
        .bind(user_id)
        .bind(started)
        .bind(secs)
        .bind(class)
        .bind(key)
        .execute(pool)
        .await
        .unwrap();
    }
    insert(&pool, user, at(10), 600, "deep_work", "e1").await;
    insert(&pool, user, at(10), 600, "drift", "e2").await;
    insert(&pool, user, at(18), 600, "work_maintenance", "e3").await;
    insert(&pool, user, at(6), 600, "other", "e4").await;
    // Another user's sessions must never leak into this histogram.
    insert(&pool, other, at(10), 3600, "deep_work", "o1").await;

    let data = source
        .load(user, NaiveDate::from_ymd_opt(2026, 12, 15).unwrap(), 7_200)
        .await
        .unwrap();
    // 12:00 local: 600s deep_work (10 min) + drift (0).
    assert_eq!(data.weighted_minutes_by_hour[12], 10);
    // 20:00 local: 600s work_maintenance × 0.5 = 5 min.
    assert_eq!(data.weighted_minutes_by_hour[20], 5);
    // 08:00 local: unclassified "other" weighs 0.
    assert_eq!(data.weighted_minutes_by_hour[8], 0);
    assert_eq!(data.days_observed, 1);
}

#[tokio::test]
async fn rules_repo_reads_prayer_location_and_auto_rules_per_user() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "rules@example.com").await;
    let other = insert_user(&pool, "rules-other@example.com").await;
    let repo = PgSupervisorRulesRepository::new(pool.clone());

    assert!(repo.prayer_location(user).await.unwrap().is_none());
    assert!(repo.auto_rules(user).await.unwrap().is_empty());

    sqlx::query(
        "INSERT INTO calendar_auto_rules \
         (user_id, rule_type, enabled, buffer_minutes, latitude, longitude, utc_offset_seconds) \
         VALUES ($1, 'prayer_auto_pause', TRUE, 12, 30.0444, 31.2357, 7200), \
                ($1, 'highlight_lock', TRUE, 10, NULL, NULL, NULL), \
                ($1, 'wind_down', FALSE, 30, NULL, NULL, NULL)",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO calendar_auto_rules (user_id, rule_type, enabled, buffer_minutes) \
         VALUES ($1, 'highlight_lock', TRUE, 10)",
    )
    .bind(other)
    .execute(&pool)
    .await
    .unwrap();

    let location = repo.prayer_location(user).await.unwrap().unwrap();
    assert!((location.latitude - 30.0444).abs() < 1e-9);
    assert_eq!(location.utc_offset_seconds, 7_200);
    assert_eq!(location.buffer_minutes, 12);
    assert!(repo.prayer_location(other).await.unwrap().is_none());

    let rules = repo.auto_rules(user).await.unwrap();
    assert_eq!(rules.len(), 3);
    assert!(rules
        .iter()
        .any(|rule| rule.rule_type == "highlight_lock" && rule.enabled));
    assert!(rules
        .iter()
        .any(|rule| rule.rule_type == "wind_down" && !rule.enabled));
    assert_eq!(repo.auto_rules(other).await.unwrap().len(), 1);
}

#[tokio::test]
async fn identity_store_exposes_chronotype_and_pillar_floors_to_the_supervisor() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "profile@example.com").await;
    let store = PgIdentityStore::new(pool.clone());
    sqlx::query(
        "INSERT INTO identity_profiles (user_id, vision_3yr, identity_statements, chronotype_preset) \
         VALUES ($1, '{}'::jsonb, ARRAY[]::text[], 'mid_morning')",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO life_pillars (user_id, pillar_key, weekly_floor_target, current_floor_status) \
         VALUES ($1, 'health', '{\"weekly_hours\":7}'::jsonb, 'amber')",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();

    let profile = SupervisorProfilePort::load(&store, user).await.unwrap();
    assert_eq!(profile.chronotype_preset.as_deref(), Some("mid_morning"));
    assert_eq!(profile.pillar_floors.len(), 1);
    assert_eq!(profile.pillar_floors[0].1.as_deref(), Some("amber"));
}
