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
    DailyReadinessRepository, HabitLogRepository, HabitRepository, HabitRoutingPlan, HealthEvent,
    HealthEventPublisher, NewDailyReadiness, NewHabit, NewHabitLog, ReadinessWindowPort,
    RegimenCompliancePort, UserHabitState,
};
use lifeos_application::health_habits::{HabitService, NewHabitInput, ReadinessService};
use lifeos_domain::health_habits::{
    AnomalySeverity, AnomalyTrigger, HabitLogStatus, HabitStage, RoutingDecision, UnlockCriteria,
};
use rust_decimal::Decimal;
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::habit_log_repo::PgHabitLogRepository;
use super::habit_repo::PgHabitRepository;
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
        sleep_hours: Some(6.5),
        computed_at: chrono::Utc::now(),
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

// ---------------------------------------------------------------------------
// TASK-303A — Gradual Habit Engine adapters (Testcontainers MySQL-free PG)
// ---------------------------------------------------------------------------

async fn insert_pillar(pool: &PgPool, user_id: Uuid, key: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1, $2) RETURNING id",
    )
    .bind(user_id)
    .bind(key)
    .fetch_one(pool)
    .await
    .unwrap()
}

fn staged_decider(stage: HabitStage) -> impl Fn(&UserHabitState) -> HabitRoutingPlan {
    move |_state: &UserHabitState| HabitRoutingPlan {
        decision: if stage == HabitStage::Incubator {
            RoutingDecision::RouteToIncubator(UnlockCriteria {
                active_building: 2,
                stability_threshold_pct: 80,
                criteria: "test".to_owned(),
            })
        } else {
            RoutingDecision::ActivateSeed
        },
        momentum_score: Decimal::ZERO,
    }
}

fn new_habit(pillar: Uuid, title: &str) -> NewHabit {
    NewHabit {
        pillar_id: pillar,
        primary_category_id: None,
        title: title.to_owned(),
        anchor_event: "after Fajr".to_owned(),
        seed_action: "read 1 page".to_owned(),
        target_action: "read 20 pages".to_owned(),
    }
}

fn habit_input(pillar: Uuid, title: &str) -> NewHabitInput {
    NewHabitInput {
        pillar_id: pillar,
        primary_category_id: None,
        title: title.to_owned(),
        anchor_event: "after Fajr".to_owned(),
        seed_action: "read 1 page".to_owned(),
        target_action: "read 20 pages".to_owned(),
    }
}

fn habit_log_row(habit: Uuid, date: NaiveDate, status: HabitLogStatus, key: &str) -> NewHabitLog {
    NewHabitLog {
        habit_id: habit,
        date,
        status,
        client_event_id: key.to_owned(),
    }
}

#[tokio::test]
async fn habit_repo_insert_find_roundtrip_and_cross_tenant_isolation() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-repo@example.com").await;
    let other = insert_user(&pool, "habit-other@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let other_pillar = insert_pillar(&pool, other, "health_energy").await;
    let repo = PgHabitRepository::new(pool.clone());

    let (created, plan) = repo
        .create_routed(
            user,
            &new_habit(pillar, "Read 1 page"),
            day(400),
            &staged_decider(HabitStage::Seed),
        )
        .await
        .unwrap();
    assert_eq!(plan.decision, RoutingDecision::ActivateSeed);
    assert_eq!(created.stage, HabitStage::Seed);
    assert_eq!(created.title, "Read 1 page");
    assert_eq!(created.anchor_event.as_deref(), Some("after Fajr"));

    let found = repo.find(user, created.id).await.unwrap().unwrap();
    assert_eq!(found.id, created.id);
    assert_eq!(found.created_on, Utc::now().date_naive());
    assert!(repo.find(other, created.id).await.unwrap().is_none());
    assert_eq!(repo.list(user).await.unwrap().len(), 1);
    assert_eq!(repo.list(other).await.unwrap().len(), 0);

    let (other_habit, other_plan) = repo
        .create_routed(
            other,
            &new_habit(other_pillar, "Walk"),
            day(400),
            &staged_decider(HabitStage::Incubator),
        )
        .await
        .unwrap();
    assert!(matches!(
        other_plan.decision,
        RoutingDecision::RouteToIncubator(_)
    ));
    assert_eq!(other_habit.stage, HabitStage::Incubator);
    assert!(repo
        .update_projection(other, created.id, HabitStage::Sprout, Decimal::from(50))
        .await
        .is_err());
}

