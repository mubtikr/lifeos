//! TASK-103A acceptance proofs: the Daily Highlight lifecycle (AC1), the
//! Evening Memory Anchor + weekly filmstrip (AC1), idempotent offline replay
//! (AC2), optimistic-version `409` with the latest payload, tenancy and the
//! RFC 7807 contract of the time/focus edge.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, sync::Arc, time::Duration};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::time_focus::ports::{PhotoUploadSigner, SignedDownload, SignedUpload};
use lifeos_application::time_focus::{TimeFocusError, TimeFocusService};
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

struct TestSigner;

impl PhotoUploadSigner for TestSigner {
    fn sign_put(
        &self,
        photo_key: &str,
        content_type: &str,
        expires_in: Duration,
    ) -> Result<SignedUpload, TimeFocusError> {
        Ok(SignedUpload {
            upload_url: format!("https://r2.example/{photo_key}?type={content_type}"),
            expires_at: chrono::Utc::now() + chrono::Duration::from_std(expires_in).unwrap(),
        })
    }

    fn sign_get(
        &self,
        photo_key: &str,
        expires_in: Duration,
    ) -> Result<SignedDownload, TimeFocusError> {
        Ok(SignedDownload {
            download_url: format!("https://r2.example/{photo_key}?signed=get"),
            expires_at: chrono::Utc::now() + chrono::Duration::from_std(expires_in).unwrap(),
        })
    }
}

fn time_focus_service(pool: &PgPool, with_signer: bool) -> Arc<TimeFocusService> {
    let service = TimeFocusService::new(
        Arc::new(PgTimeFocusStore::new(pool.clone())),
        Arc::new(TracingTimeFocusEventPublisher),
    );
    let service = if with_signer {
        service.with_photo_signer(Arc::new(TestSigner))
    } else {
        service
    };
    Arc::new(service)
}

