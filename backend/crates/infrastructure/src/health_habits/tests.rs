//! Testcontainers integration tests for the readiness adapters (TASK-302).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    path::PathBuf,
    sync::{Arc, Mutex},
    time::Duration,
};

use async_trait::async_trait;
use chrono::{DateTime, Duration as ChronoDuration, NaiveDate, TimeZone, Utc};
use lifeos_application::health_habits::ports::{
    DailyReadinessRepository, HealthEvent, HealthEventPublisher, NewDailyReadiness,
    ReadinessWindowPort, RegimenCompliancePort,
};
use lifeos_application::health_habits::ReadinessService;
use lifeos_domain::health_habits::{AnomalySeverity, AnomalyTrigger};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::readiness_repo::PgDailyReadinessRepository;
use super::readiness_window_repo::{PgReadinessWindowRepository, PgRegimenComplianceRepository};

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
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO users (email, password_hash_argon2id, timezone) \
         VALUES ($1, 'hash', 'UTC') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

fn as_of() -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 12, 15).unwrap()
}

fn day(offset: i64) -> NaiveDate {
    as_of() - ChronoDuration::days(offset)
}

fn at_10(date: NaiveDate) -> DateTime<Utc> {
    Utc.from_utc_datetime(&date.and_hms_opt(10, 0, 0).unwrap())
}

async fn insert_sample(
    pool: &PgPool,
    user_id: Uuid,
    date: NaiveDate,
    metric_type: &str,
    value: f64,
) {
    sqlx::query(
        "INSERT INTO biometric_samples \
         (user_id, recorded_at, metric_type, value, unit, client_event_id) \
         VALUES ($1, $2, $3, $4, 'u', $5)",
    )
    .bind(user_id)
    .bind(at_10(date))
    .bind(metric_type)
    .bind(value)
    .bind(Uuid::new_v4().to_string())
    .execute(pool)
    .await
    .unwrap();
}

/// Seeds a night with the given restorative and deep/REM hours.
async fn seed_night(
    pool: &PgPool,
    user_id: Uuid,
    date: NaiveDate,
    restorative_hours: f64,
    deep_rem_hours: f64,
) {
    let deep = deep_rem_hours / 2.0;
    let rem = deep_rem_hours / 2.0;
    let core = (restorative_hours - deep_rem_hours).max(0.0);
    insert_sample(pool, user_id, date, "sleep_stage_core", core).await;
    insert_sample(pool, user_id, date, "sleep_stage_deep", deep).await;
    insert_sample(pool, user_id, date, "sleep_stage_rem", rem).await;
}

#[derive(Clone, Default)]
struct RecordingPublisher {
    events: Arc<Mutex<Vec<(Uuid, HealthEvent)>>>,
}

#[async_trait]
impl HealthEventPublisher for RecordingPublisher {
    async fn publish(&self, user_id: Uuid, event: HealthEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

#[tokio::test]
async fn daily_readiness_repo_find_upsert_roundtrip() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "readiness-repo@example.com").await;
    let other = insert_user(&pool, "readiness-other@example.com").await;
    let repo = PgDailyReadinessRepository::new(pool.clone());

    let record = NewDailyReadiness {
        date: as_of(),
        score: 93,
        is_calibrating: true,
        subjective_score: 4,
        breakdown: r#"{"mode":"calibrating"}"#.to_owned(),
    };
    repo.save(user, &record).await.unwrap();
    let stored = repo.find(user, as_of()).await.unwrap().unwrap();
    assert_eq!(stored.score, Some(93));
    assert!(stored.is_calibrating);
    assert_eq!(stored.subjective_score, Some(4));
    assert_eq!(
        stored.breakdown.as_deref(),
        Some(r#"{"mode": "calibrating"}"#)
    );

    let updated = NewDailyReadiness {
        score: 61,
        is_calibrating: false,
        subjective_score: 2,
        ..record.clone()
    };
    repo.save(user, &updated).await.unwrap();
    let stored = repo.find(user, as_of()).await.unwrap().unwrap();
    assert_eq!(stored.score, Some(61));
    assert!(!stored.is_calibrating);
    let count: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM daily_readiness WHERE user_id = $1::uuid AND date = $2",
    )
    .bind(user)
    .bind(as_of())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(count, 1);

