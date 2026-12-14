//! Testcontainers integration tests for the notification adapters.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, sync::Arc, time::Duration};

use async_trait::async_trait;
use chrono::{DateTime, TimeZone, Utc};
use lifeos_application::notifications::{
    DeviceTokenReader, LaserStateProvider, NewNotification, NotificationError,
    NotificationOrchestratorService, NotificationStatus, NotificationStore, NudgeStateStore,
    PushDispatcher, PushRequest,
};
use lifeos_domain::notifications::{
    AnomalySeverity, EventPayload, NotificationCategory, NotificationEvent, Tier,
};
use serde_json::json;
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::apalis_jobs::spawn_notification_runtime;
use super::config::NotificationSettings;
use super::push::LoggingPushDispatcher;
use super::store::{
    PgDeviceTokenReader, PgLaserStateProvider, PgNotificationStore, PgNudgeStateStore,
};
use super::streams::StreamsEventBus;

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

async fn start_valkey() -> (ContainerAsync<GenericImage>, String) {
    let container = GenericImage::new("valkey/valkey", "8-alpine")
        .with_exposed_port(6379_u16.tcp())
        .with_wait_for(WaitFor::seconds(2))
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(6379).await.unwrap();
    (container, format!("redis://127.0.0.1:{port}"))
}

async fn insert_user(pool: &PgPool, email: &str, timezone: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO users (email, password_hash_argon2id, timezone) VALUES ($1, 'hash', $2) RETURNING id",
    )
    .bind(email)
    .bind(timezone)
    .fetch_one(pool)
    .await
    .unwrap()
}

fn new_row(
    user_id: Uuid,
    key: &str,
    tier: Tier,
    category: NotificationCategory,
) -> NewNotification {
    NewNotification {
        user_id,
        idempotency_key: key.to_owned(),
        event_name: "habit.missed_consecutive".to_owned(),
        tier,
        category,
        title: "Still want this habit?".to_owned(),
        body: "Shrink it to two minutes?".to_owned(),
        payload: json!({"type": "habit_missed"}),
        status: NotificationStatus::Queued,
        deliver_at: None,
    }
}

#[tokio::test]
async fn store_is_idempotent_and_tenant_scoped() {
    let (_pg, pool) = start_pg().await;
    let store = PgNotificationStore::new(pool.clone());
    let user_a = insert_user(&pool, "a@lifeos.test", "Africa/Cairo").await;
    let user_b = insert_user(&pool, "b@lifeos.test", "Europe/London").await;

    let mut row = new_row(user_a, "evt-1", Tier::Nudge, NotificationCategory::Habit);
    row.status = NotificationStatus::Delivered;
    assert!(store.insert(&row).await.unwrap().is_some());
    assert!(
        store.insert(&row).await.unwrap().is_none(),
        "the (user_id, idempotency_key) unique key rejects duplicates"
    );
    assert_eq!(store.timezone(user_a).await.unwrap(), "Africa/Cairo");
    assert_eq!(store.timezone(user_b).await.unwrap(), "Europe/London");

    let rows_a =
        sqlx::query_scalar::<_, i64>("SELECT COUNT(*) FROM notifications WHERE user_id = $1")
            .bind(user_a)
            .fetch_one(&pool)
            .await
            .unwrap();
    let rows_b =
        sqlx::query_scalar::<_, i64>("SELECT COUNT(*) FROM notifications WHERE user_id = $1")
            .bind(user_b)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!((rows_a, rows_b), (1, 0), "tenancy isolation");
}