#[tokio::test]
async fn habit_stage_and_decimal_momentum_roundtrip() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-decimal@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let repo = PgHabitRepository::new(pool.clone());
    let (created, _plan) = repo
        .create_routed(
            user,
            &new_habit(pillar, "Squats"),
            day(400),
            &staged_decider(HabitStage::Seed),
        )
        .await
        .unwrap();
    let momentum = Decimal::new(8173, 2);
    repo.update_projection(user, created.id, HabitStage::Sprout, momentum)
        .await
        .unwrap();
    let stored = repo.find(user, created.id).await.unwrap().unwrap();
    assert_eq!(stored.stage, HabitStage::Sprout);
    assert_eq!(stored.momentum_score, momentum);
    // The stage column round-trips every lifecycle value.
    for stage in HabitStage::ALL {
        repo.update_projection(user, created.id, stage, momentum)
            .await
            .unwrap();
        assert_eq!(
            repo.find(user, created.id).await.unwrap().unwrap().stage,
            stage
        );
    }
}

#[tokio::test]
async fn habit_log_history_returns_latest_log_per_date_and_tenant_only() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-logs@example.com").await;
    let other = insert_user(&pool, "habit-logs-other@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let other_pillar = insert_pillar(&pool, other, "health_energy").await;
    let repo = PgHabitRepository::new(pool.clone());
    let logs = PgHabitLogRepository::new(pool.clone());
    let (habit, _plan) = repo
        .create_routed(
            user,
            &new_habit(pillar, "Read"),
            day(400),
            &staged_decider(HabitStage::Seed),
        )
        .await
        .unwrap();
    let (other_habit, _other_plan) = repo
        .create_routed(
            other,
            &new_habit(other_pillar, "Other"),
            day(400),
            &staged_decider(HabitStage::Seed),
        )
        .await
        .unwrap();

    let d1 = day(2);
    let d2 = day(1);
    logs.insert(
        user,
        &habit_log_row(habit.id, d1, HabitLogStatus::Skipped, "k-1"),
    )
    .await
    .unwrap();
    // Backdate the first row so the replacement unambiguously wins.
    sqlx::query("UPDATE habit_logs SET created_at = created_at - interval '5 minutes' WHERE client_event_id = 'k-1'")
        .execute(&pool)
        .await
        .unwrap();
    logs.insert(
        user,
        &habit_log_row(habit.id, d1, HabitLogStatus::Done, "k-2"),
    )
    .await
    .unwrap();
    logs.insert(
        user,
        &habit_log_row(habit.id, d2, HabitLogStatus::Grace, "k-3"),
    )
    .await
    .unwrap();
    logs.insert(
        other,
        &habit_log_row(other_habit.id, d1, HabitLogStatus::Done, "k-4"),
    )
    .await
    .unwrap();

    let history = logs.histories(user, &[habit.id], day(400)).await.unwrap();
    assert_eq!(
        history,
        vec![
            (habit.id, d1, HabitLogStatus::Done),
            (habit.id, d2, HabitLogStatus::Grace)
        ]
    );
    assert_eq!(
        logs.histories(other, &[other_habit.id], day(400))
            .await
            .unwrap()
            .len(),
        1
    );
    assert_eq!(
        logs.histories(other, &[habit.id], day(400)).await.unwrap(),
        Vec::new()
    );
    assert_eq!(
        logs.histories(user, &[other_habit.id], day(400))
            .await
            .unwrap(),
        Vec::new()
    );
    assert_eq!(
        logs.histories(user, &[], day(400)).await.unwrap(),
        Vec::new()
    );
}