    // Tenancy: another user never sees the row.
    assert!(repo.find(other, as_of()).await.unwrap().is_none());
}

#[tokio::test]
async fn readiness_window_repo_returns_only_tenant_samples() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "window-a@example.com").await;
    let other = insert_user(&pool, "window-b@example.com").await;

    for offset in 0..=6 {
        let date = day(offset);
        seed_night(&pool, user, date, 6.5, 2.5).await;
        insert_sample(&pool, user, date, "hrv_rmssd", 50.0).await;
        insert_sample(&pool, user, date, "resting_heart_rate", 60.0).await;
        // Other tenant's distinctive values must never leak.
        seed_night(&pool, other, date, 2.0, 0.5).await;
        insert_sample(&pool, other, date, "hrv_rmssd", 99.0).await;
        insert_sample(&pool, other, date, "resting_heart_rate", 90.0).await;
    }

    let repo = PgReadinessWindowRepository::new(pool.clone());
    let window = repo.load_window(user, as_of()).await.unwrap();
    assert_eq!(window.nights.len(), 7);
    assert!(window
        .nights
        .iter()
        .all(|night| night.restorative_minutes == 390));
    assert!(window
        .nights
        .iter()
        .all(|night| night.deep_rem_minutes == 150));
    assert!(window
        .nights
        .iter()
        .all(|night| night.onset_minute == Some(600)));
    assert_eq!(window.hrv.len(), 7);
    assert!(window
        .hrv
        .iter()
        .all(|entry| (entry.rmssd_ms - 50.0).abs() < 1e-9));
    assert_eq!(window.rhr.len(), 7);
    assert!(window
        .rhr
        .iter()
        .all(|entry| (entry.bpm - 60.0).abs() < 1e-9));
}

#[tokio::test]
async fn regimen_compliance_port_returns_only_missed_critical() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "regimen-a@example.com").await;
    let other = insert_user(&pool, "regimen-b@example.com").await;

    let critical_active: Uuid = sqlx::query_scalar(
        "INSERT INTO health_regimens (user_id, name, regimen_type, active) \
         VALUES ($1, 'Levothyroxine', 'prescription_critical', TRUE) RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    let critical_inactive: Uuid = sqlx::query_scalar(
        "INSERT INTO health_regimens (user_id, name, regimen_type, active) \
         VALUES ($1, 'Old Rx', 'prescription_critical', FALSE) RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    let supplement: Uuid = sqlx::query_scalar(
        "INSERT INTO health_regimens (user_id, name, regimen_type, active) \
         VALUES ($1, 'Magnesium', 'daily_supplement', TRUE) RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    let other_critical: Uuid = sqlx::query_scalar(
        "INSERT INTO health_regimens (user_id, name, regimen_type, active) \
         VALUES ($1, 'Other Rx', 'prescription_critical', TRUE) RETURNING id",
    )
    .bind(other)
    .fetch_one(&pool)
    .await
    .unwrap();

    let log = |user_id: Uuid, regimen_id: Uuid, status: &'static str| {
        let pool = pool.clone();
        async move {
            sqlx::query(
                "INSERT INTO regimen_logs \
                 (user_id, regimen_id, scheduled_for, status, client_event_id) \
                 VALUES ($1, $2, $3, $4, $5)",
            )
            .bind(user_id)
            .bind(regimen_id)
            .bind(at_10(as_of()))
            .bind(status)
            .bind(Uuid::new_v4().to_string())
            .execute(&pool)
            .await
            .unwrap();
        }
    };
    log(user, critical_active, "missed").await;
    log(user, critical_inactive, "missed").await;
    log(user, supplement, "missed").await;
    log(user, critical_active, "taken").await;
    log(other, other_critical, "missed").await;

    let repo = PgRegimenComplianceRepository::new(pool.clone());
    let misses = repo.missed_critical_regimens(user, as_of()).await.unwrap();
    assert_eq!(misses.len(), 1);
    assert_eq!(misses[0].regimen_id, critical_active);
    assert_eq!(misses[0].name, "Levothyroxine");
    let yesterday_misses = repo.missed_critical_regimens(user, day(1)).await.unwrap();
    assert!(matches!(yesterday_misses.as_slice(), []));
}

