//! Shared Testcontainers harness for the TASK-003 auth suites.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic, dead_code)]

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
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_infrastructure::auth::{
    Argon2Hasher, Ed25519Issuer, PgAuthStore, RedisPairingStore, RedisRateLimiter,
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

pub const PASSWORD: &str = "correct horse battery";
pub const TEST_SEED: [u8; 32] = [9u8; 32];

pub async fn start_pg() -> (ContainerAsync<GenericImage>, String) {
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

pub async fn start_valkey() -> (ContainerAsync<GenericImage>, String) {
    let container = GenericImage::new("valkey/valkey", "8-alpine")
        .with_exposed_port(6379_u16.tcp())
        .with_wait_for(WaitFor::seconds(2))
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(6379).await.unwrap();
    (container, format!("redis://127.0.0.1:{port}"))
}

pub async fn connect(url: &str) -> PgPool {
    for _ in 0..120 {
        if let Ok(pool) = PgPoolOptions::new().max_connections(4).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

pub async fn apply_up_migrations(pool: &PgPool) {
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
        if let Err(error) = sqlx::raw_sql(&sql).execute(pool).await {
            panic!("migration {} failed: {error}", path.display());
        }
    }
}

/// Test email sender that records every (email, code) pair.
#[derive(Default, Clone)]
pub struct MockEmail {
    pub sent: Arc<Mutex<Vec<(String, String)>>>,
}

impl MockEmail {
    pub fn last_code_for(&self, email: &str) -> Option<String> {
        self.sent
            .lock()
            .unwrap()
            .iter()
            .rev()
            .find(|(to, _)| to == email)
            .map(|(_, code)| code.clone())
    }
}

#[async_trait]
impl EmailSender for MockEmail {
    async fn send_reset_code(&self, email: &str, code: &str) -> Result<(), AuthError> {
        self.sent
            .lock()
            .unwrap()
            .push((email.to_owned(), code.to_owned()));
        Ok(())
    }
}

impl Harness {
    /// Waits for the fire-and-forget reset email to record its code.
    pub async fn wait_for_code(&self, email: &str) -> String {
        for _ in 0..40 {
            if let Some(code) = self.email.last_code_for(email) {
                return code;
            }
            tokio::time::sleep(Duration::from_millis(50)).await;
        }
        panic!("reset email was never recorded for {email}");
    }
}

pub struct Harness {
    pub pool: PgPool,
    pub valkey_url: String,
    pub email: MockEmail,
    pub app: Router,
    _pg: Option<ContainerAsync<GenericImage>>,
    _valkey: Option<ContainerAsync<GenericImage>>,
}

pub async fn harness_with_ttl(access_ttl_secs: i64) -> Harness {
    let (pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let (valkey, valkey_url) = start_valkey().await;
    let mut harness = harness_for(pool, valkey_url, access_ttl_secs);
    harness._pg = Some(pg);
    harness._valkey = Some(valkey);
    harness
}

pub fn harness_for(pool: PgPool, valkey_url: String, access_ttl_secs: i64) -> Harness {
    let email = MockEmail::default();
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> =
        Arc::new(Ed25519Issuer::new(TEST_SEED, "lifeos", access_ttl_secs));
    let redis_client = redis::Client::open(valkey_url.clone()).unwrap();
    let limiter: Arc<dyn RateLimiter> = Arc::new(RedisRateLimiter::new(redis_client.clone()));
    let pairing: Arc<dyn PairingStore> = Arc::new(RedisPairingStore::new(redis_client));
    let service = AuthService::new(
        store,
        hasher,
        tokens,
        30 * 24 * 60 * 60,
        Arc::new(email.clone()),
        limiter,
        pairing,
    )
    .unwrap();
    let app = router(AppState::default().with_auth(Arc::new(service)));
    Harness {
        pool,
        valkey_url,
        email,
        app,
        _pg: None,
        _valkey: None,
    }
}

pub fn request(method: Method, uri: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder().method(method).uri(uri);
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    }
}

pub async fn send(
    app: &Router,
    request: Request<Body>,
) -> (StatusCode, axum::http::HeaderMap, Value) {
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

pub fn bearer(method: Method, uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

pub async fn register(app: &Router, email: &str) -> Value {
    let (status, headers, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": email, "password": PASSWORD, "display_name": "Test"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "register: {body}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/json"
    );
    body
}

pub async fn login(app: &Router, email: &str) -> Value {
    let (status, _, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": email, "password": PASSWORD})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "login: {body}");
    body
}

pub fn assert_unauthorized_problem(status: StatusCode, headers: &axum::http::HeaderMap) {
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert!(headers.contains_key(header::WWW_AUTHENTICATE));
}

pub async fn count(pool: &PgPool, table: &str) -> i64 {
    sqlx::query_scalar::<_, i64>(&format!("SELECT COUNT(*) FROM {table}"))
        .fetch_one(pool)
        .await
        .unwrap()
}