#[tokio::test]
async fn habit_log_duplicate_client_event_id_persists_once() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-dedupe@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let repo = PgHabitRepository::new(pool.clone());
    let logs = PgHabitLogRepository::new(pool.clone());
    let (habit, _plan) = repo
        .create_routed(
            user,
            &new_habit(pillar, "Read"),
            day(400),
            &staged_decider(HabitStage::Seed),
        )
        .await
        .unwrap();
    let first = logs
        .insert(
            user,
            &habit_log_row(habit.id, day(0), HabitLogStatus::Done, "same-key"),
        )
        .await
        .unwrap();
    assert!(first.persisted);
    let replay = logs
        .insert(
            user,
            &habit_log_row(habit.id, day(0), HabitLogStatus::Grace, "same-key"),
        )
        .await
        .unwrap();
    assert!(!replay.persisted);
    let count: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM habit_logs WHERE user_id = $1")
        .bind(user)
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(count, 1);
}

/// AC1 against real PG: two building habits at ~65% replayed stability route
/// the third to the incubator; returns the first habit's id.
async fn assert_capacity_cap_against_pg(
    service: &HabitService,
    habit_repo: &PgHabitRepository,
    pool: &PgPool,
    user: Uuid,
    pillar: Uuid,
) -> Uuid {
    let today = Utc::now().date_naive();
    let first = service
        .create_habit(user, habit_input(pillar, "Read 1 page"), today)
        .await
        .unwrap();
    let second = service
        .create_habit(user, habit_input(pillar, "Walk 2 minutes"), today)
        .await
        .unwrap();
    assert_eq!(first.stage, HabitStage::Seed);
    assert_eq!(second.stage, HabitStage::Seed);
    // Backdate both habits and log 5 real done days -> momentum 62.93% (~65%).
    for habit_id in [first.habit.id, second.habit.id] {
        sqlx::query(
            "UPDATE habits SET created_at = created_at - interval '8 days' \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(user)
        .bind(habit_id)
        .execute(pool)
        .await
        .unwrap();
        for offset in [7_i64, 6, 5, 4, 3] {
            service
                .log_habit(
                    user,
                    habit_id,
                    habit_log_row(
                        habit_id,
                        today - ChronoDuration::days(offset),
                        HabitLogStatus::Done,
                        &format!("ac1-{habit_id}-{offset}"),
                    ),
                    today,
                )
                .await
                .unwrap();
        }
    }
    let listed = service
        .list_habits(user, today - ChronoDuration::days(3), today)
        .await
        .unwrap();
    for id in [first.habit.id, second.habit.id] {
        let momentum = listed
            .iter()
            .find(|snapshot| snapshot.habit.id == id)
            .map(|snapshot| snapshot.momentum_score)
            .unwrap();
        assert!(
            momentum > Decimal::from(60) && momentum < Decimal::from(70),
            "replayed stability ~65%, got {momentum}"
        );
    }
    let third = service
        .create_habit(user, habit_input(pillar, "Meditate"), today)
        .await
        .unwrap();
    assert_eq!(third.stage, HabitStage::Incubator);
    let unlock = third.unlock_criteria.clone().unwrap();
    assert_eq!(unlock.active_building, 2);
    assert!(unlock.criteria.contains("80%"));
    let stored_third = habit_repo
        .find(user, third.habit.id)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(stored_third.stage, HabitStage::Incubator);
    first.habit.id
}

#[tokio::test]
async fn habit_engine_against_real_pg_end_to_end() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-e2e@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let habit_repo = Arc::new(PgHabitRepository::new(pool.clone()));
    let log_repo = Arc::new(PgHabitLogRepository::new(pool.clone()));
    let publisher = RecordingPublisher::default();
    let service = HabitService::new(
        habit_repo.clone(),
        log_repo.clone(),
        Arc::new(publisher.clone()),
    );
    let today = Utc::now().date_naive();

    let habit_id = assert_capacity_cap_against_pg(&service, &habit_repo, &pool, user, pillar).await;

    // AC2 against real PG: two consecutive misses emit once and persist score.
    for (offset, status, key) in [(2_i64, HabitLogStatus::Skipped, "e2e-miss-2")] {
        service
            .log_habit(
                user,
                habit_id,
                habit_log_row(habit_id, today - ChronoDuration::days(offset), status, key),
                today,
            )
            .await
            .unwrap();
    }
    assert_eq!(publisher.events.lock().unwrap().len(), 0);

    let second_miss = service
        .log_habit(
            user,
            habit_id,
            habit_log_row(
                habit_id,
                today - ChronoDuration::days(1),
                HabitLogStatus::Skipped,
                "e2e-miss-1",
            ),
            today,
        )
        .await
        .unwrap();
    assert_eq!(second_miss.snapshot.consecutive_misses, 2);
    let stored = habit_repo.find(user, habit_id).await.unwrap().unwrap();
    assert_eq!(stored.momentum_score, second_miss.snapshot.momentum_score);
    assert!(stored.momentum_score > Decimal::ZERO);
    let events = publisher.events.lock().unwrap().clone();
    assert_eq!(events.len(), 1);
    assert_eq!(events[0].0, user);
    match &events[0].1 {
        HealthEvent::HabitMissedConsecutive {
            habit_id: emitted_id,
            consecutive_days,
            date,
            ..
        } => {
            assert_eq!(*emitted_id, habit_id);
            assert_eq!(*consecutive_days, 2);
            assert_eq!(*date, today - ChronoDuration::days(1));
        }
        other => panic!("unexpected event: {other:?}"),
    }
    // Third consecutive miss does not re-emit.
    service
        .log_habit(
            user,
            habit_id,
            habit_log_row(habit_id, today, HabitLogStatus::Skipped, "e2e-miss-0"),
            today,
        )
        .await
        .unwrap();
    assert_eq!(publisher.events.lock().unwrap().len(), 1);
}

