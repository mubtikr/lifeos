//! TASK-303A acceptance proofs over real HTTP + Testcontainers PostgreSQL:
//! Capacity Cap incubator routing (AC1), the 21-day Exponential Momentum
//! Score and `habit.missed_consecutive` emission (AC2), idempotency and
//! tenancy (Doc 07 §5.5).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    path::PathBuf,
    sync::{Arc, Mutex},
    time::Duration,
};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use chrono::{Duration as ChronoDuration, NaiveDate, Utc};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::health_habits::ports::{HealthEvent, HealthEventPublisher};
use lifeos_application::health_habits::HabitService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::health_habits::{PgHabitLogRepository, PgHabitRepository};
use lifeos_interface::{router, AppState};
use rust_decimal::Decimal;
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tower::ServiceExt;
use uuid::Uuid;

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [9u8; 32];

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
    for _ in 0..120 {
        if let Ok(pool) = PgPoolOptions::new().max_connections(4).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

async fn apply_up_migrations(pool: &PgPool) {
    let mut files: Vec<PathBuf> =
        std::fs::read_dir(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations"))
            .unwrap()
            .filter_map(|entry| entry.ok().map(|entry| entry.path()))
            .filter(|path| {
                path.file_name()
                    .is_some_and(|name| name.to_string_lossy().ends_with(".up.sql"))
            })
            .collect();
    files.sort();
    for path in files {
        let sql = std::fs::read_to_string(&path).unwrap();
        if let Err(error) = sqlx::raw_sql(sqlx::AssertSqlSafe(sql)).execute(pool).await {
            panic!("migration {} failed: {error}", path.display());
        }
    }
}

fn auth_service(pool: &PgPool) -> Arc<AuthService> {
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new(TEST_SEED, "lifeos", 900));
    Arc::new(
        AuthService::new(
            store,
            hasher,
            tokens,
            30 * 24 * 60 * 60,
            Arc::new(NoEmail),
            Arc::new(AllowAll),
            Arc::new(NoPairing),
        )
        .unwrap(),
    )
}

/// Captures every published health event so AC2 can assert exact emission.
#[derive(Clone, Default)]
struct RecordingPublisher {
    events: Arc<Mutex<Vec<(Uuid, HealthEvent)>>>,
}

impl RecordingPublisher {
    fn events(&self) -> Vec<(Uuid, HealthEvent)> {
        self.events.lock().unwrap().clone()
    }
}

#[async_trait]
impl HealthEventPublisher for RecordingPublisher {
    async fn publish(&self, user_id: Uuid, event: HealthEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

fn app(pool: &PgPool, publisher: RecordingPublisher) -> Router {
    let habits = HabitService::new(
        Arc::new(PgHabitRepository::new(pool.clone())),
        Arc::new(PgHabitLogRepository::new(pool.clone())),
        Arc::new(publisher),
    );
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_habits(Arc::new(habits)),
    )
}

struct NoEmail;

#[async_trait]
impl EmailSender for NoEmail {
    async fn send_reset_code(&self, _email: &str, _code: &str) -> Result<(), AuthError> {
        Ok(())
    }
}

struct AllowAll;

#[async_trait]
impl RateLimiter for AllowAll {
    async fn allow(&self, _key: &str, _max: u32, _window_secs: u64) -> Result<bool, AuthError> {
        Ok(true)
    }
}

struct NoPairing;

#[async_trait]
impl PairingStore for NoPairing {
    async fn put_session(
        &self,
        _session: &lifeos_application::auth::PairingSession,
        _code_hash: &str,
        _ttl_secs: u64,
    ) -> Result<bool, AuthError> {
        Ok(true)
    }

    async fn find_session(
        &self,
        _session_id: Uuid,
    ) -> Result<Option<lifeos_application::auth::PairingSession>, AuthError> {
        Ok(None)
    }

    async fn take_code(&self, _code_hash: &str) -> Result<Option<Uuid>, AuthError> {
        Ok(None)
    }
}

async fn send(app: &Router, request: Request<Body>) -> (StatusCode, axum::http::HeaderMap, Value) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let headers = response.headers().clone();
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap();
    let body = if bytes.is_empty() {
        Value::Null
    } else {
        serde_json::from_slice(&bytes).expect("every non-empty response body must be JSON")
    };
    (status, headers, body)
}

async fn register(app: &Router, email: &str) -> String {
    let (status, _, body) = send(
        app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/auth/register")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(
                json!({"email": email, "password": PASSWORD, "display_name": "Test"}).to_string(),
            ))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "register: {body}");
    body["access_token"].as_str().unwrap().to_owned()
}

