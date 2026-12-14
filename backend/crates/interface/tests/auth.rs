//! TASK-003 PR-A acceptance proofs: auth roundtrip, refresh rotation (AC1),
//! cascading account deletion with 401-after-delete (AC3), and the RFC 7807
//! guarantees of the HTTP edge.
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
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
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

fn service(pool: &PgPool, access_ttl_secs: i64) -> Arc<AuthService> {
    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> =
        Arc::new(Ed25519Issuer::new(TEST_SEED, "lifeos", access_ttl_secs));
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

fn app(pool: &PgPool) -> Router {
    router(AppState::default().with_auth(service(pool, 900)))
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

fn assert_unauthorized_problem(status: StatusCode, headers: &axum::http::HeaderMap) {
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert!(headers.contains_key(header::WWW_AUTHENTICATE));
}

async fn register(app: &Router, email: &str) -> Value {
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

async fn login(app: &Router, email: &str) -> Value {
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

fn bearer(method: Method, uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

#[tokio::test]
async fn register_login_logout_roundtrip() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);

    let registered = register(&app, "roundtrip@example.com").await;
    assert_eq!(registered["token_type"], "Bearer");
    assert_eq!(registered["expires_in"], 900);
    assert!(registered["access_token"]
        .as_str()
        .is_some_and(|t| !t.is_empty()));

    let (status, headers, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/login",
            Some(json!({"email": "roundtrip@example.com", "password": "wrong-password"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert!(headers.contains_key(header::WWW_AUTHENTICATE));
    assert_eq!(body["code"], "invalid_credentials");
    assert_eq!(body["instance"], "/api/v1/auth/login");

    let logged_in = login(&app, "roundtrip@example.com").await;
    assert_eq!(logged_in["token_type"], "Bearer");
    assert_eq!(logged_in["expires_in"], 900);
    let refresh = logged_in["refresh_token"].as_str().unwrap().to_owned();

    for _ in 0..2 {
        let (status, _, _) = send(
            &app,
            request(
                Method::POST,
                "/api/v1/auth/logout",
                Some(json!({"refresh_token": refresh})),
            ),
        )
        .await;
        assert_eq!(status, StatusCode::NO_CONTENT, "logout must be idempotent");
    }

    let (status, _, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": refresh})),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "logout must revoke: {body}"
    );
}

#[tokio::test]
async fn refresh_rotates_and_reuse_revokes_family() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);

    register(&app, "rotate@example.com").await;
    // AC1's literal sequence: "logging in and refreshing".
    let first = login(&app, "rotate@example.com").await["refresh_token"]
        .as_str()
        .unwrap()
        .to_owned();

    let (status, _, rotated) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": first})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "first refresh: {rotated}");
    assert_eq!(rotated["token_type"], "Bearer");
    assert_eq!(rotated["expires_in"], 900);
    let second = rotated["refresh_token"].as_str().unwrap().to_owned();
    assert_ne!(first, second, "rotation must issue a new secret");

    let revoked: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM refresh_tokens WHERE revoked_at IS NOT NULL")
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(revoked, 1, "the rotated token row must be revoked");

    let (status, headers, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": first})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "replay must fail: {body}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "token_reuse");

    let (status, _, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": second})),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "reuse must revoke the whole family, including the newest token: {body}"
    );
}

#[tokio::test]
async fn delete_account_purges_every_user_table_and_jwt_calls_return_401() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);

    let registered = register(&app, "delete@example.com").await;
    let access = registered["access_token"].as_str().unwrap().to_owned();
    let refresh = registered["refresh_token"].as_str().unwrap().to_owned();
    let user_id: uuid::Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind("delete@example.com")
        .fetch_one(&pool)
        .await
        .unwrap();

    sqlx::query("INSERT INTO devices (user_id, platform, apns_token) VALUES ($1, 'ios', 'token')")
        .bind(user_id)
        .execute(&pool)
        .await
        .unwrap();
    sqlx::query("INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1, 'health')")
        .bind(user_id)
        .execute(&pool)
        .await
        .unwrap();

    let user_tables: Vec<String> = sqlx::query_scalar(
        "SELECT table_name::text FROM information_schema.columns \
         WHERE table_schema = 'public' AND column_name = 'user_id' ORDER BY table_name",
    )
    .fetch_all(&pool)
    .await
    .unwrap();
    assert!(
        user_tables.len() >= 53,
        "expected every module table to carry user_id, got {}",
        user_tables.len()
    );
    for table in &user_tables {
        let rows: i64 =
            sqlx::query_scalar(sqlx::AssertSqlSafe(format!("SELECT COUNT(*) FROM {table}")))
                .fetch_one(&pool)
                .await
                .unwrap();
        if table != "life_pillars"
            && table != "devices"
            && table != "refresh_tokens"
            && table != "users"
        {
            continue;
        }
        assert!(rows >= 1, "{table} should hold the seeded account rows");
    }

    let (status, _, _) = send(&app, bearer(Method::DELETE, "/api/v1/account", &access)).await;
    assert_eq!(status, StatusCode::NO_CONTENT);

    for table in &user_tables {
        let rows: i64 =
            sqlx::query_scalar(sqlx::AssertSqlSafe(format!("SELECT COUNT(*) FROM {table}")))
                .fetch_one(&pool)
                .await
                .unwrap();
        assert_eq!(rows, 0, "{table} was not purged by the account deletion");
    }
    // Mostly-empty tables would pass vacuously: prove every FK into `users`
    // still cascades, so AC3 cannot regress into a silent orphan.
    let non_cascade: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM pg_constraint c \
         WHERE c.contype = 'f' AND c.confrelid = 'users'::regclass AND c.confdeltype <> 'c'",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(non_cascade, 0, "every users FK must be ON DELETE CASCADE");

    let (status, headers, body) =
        send(&app, bearer(Method::DELETE, "/api/v1/account", &access)).await;
    assert_unauthorized_problem(status, &headers);
    assert_eq!(body["code"], "invalid_token");
    assert_eq!(body["status"], 401);

    let (status, headers, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/refresh",
            Some(json!({"refresh_token": refresh})),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "refresh after delete: {body}"
    );
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
}

#[tokio::test]
async fn edge_rejections_are_rfc7807_and_extractor_rejects_bad_tokens() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let _ = register(&app, "edge@example.com").await;

    // Malformed JSON must not fall back to axum's plain-text 400.
    let malformed = Request::builder()
        .method(Method::POST)
        .uri("/api/v1/auth/login")
        .header(header::CONTENT_TYPE, "application/json")
        .body(Body::from("{not json"))
        .unwrap();
    let (status, headers, body) = send(&app, malformed).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "invalid_request");

    // 404 and 405 carry problem documents too.
    let (status, headers, _) = send(&app, request(Method::GET, "/api/v1/nope", None)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    let (status, headers, _) = send(&app, request(Method::GET, "/api/v1/auth/login", None)).await;
    assert_eq!(status, StatusCode::METHOD_NOT_ALLOWED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );

    // Missing / wrong-scheme / garbage / foreign-seed tokens.
    let (status, headers, _) = send(&app, request(Method::DELETE, "/api/v1/account", None)).await;
    assert_unauthorized_problem(status, &headers);
    let basic = Request::builder()
        .method(Method::DELETE)
        .uri("/api/v1/account")
        .header(header::AUTHORIZATION, "Basic dXNlcjpwYXNz")
        .body(Body::empty())
        .unwrap();
    let (status, _, _) = send(&app, basic).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    let (status, _, _) = send(&app, bearer(Method::DELETE, "/api/v1/account", "not-a-jwt")).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);

    let foreign = Ed25519Issuer::new([1u8; 32], "lifeos", 900);
    let (foreign_token, _) = foreign.issue_access(uuid::Uuid::new_v4()).unwrap();
    let (status, headers, body) = send(
        &app,
        bearer(Method::DELETE, "/api/v1/account", &foreign_token),
    )
    .await;
    assert_unauthorized_problem(status, &headers);
    assert_eq!(body["code"], "invalid_token");

    // Expired access token: distinct code so the client knows to refresh.
    let expired_app = router(AppState::default().with_auth(service(&pool, 0)));
    let expired = register(&expired_app, "expired@example.com").await;
    let expired_token = expired["access_token"].as_str().unwrap();
    let (status, headers, body) = send(
        &expired_app,
        bearer(Method::DELETE, "/api/v1/account", expired_token),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "token_expired");

    // Unconfigured instance: 503 problem, not an empty body.
    let bare = router(AppState::default());
    let (status, headers, body) =
        send(&bare, request(Method::DELETE, "/api/v1/account", None)).await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "auth_unavailable");
}

#[tokio::test]
async fn register_rejects_invalid_credentials() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);

    let (status, _, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": "not-an-email", "password": PASSWORD})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "invalid_request");

    let (status, _, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": "short@example.com", "password": "short"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "invalid_request");

    register(&app, "dup@example.com").await;
    let (status, _, body) = send(
        &app,
        request(
            Method::POST,
            "/api/v1/auth/register",
            Some(json!({"email": "dup@example.com", "password": PASSWORD})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(body["code"], "email_taken");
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