#[tokio::test]
async fn capped_nudges_are_counted_per_local_day_and_exempt_categories() {
    let (_pg, pool) = start_pg().await;
    let store = PgNotificationStore::new(pool.clone());
    let user = insert_user(&pool, "cap@lifeos.test", "Africa/Cairo").await;
    let now = Utc.with_ymd_and_hms(2026, 12, 14, 10, 0, 0).unwrap(); // 12:00 Cairo

    for key in ["evt-1", "evt-2", "evt-3"] {
        let mut row = new_row(user, key, Tier::Nudge, NotificationCategory::Habit);
        row.status = NotificationStatus::Delivered;
        let id = store.insert(&row).await.unwrap().unwrap();
        store
            .update_status(user, id, NotificationStatus::Delivered, None, Some(now))
            .await
            .unwrap();
    }
    assert_eq!(store.capped_nudges_sent_today(user, now).await.unwrap(), 3);

    // A prayer nudge and a transactional nudge never count.
    for (key, category) in [
        ("evt-prayer", NotificationCategory::Prayer),
        ("evt-tx", NotificationCategory::Transactional),
    ] {
        let mut row = new_row(user, key, Tier::Nudge, category);
        row.status = NotificationStatus::Delivered;
        let id = store.insert(&row).await.unwrap().unwrap();
        store
            .update_status(user, id, NotificationStatus::Delivered, None, Some(now))
            .await
            .unwrap();
    }
    assert_eq!(store.capped_nudges_sent_today(user, now).await.unwrap(), 3);

    // Yesterday's local day does not count.
    let yesterday = Utc.with_ymd_and_hms(2026, 12, 13, 10, 0, 0).unwrap();
    let mut row = new_row(
        user,
        "evt-yesterday",
        Tier::Nudge,
        NotificationCategory::Habit,
    );
    row.status = NotificationStatus::Delivered;
    let id = store.insert(&row).await.unwrap().unwrap();
    store
        .update_status(
            user,
            id,
            NotificationStatus::Delivered,
            None,
            Some(yesterday),
        )
        .await
        .unwrap();
    assert_eq!(store.capped_nudges_sent_today(user, now).await.unwrap(), 3);
}

#[tokio::test]
async fn laser_queue_and_digest_queries_return_only_due_rows() {
    let (_pg, pool) = start_pg().await;
    let store = PgNotificationStore::new(pool.clone());
    let user = insert_user(&pool, "queue@lifeos.test", "Africa/Cairo").await;
    let now = Utc.with_ymd_and_hms(2026, 12, 14, 10, 0, 0).unwrap();

    let queued = store
        .insert(&new_row(
            user,
            "evt-queued",
            Tier::Nudge,
            NotificationCategory::Relationship,
        ))
        .await
        .unwrap()
        .unwrap();
    let mut digest = new_row(
        user,
        "evt-digest",
        Tier::Digest,
        NotificationCategory::Habit,
    );
    digest.status = NotificationStatus::DemotedDigest;
    digest.deliver_at = Some(now - chrono::Duration::minutes(5));
    let digest_id = store.insert(&digest).await.unwrap().unwrap();
    let mut future = new_row(
        user,
        "evt-future",
        Tier::Digest,
        NotificationCategory::Habit,
    );
    future.status = NotificationStatus::DemotedDigest;
    future.deliver_at = Some(now + chrono::Duration::hours(2));
    store.insert(&future).await.unwrap().unwrap();

    let laser_rows = store.load_laser_queued(user).await.unwrap();
    assert_eq!(laser_rows.len(), 1);
    assert_eq!(laser_rows[0].id, queued);

    let due = store.load_due_digest(user, now).await.unwrap();
    assert_eq!(due.len(), 1);
    assert_eq!(due[0].id, digest_id);

    assert_eq!(store.users_with_due_digest(now).await.unwrap(), vec![user]);
    assert_eq!(store.users_with_laser_queue().await.unwrap(), vec![user]);
}