#[tokio::test]
async fn pillar_and_category_ownership_is_tenant_scoped() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-own-a@example.com").await;
    let other = insert_user(&pool, "habit-own-b@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let other_pillar = insert_pillar(&pool, other, "health_energy").await;
    let category = sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO life_categories (user_id, pillar_id, name, slug) \
         VALUES ($1, $2, 'Health', 'health') RETURNING id",
    )
    .bind(user)
    .bind(pillar)
    .fetch_one(&pool)
    .await
    .unwrap();
    let repo = PgHabitRepository::new(pool.clone());

    assert!(repo.pillar_owned(user, pillar).await.unwrap());
    assert!(!repo.pillar_owned(other, pillar).await.unwrap());
    assert!(repo.pillar_owned(other, other_pillar).await.unwrap());
    assert!(repo.category_owned(user, category).await.unwrap());
    assert!(!repo.category_owned(other, category).await.unwrap());
    assert!(!repo.pillar_owned(user, Uuid::new_v4()).await.unwrap());
    assert!(!repo.category_owned(user, Uuid::new_v4()).await.unwrap());
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn concurrent_creates_never_exceed_capacity_cap() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-race@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let habit_repo = Arc::new(PgHabitRepository::new(pool.clone()));
    let log_repo = Arc::new(PgHabitLogRepository::new(pool.clone()));
    let publisher = RecordingPublisher::default();
    let service = Arc::new(HabitService::new(
        habit_repo.clone(),
        log_repo,
        Arc::new(publisher),
    ));
    let today = Utc::now().date_naive();
    let first = service
        .create_habit(user, habit_input(pillar, "Existing seed"), today)
        .await
        .unwrap();
    assert_eq!(first.stage, HabitStage::Seed);

    let mut handles = Vec::new();
    for index in 0..4 {
        let service = Arc::clone(&service);
        handles.push(tokio::spawn(async move {
            service
                .create_habit(user, habit_input(pillar, &format!("Racer {index}")), today)
                .await
                .unwrap()
        }));
    }
    let mut seeds = 0;
    let mut incubators = 0;
    for handle in handles {
        let snapshot = handle.await.unwrap();
        match snapshot.stage {
            HabitStage::Seed => seeds += 1,
            HabitStage::Incubator => incubators += 1,
            other => panic!("unexpected stage: {other:?}"),
        }
    }
    assert_eq!(seeds, 1, "exactly one racer takes the single free slot");
    assert_eq!(incubators, 3, "the rest route to the incubator");
    let stored_building: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM habits \
         WHERE user_id = $1 AND stage IN ('seed', 'sprout', 'rooted')",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(stored_building, 2, "strict ceiling of two building habits");
}

