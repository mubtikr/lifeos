//! TASK-107 acceptance proof:
//! AC1 — `POST /api/v1/laser/start` from the Mac pushes a server-originated
//! `laser.sync` envelope to paired sockets in under 2s (plus an APNs silent
//! push fallback), user-scoped.
//! AC2 — Adhan triggers a clean Prayer Auto-Pause that resumes after the
//! 20-minute window without recording any bypass penalty.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    path::PathBuf,
    sync::{Arc, Mutex},
    time::{Duration, Instant},
};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use chrono::{Duration as ChronoDuration, Utc};
use futures_util::StreamExt;
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::notifications::{NotificationError, PushDispatcher, PushRequest};
use lifeos_application::time_focus::{
    LaserService, LaserSyncBroadcaster, TelemetryService, TimeFocusEventPublisher,
    TimeFocusService, PRAYER_AUTO_PAUSE_MAX_MINUTES,
};
use lifeos_domain::notifications::Tier;
use lifeos_infrastructure::auth::{
    Argon2Hasher, Ed25519Issuer, PgAuthStore, RedisPairingStore, RedisRateLimiter,
};
use lifeos_infrastructure::time_focus::{
    auto_pause_at_adhan, resume_prayer_pauses, PgTimeFocusStore, SyncTimeFocusEventPublisher,
    TracingTimeFocusEventPublisher,
};
use lifeos_interface::time_focus::HubLaserSyncBroadcaster;
use lifeos_interface::ws::WsHub;
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tokio_tungstenite::tungstenite::client::IntoClientRequest;
use tokio_tungstenite::tungstenite::Message;
use tower::ServiceExt;
use uuid::Uuid;

const PASSWORD: &str = "correct horse battery";

struct NoEmail;

#[async_trait]
impl EmailSender for NoEmail {
    async fn send_reset_code(&self, _email: &str, _code: &str) -> Result<(), AuthError> {
        Ok(())
    }
}

#[derive(Default)]
struct RecordingPushes {
    requests: Mutex<Vec<PushRequest>>,
}

#[async_trait]
impl PushDispatcher for RecordingPushes {
    async fn dispatch(&self, request: &PushRequest) -> Result<(), NotificationError> {
        self.requests.lock().unwrap().push(request.clone());
        Ok(())
    }
}

