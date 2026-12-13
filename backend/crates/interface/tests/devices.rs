//! TASK-003 proofs: device registration + APNs token, Mac pairing (6-digit,
//! single-use), cross-account hijack guard, and the account JSON export.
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

const PASSWORD: &str = "correct horse battery";

struct NoEmail;

#[async_trait]
impl EmailSender for NoEmail {
    async fn send_reset_code(&self, _email: &str, _code: &str) -> Result<(), AuthError> {
        Ok(())
    }
}

struct Fixture {
    pool: PgPool,
    app: Router,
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

async fn connect(url: &str) -> PgPool {
    for _ in 0..120 {
        if let Ok(pool) = PgPoolOptions::new().max_connections(4).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

async fn fixture() -> Fixture {
    let (pg, url) = start_pg().await;
    let pool = connect(&url).await;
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
        if let Err(error) = sqlx::raw_sql(sqlx::AssertSqlSafe(sql)).execute(&pool).await {
            panic!("migration {} failed: {error}", path.display());
        }
    }
    let (valkey, valkey_url) = start_valkey().await;
    let redis = redis::Client::open(valkey_url).unwrap();
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new([9u8; 32], "lifeos", 900));
    let limiter: Arc<dyn RateLimiter> = Arc::new(RedisRateLimiter::new(redis.clone()));
    let pairing: Arc<dyn PairingStore> = Arc::new(RedisPairingStore::new(redis));
    let service = AuthService::new(
        store,
        hasher,
        tokens,
        30 * 24 * 60 * 60,
        Arc::new(NoEmail),
        limiter,
        pairing,
    )
    .unwrap();
    Fixture {
        pool,
        app: router(AppState::default().with_auth(Arc::new(service))),
        _pg: pg,
        _valkey: valkey,
    }
}

fn request(method: Method, uri: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder().method(method).uri(uri);
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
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

async fn register(app: &Router, email: &str) -> Value {
    let (status, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": email, "password": PASSWORD})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "register: {body}");
    body
}

fn register_device(token: &str, device_id: uuid::Uuid, apns: &str) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
        .uri("/api/v1/devices/register")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .header(header::CONTENT_TYPE, "application/json")
        .header("x-device-id", device_id.to_string())
        .body(Body::from(
            json!({"platform": "ios", "apns_token": apns}).to_string(),
        ))
        .unwrap()
}

async fn count(pool: &PgPool, table: &str) -> i64 {
    sqlx::query_scalar::<_, i64>(sqlx::AssertSqlSafe(format!("SELECT COUNT(*) FROM {table}")))
        .fetch_one(pool)
        .await
        .unwrap()
}

#[tokio::test]
async fn device_registration_apns_and_mac_pairing() {
    let h = fixture().await;
    let app = &h.app;
    let registered = register(app, "pair@example.com").await;
    let access = registered["access_token"].as_str().unwrap().to_owned();
    let iphone_id = uuid::Uuid::new_v4();

    let (status, body) = send(app, register_device(&access, iphone_id, "a2-token")).await;
    assert_eq!(status, StatusCode::OK, "register device: {body}");
    let stored: (String, Option<String>) =
        sqlx::query_as("SELECT platform, apns_token FROM devices WHERE id = $1")
            .bind(iphone_id)
            .fetch_one(&h.pool)
            .await
            .unwrap();
    assert_eq!(stored.0, "ios");
    assert_eq!(stored.1.as_deref(), Some("a2-token"));

    let pair_start = Request::builder()
        .method(Method::POST)
        .uri("/api/v1/devices/pair/start")
        .header(header::AUTHORIZATION, format!("Bearer {access}"))
        .body(Body::empty())
        .unwrap();
    let (status, started) = send(app, pair_start).await;
    assert_eq!(status, StatusCode::OK, "pair start: {started}");
    let code = started["code"].as_str().unwrap().to_owned();
    assert_eq!(code.len(), 6);
    assert_eq!(started["expires_in"], 600);

    let (status, rejected) = send(
        app,
        request(
            Method::POST,
            "/api/v1/devices/pair/confirm",
            Some(json!({"code": "123", "platform": "macos"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "bad code: {rejected}");

    let (status, confirmed) = send(
        app,
        request(
            Method::POST,
            "/api/v1/devices/pair/confirm",
            Some(json!({"code": code, "platform": "macos"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "pair confirm: {confirmed}");
    assert_eq!(confirmed["token_type"], "Bearer");
    assert!(confirmed["device_id"].is_string());
    assert_eq!(count(&h.pool, "devices").await, 2);
    let mac_refresh = confirmed["refresh_token"].as_str().unwrap().to_owned();

    let (status, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": mac_refresh})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "paired device can refresh");
}

#[tokio::test]
async fn device_registration_cannot_hijack_another_account() {
    let h = fixture().await;
    let app = &h.app;
    let first = register(app, "device-owner@example.com").await;
    let second = register(app, "device-attacker@example.com").await;
    let owner_token = first["access_token"].as_str().unwrap().to_owned();
    let attacker_token = second["access_token"].as_str().unwrap().to_owned();
    let device_id = uuid::Uuid::new_v4();

    let (status, _) = send(app, register_device(&owner_token, device_id, "owner-token")).await;
    assert_eq!(status, StatusCode::OK);
    let (status, body) = send(
        app,
        register_device(&attacker_token, device_id, "hijack-token"),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "hijack must fail: {body}");

    let owner: (uuid::Uuid, Option<String>) =
        sqlx::query_as("SELECT user_id, apns_token FROM devices WHERE id = $1")
            .bind(device_id)
            .fetch_one(&h.pool)
            .await
            .unwrap();
    assert_eq!(
        owner.1.as_deref(),
        Some("owner-token"),
        "owner row untouched"
    );
    let owner_id: uuid::Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind("device-owner@example.com")
        .fetch_one(&h.pool)
        .await
        .unwrap();
    assert_eq!(owner.0, owner_id);
}

#[tokio::test]
async fn account_export_is_full_json_without_secrets() {
    let h = fixture().await;
    let app = &h.app;
    let registered = register(app, "export@example.com").await;
    let access = registered["access_token"].as_str().unwrap().to_owned();
    let user_id: uuid::Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind("export@example.com")
        .fetch_one(&h.pool)
        .await
        .unwrap();
    sqlx::query("INSERT INTO devices (user_id, platform, apns_token) VALUES ($1, 'ios', 'tok')")
        .bind(user_id)
        .execute(&h.pool)
        .await
        .unwrap();

    let export = Request::builder()
        .method(Method::GET)
        .uri("/api/v1/account/export")
        .header(header::AUTHORIZATION, format!("Bearer {access}"))
        .body(Body::empty())
        .unwrap();
    let (status, body) = send(app, export).await;
    assert_eq!(status, StatusCode::OK, "export: {body}");
    assert_eq!(body["users"][0]["email"], "export@example.com");
    assert!(body["users"][0].get("password_hash_argon2id").is_none());
    assert_eq!(body["devices"][0]["apns_token"], "tok");
    assert!(body.get("refresh_tokens").is_none());
    assert!(body.get("password_reset_codes").is_none());
    assert!(body.get("life_pillars").is_some());
}
