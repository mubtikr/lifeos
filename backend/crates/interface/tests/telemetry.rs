//! TASK-106 acceptance proofs: offline buffered telemetry flushes idempotently
//! into TimescaleDB `activity_sessions` with zero duplicates and zero
//! query-string secrets (AC1), plus the focus breakdown summary, Laser toggle,
//! tenancy and the RFC 7807 contract of the telemetry/laser edge.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, sync::Arc, time::Duration};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use chrono::{DateTime, Duration as ChronoDuration, Utc};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::time_focus::{LaserService, TelemetryService, TimeFocusService};
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::time_focus::{PgTimeFocusStore, TracingTimeFocusEventPublisher};
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tower::ServiceExt;

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [7u8; 32];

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

fn migrations_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations")
}

async fn apply_up_migrations(pool: &PgPool) {
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations_dir())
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
        _session_id: uuid::Uuid,
    ) -> Result<Option<lifeos_application::auth::PairingSession>, AuthError> {
        Ok(None)
    }

    async fn take_code(&self, _code_hash: &str) -> Result<Option<uuid::Uuid>, AuthError> {
        Ok(None)
    }

    async fn delete_session(&self, _session_id: uuid::Uuid) -> Result<(), AuthError> {
        Ok(())
    }
}

fn app(pool: &PgPool) -> Router {
    let store = Arc::new(PgTimeFocusStore::new(pool.clone()));
    let time_focus = Arc::new(TimeFocusService::new(
        store.clone(),
        Arc::new(TracingTimeFocusEventPublisher),
    ));
    let telemetry = Arc::new(TelemetryService::new(store.clone()));
    let laser = Arc::new(LaserService::new(
        store.clone(),
        store,
        Arc::new(TracingTimeFocusEventPublisher),
    ));
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_time_focus(time_focus)
            .with_telemetry(telemetry)
            .with_laser(laser),
    )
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

#[allow(clippy::needless_pass_by_value)]
fn write(uri: &str, token: &str, method: Method, body: Value, key: Option<&str>) -> Request<Body> {
    let mut builder = Request::builder()
        .method(method)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .header("X-Device-Id", "33333333-3333-3333-3333-333333333333");
    if let Some(key) = key {
        builder = builder.header("Idempotency-Key", key);
    }
    builder.body(Body::from(body.to_string())).unwrap()
}

fn read(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::GET)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

fn minute_block(index: i64, started: DateTime<Utc>) -> Value {
    json!({
        "client_event_id": format!("block-{index}"),
        "started_at": (started + ChronoDuration::minutes(index)).to_rfc3339(),
        "duration_sec": 60,
        "app_bundle_id": "com.tinyccode.Slack",
        "sanitized_domain": null,
        "focus_class": "deep_work"
    })
}

async fn summary_request(app: &Router, token: &str) -> (StatusCode, Value) {
    let (status, _, body) = send(app, read("/api/v1/telemetry/sessions/summary", token)).await;
    (status, body)
}

#[tokio::test]
async fn offline_batch_flush_persists_all_sessions_with_zero_duplicates() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "daemon@lifeos.local").await;
    let start = Utc::now() - ChronoDuration::minutes(15);

    // AC1: 10 offline minutes buffered, then flushed on network restore.
    // Block 3 carries a query-string secret that must never be persisted.
    let mut sessions: Vec<Value> = (0..10).map(|i| minute_block(i, start)).collect();
    sessions[3]["sanitized_domain"] =
        json!("https://www.youtube.com/watch?v=SECRET_TOKEN&token=abc#frag");
    sessions[3]["focus_class"] = json!("drift");
    let (status, _, first) = send(
        &app,
        write(
            "/api/v1/telemetry/sessions/batch",
            &token,
            Method::POST,
            json!({ "sessions": sessions }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "flush failed: {first}");
    assert_eq!(first["persisted"], 10);
    assert_eq!(first["duplicates"], 0);

    // The retry of the same batch after a lost acknowledgement inserts nothing.
    let (status, _, replay) = send(
        &app,
        write(
            "/api/v1/telemetry/sessions/batch",
            &token,
            Method::POST,
            json!({ "sessions": sessions }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "replay failed: {replay}");
    assert_eq!(replay["persisted"], 0);
    assert_eq!(replay["duplicates"], 10);

    let count: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM activity_sessions")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(count, 10, "AC1: zero duplicates in TimescaleDB");

    let (status, body) = summary_request(&app, &token).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body["deep_work_sec"], 540, "9 deep-work blocks");
    assert_eq!(body["drift_sec"], 60, "1 drift block");
    assert_eq!(body["total_sec"], 600);

    // AC1: the secret-bearing URL is stored stripped of every query param.
    let stored: Option<String> = sqlx::query_scalar(
        "SELECT sanitized_domain FROM activity_sessions \
         WHERE client_event_id = $1",
    )
    .bind("block-3")
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(stored.as_deref(), Some("www.youtube.com/watch"));
    assert!(!stored.unwrap_or_default().contains('?'));
}

#[tokio::test]
async fn in_batch_duplicate_blocks_are_counted_as_duplicates() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "inbatch@lifeos.local").await;
    let started = Utc::now() - ChronoDuration::minutes(3);
    let block = minute_block(0, started);
    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/telemetry/sessions/batch",
            &token,
            Method::POST,
            json!({ "sessions": [block.clone(), block] }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "batch failed: {body}");
    assert_eq!(body["persisted"], 1);
    assert_eq!(body["duplicates"], 1);
}

