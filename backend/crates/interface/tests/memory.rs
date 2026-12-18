//! TASK-406 acceptance proofs over the real HTTP router + PostgreSQL/pgvector
//! Testcontainer: fact CRUD, Current Truth vs Historical scopes, 1-tap
//! Pin/Unpin, tenancy isolation, RFC 7807 edges and the OpenAPI contract.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use std::time::Duration;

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
use lifeos_application::memory::ports::Embedder;
use lifeos_application::memory::service::{MemoryPorts, MemoryService};
use lifeos_domain::memory::MemoryError;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::memory::{
    PgMemoryRepository, PgModuleSnapshotReader, PgRecentTurnsReader,
};
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::postgres::PgPoolOptions;
use sqlx::PgPool;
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
    let migrations = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations)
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

async fn start_db() -> (ContainerAsync<GenericImage>, PgPool) {
    let (container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    (container, pool)
}

struct StubEmbedder {
    fail: AtomicBool,
}

#[async_trait]
impl Embedder for StubEmbedder {
    async fn embed(&self, texts: &[String]) -> Result<Vec<Vec<f32>>, MemoryError> {
        if self.fail.load(Ordering::SeqCst) {
            return Err(MemoryError::Embedder("worker down".to_owned()));
        }
        Ok(texts
            .iter()
            .map(|text| {
                let mut vector = vec![0.0_f32; 1024];
                let hash: usize = text.bytes().map(usize::from).sum();
                vector[hash % 1024] = 1.0;
                vector
            })
            .collect())
    }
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

fn build_harness(pool: &PgPool, fail_embedder: bool) -> (Router, Arc<StubEmbedder>) {
    let embedder = Arc::new(StubEmbedder {
        fail: AtomicBool::new(fail_embedder),
    });
    let service = Arc::new(MemoryService::new(MemoryPorts {
        repo: Arc::new(PgMemoryRepository::new(pool.clone())),
        embedder: embedder.clone(),
        snapshots: Arc::new(PgModuleSnapshotReader::new(pool.clone())),
        turns: Arc::new(PgRecentTurnsReader::new(pool.clone())),
    }));
    let router = router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_memory(service),
    );
    (router, embedder)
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

async fn user_id_by_email(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>("SELECT id FROM users WHERE email = $1")
        .bind(email)
        .fetch_one(pool)
        .await
        .unwrap()
}

fn authorized(method: Method, uri: &str, token: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"));
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    }
}

async fn ingest(app: &Router, token: &str, text: &str) -> Value {
    let (status, _, body) = send(
        app,
        authorized(
            Method::POST,
            "/api/v1/memory/facts",
            token,
            Some(json!({
                "fact_text": text,
                "pillar_key": "deen",
                "importance": "0.8",
                "source_modality": "chat",
                "participants": ["Ali", " Mona "]
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "ingest: {body}");
    body
}

#[tokio::test]
async fn ingest_requires_embedding_backend_returns_problem_on_outage() {
    let (_pg, pool) = start_db().await;
    let (app, embedder) = build_harness(&pool, false);
    let token = register(&app, "outage@example.com").await;
    let fact = ingest(&app, &token, "remember this fact").await;
    assert_eq!(fact["fact_text"], "remember this fact");
    assert_eq!(fact["pinned_in_core"], false);

    embedder.fail.store(true, Ordering::SeqCst);
    let (status, headers, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/memory/facts",
            &token,
            Some(json!({"fact_text": "will not embed"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE, "{body}");
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "memory_embedder_unavailable");
    assert_eq!(body["status"], 503);
    assert!(body["type"].is_string() && body["title"].is_string() && body["instance"].is_string());
}

#[tokio::test]
async fn fact_crud_flow_over_http() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let token = register(&app, "crud@example.com").await;
    let fact = ingest(&app, &token, "Prefers Fajr deep work").await;
    let id = fact["id"].as_str().unwrap();
    assert_eq!(fact["importance"], "0.8");
    assert_eq!(fact["source_modality"], "chat");
    assert_eq!(fact["participants"], json!(["Ali", "Mona"]));
    assert!(fact["valid_until"].is_null());

    let (status, _, list) = send(
        &app,
        authorized(Method::GET, "/api/v1/memory/facts", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let page = list["facts"].as_array().unwrap();
    assert_eq!(page.len(), 1);
    assert_eq!(page[0]["id"], id);
    assert_eq!(list["total"], 1);

    let (status, _, detail) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/memory/facts/{id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{detail}");
    assert_eq!(detail["fact_text"], "Prefers Fajr deep work");

    let (status, _, edited) = send(
        &app,
        authorized(
            Method::PATCH,
            &format!("/api/v1/memory/facts/{id}"),
            &token,
            Some(json!({"fact_text": "Prefers Fajr deep work at home", "importance": "0.9"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{edited}");
    assert_eq!(edited["fact_text"], "Prefers Fajr deep work at home");
    assert_eq!(edited["importance"], "0.9");

    let (status, _, pinned) = send(
        &app,
        authorized(
            Method::POST,
            &format!("/api/v1/memory/facts/{id}/pin"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{pinned}");
    assert_eq!(pinned["pinned_in_core"], true);

    let (status, _, unpinned) = send(
        &app,
        authorized(
            Method::DELETE,
            &format!("/api/v1/memory/facts/{id}/pin"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{unpinned}");
    assert_eq!(unpinned["pinned_in_core"], false);

    let (status, _, _) = send(
        &app,
        authorized(
            Method::DELETE,
            &format!("/api/v1/memory/facts/{id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, headers, gone) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/memory/facts/{id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(gone["code"], "memory_not_found");
}

#[tokio::test]
async fn historical_scope_endpoint_matches_sql_tests() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let token = register(&app, "historical@example.com").await;
    let user = user_id_by_email(&pool, "historical@example.com").await;
    let old = ingest(&app, &token, "old salary is 10000 EGP").await;
    let new = ingest(&app, &token, "new salary is 15000 EGP").await;
    let old_id = old["id"].as_str().unwrap();
    let new_id = new["id"].as_str().unwrap();
    sqlx::query(
        "UPDATE memory_facts SET valid_until = NOW(), superseded_by = $2::uuid \
         WHERE user_id = $1::uuid AND id = $3::uuid",
    )
    .bind(user)
    .bind(Uuid::parse_str(new_id).unwrap())
    .bind(Uuid::parse_str(old_id).unwrap())
    .execute(&pool)
    .await
    .unwrap();

    let (status, _, current) = send(
        &app,
        authorized(
            Method::GET,
            "/api/v1/memory/facts?scope=current&query=salary",
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{current}");
    let current_list = current["facts"].as_array().unwrap();
    assert!(current_list.iter().all(|fact| fact["id"] != old_id));
    assert!(current_list.iter().any(|fact| fact["id"] == new_id));

    let (status, _, historical) = send(
        &app,
        authorized(
            Method::GET,
            "/api/v1/memory/facts?scope=historical",
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{historical}");
    let historical_list = historical["facts"].as_array().unwrap();
    assert_eq!(historical_list.len(), 1);
    assert_eq!(historical_list[0]["id"], old_id);
    assert!(historical_list[0]["valid_until"].is_string());
    assert_eq!(historical_list[0]["superseded_by"], new_id);
}

#[tokio::test]
async fn tenancy_isolation_404_cross_user() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let token_a = register(&app, "owner-a@example.com").await;
    let token_b = register(&app, "owner-b@example.com").await;
    let fact = ingest(&app, &token_a, "user A private memory").await;
    let id = fact["id"].as_str().unwrap();

    let (_, _, list_b) = send(
        &app,
        authorized(Method::GET, "/api/v1/memory/facts", &token_b, None),
    )
    .await;
    assert!(list_b["facts"].as_array().unwrap().is_empty());

    for (method, uri, body) in [
        (Method::GET, format!("/api/v1/memory/facts/{id}"), None),
        (
            Method::PATCH,
            format!("/api/v1/memory/facts/{id}"),
            Some(json!({"fact_text": "hijack"})),
        ),
        (Method::POST, format!("/api/v1/memory/facts/{id}/pin"), None),
        (
            Method::DELETE,
            format!("/api/v1/memory/facts/{id}/pin"),
            None,
        ),
        (Method::DELETE, format!("/api/v1/memory/facts/{id}"), None),
    ] {
        let (status, _, body) = send(&app, authorized(method, &uri, &token_b, body)).await;
        assert_eq!(
            status,
            StatusCode::NOT_FOUND,
            "cross-user access denied: {body}"
        );
    }
    // user A's fact is untouched
    let (status, _, detail) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/memory/facts/{id}"),
            &token_a,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(detail["fact_text"], "user A private memory");
}

#[tokio::test]
async fn validation_errors_are_rfc7807() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let token = register(&app, "validation@example.com").await;

    let cases = [
        (
            Method::POST,
            "/api/v1/memory/facts".to_owned(),
            Some(json!({"fact_text": "   "})),
            "invalid_request",
        ),
        (
            Method::POST,
            "/api/v1/memory/facts".to_owned(),
            Some(json!({"fact_text": "ok", "importance": "not-a-decimal"})),
            "invalid_request",
        ),
        (
            Method::POST,
            "/api/v1/memory/facts".to_owned(),
            Some(json!({"fact_text": "ok", "importance": "1.5"})),
            "invalid_request",
        ),
        (
            Method::POST,
            "/api/v1/memory/facts".to_owned(),
            Some(json!({"fact_text": "ok", "source_modality": "telepathy"})),
            "unknown_source_modality",
        ),
        (
            Method::GET,
            "/api/v1/memory/facts?scope=bogus".to_owned(),
            None,
            "invalid_request",
        ),
    ];
    for (method, uri, body, expected_code) in cases {
        let (status, headers, problem) = send(&app, authorized(method, &uri, &token, body)).await;
        assert_eq!(status, StatusCode::BAD_REQUEST, "{problem}");
        assert_eq!(
            headers["content-type"].to_str().unwrap(),
            "application/problem+json"
        );
        assert_eq!(problem["code"], expected_code, "{problem}");
        for field in ["type", "title", "status", "detail", "instance", "code"] {
            assert!(!problem[field].is_null(), "missing {field}: {problem}");
        }
        assert_eq!(problem["status"], 400);
    }
}

#[tokio::test]
async fn ingest_persists_multimodal_provenance_roundtrip() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let token = register(&app, "provenance@example.com").await;
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/memory/facts",
            &token,
            Some(json!({
                "fact_text": "Meeting noted the Q1 launch plan",
                "source_modality": "call_audio",
                "participants": ["Ali", "Mona"],
                "raw_media_purged_at": "2026-12-01T09:00:00Z"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "ingest: {body}");
    assert_eq!(body["source_modality"], "call_audio");
    assert_eq!(body["participants"], json!(["Ali", "Mona"]));
    assert_eq!(body["raw_media_purged_at"], "2026-12-01T09:00:00+00:00");
    let id = body["id"].as_str().unwrap();
    let (status, _, detail) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/memory/facts/{id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(detail["raw_media_purged_at"], "2026-12-01T09:00:00+00:00");

    let (status, _, problem) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/memory/facts",
            &token,
            Some(json!({
                "fact_text": "bad provenance timestamp",
                "raw_media_purged_at": "yesterday"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "invalid_request");
}

#[tokio::test]
async fn deleting_or_editing_pinned_fact_updates_core_block() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let token = register(&app, "pinclean@example.com").await;
    let user = user_id_by_email(&pool, "pinclean@example.com").await;
    let fact = ingest(&app, &token, "Pinned original text").await;
    let id = fact["id"].as_str().unwrap();
    let (status, _, _) = send(
        &app,
        authorized(
            Method::POST,
            &format!("/api/v1/memory/facts/{id}/pin"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let (status, _, edited) = send(
        &app,
        authorized(
            Method::PATCH,
            &format!("/api/v1/memory/facts/{id}"),
            &token,
            Some(json!({"fact_text": "Pinned edited text"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{edited}");
    let block: String = sqlx::query_scalar(
        "SELECT content_md FROM memory_core_blocks WHERE user_id = $1::uuid ORDER BY created_at DESC LIMIT 1",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert!(block.contains("Pinned edited text"), "{block}");
    assert!(!block.contains("Pinned original text"), "{block}");

    let (status, _, _) = send(
        &app,
        authorized(
            Method::DELETE,
            &format!("/api/v1/memory/facts/{id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let block: String = sqlx::query_scalar(
        "SELECT content_md FROM memory_core_blocks WHERE user_id = $1::uuid ORDER BY created_at DESC LIMIT 1",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert!(!block.contains("Pinned edited text"), "{block}");
    assert!(!block.contains(&format!("[fact:{id}]")), "{block}");
}

#[tokio::test]
async fn openapi_document_contains_memory_paths() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let (status, _, doc) = send(
        &app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/openapi.json")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let paths = doc["paths"].as_object().unwrap();
    for path in [
        "/api/v1/memory/facts",
        "/api/v1/memory/facts/{id}",
        "/api/v1/memory/facts/{id}/pin",
    ] {
        assert!(paths.contains_key(path), "missing OpenAPI path {path}");
    }
    let schemas = doc["components"]["schemas"].as_object().unwrap();
    for schema in ["FactDto", "IngestFactRequest", "EditFactRequest"] {
        assert!(
            schemas.contains_key(schema),
            "missing OpenAPI schema {schema}"
        );
    }
}