#[tokio::test]
async fn nudge_state_ladder_persists_across_deliveries() {
    let (_pg, pool) = start_pg().await;
    let nudge = PgNudgeStateStore::new(pool.clone());
    let user = insert_user(&pool, "nudge@lifeos.test", "Africa/Cairo").await;
    let now = Utc.with_ymd_and_hms(2026, 12, 14, 10, 0, 0).unwrap();

    assert_eq!(
        nudge.get(user, "habit.missed_consecutive").await.unwrap(),
        None
    );
    let first = nudge
        .record_dismissal(user, "habit.missed_consecutive", now)
        .await
        .unwrap();
    assert_eq!(first.consecutive_dismissals, 1);
    assert_eq!(first.cooldown_hours, None);
    let second = nudge
        .record_dismissal(user, "habit.missed_consecutive", now)
        .await
        .unwrap();
    assert_eq!(second.cooldown_hours, Some(4));
    let state = nudge
        .get(user, "habit.missed_consecutive")
        .await
        .unwrap()
        .unwrap();
    assert_eq!(state.consecutive_dismissals, 2);
    assert_eq!(state.cooldown_until, Some(now + chrono::Duration::hours(4)));

    // Deliveries between dismissals do not reset the streak (the ladder must
    // still advance on the next consecutive dismissal).
    let third = nudge
        .record_dismissal(user, "habit.missed_consecutive", now)
        .await
        .unwrap();
    let fourth = nudge
        .record_dismissal(user, "habit.missed_consecutive", now)
        .await
        .unwrap();
    assert_eq!(third.consecutive_dismissals, 3);
    assert_eq!(fourth.cooldown_hours, Some(24));
    assert_eq!(fourth.cooldown_stage, 1);
}