#[tokio::test]
async fn query_string_secrets_are_never_stored() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "secrets@lifeos.local").await;
    let started = Utc::now() - ChronoDuration::minutes(5);
    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/telemetry/sessions/batch",
            &token,
            Method::POST,
            json!({ "sessions": [{
                "client_event_id": "secret-block-1",
                "started_at": started.to_rfc3339(),
                "duration_sec": 60,
                "app_bundle_id": "com.google.Chrome",
                "sanitized_domain": "https://www.youtube.com/watch?v=SECRET_TOKEN&token=abc#frag",
                "focus_class": "drift"
            }] }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "batch failed: {body}");
    let stored: String = sqlx::query_scalar(
        "SELECT sanitized_domain FROM activity_sessions WHERE client_event_id = 'secret-block-1'",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(stored, "www.youtube.com/watch");
    assert!(!stored.contains('?'), "AC1: no query string may be stored");
    assert!(!stored.contains("SECRET_TOKEN"));
}

#[tokio::test]
async fn telemetry_ingest_and_summary_are_tenanted() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token_a = register(&app, "a@lifeos.local").await;
    let token_b = register(&app, "b@lifeos.local").await;
    let started = Utc::now() - ChronoDuration::minutes(3);
    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/telemetry/sessions/batch",
            &token_a,
            Method::POST,
            json!({ "sessions": [minute_block(0, started)] }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "batch failed: {body}");

    let (status, body_b) = summary_request(&app, &token_b).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        body_b["total_sec"], 0,
        "user B never sees user A's sessions"
    );
    assert_eq!(body_b["laser"], Value::Null);
}

#[tokio::test]
async fn summary_buckets_match_focus_classes() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "buckets@lifeos.local").await;
    let started = Utc::now() - ChronoDuration::minutes(10);
    let sessions = vec![
        json!({"client_event_id": "b-deep", "started_at": started.to_rfc3339(), "duration_sec": 60, "app_bundle_id": "com.apple.dt.Xcode", "focus_class": "deep_work"}),
        json!({"client_event_id": "b-maint", "started_at": (started + ChronoDuration::minutes(1)).to_rfc3339(), "duration_sec": 60, "app_bundle_id": "com.apple.mail", "focus_class": "work_maintenance"}),
        json!({"client_event_id": "b-drift", "started_at": (started + ChronoDuration::minutes(2)).to_rfc3339(), "duration_sec": 60, "app_bundle_id": "com.google.Chrome", "focus_class": "drift"}),
        json!({"client_event_id": "b-other", "started_at": (started + ChronoDuration::minutes(3)).to_rfc3339(), "duration_sec": 60, "app_bundle_id": null, "focus_class": "other"}),
    ];
    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/telemetry/sessions/batch",
            &token,
            Method::POST,
            json!({ "sessions": sessions }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "batch failed: {body}");
    let (status, summary) = summary_request(&app, &token).await;
    assert_eq!(status, StatusCode::OK, "summary failed: {summary}");
    assert_eq!(summary["deep_work_sec"], 60);
    assert_eq!(summary["work_maintenance_sec"], 60);
    assert_eq!(summary["drift_sec"], 60);
    assert_eq!(summary["other_sec"], 60);
    assert_eq!(summary["total_sec"], 240);
}