#[tokio::test]
async fn scheduled_pages_are_keyset_paginated_and_batched() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-sched@example.com").await;
    let other = insert_user(&pool, "habit-sched-b@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let other_pillar = insert_pillar(&pool, other, "health_energy").await;
    let repo = PgHabitRepository::new(pool.clone());
    let (active, _) = repo
        .create_routed(
            user,
            &new_habit(pillar, "Active"),
            day(400),
            &staged_decider(HabitStage::Seed),
        )
        .await
        .unwrap();
    let (waiting, _) = repo
        .create_routed(
            user,
            &new_habit(pillar, "Waiting"),
            day(400),
            &staged_decider(HabitStage::Incubator),
        )
        .await
        .unwrap();
    let (maintained, _) = repo
        .create_routed(
            other,
            &new_habit(other_pillar, "Maintained"),
            day(400),
            &staged_decider(HabitStage::Maintenance),
        )
        .await
        .unwrap();

    let all = repo.list_scheduled_page(None, 50).await.unwrap();
    assert_eq!(all.len(), 2);
    assert!(all.contains(&(user, active.id)));
    assert!(all.contains(&(other, maintained.id)));
    assert!(!all.contains(&(user, waiting.id)));

    // Keyset pagination returns every pair exactly once across pages.
    let mut seen = Vec::new();
    let mut after = None;
    loop {
        let page = repo.list_scheduled_page(after, 1).await.unwrap();
        let Some(last) = page.last().copied() else {
            break;
        };
        seen.extend(page);
        after = Some(last);
    }
    assert_eq!(seen.len(), 2);
    assert_eq!(seen.len(), all.len());

    // Batched page load carries habits + bounded histories in one page.
    let logs = PgHabitLogRepository::new(pool.clone());
    logs.insert(
        user,
        &habit_log_row(active.id, day(1), HabitLogStatus::Done, "sched-1"),
    )
    .await
    .unwrap();
    logs.insert(
        user,
        &habit_log_row(active.id, day(0), HabitLogStatus::Skipped, "sched-2"),
    )
    .await
    .unwrap();
    let loaded = repo
        .load_scheduled_page(&[(user, active.id)], day(400))
        .await
        .unwrap();
    assert_eq!(loaded.len(), 1);
    assert_eq!(loaded[0].user_id, user);
    assert_eq!(loaded[0].habit.id, active.id);
    assert_eq!(loaded[0].history.len(), 2);
    // The replay floor bounds the loaded history.
    let bounded = repo
        .load_scheduled_page(&[(user, active.id)], day(0))
        .await
        .unwrap();
    assert_eq!(bounded[0].history.len(), 1);
}