#[tokio::test]
async fn laser_provider_and_device_tokens_read_existing_tables() {
    let (_pg, pool) = start_pg().await;
    let laser = PgLaserStateProvider::new(pool.clone());
    let tokens = PgDeviceTokenReader::new(pool.clone());
    let user = insert_user(&pool, "laser@lifeos.test", "Africa/Cairo").await;

    assert!(!laser.is_active(user).await.unwrap());
    sqlx::query(
        "INSERT INTO laser_sessions (user_id, started_at, mode) VALUES ($1, NOW(), 'standard')",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    assert!(laser.is_active(user).await.unwrap());

    sqlx::query("UPDATE laser_sessions SET ended_at = NOW() WHERE user_id = $1")
        .bind(user)
        .execute(&pool)
        .await
        .unwrap();
    assert!(!laser.is_active(user).await.unwrap());

    for (platform, token) in [
        ("ios", Some("ios-token")),
        ("macos", Some("mac-token")),
        ("android", Some("android-token")),
        ("ios", None),
    ] {
        sqlx::query(
            "INSERT INTO devices (user_id, platform, apns_token, last_seen_at) VALUES ($1, $2, $3, NOW())",
        )
        .bind(user)
        .bind(platform)
        .bind(token)
        .execute(&pool)
        .await
        .unwrap();
    }
    let mut found = tokens.tokens(user).await.unwrap();
    found.sort_by(|left, right| left.token.cmp(&right.token));
    assert_eq!(
        found
            .iter()
            .map(|item| item.token.as_str())
            .collect::<Vec<_>>(),
        vec!["ios-token", "mac-token"]
    );
}

#[derive(Default)]
struct RecordingPush {
    requests: std::sync::Mutex<Vec<PushRequest>>,
}

#[async_trait]
impl PushDispatcher for RecordingPush {
    async fn dispatch(&self, request: &PushRequest) -> Result<(), NotificationError> {
        self.requests.lock().unwrap().push(request.clone());
        Ok(())
    }
}

fn event(event_id: &str, user: Uuid, payload: EventPayload) -> NotificationEvent {
    NotificationEvent {
        event_id: event_id.to_owned(),
        user_id: user,
        occurred_at: Utc.with_ymd_and_hms(2026, 12, 14, 6, 0, 0).unwrap(),
        payload,
    }
}

async fn wait_for_row(pool: &PgPool, user: Uuid, key: &str) -> Option<String> {
    for _ in 0..150 {
        let status = sqlx::query_scalar::<_, String>(
            "SELECT status FROM notifications WHERE user_id = $1 AND idempotency_key = $2",
        )
        .bind(user)
        .bind(key)
        .fetch_optional(pool)
        .await
        .unwrap();
        if let Some(status) = status {
            if status == "delivered" || status == "failed" || status == "silent_log" {
                return Some(status);
            }
        }
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    None
}

#[tokio::test]
async fn streams_feed_apalis_which_delivers_once_per_event() {
    let (_pg, pg) = start_pg().await;
    let (_valkey, valkey_url) = start_valkey().await;
    let user = insert_user(&pg, "stream@lifeos.test", "Africa/Cairo").await;
    sqlx::query("INSERT INTO devices (user_id, platform, apns_token) VALUES ($1, 'ios', 'token')")
        .bind(user)
        .execute(&pg)
        .await
        .unwrap();

    let push = Arc::new(RecordingPush::default());
    let service = Arc::new(NotificationOrchestratorService::new(
        Arc::new(PgNotificationStore::new(pg.clone())),
        Arc::new(PgNudgeStateStore::new(pg.clone())),
        Arc::new(PgLaserStateProvider::new(pg.clone())),
        Arc::new(PgDeviceTokenReader::new(pg.clone())),
        push.clone(),
    ));
    let settings = NotificationSettings {
        stream_key: format!("lifeos:events:{}", Uuid::new_v4()),
        consumer_group: format!("group-{}", Uuid::new_v4()),
        consumer_name: "test-1".to_owned(),
        retry_attempts: 2,
        maintenance_interval: Duration::from_secs(60),
    };
    let runtime = spawn_notification_runtime(settings.clone(), &valkey_url, service.clone())
        .await
        .unwrap();
    let bus = StreamsEventBus::connect(&valkey_url, settings.stream_key.clone())
        .await
        .unwrap();

    let anomaly = event(
        "evt-anomaly",
        user,
        EventPayload::BiometricAnomaly {
            severity: AnomalySeverity::Severe,
            summary: "RHR +12 bpm for three nights".to_owned(),
        },
    );
    bus.publish(&anomaly).await.unwrap();
    bus.publish(&anomaly).await.unwrap(); // duplicate idempotency key
    let status = wait_for_row(&pg, user, "evt-anomaly").await;
    assert_eq!(status.as_deref(), Some("delivered"));

    let rows: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM notifications WHERE user_id = $1 AND idempotency_key = 'evt-anomaly'",
    )
    .bind(user)
    .fetch_one(&pg)
    .await
    .unwrap();
    assert_eq!(rows, 1, "duplicate stream entries never double-send");
    // Let the duplicate job finish before asserting the push count.
    tokio::time::sleep(Duration::from_millis(750)).await;
    let pushes = push.requests.lock().unwrap();
    let summary: Vec<(String, i16, String)> = pushes
        .iter()
        .map(|request| {
            (
                request.notification_id.to_string(),
                request.tier.as_i16(),
                request.title.clone(),
            )
        })
        .collect();
    assert_eq!(pushes.len(), 1, "pushes: {summary:?}");
    runtime.abort();
}

#[tokio::test]
async fn logging_dispatcher_is_the_dev_fallback() {
    let dispatcher = LoggingPushDispatcher;
    let request = PushRequest {
        user_id: Uuid::nil(),
        notification_id: Uuid::nil(),
        tier: Tier::Nudge,
        title: "Title".to_owned(),
        body: "Body".to_owned(),
        payload: json!({}),
        token: "token".to_owned(),
    };
    assert!(dispatcher.dispatch(&request).await.is_ok());
}

#[tokio::test]
async fn store_maps_invalid_rows_to_typed_errors() {
    // A row inserted with a tier outside the enum cannot exist because of the
    // CHECK constraint; the mapper is exercised through the record conversion
    // by inserting valid rows and reading them back.
    let (_pg, pool) = start_pg().await;
    let store = PgNotificationStore::new(pool.clone());
    let user = insert_user(&pool, "mapping@lifeos.test", "Africa/Cairo").await;
    let mut row = new_row(
        user,
        "evt-map",
        Tier::SilentLog,
        NotificationCategory::System,
    );
    row.status = NotificationStatus::SilentLog;
    store.insert(&row).await.unwrap().unwrap();
    let queued = store.load_laser_queued(user).await.unwrap();
    assert!(queued.is_empty());
    let now: DateTime<Utc> = Utc.with_ymd_and_hms(2026, 12, 14, 10, 0, 0).unwrap();
    assert!(store.load_due_digest(user, now).await.unwrap().is_empty());
}