#[tokio::test]
async fn laser_toggle_starts_and_pauses_session_and_replays_idempotently() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "laser@lifeos.local").await;

    // Lock today's Highlight first.
    let (status, _, locked) = send(
        &app,
        write(
            "/api/v1/highlights/today",
            &token,
            Method::POST,
            json!({"title": "Ship the menu bar", "category": "satisfaction"}),
            Some("hl-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "lock failed: {locked}");

    let (status, _, started) = send(
        &app,
        write(
            "/api/v1/laser/sessions/toggle",
            &token,
            Method::POST,
            json!({}),
            Some("laser-start-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "start failed: {started}");
    assert_eq!(started["active"], true);
    assert_eq!(started["replayed"], false);
    assert_eq!(started["session"]["mode"], "standard");
    let session_id = started["session"]["id"].as_str().unwrap().to_owned();

    // Replaying the same Idempotency-Key returns the same active session.
    let (status, _, replay) = send(
        &app,
        write(
            "/api/v1/laser/sessions/toggle",
            &token,
            Method::POST,
            json!({}),
            Some("laser-start-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "replay failed: {replay}");
    assert_eq!(replay["replayed"], true);
    assert_eq!(replay["active"], true);
    assert_eq!(replay["session"]["id"], session_id);

    // The summary exposes the active session for the popover.
    let (_, summary) = summary_request(&app, &token).await;
    assert_eq!(summary["laser"]["id"], session_id);
    assert_eq!(summary["highlight"]["title"], "Ship the menu bar");
    assert_eq!(summary["highlight"]["status"], "locked");

    // The next toggle pauses it.
    let (status, _, paused) = send(
        &app,
        write(
            "/api/v1/laser/sessions/toggle",
            &token,
            Method::POST,
            json!({}),
            Some("laser-pause-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "pause failed: {paused}");
    assert_eq!(paused["active"], false);
    assert_eq!(paused["session"]["id"], session_id);
    assert!(paused["session"]["ended_at"].is_string());

    // Replaying the ORIGINAL start key after the pause returns the same
    // (now paused) session and never starts a second one.
    let (status, _, start_replay) = send(
        &app,
        write(
            "/api/v1/laser/sessions/toggle",
            &token,
            Method::POST,
            json!({}),
            Some("laser-start-1"),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "start replay failed: {start_replay}"
    );
    assert_eq!(start_replay["replayed"], true);
    assert_eq!(start_replay["active"], false);
    assert_eq!(start_replay["session"]["id"], session_id);

    let rows: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM laser_sessions")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(rows, 1, "replayed toggles never create a second row");
}

#[tokio::test]
async fn laser_toggle_without_active_highlight_returns_409_no_active_highlight() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "nohl@lifeos.local").await;
    let (status, headers, body) = send(
        &app,
        write(
            "/api/v1/laser/sessions/toggle",
            &token,
            Method::POST,
            json!({}),
            Some("laser-start-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(body["code"], "no_active_highlight");
    assert!(headers["content-type"]
        .to_str()
        .unwrap()
        .starts_with("application/problem+json"));
}

#[tokio::test]
async fn unauthenticated_telemetry_requests_return_401_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let (status, headers, body) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/telemetry/sessions/batch")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(json!({"sessions": []}).to_string()))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(body["status"], 401);
    assert!(headers["content-type"]
        .to_str()
        .unwrap()
        .starts_with("application/problem+json"));
    let (status, _, _) = send(
        &app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/telemetry/sessions/summary")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn invalid_batch_items_rejected_with_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "invalid@lifeos.local").await;
    let started = Utc::now() - ChronoDuration::minutes(3);

    let cases = [
        json!({"sessions": []}),
        json!({"sessions": [{"client_event_id": "x", "started_at": started.to_rfc3339(), "duration_sec": 0, "focus_class": "deep_work"}]}),
        json!({"sessions": [{"client_event_id": "x", "started_at": started.to_rfc3339(), "duration_sec": 3601, "focus_class": "deep_work"}]}),
        json!({"sessions": [{"client_event_id": "x", "started_at": (Utc::now() + ChronoDuration::days(1)).to_rfc3339(), "duration_sec": 60, "focus_class": "deep_work"}]}),
        json!({"sessions": [{"client_event_id": "x", "started_at": started.to_rfc3339(), "duration_sec": 60, "focus_class": "bogus"}]}),
        json!({"sessions": [{"client_event_id": "  ", "started_at": started.to_rfc3339(), "duration_sec": 60, "focus_class": "deep_work"}]}),
    ];
    for case in cases {
        let (status, headers, body) = send(
            &app,
            write(
                "/api/v1/telemetry/sessions/batch",
                &token,
                Method::POST,
                case.clone(),
                None,
            ),
        )
        .await;
        assert_eq!(status, StatusCode::BAD_REQUEST, "case {case}: {body}");
        assert!(headers["content-type"]
            .to_str()
            .unwrap()
            .starts_with("application/problem+json"));
    }

    // More than 500 blocks in one flush is rejected.
    let mut too_many = Vec::new();
    for i in 0..501 {
        too_many.push(minute_block(i, started));
    }
    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/telemetry/sessions/batch",
            &token,
            Method::POST,
            json!({"sessions": too_many}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "oversized batch: {body}");

    // Missing Idempotency-Key on the Laser toggle is 400 RFC 7807.
    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/laser/sessions/toggle",
            &token,
            Method::POST,
            json!({}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "idempotency_key_required");

    // A capture POST without X-Device-Id is rejected (Doc 07 §3.1-3).
    let (status, _, body) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/telemetry/sessions/batch")
            .header(header::CONTENT_TYPE, "application/json")
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .body(Body::from(
                json!({"sessions": [minute_block(0, started)]}).to_string(),
            ))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "device_id_required");
}