fn app(pool: &PgPool, with_signer: bool) -> Router {
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_time_focus(time_focus_service(pool, with_signer)),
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

fn assert_problem(headers: &axum::http::HeaderMap, body: &Value, code: &str) {
    let content_type = headers
        .get(header::CONTENT_TYPE)
        .and_then(|value| value.to_str().ok())
        .unwrap_or_default();
    assert!(
        content_type.starts_with("application/problem+json"),
        "expected RFC 7807 content type, got {content_type}"
    );
    assert_eq!(body["code"], code, "problem code: {body}");
}

fn highlight_body(title: &str) -> Value {
    json!({"title": title, "category": "satisfaction"})
}

async fn lock_highlight(app: &Router, token: &str, key: &str) -> Value {
    let (status, _, body) = send(
        app,
        write(
            "/api/v1/highlights/today",
            token,
            Method::POST,
            highlight_body("Ship the Memory Strip API"),
            Some(key),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "lock: {body}");
    body
}

async fn anchor_body(app: &Router, token: &str, key: &str) -> (StatusCode, Value) {
    let (status, _, body) = send(
        app,
        write(
            "/api/v1/memory-anchors",
            token,
            Method::POST,
            json!({
                "sentence": "Walked the corniche at Maghrib with baba.",
                "energy_rating": 4,
                "focus_rating": 5
            }),
            Some(key),
        ),
    )
    .await;
    (status, body)
}

#[tokio::test]
async fn evening_shutdown_persists_anchor_and_week_filmstrip_returns_seven_ordered_slots() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "shutdown@lifeos.local").await;

    // A user locks a Highlight with category = satisfaction.
    let locked = lock_highlight(&app, &token, "lock-ac1").await;
    assert_eq!(locked["highlight"]["category"], "satisfaction");
    assert_eq!(locked["highlight"]["status"], "locked");

    // Completing the Evening Shutdown with 1 sentence + energy/focus ratings.
    let (status, anchor) = anchor_body(&app, &token, "anchor-ac1").await;
    assert_eq!(status, StatusCode::CREATED, "anchor: {anchor}");
    assert_eq!(anchor["anchor"]["energy_rating"], 4);
    assert_eq!(anchor["anchor"]["focus_rating"], 5);

    // The weekly filmstrip returns 7 ordered day slots.
    let (status, _, strip) = send(&app, read("/api/v1/memory-anchors?range=week", &token)).await;
    assert_eq!(status, StatusCode::OK, "filmstrip: {strip}");
    let slots = strip["slots"].as_array().unwrap();
    assert_eq!(slots.len(), 7, "AC1: 7 ordered day slots");
    let dates: Vec<&str> = slots
        .iter()
        .map(|slot| slot["date"].as_str().unwrap())
        .collect();
    let mut ordered = dates.clone();
    ordered.sort_unstable();
    assert_eq!(dates, ordered, "slots are oldest first");
    assert_eq!(
        dates.last().copied(),
        anchor["anchor"]["date"].as_str(),
        "the strip ends on the anchor's day"
    );
    assert_eq!(
        slots[6]["anchor"]["sentence"],
        "Walked the corniche at Maghrib with baba."
    );
    assert_eq!(
        slots[0]["anchor"],
        Value::Null,
        "empty days stay null slots"
    );

    // The Evening Shutdown closes the Highlight through the versioned PATCH.
    let (status, _, completed) = send(
        &app,
        write(
            "/api/v1/highlights/today",
            &token,
            Method::PATCH,
            json!({
                "version": locked["highlight"]["version"],
                "title": "Ship the Memory Strip API",
                "category": "satisfaction",
                "status": "completed"
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "complete: {completed}");
    assert_eq!(completed["highlight"]["status"], "completed");
    assert!(completed["highlight"]["completed_at"].is_string());
}

#[tokio::test]
async fn replayed_anchor_post_with_same_idempotency_key_creates_no_duplicate() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "replay@lifeos.local").await;

    let (first_status, first) = anchor_body(&app, &token, "offline-anchor-1").await;
    assert_eq!(first_status, StatusCode::CREATED);
    // A replayed offline POST with identical Idempotency-Key.
    let (second_status, second) = anchor_body(&app, &token, "offline-anchor-1").await;
    assert_eq!(second_status, StatusCode::OK, "replay: {second}");
    assert_eq!(second["replayed"], true);
    assert_eq!(second["anchor"]["id"], first["anchor"]["id"]);

    let count: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM memory_anchors WHERE user_id = \
                                        (SELECT id FROM users WHERE email = 'replay@lifeos.local')",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(count, 1, "AC2: no duplicate row is created");
}

#[tokio::test]
async fn stale_version_update_returns_conflict_with_the_latest_payload() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "conflict@lifeos.local").await;
    let locked = lock_highlight(&app, &token, "lock-conflict").await;
    let version = locked["highlight"]["version"].clone();

    let (status, _, fresh) = send(
        &app,
        write(
            "/api/v1/highlights/today",
            &token,
            Method::PATCH,
            json!({"version": version, "title": "Renamed", "category": "joy"}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "fresh update: {fresh}");

    let (status, headers, body) = send(
        &app,
        write(
            "/api/v1/highlights/today",
            &token,
            Method::PATCH,
            json!({"version": version, "title": "Stale edit", "category": "joy"}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "stale version: {body}");
    assert_problem(&headers, &body, "version_conflict");
    assert_eq!(
        body["latest"]["title"], "Renamed",
        "409 carries the latest server payload (task requirement)"
    );
    assert_eq!(body["latest"]["version"], fresh["highlight"]["version"]);
}

#[tokio::test]
async fn missing_idempotency_key_returns_400_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "nokey@lifeos.local").await;
    let (status, headers, body) = send(
        &app,
        write(
            "/api/v1/memory-anchors",
            &token,
            Method::POST,
            json!({"sentence": "A distinct Tuesday"}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_problem(&headers, &body, "idempotency_key_required");
}

#[tokio::test]
async fn missing_device_id_returns_400_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "nodevice@lifeos.local").await;
    let (status, headers, body) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/highlights/today")
            .header(header::CONTENT_TYPE, "application/json")
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .header("Idempotency-Key", "no-device")
            .body(Body::from(highlight_body("No device").to_string()))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_problem(&headers, &body, "device_id_required");
}

#[tokio::test]
async fn unauthenticated_requests_return_401_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let (status, _, body) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/highlights/today")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(highlight_body("No JWT").to_string()))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "{body}");
}

#[tokio::test]
async fn invalid_ratings_and_future_days_are_rejected() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "validation@lifeos.local").await;

    let (status, headers, body) = send(
        &app,
        write(
            "/api/v1/memory-anchors",
            &token,
            Method::POST,
            json!({"sentence": "A distinct Tuesday", "energy_rating": 6}),
            Some("bad-rating"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_problem(&headers, &body, "invalid_request");

    let (status, headers, body) = send(
        &app,
        write(
            "/api/v1/memory-anchors",
            &token,
            Method::POST,
            json!({"sentence": "   "}),
            Some("blank-sentence"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_problem(&headers, &body, "invalid_request");

    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/highlights/today",
            &token,
            Method::POST,
            json!({"title": "Tomorrow's plan", "category": "joy", "date": "2030-01-01"}),
            Some("future-day"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
}

#[tokio::test]
async fn filmstrip_windows_are_validated_and_tenanted() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "strip@lifeos.local").await;
    anchor_body(&app, &token, "strip-anchor").await;

    // Month windows are explicit and ordered.
    let (status, _, month) = send(
        &app,
        read("/api/v1/memory-anchors?range=month&date=2026-11-30", &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "month: {month}");
    assert_eq!(month["slots"].as_array().unwrap().len(), 30);
    assert_eq!(month["from"], "2026-11-01");
    assert_eq!(month["to"], "2026-11-30");
    assert_eq!(month["range"], "month");

    let (status, headers, body) =
        send(&app, read("/api/v1/memory-anchors?range=year", &token)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_problem(&headers, &body, "invalid_request");

    // Tenancy: a second user sees an empty strip and cannot touch the first's row.
    let other = register(&app, "strip-other@lifeos.local").await;
    let (status, _, strip) = send(&app, read("/api/v1/memory-anchors?range=week", &other)).await;
    assert_eq!(status, StatusCode::OK);
    assert!(
        strip["slots"]
            .as_array()
            .unwrap()
            .iter()
            .all(|slot| slot["anchor"] == Value::Null),
        "user B sees nothing of user A's anchors"
    );
    let (status, _, body) = send(
        &app,
        write(
            "/api/v1/highlights/today",
            &other,
            Method::PATCH,
            json!({"version": 1, "title": "Hijack", "category": "joy"}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
}

#[tokio::test]
async fn photo_upload_returns_presigned_put_and_degrades_without_a_signer() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let signed_app = app(&pool, true);
    let token = register(&signed_app, "photo@lifeos.local").await;
    let (status, _, upload) = send(
        &signed_app,
        write(
            "/api/v1/memory-anchors/photo-upload",
            &token,
            Method::POST,
            json!({"content_type": "image/jpeg", "byte_length": 2048}),
            Some("photo-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "upload: {upload}");
    let key = upload["photo_r2_key"].as_str().unwrap();
    assert!(
        key.starts_with("memory-anchors/"),
        "tenant-scoped key: {key}"
    );
    assert!(
        upload["upload_url"].as_str().unwrap().contains(key),
        "the URL signs the key"
    );
    assert!(upload["expires_at"].is_string());

    let (status, headers, body) = send(
        &signed_app,
        write(
            "/api/v1/memory-anchors/photo-upload",
            &token,
            Method::POST,
            json!({"content_type": "application/pdf", "byte_length": 2048}),
            Some("photo-pdf"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_problem(&headers, &body, "invalid_request");

    let unsigned_app = app(&pool, false);
    let (status, headers, body) = send(
        &unsigned_app,
        write(
            "/api/v1/memory-anchors/photo-upload",
            &token,
            Method::POST,
            json!({"content_type": "image/png", "byte_length": 2048}),
            Some("photo-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE, "{body}");
    assert_problem(&headers, &body, "not_configured");
}

#[tokio::test]
async fn highlights_range_and_anchor_detail_update_delete_and_photo_flow() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, true);
    let token = register(&app, "highlights-anchors@lifeos.local").await;
    let foreign = register(&app, "highlights-anchors-other@lifeos.local").await;

    // Lock today's Highlight, then read it back by day and range.
    let locked = lock_highlight(&app, &token, "lock-range").await;
    let highlight_id = locked["highlight"]["id"].as_str().unwrap().to_owned();
    let day = locked["highlight"]["date"].as_str().unwrap().to_owned();
    let (status, _, today) = send(&app, read("/api/v1/highlights/today", &token)).await;
    assert_eq!(status, StatusCode::OK, "highlight day: {today}");
    assert_eq!(today["date"], day);
    assert_eq!(today["highlight"]["id"], highlight_id);

    let (status, _, range) = send(
        &app,
        read(
            &format!("/api/v1/highlights/range?from={day}&to={day}"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "highlight range: {range}");
    assert_eq!(range["from"], day);
    assert_eq!(range["to"], day);
    assert_eq!(range["highlights"].as_array().unwrap().len(), 1);
    assert_eq!(range["highlights"][0]["id"], highlight_id);

    // Invalid date formats and inverted ranges are rejected.
    let (status, headers, body) = send(
        &app,
        read(
            "/api/v1/highlights/range?from=2026-12-20&to=2026-12-10",
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "inverted range: {body}");
    assert_problem(&headers, &body, "invalid_request");
    let (status, _, body) = send(
        &app,
        read(
            "/api/v1/highlights/range?from=2025-01-01&to=2026-12-31",
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "oversized range: {body}");
    let (status, _, body) = send(&app, read("/api/v1/highlights/today?date=nope", &token)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "bad day: {body}");

    // Save the Memory Anchor, then fetch today's anchor and the day detail.
    let (anchor_status, anchor) = anchor_body(&app, &token, "anchor-detail").await;
    assert_eq!(anchor_status, StatusCode::CREATED, "anchor: {anchor}");
    let anchor_id = anchor["anchor"]["id"].as_str().unwrap().to_owned();
    let (status, _, today_anchor) = send(&app, read("/api/v1/memory-anchors/today", &token)).await;
    assert_eq!(status, StatusCode::OK, "anchor today: {today_anchor}");
    assert_eq!(today_anchor["anchor"]["id"], anchor_id);

    let (status, _, detail) = send(
        &app,
        read(&format!("/api/v1/memory-anchors/{anchor_id}"), &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "anchor detail: {detail}");
    assert_eq!(
        detail["sentence"],
        "Walked the corniche at Maghrib with baba."
    );

    // Tenancy and malformed ids never expose another user's anchor.
    let (status, headers, body) = send(
        &app,
        read(&format!("/api/v1/memory-anchors/{anchor_id}"), &foreign),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "foreign anchor: {body}");
    assert_problem(&headers, &body, "not_found");
    let (status, _, body) = send(&app, read("/api/v1/memory-anchors/not-a-uuid", &token)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "bad id: {body}");

    // PATCH replaces the content, increments version, and rejects bad ratings.
    let (status, _, body) = send(
        &app,
        write(
            &format!("/api/v1/memory-anchors/{anchor_id}"),
            &token,
            Method::PATCH,
            json!({
                "sentence": "Sat on the balcony with tea and watched the Nile.",
                "photo_r2_key": "anchors/balcony.jpg",
                "energy_rating": 5,
                "focus_rating": 2
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "patch anchor: {body}");
    assert_eq!(
        body["sentence"],
        "Sat on the balcony with tea and watched the Nile."
    );
    assert_eq!(body["photo_r2_key"], "anchors/balcony.jpg");
    assert_eq!(body["energy_rating"], 5);
    assert_eq!(body["focus_rating"], 2);
    assert_eq!(
        body["version"].as_i64().unwrap(),
        detail["version"].as_i64().unwrap() + 1
    );
    let (status, headers, bad_rating) = send(
        &app,
        write(
            &format!("/api/v1/memory-anchors/{anchor_id}"),
            &token,
            Method::PATCH,
            json!({"sentence": "Valid sentence.", "energy_rating": 9}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "bad rating: {bad_rating}");
    assert_problem(&headers, &bad_rating, "invalid_request");
    let (status, _, body) = send(
        &app,
        write(
            &format!("/api/v1/memory-anchors/{anchor_id}"),
            &foreign,
            Method::PATCH,
            json!({"sentence": "Hijack attempt."}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "foreign patch: {body}");

    // The photo endpoint returns a short-lived signed GET URL.
    let (status, _, photo) = send(
        &app,
        read(&format!("/api/v1/memory-anchors/{anchor_id}/photo"), &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "photo download: {photo}");
    assert_eq!(
        photo["download_url"],
        "https://r2.example/anchors/balcony.jpg?signed=get"
    );
    assert!(photo["expires_at"].is_string());
    let (status, _, body) = send(
        &app,
        read(
            &format!("/api/v1/memory-anchors/{anchor_id}/photo"),
            &foreign,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "foreign photo: {body}");

    // DELETE removes the anchor; a second delete is a 404.
    let (status, _, body) = send(
        &app,
        write(
            &format!("/api/v1/memory-anchors/{anchor_id}"),
            &token,
            Method::DELETE,
            Value::Null,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT, "delete anchor: {body}");
    let (status, _, body) = send(
        &app,
        write(
            &format!("/api/v1/memory-anchors/{anchor_id}"),
            &token,
            Method::DELETE,
            Value::Null,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "second delete: {body}");
    let (status, _, body) = send(
        &app,
        read(&format!("/api/v1/memory-anchors/{anchor_id}"), &token),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "deleted anchor: {body}");
}
