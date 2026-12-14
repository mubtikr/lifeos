//! TASK-003 proof: six-digit password reset (15-minute TTL, 5/hour) with the
//! real Valkey limiter, and session revocation on success.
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
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore, RedisRateLimiter};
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

#[derive(Default, Clone)]
struct MockEmail {
    sent: Arc<Mutex<Vec<(String, String)>>>,
}

impl MockEmail {
    async fn wait_for_code(&self, email: &str) -> String {
        for _ in 0..40 {
            if let Some(code) = self
                .sent
                .lock()
                .unwrap()
                .iter()
                .rev()
                .find(|(to, _)| to == email)
                .map(|(_, code)| code.clone())
            {
                return code;
            }
            tokio::time::sleep(Duration::from_millis(50)).await;
        }
        panic!("reset email was never recorded for {email}");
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

struct Fixture {
    app: Router,
    email: MockEmail,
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
    let email = MockEmail::default();
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new([9u8; 32], "lifeos", 900));
    let limiter: Arc<dyn RateLimiter> = Arc::new(RedisRateLimiter::new(
        redis::Client::open(valkey_url).unwrap(),
    ));
    let service = AuthService::new(
        store,
        hasher,
        tokens,
        30 * 24 * 60 * 60,
        Arc::new(email.clone()),
        limiter,
        Arc::new(NoPairing),
    )
    .unwrap();
    Fixture {
        app: router(AppState::default().with_auth(Arc::new(service))),
        email,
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

#[tokio::test]
async fn reset_password_six_digit_flow_and_rate_limit() {
    let h = fixture().await;
    let app = &h.app;
    let email = "reset@example.com";
    let registered = register(app, email).await;
    let old_refresh = registered["refresh_token"].as_str().unwrap().to_owned();

    let (status, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/forgot-password",
            Some(json!({"email": email})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let code = h.email.wait_for_code(email).await;
    assert_eq!(code.len(), 6);

    let (status, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/reset-password",
            Some(json!({"email": email, "code": "000000", "new_password": "new password 123"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "wrong code: {body}");

    let (status, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/reset-password",
            Some(json!({"email": email, "code": code, "new_password": "new password 123"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);

    let (status, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": email, "password": PASSWORD})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "old password must die");

    let (status, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": email, "password": "new password 123"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "new password must work");

    let (status, _) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": old_refresh})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "reset revokes sessions");

    // 5/hour rule: the sixth request in the window is refused.
    for attempt in 1..=5 {
        let (status, _) = send(
            app,
            request(
                Method::POST,
                "/api/v1/auth/forgot-password",
                Some(json!({"email": "unlimited@example.com"})),
            ),
        )
        .await;
        assert_eq!(status, StatusCode::NO_CONTENT, "attempt {attempt}");
    }
    let (status, body) = send(
        app,
        request(
            Method::POST,
            "/api/v1/auth/forgot-password",
            Some(json!({"email": "unlimited@example.com"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::TOO_MANY_REQUESTS);
    assert_eq!(body["code"], "rate_limited");
}
