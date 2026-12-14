//! TASK-301 acceptance proofs: idempotent biometric ingestion (AC1), the
//! RFC 7807 edge, tenancy and the `biometric.synced` emission.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    path::PathBuf,
    sync::{
        atomic::{AtomicUsize, Ordering},
        Arc,
    },
    time::{Duration, Instant},
};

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
use lifeos_application::health_habits::ports::{HealthEvent, HealthEventPublisher};
use lifeos_application::health_habits::HealthHabitsService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::health_habits::{
    PgBiometricSampleRepository, PgHealthConditionRepository,
};
use lifeos_interface::{router, AppState};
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

/// Counts every `biometric.synced` publication so AC1 can prove exactly one.
#[derive(Clone, Default)]
struct RecordingPublisher {
    emitted: Arc<AtomicUsize>,
}

impl RecordingPublisher {
    fn count(&self) -> usize {
        self.emitted.load(Ordering::SeqCst)
    }
}

#[async_trait]
impl HealthEventPublisher for RecordingPublisher {
    async fn publish(&self, _user_id: Uuid, _event: HealthEvent) {
        self.emitted.fetch_add(1, Ordering::SeqCst);
    }
}

fn app(pool: &PgPool, publisher: RecordingPublisher) -> Router {
    let health = HealthHabitsService::new(
        Arc::new(PgBiometricSampleRepository::new(pool.clone())),
        Arc::new(PgHealthConditionRepository::new(pool.clone())),
        Arc::new(publisher),
    );
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_health_habits(Arc::new(health)),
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

fn ingest_request(
    token: &str,
    body: &Value,
    idempotency_key: Option<&str>,
    device_id: bool,
) -> Request<Body> {
    let mut builder = Request::builder()
        .method(Method::POST)
        .uri("/api/v1/integrations/biometrics/ingest")
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"));
    if device_id {
        builder = builder.header("X-Device-Id", "44444444-4444-4444-4444-444444444444");
    }
    if let Some(key) = idempotency_key {
        builder = builder.header("Idempotency-Key", key);
    }
    builder.body(Body::from(body.to_string())).unwrap()
}

fn ring_batch() -> Value {
    json!({"samples": [
        {
            "client_event_id": "ring-evt-1",
            "recorded_at": "2026-12-14T06:00:00Z",
            "metric_type": "resting_heart_rate",
            "value": 58.0,
            "unit": "bpm",
            "source": "ring"
        },
        {
            "client_event_id": "ring-evt-2",
            "recorded_at": "2026-12-14T06:00:00Z",
            "metric_type": "hrv_rmssd",
            "value": 42.5,
            "unit": "ms",
            "source": "ring"
        },
        {
            "client_event_id": "ring-evt-3",
            "recorded_at": "2026-12-14T06:00:00Z",
            "metric_type": "steps",
            "value": 120.0,
            "source": "ring"
        }
    ]})
}

/// AC1: a duplicate batch persists exactly one row per `client_event_id`,
/// answers inside the 250ms replay target, and emits `biometric.synced` once.
#[tokio::test]
async fn duplicate_client_event_id_persists_once_and_emits_once() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, publisher.clone());
    let token = register(&app, "ring@lifeos.local").await;
    let batch = ring_batch();

    let first_started = Instant::now();
    let (status, _, body) = send(&app, ingest_request(&token, &batch, Some("idem-1"), true)).await;
    let first_elapsed = first_started.elapsed();
    assert_eq!(status, StatusCode::OK, "first ingest: {body}");
    assert_eq!(body["persisted"], 3, "first batch persists three rows");
    assert_eq!(body["duplicates"], 0);

    let replay_started = Instant::now();
    let (status, _, body) = send(&app, ingest_request(&token, &batch, Some("idem-1"), true)).await;
    let replay_elapsed = replay_started.elapsed();
    assert_eq!(status, StatusCode::OK, "duplicate ingest: {body}");
    assert_eq!(body["persisted"], 0, "duplicate batch persists nothing");
    assert_eq!(body["duplicates"], 3);
    assert!(
        replay_elapsed < Duration::from_millis(250),
        "idempotent replay must answer inside the 250ms pipeline target, took {replay_elapsed:?}"
    );
    eprintln!("first ingest {first_elapsed:?}, replay {replay_elapsed:?}");

    let rows: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM biometric_samples")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(rows, 3, "exactly one TimescaleDB row per client_event_id");
    let distinct: i64 =
        sqlx::query_scalar("SELECT COUNT(DISTINCT client_event_id) FROM biometric_samples")
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(distinct, 3);
    assert_eq!(
        publisher.count(),
        1,
        "biometric.synced emits exactly once across the duplicate pair"
    );
}

#[tokio::test]
async fn ingest_requires_idempotency_key_and_device_id() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "ring@lifeos.local").await;
    let batch = ring_batch();

    let (status, headers, body) = send(&app, ingest_request(&token, &batch, None, true)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|v| v.to_str().ok()),
        Some("application/problem+json")
    );
    assert_eq!(body["code"], "idempotency_key_required");

    let (status, _, body) = send(&app, ingest_request(&token, &batch, Some("idem-1"), false)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "device_id_required");
}

#[tokio::test]
async fn ingest_rejects_unknown_metric_type() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let token = register(&app, "ring@lifeos.local").await;

    let batch = json!({"samples": [{
        "client_event_id": "ring-evt-9",
        "recorded_at": "2026-12-14T06:00:00Z",
        "metric_type": "blood_pressure",
        "value": 120.0
    }]});
    let (status, _, body) = send(&app, ingest_request(&token, &batch, Some("idem-9"), true)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");
    assert!(body["detail"]
        .as_str()
        .unwrap()
        .contains("unknown metric_type"));

    let rows: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM biometric_samples")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(rows, 0, "a rejected batch persists nothing");
}

/// Tenancy: two users may post the same `client_event_id`; neither sees the
/// other's rows (Doc 06 §2.4-10).
#[tokio::test]
async fn ingest_is_tenant_isolated() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, RecordingPublisher::default());
    let first = register(&app, "first@lifeos.local").await;
    let second = register(&app, "second@lifeos.local").await;

    let mut batch = ring_batch();
    batch["samples"] = json!([{
        "client_event_id": "shared-evt",
        "recorded_at": "2026-12-14T06:00:00Z",
        "metric_type": "spo2",
        "value": 97.0
    }]);

    let (status, _, _) = send(&app, ingest_request(&first, &batch, Some("idem-a"), true)).await;
    assert_eq!(status, StatusCode::OK);
    let (status, _, body) = send(&app, ingest_request(&second, &batch, Some("idem-b"), true)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        body["persisted"], 1,
        "the other tenant does not block this row"
    );

    let rows: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM biometric_samples")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(rows, 2, "one row per tenant for the same client_event_id");
}