#[tokio::test]
async fn claim_missed_streak_is_atomic_and_durable() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-claim@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let repo = PgHabitRepository::new(pool.clone());
    let (habit, _) = repo
        .create_routed(
            user,
            &new_habit(pillar, "Journal"),
            day(400),
            &staged_decider(HabitStage::Seed),
        )
        .await
        .unwrap();
    assert!(repo
        .claim_missed_streak(user, habit.id, day(3))
        .await
        .unwrap());
    assert!(!repo
        .claim_missed_streak(user, habit.id, day(3))
        .await
        .unwrap());
    // A fresh adapter instance (restart) still sees the persisted marker.
    let restarted = PgHabitRepository::new(pool.clone());
    assert!(!restarted
        .claim_missed_streak(user, habit.id, day(3))
        .await
        .unwrap());
    assert!(restarted
        .claim_missed_streak(user, habit.id, day(1))
        .await
        .unwrap());
    let stored = restarted.find(user, habit.id).await.unwrap().unwrap();
    assert_eq!(stored.missed_streak_notified_on, Some(day(1)));
    // Cross-tenant claim never claims another user's habit.
    let other = insert_user(&pool, "habit-claim-b@example.com").await;
    assert!(!repo
        .claim_missed_streak(other, habit.id, day(0))
        .await
        .unwrap());
}
#[tokio::test]
async fn daily_missed_scan_emits_without_a_write_against_real_pg() {
    let (_pg, pool) = start_pg().await;
    let user = insert_user(&pool, "habit-scan@example.com").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let habit_repo = Arc::new(PgHabitRepository::new(pool.clone()));
    let log_repo = Arc::new(PgHabitLogRepository::new(pool.clone()));
    let publisher = RecordingPublisher::default();
    let service = HabitService::new(habit_repo.clone(), log_repo, Arc::new(publisher.clone()));
    let today = Utc::now().date_naive();
    let created = service
        .create_habit(user, habit_input(pillar, "Journal 1 line"), today)
        .await
        .unwrap();
    sqlx::query(
        "UPDATE habits SET created_at = created_at - interval '10 days' \
         WHERE user_id = $1 AND id = $2",
    )
    .bind(user)
    .bind(created.habit.id)
    .execute(&pool)
    .await
    .unwrap();
    // Done logs run through today-3; today-2 and today-1 are pure silent misses.
    for offset in [9_i64, 8, 7, 6, 5, 4, 3] {
        service
            .log_habit(
                user,
                created.habit.id,
                habit_log_row(
                    created.habit.id,
                    today - ChronoDuration::days(offset),
                    HabitLogStatus::Done,
                    &format!("scan-done-{offset}"),
                ),
                today,
            )
            .await
            .unwrap();
    }
    assert_eq!(publisher.events.lock().unwrap().len(), 0);

    let emitted_count = service.run_daily_missed_scan(today).await.unwrap();
    assert_eq!(emitted_count, 1, "silent day two emits with no user write");
    let events = publisher.events.lock().unwrap().clone();
    assert_eq!(events.len(), 1);
    match &events[0].1 {
        HealthEvent::HabitMissedConsecutive {
            consecutive_days,
            date,
            habit_id,
            ..
        } => {
            assert_eq!(*habit_id, created.habit.id);
            assert_eq!(*consecutive_days, 2);
            assert_eq!(*date, today - ChronoDuration::days(1));
        }
        other => panic!("unexpected event: {other:?}"),
    }
    let stored = habit_repo
        .find(user, created.habit.id)
        .await
        .unwrap()
        .unwrap();
    assert!(stored.momentum_score < Decimal::from(60));
    assert_eq!(
        stored.missed_streak_notified_on,
        Some(today - ChronoDuration::days(1))
    );
    // A restarted service instance shares the persisted marker and never
    // re-emits; same-process re-run is idempotent too.
    assert_eq!(service.run_daily_missed_scan(today).await.unwrap(), 0);
    let restarted = HabitService::new(
        habit_repo,
        Arc::new(PgHabitLogRepository::new(pool.clone())),
        Arc::new(publisher.clone()),
    );
    assert_eq!(restarted.run_daily_missed_scan(today).await.unwrap(), 0);
    assert_eq!(publisher.events.lock().unwrap().len(), 1);
}