struct Fixture {
    app: Router,
    pool: PgPool,
    laser_store: Arc<PgTimeFocusStore>,
    events: Arc<dyn TimeFocusEventPublisher>,
    pushes: Arc<RecordingPushes>,
    _pg: ContainerAsync<GenericImage>,
    _valkey: ContainerAsync<GenericImage>,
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

async fn connect_pg(url: &str) -> PgPool {
    for _ in 0..120 {
        if let Ok(pool) = PgPoolOptions::new().max_connections(4).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

async fn apply_up_migrations(pool: &PgPool) {
    let dir = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let mut files: Vec<PathBuf> = std::fs::read_dir(dir)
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

async fn fixture() -> Fixture {
    let (pg, url) = start_pg().await;
    let pool = connect_pg(&url).await;
    apply_up_migrations(&pool).await;
    let (valkey, valkey_url) = start_valkey().await;
    let redis = redis::Client::open(valkey_url).unwrap();
    let auth_store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new([9u8; 32], "lifeos", 900));
    let limiter: Arc<dyn RateLimiter> = Arc::new(RedisRateLimiter::new(redis.clone()));
    let pairing: Arc<dyn PairingStore> = Arc::new(RedisPairingStore::new(redis));
    let auth = AuthService::new(
        auth_store,
        hasher,
        tokens,
        30 * 24 * 60 * 60,
        Arc::new(NoEmail),
        limiter,
        pairing,
    )
    .unwrap();

    let store = Arc::new(PgTimeFocusStore::new(pool.clone()));
    let hub = Arc::new(WsHub::default());
    let broadcaster: Arc<dyn LaserSyncBroadcaster> =
        Arc::new(HubLaserSyncBroadcaster::new(Arc::clone(&hub)));
    let pushes = Arc::new(RecordingPushes::default());
    let events: Arc<dyn TimeFocusEventPublisher> = Arc::new(SyncTimeFocusEventPublisher::new(
        broadcaster,
        pushes.clone(),
        store.clone(),
    ));
    let time_focus = Arc::new(TimeFocusService::new(
        store.clone(),
        Arc::new(TracingTimeFocusEventPublisher),
    ));
    let telemetry = Arc::new(TelemetryService::new(store.clone()));
    let laser = Arc::new(
        LaserService::new(store.clone(), store.clone(), events.clone())
            .with_sync_store(store.clone()),
    );
    let app = router(
        AppState::default()
            .with_hub(hub)
            .with_auth(Arc::new(auth))
            .with_time_focus(time_focus)
            .with_telemetry(telemetry)
            .with_laser(laser),
    );
    Fixture {
        app,
        pool,
        laser_store: store,
        events,
        pushes,
        _pg: pg,
        _valkey: valkey,
    }
}

async fn send(app: &Router, request: Request<Body>) -> (StatusCode, Value) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap();
    let body = if bytes.is_empty() {
        Value::Null
    } else {
        serde_json::from_slice(&bytes).expect("non-empty bodies are JSON")
    };
    (status, body)
}

async fn register(app: &Router, email: &str) -> String {
    let (status, body) = send(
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

async fn login(app: &Router, email: &str) -> String {
    let (status, body) = send(
        app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/auth/login")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(
                json!({"email": email, "password": PASSWORD}).to_string(),
            ))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "login: {body}");
    body["access_token"].as_str().unwrap().to_owned()
}

fn post(uri: &str, token: &str, key: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .header(header::ACCEPT, "application/json")
        .header("X-Device-Id", "33333333-3333-3333-3333-333333333333")
        .header("Idempotency-Key", key)
        .body(Body::from(body.to_string()))
        .unwrap()
}

fn get(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::GET)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

fn put(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::PUT)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::from(body.to_string()))
        .unwrap()
}