async fn user_id_for(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>("SELECT id FROM users WHERE email = $1")
        .bind(email)
        .fetch_one(pool)
        .await
        .unwrap()
}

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

fn habit_body(pillar_id: Uuid, title: &str) -> Value {
    json!({
        "pillar_id": pillar_id,
        "title": title,
        "anchor_event": "Immediately after Fajr",
        "seed_action": "read 1 page",
        "target_action": "read 20 pages"
    })
}

fn post_json(uri: &str, token: &str, body: &Value) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::from(body.to_string()))
        .unwrap()
}

fn get_uri(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::GET)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

fn parse_decimal(value: &Value) -> Decimal {
    value
        .as_str()
        .expect("momentum score is a decimal string")
        .parse()
        .unwrap()
}

async fn create_habit(app: &Router, token: &str, pillar: Uuid, title: &str) -> Value {
    let (status, _, body) = send(
        app,
        post_json("/api/v1/habits", token, &habit_body(pillar, title)),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "create habit: {body}");
    body
}

async fn log_habit(
    app: &Router,
    token: &str,
    habit_id: &str,
    date: NaiveDate,
    status: &str,
    key: &str,
) -> Value {
    let body = json!({"date": date.format("%Y-%m-%d").to_string(), "status": status, "client_event_id": key});
    let (code, _, response) = send(
        app,
        post_json(&format!("/api/v1/habits/{habit_id}/logs"), token, &body),
    )
    .await;
    assert_eq!(code, StatusCode::OK, "log habit: {response}");
    response
}

/// Seeds a habit row created on a past day so momentum can replay history.
async fn seed_habit(
    pool: &PgPool,
    user_id: Uuid,
    pillar_id: Uuid,
    title: &str,
    created_on: NaiveDate,
) -> Uuid {
    let created_at = chrono::DateTime::<Utc>::from_naive_utc_and_offset(
        created_on.and_hms_opt(10, 0, 0).unwrap(),
        Utc,
    );
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO habits \
         (user_id, pillar_id, title, anchor_event, seed_action, target_action, stage, momentum_score, created_at) \
         VALUES ($1, $2, $3, 'after Fajr', 'read 1 page', 'read 20 pages', 'seed', 0, $4) \
         RETURNING id",
    )
    .bind(user_id)
    .bind(pillar_id)
    .bind(title)
    .bind(created_at)
    .fetch_one(pool)
    .await
    .unwrap()
}

