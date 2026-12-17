//! TASK-404 acceptance proofs over the real HTTP router + PostgreSQL/pgvector
//! Testcontainer: auth gate, tenancy, RFC 7807 mappings (400/429/502/503),
//! weekly review deferral, latest review 404 and the OpenAPI contract.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use lifeos_application::ai_orchestrator::ports::{
    QuotaLedger, System2Gateway, System2Request, System2Response,
};
use lifeos_application::ai_orchestrator::service::{OrchestratorPorts, OrchestratorService};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::quota::{QuotaCaps, QuotaPurpose};
use lifeos_infrastructure::ai_orchestrator::{CachedMcpToolRegistry, PgQuotaLedger};
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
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

struct SpyGateway {
    fail: AtomicBool,
    captured: Mutex<Vec<System2Request>>,
}

impl SpyGateway {
    fn new() -> Arc<Self> {
        Arc::new(Self {
            fail: AtomicBool::new(false),
            captured: Mutex::new(Vec::new()),
        })
    }
}

#[async_trait]
impl System2Gateway for SpyGateway {
    async fn complete(
        &self,
        request: System2Request,
    ) -> Result<System2Response, AiOrchestratorError> {
        self.captured.lock().unwrap().push(request);
        if self.fail.load(Ordering::SeqCst) {
            return Err(AiOrchestratorError::Gateway("upstream down".to_owned()));
        }
        Ok(System2Response {
            text: "Let's plan tomorrow.".to_owned(),
            cards: vec![
                CoachCard::McpApproval {
                    server: "chess".to_owned(),
                    tool: "log_game".to_owned(),
                    arguments: json!({"result": "win"}),
                    read_only: false,
                },
                CoachCard::AcquisitionRoi {
                    free_option: "Free guide".to_owned(),
                    paid_option: "Course 500 EGP".to_owned(),
                    budget_check: "Within learning budget".to_owned(),
                },
            ],
            tokens_in: 100,
            tokens_out: 50,
        })
    }
}

