//! Testcontainers integration tests for the TASK-304A regimen, log and lab
//! repositories (Doc 07 §4.5 fixtures #33–#36 on real PostgreSQL/TimescaleDB).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, time::Duration};

use chrono::{DateTime, NaiveDate, TimeZone, Utc};
use lifeos_application::health_habits::ports::{
    LabResultRepository, NewLabResult, NewRegimen, NewRegimenLog, RegimenLogRepository,
    RegimenRepository, UpdateRegimen,
};
use lifeos_domain::health_habits::{FoodRule, RegimenLogStatus, RegimenType, TimingAnchor};
use rust_decimal::Decimal;
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::lab_result_repo::PgLabResultRepository;
use super::regimen_log_repo::PgRegimenLogRepository;
use super::regimen_repo::PgRegimenRepository;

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
        match PgPoolOptions::new().max_connections(8).connect(&url).await {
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
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO users (email, password_hash_argon2id, timezone) \
         VALUES ($1, 'hash', 'UTC') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

fn at(hour: u32, minute: u32) -> DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 12, 16, hour, minute, 0)
        .single()
        .unwrap()
}

fn new_t4() -> NewRegimen {
    NewRegimen {
        name: "Levothyroxine 50mcg".to_owned(),
        regimen_type: RegimenType::PrescriptionCritical,
        active_ingredients: vec!["levothyroxine".to_owned()],
        dosage_amount: Some(Decimal::new(50, 0)),
        dosage_unit: Some("mcg".to_owned()),
        timing_anchor: Some(TimingAnchor::UponWakingFasted),
        food_rule: Some(FoodRule::EmptyStomach),
        fasted_buffer_min: Some(45),
        brand_consistency_required: true,
        pills_remaining: Some(8),
        pack_size: Some(30),
        refill_threshold_days: Some(7),
        estimated_pack_cost_egp: Some(Decimal::new(26500, 2)),
        primary_category_id: None,
        active: true,
    }
}

#[tokio::test]
async fn regimen_crud_roundtrip_and_tenancy() {
    let (_container, pool) = start_pg().await;
    let repo = PgRegimenRepository::new(pool.clone());
    let owner = insert_user(&pool, "owner@lifeos.local").await;
    let other = insert_user(&pool, "other@lifeos.local").await;

    let created = repo.create(owner, &new_t4()).await.unwrap();
    assert_eq!(created.name, "Levothyroxine 50mcg");
    assert_eq!(created.regimen_type, RegimenType::PrescriptionCritical);
    assert_eq!(created.timing_anchor, Some(TimingAnchor::UponWakingFasted));
    assert_eq!(created.food_rule, Some(FoodRule::EmptyStomach));
    assert_eq!(created.fasted_buffer_min, Some(45));
    assert_eq!(created.pills_remaining, Some(8));
    assert_eq!(
        created.estimated_pack_cost_egp,
        Some(Decimal::new(26500, 2))
    );
    assert_eq!(created.dosage_amount, Some(Decimal::new(50, 0)));

    let listed = repo.list(owner, true).await.unwrap();
    assert_eq!(listed.len(), 1);
    assert_eq!(
        repo.find(owner, created.id).await.unwrap(),
        Some(created.clone())
    );

    // Tenancy: the other user sees and mutates nothing.
    assert!(repo.list(other, false).await.unwrap().is_empty());
    assert!(repo.find(other, created.id).await.unwrap().is_none());
    assert!(!repo.deactivate(other, created.id).await.unwrap());

    let updated = repo
        .update(
            owner,
            created.id,
            &UpdateRegimen {
                name: Some("Levothyroxine 75mcg".to_owned()),
                pills_remaining: Some(Some(20)),
                timing_anchor: Some(Some(TimingAnchor::PreSuhoorFasted)),
                ..UpdateRegimen::default()
            },
        )
        .await
        .unwrap();
    assert_eq!(updated.name, "Levothyroxine 75mcg");
    assert_eq!(updated.pills_remaining, Some(20));
    assert_eq!(updated.timing_anchor, Some(TimingAnchor::PreSuhoorFasted));
    assert_eq!(updated.food_rule, Some(FoodRule::EmptyStomach));

    assert!(repo.deactivate(owner, created.id).await.unwrap());
    assert!(repo.list(owner, true).await.unwrap().is_empty());
    assert_eq!(repo.list(owner, false).await.unwrap().len(), 1);
}