/// Seeds two active seed habits at ~65% replayed stability (5 real done days
/// each = 62.93%) and asserts the replayed score through the API.
async fn seed_two_stable_seed_habits(
    app: &Router,
    token: &str,
    pool: &PgPool,
    user: Uuid,
    pillar: Uuid,
    today: NaiveDate,
) -> (String, String) {
    let first_id = seed_habit(
        pool,
        user,
        pillar,
        "Read 1 page",
        today - ChronoDuration::days(8),
    )
    .await
    .to_string();
    let second_id = seed_habit(
        pool,
        user,
        pillar,
        "Walk 2 minutes",
        today - ChronoDuration::days(8),
    )
    .await
    .to_string();
    for habit_id in [&first_id, &second_id] {
        for offset in [7_i64, 6, 5, 4, 3] {
            log_habit(
                app,
                token,
                habit_id,
                today - ChronoDuration::days(offset),
                "done",
                &format!("ac1-{habit_id}-{offset}"),
            )
            .await;
        }
    }
    let as_of = (today - ChronoDuration::days(3)).format("%Y-%m-%d");
    let (status, _, listed) = send(
        app,
        get_uri(&format!("/api/v1/habits?as_of={as_of}"), token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{listed}");
    for habit_id in [&first_id, &second_id] {
        let habit = listed
            .as_array()
            .unwrap()
            .iter()
            .find(|habit| habit["id"] == habit_id.as_str())
            .expect("seeded habit in list");
        assert_eq!(habit["stage"], "seed");
        let momentum = parse_decimal(&habit["momentum_score"]);
        assert!(
            momentum > Decimal::from(60) && momentum < Decimal::from(70),
            "replayed stability ~65%, got {momentum}"
        );
    }
    (first_id, second_id)
}

/// AC1: two active seed habits at ~65% replayed stability; adding a 3rd habit
/// through the API lands it in `stage = incubator` with explicit unlock criteria.
#[tokio::test]
async fn creating_third_habit_places_it_in_incubator_stage() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "habits-ac1@lifeos.local").await;
    let user = user_id_for(&pool, "habits-ac1@lifeos.local").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let today = Utc::now().date_naive();

    let _ = seed_two_stable_seed_habits(&app, &token, &pool, user, pillar, today).await;

    let third = create_habit(&app, &token, pillar, "Meditate").await;
    assert_eq!(
        third["stage"], "incubator",
        "3rd habit is incubated: {third}"
    );
    assert_eq!(third["progression"]["next_stage"], "seed");
    let unlock = &third["unlock_explanation"];
    assert_eq!(unlock["active_building"], 2);
    assert_eq!(unlock["stability_threshold_pct"], 80);
    let criteria = unlock["criteria"].as_str().unwrap();
    assert!(
        criteria.contains("80%"),
        "criteria explains threshold: {criteria}"
    );
    assert!(
        criteria.contains("incubator"),
        "criteria explains routing: {criteria}"
    );

    let third_id = third["id"].as_str().unwrap();
    let stored_stage: String =
        sqlx::query_scalar("SELECT stage FROM habits WHERE id = $1::uuid AND user_id = $2")
            .bind(third_id)
            .bind(user)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(stored_stage, "incubator");
    let building: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM habits WHERE user_id = $1 AND stage IN ('seed', 'sprout', 'rooted')",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(building, 2, "never more than two concurrent building slots");

    let (status, _, listed) = send(&app, get_uri("/api/v1/habits", &token)).await;
    assert_eq!(status, StatusCode::OK);
    let list = listed.as_array().unwrap();
    assert_eq!(list.len(), 3);
    let incubated = list
        .iter()
        .find(|habit| habit["stage"] == "incubator")
        .expect("list shows the incubated habit");
    assert_eq!(incubated["title"], "Meditate");
}

/// AC2: a habit at ~88% momentum drops gently to ~81% (~67% after the second
/// consecutive miss), never resets to 0, and emits `habit.missed_consecutive`
/// on the second consecutive miss.
#[tokio::test]
async fn single_miss_drops_momentum_gently_and_second_consecutive_miss_emits_event() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, publisher.clone());
    let token = register(&app, "habits-ac2@lifeos.local").await;
    let user = user_id_for(&pool, "habits-ac2@lifeos.local").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let today = Utc::now().date_naive();
    let habit_id = seed_habit(
        &pool,
        user,
        pillar,
        "Read 1 page",
        today - ChronoDuration::days(13),
    )
    .await;
    let habit_id = habit_id.to_string();

    // 11 consecutive done days climb the exponential momentum to ~88.7%.
    let mut last = Value::Null;
    for offset in (2..=12).rev() {
        last = log_habit(
            &app,
            &token,
            &habit_id,
            today - ChronoDuration::days(offset),
            "done",
            &format!("done-{offset}"),
        )
        .await;
    }
    let before = parse_decimal(&last["momentum_score"]);
    assert!(
        before > Decimal::from(88) && before < Decimal::from(89),
        "pre-miss momentum ~88: {before}"
    );

    // First missed day: gentle ~7-point drop to ~81%, never resetting to 0.
    let after_one = log_habit(
        &app,
        &token,
        &habit_id,
        today - ChronoDuration::days(1),
        "skipped",
        "miss-1",
    )
    .await;
    let one = parse_decimal(&after_one["momentum_score"]);
    assert_eq!(before - one, Decimal::from(7), "single miss drops 7 points");
    assert!(
        one > Decimal::from(80) && one < Decimal::from(82),
        "post-miss momentum ~81%: {one}"
    );
    assert!(
        one > Decimal::ZERO,
        "single miss never resets momentum to 0"
    );
    assert_eq!(after_one["progression"]["consecutive_misses"], 1);
    assert_eq!(publisher.events().len(), 0, "one miss does not emit yet");

    // Second consecutive miss: drops 14 more points and emits the event.
    let after_two = log_habit(&app, &token, &habit_id, today, "skipped", "miss-2").await;
    let two = parse_decimal(&after_two["momentum_score"]);
    assert_eq!(
        one - two,
        Decimal::from(14),
        "second consecutive miss costs 14"
    );
    assert_eq!(after_two["progression"]["consecutive_misses"], 2);
    let events = publisher.events();
    assert_eq!(events.len(), 1, "habit.missed_consecutive emits on day two");
    assert_eq!(events[0].0, user);
    match &events[0].1 {
        HealthEvent::HabitMissedConsecutive {
            habit_id: emitted_id,
            habit_title,
            consecutive_days,
            date,
        } => {
            assert_eq!(emitted_id.to_string(), habit_id);
            assert_eq!(habit_title, "Read 1 page");
            assert_eq!(*consecutive_days, 2);
            assert_eq!(*date, today);
        }
        other => panic!("unexpected event: {other:?}"),
    }
    // The projection was persisted on the write path.
    let stored: Decimal = sqlx::query_scalar(
        "SELECT momentum_score FROM habits WHERE id = $1::uuid AND user_id = $2",
    )
    .bind(&habit_id)
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(stored, two);
}