#[tokio::test]
async fn readiness_engine_against_real_pg_end_to_end() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "readiness-e2e@example.com").await;

    // Seven days of full-mode biometric history ending at as_of (AC2 shape):
    // two consecutive short nights (<5h) and today's RHR +12 bpm.
    for offset in 0..=6 {
        let date = day(offset);
        let short_night = offset <= 1;
        let (restorative, deep_rem) = if short_night { (3.0, 0.5) } else { (7.5, 2.5) };
        seed_night(&pool, user, date, restorative, deep_rem).await;
        insert_sample(&pool, user, date, "hrv_rmssd", 50.0).await;
        let rhr = if offset == 0 { 72.0 } else { 60.0 };
        insert_sample(&pool, user, date, "resting_heart_rate", rhr).await;
    }
    let missed_regimen: Uuid = sqlx::query_scalar(
        "INSERT INTO health_regimens (user_id, name, regimen_type, active) \
         VALUES ($1, 'Warfarin', 'prescription_critical', TRUE) RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO regimen_logs \
         (user_id, regimen_id, scheduled_for, status, client_event_id) \
         VALUES ($1, $2, $3, 'missed', $4)",
    )
    .bind(user)
    .bind(missed_regimen)
    .bind(at_10(as_of()))
    .bind(Uuid::new_v4().to_string())
    .execute(&pool)
    .await
    .unwrap();

    let publisher = RecordingPublisher::default();
    let service = ReadinessService::new(
        Arc::new(PgReadinessWindowRepository::new(pool.clone())),
        Arc::new(PgRegimenComplianceRepository::new(pool.clone())),
        Arc::new(PgDailyReadinessRepository::new(pool.clone())),
        Arc::new(publisher.clone()),
    );

    let outcome = service
        .compute_readiness(user, as_of(), 4, None)
        .await
        .unwrap();
    assert!(!outcome.is_calibrating);
    assert!(outcome.score >= 55, "score was {}", outcome.score);
    assert_eq!(outcome.highlight_scale_to_minutes, Some(45));
    assert!(outcome.anomalies.iter().any(|trigger| matches!(
        trigger,
        AnomalyTrigger::SleepDeprivation {
            consecutive_nights: 2
        }
    )));
    assert!(outcome
        .anomalies
        .iter()
        .any(|trigger| matches!(trigger, AnomalyTrigger::RhrSpike { .. })));
    assert!(outcome.anomalies.iter().any(|trigger| matches!(
        trigger,
        AnomalyTrigger::MissedCriticalRegimen { regimen_id } if *regimen_id == missed_regimen
    )));
    assert_eq!(outcome.severity, Some(AnomalySeverity::Severe));

    let stored = PgDailyReadinessRepository::new(pool.clone())
        .find(user, as_of())
        .await
        .unwrap()
        .unwrap();
    assert_eq!(stored.score, Some(i16::from(outcome.score)));
    assert!(!stored.is_calibrating);

    let events = publisher.events.lock().unwrap().clone();
    assert_eq!(events.len(), 2);
    assert!(matches!(
        &events[0].1,
        HealthEvent::ReadinessComputed {
            highlight_scale_to_minutes: Some(45),
            is_calibrating: false,
            ..
        }
    ));
    assert!(matches!(
        &events[1].1,
        HealthEvent::BiometricAnomaly {
            severity: AnomalySeverity::Severe,
            ..
        }
    ));
}