#[tokio::test]
async fn regimen_log_unique_client_event_conflict_returns_persisted_false() {
    let (_container, pool) = start_pg().await;
    let regimens = PgRegimenRepository::new(pool.clone());
    let logs = PgRegimenLogRepository::new(pool.clone());
    let owner = insert_user(&pool, "logs@lifeos.local").await;
    let other = insert_user(&pool, "logs-other@lifeos.local").await;
    let regimen = regimens.create(owner, &new_t4()).await.unwrap();

    let log = NewRegimenLog {
        regimen_id: regimen.id,
        scheduled_for: at(7, 0),
        taken_at: Some(at(7, 5)),
        status: RegimenLogStatus::Taken,
        shifted_by_conflict: false,
        notes: Some("first".to_owned()),
        client_event_id: "evt-1".to_owned(),
    };
    let first = logs.insert(owner, &log).await.unwrap();
    assert!(first.persisted);
    assert_eq!(first.log.status, RegimenLogStatus::Taken);
    assert_eq!(first.log.taken_at, Some(at(7, 5)));

    let second = logs.insert(owner, &log).await.unwrap();
    assert!(!second.persisted);
    assert_eq!(second.log.id, first.log.id);
    assert_eq!(
        logs.find_by_client_event(owner, "evt-1")
            .await
            .unwrap()
            .unwrap()
            .id,
        first.log.id
    );

    // Tenancy: the other user's range query sees nothing.
    assert!(logs
        .list_for_range(other, at(0, 0), at(23, 59))
        .await
        .unwrap()
        .is_empty());
    assert!(!logs
        .has_log_in_range(other, regimen.id, at(0, 0), at(23, 59))
        .await
        .unwrap());
    assert!(logs
        .has_log_in_range(owner, regimen.id, at(0, 0), at(23, 59))
        .await
        .unwrap());

    // Ripple update stamps shifted_by_conflict.
    assert!(logs
        .update_schedule(owner, first.log.id, at(14, 30))
        .await
        .unwrap());
    let shifted = logs
        .find_by_client_event(owner, "evt-1")
        .await
        .unwrap()
        .unwrap();
    assert_eq!(shifted.scheduled_for, at(14, 30));
    assert!(shifted.shifted_by_conflict);
    assert!(!logs
        .update_schedule(other, first.log.id, at(15, 0))
        .await
        .unwrap());
}

#[tokio::test]
async fn stock_decrement_is_idempotent_under_concurrent_writers() {
    let (_container, pool) = start_pg().await;
    let regimens = PgRegimenRepository::new(pool.clone());
    let owner = insert_user(&pool, "stock@lifeos.local").await;
    let mut input = new_t4();
    input.pills_remaining = Some(2);
    input.refill_threshold_days = Some(7);
    let created = regimens.create(owner, &input).await.unwrap();

    // Three concurrent decrements against a stock of 2: advisory lock
    // serializes them; stock clamps at 0 and never goes negative.
    let (first, second, third) = tokio::join!(
        regimens.decrement_stock(owner, created.id),
        regimens.decrement_stock(owner, created.id),
        regimens.decrement_stock(owner, created.id),
    );
    assert!(first.unwrap().is_some());
    assert!(second.unwrap().is_some());
    assert!(third.unwrap().is_some());
    let stored = regimens.find(owner, created.id).await.unwrap().unwrap();
    assert_eq!(stored.pills_remaining, Some(0));

    let outcome = regimens
        .decrement_stock(owner, created.id)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(outcome.pills_remaining, Some(0));
    assert_eq!(outcome.refill_threshold_days, 7);
    assert!(outcome.refill_due);

    let restocked = regimens
        .restock(owner, created.id, 30)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(restocked.pills_remaining, Some(30));
    assert!(regimens
        .restock(owner, Uuid::new_v4(), 5)
        .await
        .unwrap()
        .is_none());
}

#[tokio::test]
async fn lab_results_persist_filter_and_stay_tenanted() {
    let (_container, pool) = start_pg().await;
    let labs = PgLabResultRepository::new(pool.clone());
    let owner = insert_user(&pool, "labs@lifeos.local").await;
    let other = insert_user(&pool, "labs-other@lifeos.local").await;

    let created = labs
        .create(
            owner,
            &NewLabResult {
                panel_name: Some("Thyroid Panel".to_owned()),
                biomarker_key: "tsh".to_owned(),
                value: Some(Decimal::new(25, 1)),
                unit: Some("mIU/L".to_owned()),
                ref_low: Some(Decimal::new(4, 1)),
                ref_high: Some(Decimal::new(40, 1)),
                tested_at: Some(at(8, 0)),
                next_due_date: Some(NaiveDate::from_ymd_opt(2027, 3, 1).unwrap()),
                notes: Some("fasting".to_owned()),
            },
        )
        .await
        .unwrap();
    assert_eq!(created.biomarker_key, "tsh");
    assert_eq!(created.value, Some(Decimal::new(25, 1)));
    assert_eq!(created.ref_low, Some(Decimal::new(4, 1)));
    assert_eq!(
        created.next_due_date,
        Some(NaiveDate::from_ymd_opt(2027, 3, 1).unwrap())
    );

    assert_eq!(labs.list(owner, None, None).await.unwrap().len(), 1);
    assert_eq!(labs.list(owner, Some("tsh"), None).await.unwrap().len(), 1);
    assert!(labs
        .list(owner, Some("ferritin"), None)
        .await
        .unwrap()
        .is_empty());
    assert!(labs.list(other, None, None).await.unwrap().is_empty());
}