async fn lock_highlight(app: &Router, token: &str, key: &str) -> Value {
    let (status, body) = send(
        app,
        post(
            "/api/v1/highlights/today",
            token,
            key,
            json!({"title": "Ship cross-device laser sync", "category": "satisfaction"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "lock highlight: {body}");
    body
}

async fn connect_ws(
    addr: std::net::SocketAddr,
    token: &str,
) -> tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>> {
    let mut request = format!("ws://{addr}/api/v1/ws")
        .into_client_request()
        .unwrap();
    request
        .headers_mut()
        .insert("authorization", format!("Bearer {token}").parse().unwrap());
    let (stream, _) = tokio_tungstenite::connect_async(request).await.unwrap();
    stream
}

async fn next_envelope(
    socket: &mut tokio_tungstenite::WebSocketStream<
        tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>,
    >,
    timeout: Duration,
) -> Value {
    let received = tokio::time::timeout(timeout, socket.next())
        .await
        .expect("envelope must arrive within the timeout")
        .unwrap()
        .unwrap();
    match received {
        Message::Text(text) => serde_json::from_str(&text).unwrap(),
        other => panic!("expected a text envelope, got {other:?}"),
    }
}

#[tokio::test]
async fn laser_start_pushes_laser_sync_to_paired_sockets_under_2s() {
    let h = fixture().await;
    let token = register(&h.app, "sync-one@example.com").await;
    let peer_token = login(&h.app, "sync-one@example.com").await;
    let foreign_token = register(&h.app, "sync-other@example.com").await;
    lock_highlight(&h.app, &token, "hl-1").await;

    // The user's iOS device has an APNs token for the silent-push fallback.
    let user_id: Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind("sync-one@example.com")
        .fetch_one(&h.pool)
        .await
        .unwrap();
    sqlx::query(
        "INSERT INTO devices (user_id, platform, apns_token) VALUES ($1, 'ios', 'apns-token-1')",
    )
    .bind(user_id)
    .execute(&h.pool)
    .await
    .unwrap();

    let listener = tokio::net::TcpListener::bind(("127.0.0.1", 0))
        .await
        .unwrap();
    let addr = listener.local_addr().unwrap();
    let served = h.app.clone();
    tokio::spawn(async move {
        axum::serve(listener, served).await.unwrap();
    });

    let mut ios = connect_ws(addr, &peer_token).await;
    let mut mac = connect_ws(addr, &token).await;
    let mut foreign = connect_ws(addr, &foreign_token).await;

    let started = Instant::now();
    let (status, body) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "laser-start-1",
            json!({"mode": "standard"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "start failed: {body}");
    assert_eq!(body["active"], true);
    let session_id = body["session"]["id"].as_str().unwrap().to_owned();

    let envelope = next_envelope(&mut ios, Duration::from_millis(2000)).await;
    let elapsed = started.elapsed();
    assert!(
        elapsed < Duration::from_millis(2000),
        "laser.sync took {elapsed:?}, must be <2s (AC1)"
    );
    assert_eq!(envelope["type"], "laser.sync");
    assert_eq!(envelope["payload"]["active"], true);
    assert_eq!(envelope["payload"]["mode"], "standard");
    assert_eq!(envelope["payload"]["session_id"], session_id);

    // The Mac's own socket receives it too (bidirectional state).
    let mac_envelope = next_envelope(&mut mac, Duration::from_millis(2000)).await;
    assert_eq!(mac_envelope["payload"]["active"], true);

    // A different user's socket receives nothing (tenancy).
    let foreign_message = tokio::time::timeout(Duration::from_millis(300), foreign.next()).await;
    assert!(
        foreign_message.is_err(),
        "foreign user must receive nothing"
    );

    // APNs silent-push fallback was dispatched for the iOS device.
    let pushes = h.pushes.requests.lock().unwrap();
    assert_eq!(pushes.len(), 1);
    assert_eq!(pushes[0].tier, Tier::SilentLog);
    assert_eq!(pushes[0].token, "apns-token-1");
    assert_eq!(pushes[0].payload["event"], "laser.sync");
    assert_eq!(pushes[0].payload["active"], true);
}

#[tokio::test]
async fn laser_complete_and_toggle_pause_push_laser_sync() {
    let h = fixture().await;
    let token = register(&h.app, "sync-complete@example.com").await;
    lock_highlight(&h.app, &token, "hl-1").await;

    let listener = tokio::net::TcpListener::bind(("127.0.0.1", 0))
        .await
        .unwrap();
    let addr = listener.local_addr().unwrap();
    let served = h.app.clone();
    tokio::spawn(async move {
        axum::serve(listener, served).await.unwrap();
    });
    let mut ios = connect_ws(addr, &token).await;

    let (status, started) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "start-A",
            json!({"mode": "deep_lock"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "start: {started}");
    let started_envelope = next_envelope(&mut ios, Duration::from_millis(2000)).await;
    assert_eq!(started_envelope["payload"]["mode"], "deep_lock");

    // Starting again with a new key is a 409; unknown mode is a 400.
    let (conflict, body) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "start-B",
            json!({"mode": "standard"}),
        ),
    )
    .await;
    assert_eq!(conflict, StatusCode::CONFLICT, "{body}");
    assert_eq!(body["code"], "laser_already_active");
    let (bad, body) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "start-C",
            json!({"mode": "turbo"}),
        ),
    )
    .await;
    assert_eq!(bad, StatusCode::BAD_REQUEST, "{body}");

    // Completing ends the session and releases the shield everywhere.
    let (status, completed) = send(
        &h.app,
        post("/api/v1/laser/complete", &token, "complete-A", json!({})),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "complete: {completed}");
    assert_eq!(completed["active"], false);
    let completed_envelope = next_envelope(&mut ios, Duration::from_millis(2000)).await;
    assert_eq!(completed_envelope["payload"]["active"], false);
    assert_eq!(
        completed_envelope["payload"]["session_id"],
        started["session"]["id"]
    );

    // Replaying the complete key is idempotent and emits nothing new.
    let (status, replay) = send(
        &h.app,
        post("/api/v1/laser/complete", &token, "complete-A", json!({})),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "replay: {replay}");
    assert_eq!(replay["replayed"], true);
    assert!(
        tokio::time::timeout(Duration::from_millis(200), ios.next())
            .await
            .is_err(),
        "replay emits no envelope"
    );

    // The existing toggle still pauses an active session and syncs.
    let (status, _) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "start-D",
            json!({"mode": "standard"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let _ = next_envelope(&mut ios, Duration::from_millis(2000)).await;
    let (status, paused) = send(
        &h.app,
        post(
            "/api/v1/laser/sessions/toggle",
            &token,
            "pause-D",
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "toggle pause: {paused}");
    assert_eq!(paused["active"], false);
    let paused_envelope = next_envelope(&mut ios, Duration::from_millis(2000)).await;
    assert_eq!(paused_envelope["payload"]["active"], false);
    assert_eq!(paused_envelope["payload"]["pause_kind"], "user");

    // Without an active session, complete is a 409 problem envelope.
    let (status, body) = send(
        &h.app,
        post("/api/v1/laser/complete", &token, "complete-E", json!({})),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "{body}");
    assert_eq!(body["code"], "no_active_laser_session");
}

#[tokio::test]
async fn laser_start_without_locked_highlight_returns_409_problem_json() {
    let h = fixture().await;
    let token = register(&h.app, "sync-nohl@example.com").await;
    let (status, body) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "start-nohl",
            json!({"mode": "standard"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "{body}");
    assert_eq!(body["code"], "no_active_highlight");
    assert_eq!(body["status"], 409);
}

#[tokio::test]
async fn prayer_pause_then_auto_resume_without_bypass_penalty() {
    let h = fixture().await;
    let token = register(&h.app, "prayer@example.com").await;
    let foreign_token = register(&h.app, "prayer-other@example.com").await;
    lock_highlight(&h.app, &token, "hl-1").await;

    // Disabled rule returns a 409 and never pauses.
    let (status, settings) = send(
        &h.app,
        get("/api/v1/laser/settings/prayer-auto-pause", &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{settings}");
    assert_eq!(settings["enabled"], false);
    let (status, started) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "start-prayer",
            json!({"mode": "standard"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{started}");
    let (status, body) = send(
        &h.app,
        post(
            "/api/v1/laser/prayer-pause",
            &token,
            "prayer-disabled",
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "{body}");
    assert_eq!(body["code"], "prayer_auto_pause_disabled");

    // Opt in, then Adhan pauses cleanly.
    let (status, settings) = send(
        &h.app,
        put(
            "/api/v1/laser/settings/prayer-auto-pause",
            &token,
            json!({"enabled": true}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{settings}");
    assert_eq!(settings["enabled"], true);
    let (status, body) = send(
        &h.app,
        get("/api/v1/laser/settings/prayer-auto-pause", &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body["enabled"], true);
    let (status, foreign_settings) = send(
        &h.app,
        get("/api/v1/laser/settings/prayer-auto-pause", &foreign_token),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(foreign_settings["enabled"], false);

    let (status, paused) = send(
        &h.app,
        post("/api/v1/laser/prayer-pause", &token, "prayer-1", json!({})),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "prayer pause: {paused}");
    assert_eq!(paused["active"], false);
    let paused_session_id = paused["session"]["id"].as_str().unwrap().to_owned();

    // The paused row carries prayer provenance and zero bypass penalties.
    let (pause_kind, bypass_logs): (Option<String>, Value) =
        sqlx::query_as("SELECT pause_kind, bypass_logs FROM laser_sessions WHERE id = $1")
            .bind(Uuid::parse_str(&paused_session_id).unwrap())
            .fetch_one(&h.pool)
            .await
            .unwrap();
    assert_eq!(pause_kind.as_deref(), Some("prayer"));
    assert_eq!(bypass_logs, json!([]));

    // Not due yet.
    let early = resume_prayer_pauses(&h.laser_store, &h.events, Utc::now())
        .await
        .unwrap();
    assert_eq!(early, 0);

    // After the 20-minute window the timer resumes on the same Highlight.
    let due_at = Utc::now() + ChronoDuration::minutes(PRAYER_AUTO_PAUSE_MAX_MINUTES + 1);
    let resumed = resume_prayer_pauses(&h.laser_store, &h.events, due_at)
        .await
        .unwrap();
    assert_eq!(resumed, 1);
    let rows: Vec<(Option<chrono::DateTime<Utc>>, Option<String>, Value)> = sqlx::query_as(
        "SELECT ended_at, pause_kind, bypass_logs FROM laser_sessions \
         WHERE (SELECT id FROM users WHERE email = $1) = user_id ORDER BY started_at ASC",
    )
    .bind("prayer@example.com")
    .fetch_all(&h.pool)
    .await
    .unwrap();
    assert_eq!(rows.len(), 2, "pause + auto-resume");
    assert!(rows[0].0.is_some(), "first session stayed paused");
    assert!(rows[1].0.is_none(), "resumed session is active");
    assert!(
        rows.iter().all(|row| row.2 == json!([])),
        "no bypass penalty recorded on either session"
    );

    // Running the job again is a no-op (the session is active).
    let again = resume_prayer_pauses(&h.laser_store, &h.events, due_at)
        .await
        .unwrap();
    assert_eq!(again, 0);
}

#[tokio::test]
async fn drift_context_returns_highlight_and_sanitized_anti_vision_excerpt() {
    let h = fixture().await;
    let token = register(&h.app, "drift@example.com").await;
    let foreign_token = register(&h.app, "drift-other@example.com").await;

    let (status, empty) = send(&h.app, get("/api/v1/laser/drift-context", &token)).await;
    assert_eq!(status, StatusCode::OK, "{empty}");
    assert!(empty["highlight_title"].is_null());
    assert_eq!(empty["highlight_incomplete"], false);
    assert!(empty["anti_vision_excerpt"].is_null());

    // Seed an Anti-Vision narrative full of whitespace/query noise.
    let noisy = format!(
        "  A doomed Tuesday   scrolling feeds?token=secret\n{}",
        "and never shipping ".repeat(30)
    );
    sqlx::query("INSERT INTO identity_profiles (user_id, anti_vision_narrative) VALUES ($1, $2)")
        .bind(
            sqlx::query_scalar::<_, Uuid>("SELECT id FROM users WHERE email = $1")
                .bind("drift@example.com")
                .fetch_one(&h.pool)
                .await
                .unwrap(),
        )
        .bind(&noisy)
        .execute(&h.pool)
        .await
        .unwrap();
    lock_highlight(&h.app, &token, "hl-1").await;

    let (status, context) = send(&h.app, get("/api/v1/laser/drift-context", &token)).await;
    assert_eq!(status, StatusCode::OK, "{context}");
    assert_eq!(context["highlight_title"], "Ship cross-device laser sync");
    assert_eq!(context["highlight_incomplete"], true);
    let excerpt = context["anti_vision_excerpt"].as_str().unwrap();
    assert!(excerpt.chars().count() <= 280, "excerpt must be capped");
    assert!(
        excerpt.starts_with("A doomed Tuesday scrolling feeds?"),
        "{excerpt}"
    );
    assert!(!excerpt.contains("  "), "whitespace collapsed");
    assert!(!excerpt.contains('\n'), "newlines collapsed");

    // Tenancy: the other user sees no Highlight and no narrative.
    let (status, foreign) = send(&h.app, get("/api/v1/laser/drift-context", &foreign_token)).await;
    assert_eq!(status, StatusCode::OK);
    assert!(foreign["highlight_title"].is_null());
    assert!(foreign["anti_vision_excerpt"].is_null());
}

#[tokio::test]
async fn prayer_auto_pause_fires_server_side_at_adhan_without_client() {
    use chrono::TimeZone;
    use chrono::Utc;
    use lifeos_domain::prayer::{CalculationMethod, Coordinates, PrayerSchedule, UtcOffsetSeconds};

    let h = fixture().await;
    let token = register(&h.app, "prayer-server@example.com").await;
    lock_highlight(&h.app, &token, "hl-server").await;
    let (status, _) = send(
        &h.app,
        put(
            "/api/v1/laser/settings/prayer-auto-pause",
            &token,
            json!({"enabled": true}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let (status, stored) = send(
        &h.app,
        put(
            "/api/v1/laser/settings/prayer-auto-pause/location",
            &token,
            json!({"latitude": 30.0444, "longitude": 31.2357, "utc_offset_seconds": 7200}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{stored}");
    assert_eq!(stored["stored"], true);
    let (status, bad) = send(
        &h.app,
        put(
            "/api/v1/laser/settings/prayer-auto-pause/location",
            &token,
            json!({"latitude": 120.0, "longitude": 31.2357, "utc_offset_seconds": 7200}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{bad}");

    let (status, started) = send(
        &h.app,
        post(
            "/api/v1/laser/start",
            &token,
            "server-adhan-start",
            json!({"mode": "standard"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{started}");

    // Compute today's real Fajr Adhan for Cairo with the same domain engine.
    let cairo = chrono_tz::Africa::Cairo;
    let local_date = Utc::now().with_timezone(&cairo).date_naive();
    let coordinates = Coordinates::new(30.0444, 31.2357).unwrap();
    let offset = UtcOffsetSeconds::new(7200).unwrap();
    let times = PrayerSchedule::for_date(local_date)
        .times(coordinates, local_date, offset, CalculationMethod::Egyptian)
        .unwrap();
    let midnight_utc = Utc.from_utc_datetime(&local_date.and_hms_opt(0, 0, 0).unwrap())
        - ChronoDuration::seconds(7200);
    let adhan_utc = midnight_utc + ChronoDuration::minutes(i64::from(times.fajr));

    // Ten minutes before Adhan nothing happens.
    let early = auto_pause_at_adhan(
        &h.laser_store,
        &h.events,
        adhan_utc - ChronoDuration::minutes(10),
    )
    .await
    .unwrap();
    assert_eq!(early, 0);
    // The server job pauses cleanly at Adhan with no client connected.
    let paused = auto_pause_at_adhan(
        &h.laser_store,
        &h.events,
        adhan_utc + ChronoDuration::seconds(5),
    )
    .await
    .unwrap();
    assert_eq!(paused, 1);
    let (pause_kind, bypass): (Option<String>, Value) = sqlx::query_as(
        "SELECT pause_kind, bypass_logs FROM laser_sessions \
         WHERE user_id = (SELECT id FROM users WHERE email = $1) \
         ORDER BY started_at DESC LIMIT 1",
    )
    .bind("prayer-server@example.com")
    .fetch_one(&h.pool)
    .await
    .unwrap();
    assert_eq!(pause_kind.as_deref(), Some("prayer"));
    assert_eq!(bypass, json!([]));
    // A second tick inside the same Adhan window never double-pauses.
    let again = auto_pause_at_adhan(
        &h.laser_store,
        &h.events,
        adhan_utc + ChronoDuration::seconds(30),
    )
    .await
    .unwrap();
    assert_eq!(again, 0);

    // The auto-resume still works afterwards for the locked Highlight.
    let resumed = resume_prayer_pauses(
        &h.laser_store,
        &h.events,
        Utc::now() + ChronoDuration::minutes(PRAYER_AUTO_PAUSE_MAX_MINUTES + 1),
    )
    .await
    .unwrap();
    assert_eq!(resumed, 1);
}