#[tokio::test]
async fn habit_create_requires_valid_payload_and_auth() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "habits-valid@lifeos.local").await;
    let user = user_id_for(&pool, "habits-valid@lifeos.local").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;

    let (status, headers, body) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/habits")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(habit_body(pillar, "Read").to_string()))
            .unwrap(),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "missing bearer token: {body}"
    );
    assert!(headers
        .get(header::CONTENT_TYPE)
        .is_some_and(|value| value.to_str().unwrap().contains("problem+json")));

    let (status, _, body) = send(
        &app,
        post_json("/api/v1/habits", &token, &habit_body(pillar, "   ")),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::BAD_REQUEST,
        "blank title rejected: {body}"
    );
    assert_eq!(body["code"], "invalid_request");
    assert_eq!(body["status"], 400);
}

#[tokio::test]
async fn habit_log_duplicate_client_event_id_returns_same_snapshot() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "habits-idem@lifeos.local").await;
    let user = user_id_for(&pool, "habits-idem@lifeos.local").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let habit = create_habit(&app, &token, pillar, "Read 1 page").await;
    let habit_id = habit["id"].as_str().unwrap().to_owned();
    let today = Utc::now().date_naive();

    let first = log_habit(&app, &token, &habit_id, today, "done", "dup-key").await;
    let replay = log_habit(&app, &token, &habit_id, today, "grace", "dup-key").await;
    assert_eq!(first["momentum_score"], replay["momentum_score"]);
    assert_eq!(first["stage"], replay["stage"]);
    let count: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM habit_logs WHERE habit_id = $1::uuid")
            .bind(&habit_id)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(count, 1, "idempotent replay never inserts a second row");
}