fn build_harness(pool: &PgPool, with_service: bool) -> (Router, Arc<SpyGateway>) {
    let gateway = SpyGateway::new();
    let state = AppState::default().with_auth(auth_service(pool));
    if !with_service {
        return (router(state), gateway);
    }
    let ledger = Arc::new(PgQuotaLedger::new(pool.clone(), QuotaCaps::default()));
    let registry = Arc::new(CachedMcpToolRegistry::new(pool.clone()));
    let service = Arc::new(OrchestratorService::new(OrchestratorPorts {
        gateway: Arc::clone(&gateway) as Arc<dyn System2Gateway>,
        ledger: Arc::clone(&ledger) as Arc<dyn QuotaLedger>,
        registry,
    }));
    (router(state.with_ai_orchestrator(service)), gateway)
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
        serde_json::from_slice(&bytes).expect("non-empty response bodies must be JSON")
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

#[tokio::test]
async fn coach_endpoints_require_auth_enforce_tenancy_and_map_errors_to_rfc7807() {
    let (_pg, pool) = start_db().await;
    let (app, gateway) = build_harness(&pool, true);

    // 401 without a bearer token (auth extractor).
    let (status, _, _) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/ai/coach/messages")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(json!({"message": "hi"}).to_string()))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);

    let token = register(&app, "coach@example.com").await;
    let user_id = user_id_by_email(&pool, "coach@example.com").await;

    // 200 happy path with structured cards.
    let (status, headers, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({
                "message": "Call me on +20 100 123 4567 about chess",
                "goal_pillar": "growth"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    assert_eq!(headers["content-type"], "application/json");
    assert_eq!(body["message"], "Let's plan tomorrow.");
    assert_eq!(body["cards"].as_array().unwrap().len(), 2);
    assert_eq!(body["cards"][0]["kind"], "mcp_approval");
    assert_eq!(body["cards"][0]["server"], "chess");
    assert_eq!(body["cards"][0]["tool"], "log_game");
    assert_eq!(body["cards"][0]["arguments"], json!({"result": "win"}));
    assert_eq!(body["cards"][1]["kind"], "acquisition_roi");
    assert_eq!(body["cards"][1]["paid_option"], "Course 500 EGP");
    // Outbound payload was redacted.
    {
        let captured = gateway.captured.lock().unwrap();
        let outbound = &captured[0].messages[1].content;
        assert!(!outbound.contains("+20 100 123 4567"));
        assert!(outbound.contains("[REDACTED:phone]"));
    }

    // 400 model_not_allowed (ZDR allowlist).
    let (status, headers, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({"message": "hi", "model_override": "gpt-4o"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(headers["content-type"], "application/problem+json");
    assert_eq!(body["code"], "model_not_allowed");

    // 400 invalid_request on an empty message.
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({"message": "   "})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");

    // 502 gateway failure leaks no upstream detail.
    gateway.fail.store(true, Ordering::SeqCst);
    let (status, headers, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({"message": "hello"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_GATEWAY, "{body}");
    assert_eq!(headers["content-type"], "application/problem+json");
    assert_eq!(body["code"], "ai_gateway_unavailable");
    assert!(!body["detail"].as_str().unwrap().contains("upstream down"));
    gateway.fail.store(false, Ordering::SeqCst);

    // 429 quota_exhausted once the 5-hour window reaches its cap.
    let ledger = PgQuotaLedger::new(pool.clone(), QuotaCaps::default());
    ledger
        .record_usage(
            user_id,
            QuotaPurpose::Interactive,
            "deepseek-v4.1-flash",
            15_000,
            10_000,
        )
        .await
        .unwrap();
    let (status, headers, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({"message": "more"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::TOO_MANY_REQUESTS, "{body}");
    assert_eq!(headers["content-type"], "application/problem+json");
    assert_eq!(body["code"], "quota_exhausted");

    // Another tenant's window is untouched: a second user still chats.
    let other_token = register(&app, "other@example.com").await;
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &other_token,
            Some(json!({"message": "my own chat"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
}

#[tokio::test]
async fn weekly_review_routes_defer_above_85_pct_and_expose_latest_per_tenant() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, true);
    let token = register(&app, "review@example.com").await;
    let user_id = user_id_by_email(&pool, "review@example.com").await;

    // 404 before any review exists.
    let (status, headers, body) = send(
        &app,
        authorized(Method::GET, "/api/v1/ai/weekly-review/latest", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
    assert_eq!(headers["content-type"], "application/problem+json");
    assert_eq!(body["code"], "weekly_review_not_found");

    // Seed > 85% of the 5-hour window: manual run defers with 202.
    let ledger = PgQuotaLedger::new(pool.clone(), QuotaCaps::default());
    ledger
        .record_usage(
            user_id,
            QuotaPurpose::Interactive,
            "deepseek-v4.1-flash",
            10_000,
            7_500,
        )
        .await
        .unwrap();
    let (status, _, body) = send(
        &app,
        authorized(Method::POST, "/api/v1/ai/weekly-review/run", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::ACCEPTED, "{body}");
    assert_eq!(body["status"], "deferred");
    assert!(body.get("review").is_none());

    // Roll the usage out of the 5-hour window: the run completes and persists.
    sqlx::query(
        "UPDATE ai_quota_usage SET created_at = NOW() - INTERVAL '6 hours' WHERE user_id = $1",
    )
    .bind(user_id)
    .execute(&pool)
    .await
    .unwrap();
    let (status, _, body) = send(
        &app,
        authorized(Method::POST, "/api/v1/ai/weekly-review/run", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    assert_eq!(body["status"], "completed");
    assert_eq!(body["review"]["message"], "Let's plan tomorrow.");
    assert_eq!(body["review"]["cards"].as_array().unwrap().len(), 2);

    let (status, _, latest) = send(
        &app,
        authorized(Method::GET, "/api/v1/ai/weekly-review/latest", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{latest}");
    assert_eq!(latest["week_start"], body["review"]["week_start"]);

    // Morning briefing uses the fast-tier default model.
    let (status, _, briefing) = send(
        &app,
        authorized(Method::GET, "/api/v1/ai/briefing", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{briefing}");
    assert_eq!(briefing["message"], "Let's plan tomorrow.");

    // Another tenant sees none of this review.
    let other_token = register(&app, "review-other@example.com").await;
    let (status, _, _) = send(
        &app,
        authorized(
            Method::GET,
            "/api/v1/ai/weekly-review/latest",
            &other_token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn instance_without_system2_service_returns_503_problem_envelopes() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, false);
    let token = register(&app, "unwired@example.com").await;
    let (status, headers, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({"message": "hello"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE, "{body}");
    assert_eq!(headers["content-type"], "application/problem+json");
    assert_eq!(body["code"], "ai_orchestrator_unavailable");
}

#[test]
fn openapi_contract_documents_the_ai_routes_and_dtos() {
    let document = lifeos_interface::openapi::ApiDoc::document();
    let json: Value = serde_json::from_str(&document.to_json().unwrap()).unwrap();
    for path in [
        "/api/v1/ai/coach/messages",
        "/api/v1/ai/briefing",
        "/api/v1/ai/weekly-review/run",
        "/api/v1/ai/weekly-review/latest",
    ] {
        assert!(json["paths"].get(path).is_some(), "missing path {path}");
    }
    for schema in [
        "CoachChatRequest",
        "CoachCardDto",
        "CoachMessageDto",
        "WeeklyReviewDto",
        "WeeklyReviewRunDto",
    ] {
        assert!(
            json["components"]["schemas"].get(schema).is_some(),
            "missing schema {schema}"
        );
    }
}