#[tokio::test]
async fn habit_routes_are_tenant_isolated() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token_a = register(&app, "habits-a@lifeos.local").await;
    let token_b = register(&app, "habits-b@lifeos.local").await;
    let user_a = user_id_for(&pool, "habits-a@lifeos.local").await;
    let pillar_a = insert_pillar(&pool, user_a, "health_energy").await;
    let habit = create_habit(&app, &token_a, pillar_a, "Read 1 page").await;
    let habit_id = habit["id"].as_str().unwrap().to_owned();

    let (status, _, listed) = send(&app, get_uri("/api/v1/habits", &token_b)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(listed.as_array().unwrap().len(), 0);

    let (status, _, body) = send(
        &app,
        get_uri(&format!("/api/v1/habits/{habit_id}"), &token_b),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "cross-tenant GET: {body}");
    assert_eq!(body["code"], "not_found");

    let today = Utc::now().date_naive().format("%Y-%m-%d").to_string();
    let log_body = json!({"date": today, "status": "done", "client_event_id": "cross-1"});
    let (status, _, body) = send(
        &app,
        post_json(
            &format!("/api/v1/habits/{habit_id}/logs"),
            &token_b,
            &log_body,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "cross-tenant log: {body}");
}

#[tokio::test]
async fn habit_log_on_unknown_habit_returns_404_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "habits-404@lifeos.local").await;
    let today = Utc::now().date_naive().format("%Y-%m-%d").to_string();
    let body = json!({"date": today, "status": "done", "client_event_id": "evt-404"});
    let (status, _, response) = send(
        &app,
        post_json(
            &format!("/api/v1/habits/{}/logs", Uuid::new_v4()),
            &token,
            &body,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{response}");
    assert_eq!(response["code"], "not_found");
    assert_eq!(response["title"], "Not Found");

    let (status, _, response) = send(
        &app,
        post_json("/api/v1/habits/not-a-uuid/logs", &token, &body),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{response}");
    assert_eq!(response["code"], "invalid_request");
    assert_eq!(response["status"], 400);
}

#[tokio::test]
async fn activate_habit_waits_for_capacity_slot() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "habits-activate@lifeos.local").await;
    let user = user_id_for(&pool, "habits-activate@lifeos.local").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let first = create_habit(&app, &token, pillar, "Read 1 page").await;
    let second = create_habit(&app, &token, pillar, "Walk 2 minutes").await;
    let third = create_habit(&app, &token, pillar, "Meditate").await;
    assert_eq!(third["stage"], "incubator");
    let third_id = third["id"].as_str().unwrap().to_owned();

    let (status, _, blocked) = send(
        &app,
        post_json(
            &format!("/api/v1/habits/{third_id}/activate"),
            &token,
            &json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{blocked}");
    assert_eq!(blocked["stage"], "incubator");
    assert_eq!(blocked["unlock_explanation"]["active_building"], 2);

    // Graduating one habit to Maintenance frees a Capacity Cap slot.
    sqlx::query("UPDATE habits SET stage = 'maintenance' WHERE id = $1::uuid AND user_id = $2")
        .bind(first["id"].as_str().unwrap())
        .bind(user)
        .execute(&pool)
        .await
        .unwrap();
    let (status, _, promoted) = send(
        &app,
        post_json(
            &format!("/api/v1/habits/{third_id}/activate"),
            &token,
            &json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{promoted}");
    assert_eq!(promoted["stage"], "seed");
    assert!(promoted["unlock_explanation"].is_null());
    let _ = second;
}

#[tokio::test]
async fn future_as_of_is_rejected_with_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "habits-asof@lifeos.local").await;
    let user = user_id_for(&pool, "habits-asof@lifeos.local").await;
    let pillar = insert_pillar(&pool, user, "health_energy").await;
    let habit = create_habit(&app, &token, pillar, "Read 1 page").await;
    let habit_id = habit["id"].as_str().unwrap();

    let (status, _, body) = send(&app, get_uri("/api/v1/habits?as_of=9999-12-31", &token)).await;
    assert_eq!(
        status,
        StatusCode::BAD_REQUEST,
        "future as_of rejected: {body}"
    );
    assert_eq!(body["code"], "invalid_request");

    let (status, _, body) = send(
        &app,
        get_uri(
            &format!("/api/v1/habits/{habit_id}?as_of=9999-12-31"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");

    let (status, _, body) = send(
        &app,
        post_json(
            &format!("/api/v1/habits/{habit_id}/activate?as_of=9999-12-31"),
            &token,
            &json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
}

#[tokio::test]
async fn create_habit_rejects_unknown_or_foreign_pillar() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let _owner_token = register(&app, "habits-owner@lifeos.local").await;
    let owner = user_id_for(&pool, "habits-owner@lifeos.local").await;
    let owner_pillar = insert_pillar(&pool, owner, "health_energy").await;
    let token = register(&app, "habits-intruder@lifeos.local").await;

    for (label, pillar_id) in [
        ("foreign pillar", owner_pillar),
        ("unknown pillar", Uuid::new_v4()),
    ] {
        let (status, _, body) = send(
            &app,
            post_json("/api/v1/habits", &token, &habit_body(pillar_id, "Read")),
        )
        .await;
        assert_eq!(status, StatusCode::BAD_REQUEST, "{label}: {body}");
        assert_eq!(body["code"], "invalid_request");
    }
    let count: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM habits")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(count, 0, "no habit may bind a foreign or unknown pillar");
}
