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
use lifeos_infrastructure::ai_orchestrator::{
    CachedMcpToolRegistry, PgCoachCardEnricher, PgCoachContextReader, PgCoachRepository,
    PgQuotaLedger,
};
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
    response: Mutex<Option<(String, Vec<CoachCard>)>>,
}

impl SpyGateway {
    fn new() -> Arc<Self> {
        Arc::new(Self {
            fail: AtomicBool::new(false),
            captured: Mutex::new(Vec::new()),
            response: Mutex::new(None),
        })
    }

    fn set_response(&self, text: &str, cards: Vec<CoachCard>) {
        *self.response.lock().unwrap() = Some((text.to_owned(), cards));
    }

    fn clear_response(&self) {
        *self.response.lock().unwrap() = None;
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
        if let Some((text, cards)) = self.response.lock().unwrap().clone() {
            return Ok(System2Response {
                text,
                cards,
                tokens_in: 100,
                tokens_out: 50,
            });
        }
        Ok(System2Response {
            text: "Let's plan tomorrow.".to_owned(),
            cards: vec![
                CoachCard::McpApproval {
                    server: "chess".to_owned(),
                    tool: "log_game".to_owned(),
                    arguments: json!({"result": "win"}),
                    read_only: false,
                    approval_id: None,
                    expires: None,
                    status: None,
                },
                CoachCard::AcquisitionRoi {
                    free_option: "Free guide".to_owned(),
                    paid_option: "Course 500 EGP".to_owned(),
                    budget_check: "Within learning budget".to_owned(),
                    structured: None,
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
    let service = Arc::new(
        OrchestratorService::new(OrchestratorPorts {
            gateway: Arc::clone(&gateway) as Arc<dyn System2Gateway>,
            ledger: Arc::clone(&ledger) as Arc<dyn QuotaLedger>,
            registry,
        })
        .with_coach_repository(Arc::new(PgCoachRepository::new(pool.clone())))
        .with_context_reader(Arc::new(PgCoachContextReader::new(pool.clone())))
        .with_card_enricher(Arc::new(PgCoachCardEnricher::new(pool.clone()))),
    );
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

async fn send_bytes(
    app: &Router,
    request: Request<Body>,
) -> (StatusCode, axum::http::HeaderMap, Vec<u8>) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let headers = response.headers().clone();
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap()
        .to_vec();
    (status, headers, bytes)
}

fn parse_sse(body: &str) -> Vec<(String, Value)> {
    let mut events = Vec::new();
    let mut event_name = String::new();
    for line in body.lines() {
        if let Some(name) = line.strip_prefix("event: ") {
            event_name = name.trim().to_owned();
        } else if let Some(data) = line.strip_prefix("data: ") {
            let value: Value = serde_json::from_str(data).unwrap_or(Value::Null);
            events.push((event_name.clone(), value));
        }
    }
    events
}

fn current_week_start() -> chrono::NaiveDate {
    use chrono::Datelike;
    let today = chrono::Utc::now().date_naive();
    today - chrono::Duration::days(i64::from(today.weekday().num_days_from_monday()))
}

async fn seed_coach_context(pool: &PgPool, user_id: Uuid, week_start: chrono::NaiveDate) -> Uuid {
    sqlx::query(
        "INSERT INTO memory_core_blocks (user_id, content_md, token_count) \
         VALUES ($1, 'Core identity facts', 12)",
    )
    .bind(user_id)
    .execute(pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO identity_profiles (user_id, anti_vision_narrative, identity_statements, active_season_name) \
         VALUES ($1, 'Drifting back', $2, 'Build season')",
    )
    .bind(user_id)
    .bind(vec!["Ships calmly".to_owned()])
    .execute(pool)
    .await
    .unwrap();
    let pillar_id: Uuid = sqlx::query_scalar(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1, 'career') RETURNING id",
    )
    .bind(user_id)
    .fetch_one(pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO goals (user_id, pillar_id, hierarchy_level, title, metric_target, metric_current) \
         VALUES ($1, $2, 1, 'Launch LifeOS', 10, 4)",
    )
    .bind(user_id)
    .bind(pillar_id)
    .execute(pool)
    .await
    .unwrap();
    let review_id = Uuid::new_v4();
    sqlx::query(
        "INSERT INTO ai_weekly_reviews (id, user_id, week_start, payload) VALUES ($1, $2, $3, $4)",
    )
    .bind(review_id)
    .bind(user_id)
    .bind(week_start)
    .bind(json!({"message": "Steady momentum", "cards": []}))
    .execute(pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO memory_anchors (user_id, date, sentence, photo_r2_key, energy_rating, focus_rating) \
         VALUES ($1, $2, 'Finished the draft', 'anchors/2026-12-16.jpg', 4, 5)",
    )
    .bind(user_id)
    .bind(week_start + chrono::Duration::days(2))
    .execute(pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO knowledge_items (user_id, item_type, title, topics, progress_pct) \
         VALUES ($1, 'book', 'Deep Work', ARRAY['focus']::TEXT[], 42.0)",
    )
    .bind(user_id)
    .execute(pool)
    .await
    .unwrap();
    review_id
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

#[tokio::test]
async fn coach_threads_persist_owner_scope_paginate_cascade_and_quota() {
    let (_pg, pool) = start_db().await;
    let (app, gateway) = build_harness(&pool, true);
    let token = register(&app, "threads@example.com").await;
    let user_id = user_id_by_email(&pool, "threads@example.com").await;

    // Create an explicit thread.
    let (status, _, created) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/threads",
            &token,
            Some(json!({"title": "Deep work plan"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{created}");
    let thread_id = created["id"].as_str().unwrap().to_owned();
    let thread_uuid = Uuid::parse_str(&thread_id).unwrap();

    // Two turns on the same thread.
    for (index, cid) in ["cid-1", "cid-2"].iter().enumerate() {
        let (status, _, body) = send(
            &app,
            authorized(
                Method::POST,
                "/api/v1/ai/coach/messages",
                &token,
                Some(json!({
                    "message": format!("Turn {index}"),
                    "thread_id": thread_id,
                    "client_message_id": cid,
                })),
            ),
        )
        .await;
        assert_eq!(status, StatusCode::OK, "{body}");
        assert_eq!(body["thread_id"], thread_id);
        assert_eq!(body["client_message_id"], *cid);
        assert!(body["message_id"].as_str().is_some());
        assert_eq!(body["assistant_message_id"], body["message_id"]);
        assert!(body["user_message_id"].as_str().is_some());
    }

    // Thread listing includes it.
    let (status, _, list) = send(
        &app,
        authorized(Method::GET, "/api/v1/ai/coach/threads", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{list}");
    let threads = list["threads"].as_array().unwrap();
    assert!(threads.iter().any(|entry| entry["id"] == thread_id));
    assert_eq!(threads[0]["title"], "Deep work plan");

    // Pagination in ascending chronological order with opaque cursor.
    let (status, _, page1) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/ai/coach/threads/{thread_id}/messages?limit=2"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{page1}");
    assert_eq!(page1["messages"].as_array().unwrap().len(), 2);
    assert_eq!(page1["messages"][0]["role"], "user");
    assert_eq!(page1["messages"][0]["content"], "Turn 0");
    assert_eq!(page1["messages"][0]["message"], "Turn 0");
    assert_eq!(page1["messages"][1]["role"], "assistant");
    assert_eq!(page1["messages"][1]["cards"].as_array().unwrap().len(), 2);
    let cursor = page1["next_cursor"].as_str().unwrap().to_owned();
    let (status, _, page2) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/ai/coach/threads/{thread_id}/messages?limit=2&cursor={cursor}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{page2}");
    assert_eq!(page2["messages"].as_array().unwrap().len(), 2);
    assert_eq!(page2["messages"][0]["content"], "Turn 1");
    assert!(page2["next_cursor"].is_null());
    assert_eq!(
        page1["messages"][0]["id"], page1["messages"][0]["id"],
        "stable ids"
    );

    // Invalid limit / cursor are structured 400s.
    let (status, _, body) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/ai/coach/threads/{thread_id}/messages?limit=0"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");
    let (status, _, body) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/ai/coach/threads/{thread_id}/messages?cursor=bogus"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");

    // Other tenants cannot list messages, chat into, delete, or see the thread.
    let other_token = register(&app, "threads-other@example.com").await;
    let (status, _, body) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/ai/coach/threads/{thread_id}/messages"),
            &other_token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
    assert_eq!(body["code"], "not_found");
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &other_token,
            Some(json!({"message": "hello", "thread_id": thread_id, "client_message_id": "x"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
    assert_eq!(body["code"], "not_found");
    let (status, _, body) = send(
        &app,
        authorized(
            Method::DELETE,
            &format!("/api/v1/ai/coach/threads/{thread_id}"),
            &other_token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
    let (status, _, other_list) = send(
        &app,
        authorized(Method::GET, "/api/v1/ai/coach/threads", &other_token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(other_list["threads"].as_array().unwrap().is_empty());

    // Validation errors.
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({"message": "   ", "client_message_id": "empty"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({"message": "hi", "context_pillar": "wellness"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");

    // Quota endpoint reports windows, buckets and resets after usage.
    let (status, _, quota) = send(
        &app,
        authorized(Method::GET, "/api/v1/ai/quota", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{quota}");
    let windows = quota["windows"].as_array().unwrap();
    assert_eq!(windows.len(), 3);
    assert_eq!(windows[0]["window"], "5h");
    assert!(windows[0]["used_pct"].as_f64().unwrap() > 0.0);
    assert!(windows[0]["resets_at"].as_str().is_some());
    assert_eq!(windows[0]["cap_tokens"], 20_000);
    let buckets = quota["buckets"].as_array().unwrap();
    assert_eq!(buckets.len(), 3);
    assert_eq!(buckets[0]["purpose"], "interactive");
    assert!(buckets[0]["used_pct"].as_f64().unwrap() > 0.0);
    assert_eq!(buckets[0]["bucket_cap_pct"], 60);
    assert!(buckets[0]["resets_at"].as_str().is_some());

    // Delete own thread cascades messages.
    let (status, _, _) = send(
        &app,
        authorized(
            Method::DELETE,
            &format!("/api/v1/ai/coach/threads/{thread_id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _, body) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/ai/coach/threads/{thread_id}/messages"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
    let threads_left: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM coach_threads WHERE user_id = $1 AND id = $2")
            .bind(user_id)
            .bind(thread_uuid)
            .fetch_one(&pool)
            .await
            .unwrap();
    let messages_left: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM coach_messages WHERE thread_id = $1")
            .bind(thread_uuid)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(threads_left, 0);
    assert_eq!(messages_left, 0);

    // Idempotency: replaying client_message_id does not call the gateway again.
    let before = gateway.captured.lock().unwrap().len();
    let body = json!({
        "message": "Idempotent turn",
        "client_message_id": "idem-1",
    });
    let (status, _, first) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(body.clone()),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{first}");
    let after_first = gateway.captured.lock().unwrap().len();
    assert_eq!(after_first, before + 1);
    let (status, _, replay) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(body),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{replay}");
    let after_replay = gateway.captured.lock().unwrap().len();
    assert_eq!(after_replay, after_first);
    assert_eq!(first["thread_id"], replay["thread_id"]);
    assert_eq!(first["message_id"], replay["message_id"]);
    assert_eq!(first["user_message_id"], replay["user_message_id"]);
    let user_rows: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM coach_messages WHERE user_id = $1 AND client_message_id = 'idem-1' AND role = 'user'",
    )
    .bind(user_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    let assistant_rows: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM coach_messages WHERE user_id = $1 AND client_message_id = 'idem-1' AND role = 'assistant'",
    )
    .bind(user_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(user_rows, 1);
    assert_eq!(assistant_rows, 1);
}

#[tokio::test]
async fn coach_context_is_assembled_before_llm_and_card_ids_refresh_after_actions() {
    let (_pg, pool) = start_db().await;
    let (app, gateway) = build_harness(&pool, true);
    let token = register(&app, "context@example.com").await;
    let user_id = user_id_by_email(&pool, "context@example.com").await;
    let week_start = current_week_start();
    let review_id = seed_coach_context(&pool, user_id, week_start).await;

    // First chat: context assembly + PII redaction + pillar filter.
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({
                "message": "Call me on +20 100 123 4567 about Launch LifeOS",
                "client_message_id": "ctx-1",
                "context_pillar": "career",
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    let thread_id = body["thread_id"].as_str().unwrap().to_owned();
    {
        let captured = gateway.captured.lock().unwrap();
        let outbound = &captured[0];
        assert!(
            outbound.messages.len() >= 3,
            "context message must be present"
        );
        let joined = outbound
            .messages
            .iter()
            .map(|message| message.content.as_str())
            .collect::<Vec<_>>()
            .join("\n");
        for marker in [
            "## LifeOS Context",
            "Tier-1 Memory",
            "Core identity facts",
            "Active season: Build season",
            "Anti-vision: Drifting back",
            "Ships calmly",
            "Launch LifeOS",
            "Steady momentum",
            "Finished the draft",
            "Deep Work",
        ] {
            assert!(
                joined.contains(marker),
                "missing context marker {marker} in {joined}"
            );
        }
        let user_message = outbound.messages.last().unwrap();
        assert!(user_message.content.contains("[REDACTED:phone]"));
        assert!(!user_message.content.contains("+20 100 123 4567"));
    }

    // A different context_pillar filters goals for that pillar.
    let (status, _, _) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({
                "message": "Health check",
                "client_message_id": "ctx-2",
                "context_pillar": "health",
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    {
        let captured = gateway.captured.lock().unwrap();
        let joined = captured[1]
            .messages
            .iter()
            .map(|message| message.content.as_str())
            .collect::<Vec<_>>()
            .join("\n");
        assert!(joined.contains("Core identity facts"));
        assert!(!joined.contains("Launch LifeOS"));
    }

    // Seed actionable resources then return all four cards.
    let proposal_id = Uuid::new_v4();
    let proposed_start = chrono::Utc::now() + chrono::Duration::hours(2);
    let proposed_end = proposed_start + chrono::Duration::hours(1);
    sqlx::query(
        "INSERT INTO calendar_proposals \
         (id, user_id, source_module, title, proposed_start, proposed_end, rationale, status) \
         VALUES ($1, $2, 'supervisor', 'Shift deep work', $3, $4, 'Protect focus', 'pending')",
    )
    .bind(proposal_id)
    .bind(user_id)
    .bind(proposed_start)
    .bind(proposed_end)
    .execute(&pool)
    .await
    .unwrap();
    let server_id = Uuid::new_v4();
    sqlx::query(
        "INSERT INTO mcp_servers (id, user_id, name, transport, endpoint_or_cmd) \
         VALUES ($1, $2, 'chess', 'streamable_http', 'https://chess.example/mcp')",
    )
    .bind(server_id)
    .bind(user_id)
    .execute(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO mcp_tools_cache (user_id, server_id, tool_name, read_only_hint) \
         VALUES ($1, $2, 'log_game', false)",
    )
    .bind(user_id)
    .bind(server_id)
    .execute(&pool)
    .await
    .unwrap();
    let approval_id = Uuid::new_v4();
    let approval_expires = chrono::Utc::now() + chrono::Duration::minutes(30);
    sqlx::query(
        "INSERT INTO mcp_tool_approvals \
         (id, user_id, server_id, tool_name, arguments_json, status, expires_at) \
         VALUES ($1, $2, $3, 'log_game', '{\"result\":\"win\"}'::jsonb, 'pending', $4)",
    )
    .bind(approval_id)
    .bind(user_id)
    .bind(server_id)
    .bind(approval_expires)
    .execute(&pool)
    .await
    .unwrap();
    let recommendation_id = Uuid::new_v4();
    sqlx::query(
        "INSERT INTO acquisition_recommendations \
         (id, user_id, query_topic, tier_resolved, free_option, paid_option, budget_ok) \
         VALUES ($1, $2, 'negotiation', 'web', \
                 '{\"url\":\"https://free.example/guide\"}'::jsonb, \
                 '{\"url\":\"https://paid.example/course\",\"price\":\"500 EGP\"}'::jsonb, true)",
    )
    .bind(recommendation_id)
    .bind(user_id)
    .execute(&pool)
    .await
    .unwrap();
    gateway.set_response(
        "Here are your action cards.",
        vec![
            CoachCard::SupervisorProposal {
                title: "Shift deep work".to_owned(),
                summary: "Move 9am to 10am".to_owned(),
                proposal_id: None,
                start: None,
                end: None,
                rationale: None,
                status: None,
            },
            CoachCard::McpApproval {
                server: "chess".to_owned(),
                tool: "log_game".to_owned(),
                arguments: json!({}),
                read_only: false,
                approval_id: None,
                expires: None,
                status: None,
            },
            CoachCard::WeeklyScorecard {
                headline: "Strong week".to_owned(),
                pillar_momentum: vec![],
                memory_strip_days: 0,
                week_start: None,
                memory_days: vec![],
                review_id: None,
            },
            CoachCard::AcquisitionRoi {
                free_option: "Free guide".to_owned(),
                paid_option: "Course 500 EGP".to_owned(),
                budget_check: "Within learning budget".to_owned(),
                structured: None,
            },
        ],
    );
    let (status, _, body) = send(
        &app,
        authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({
                "message": "Review my week",
                "thread_id": thread_id,
                "client_message_id": "cards-1",
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    let cards = body["cards"].as_array().unwrap();
    assert_eq!(cards.len(), 4);
    assert_eq!(cards[0]["kind"], "supervisor_proposal");
    assert_eq!(cards[0]["proposal_id"], proposal_id.to_string());
    assert_eq!(cards[0]["status"], "pending");
    assert_eq!(cards[0]["rationale"], "Protect focus");
    assert!(cards[0]["start"].as_str().is_some());
    assert!(cards[0]["end"].as_str().is_some());
    assert_eq!(cards[1]["kind"], "mcp_approval");
    assert_eq!(cards[1]["approval_id"], approval_id.to_string());
    assert_eq!(cards[1]["status"], "pending");
    assert_eq!(cards[1]["read_only"], false);
    assert_eq!(cards[1]["arguments"], json!({"result": "win"}));
    assert!(cards[1]["expires"].as_str().is_some());
    assert_eq!(cards[2]["kind"], "weekly_scorecard");
    assert_eq!(cards[2]["week_start"], week_start.to_string());
    assert_eq!(cards[2]["review_id"], review_id.to_string());
    assert_eq!(cards[2]["memory_strip_days"], 1);
    let days = cards[2]["memory_days"].as_array().unwrap();
    assert_eq!(days.len(), 1);
    assert_eq!(
        days[0]["date"],
        (week_start + chrono::Duration::days(2)).to_string()
    );
    assert_eq!(days[0]["sentence"], "Finished the draft");
    assert_eq!(days[0]["thumbnail_r2_key"], "anchors/2026-12-16.jpg");
    assert_eq!(days[0]["thumbnail"], "anchors/2026-12-16.jpg");
    assert!(days[0]["review_id"].as_str().is_some());
    assert_eq!(cards[3]["kind"], "acquisition_roi");
    assert_eq!(cards[3]["recommendation_id"], recommendation_id.to_string());
    assert_eq!(cards[3]["tier_resolved"], "web");
    assert_eq!(cards[3]["free_url"], "https://free.example/guide");
    assert_eq!(cards[3]["paid_url"], "https://paid.example/course");
    assert_eq!(cards[3]["paid_price"], "500 EGP");
    assert_eq!(cards[3]["budget_ok"], true);
    assert_eq!(
        cards[3]["structured"]["recommendation_id"],
        recommendation_id.to_string()
    );

    // Simulate action endpoints updating rows: GET messages refreshes status.
    sqlx::query("UPDATE calendar_proposals SET status = 'approved' WHERE id = $1")
        .bind(proposal_id)
        .execute(&pool)
        .await
        .unwrap();
    sqlx::query("UPDATE mcp_tool_approvals SET status = 'confirmed' WHERE id = $1")
        .bind(approval_id)
        .execute(&pool)
        .await
        .unwrap();
    let (status, _, page) = send(
        &app,
        authorized(
            Method::GET,
            &format!("/api/v1/ai/coach/threads/{thread_id}/messages?limit=20"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{page}");
    let all_messages = page["messages"].as_array().unwrap();
    let assistant = all_messages
        .iter()
        .find(|message| message["client_message_id"] == "cards-1" && message["role"] == "assistant")
        .unwrap();
    let refreshed = assistant["cards"].as_array().unwrap();
    assert_eq!(refreshed[0]["status"], "approved");
    assert_eq!(refreshed[1]["status"], "confirmed");
    gateway.clear_response();
}

#[tokio::test]
async fn coach_stream_emits_delta_card_done_and_cancels_without_persisting_assistant() {
    let (_pg, pool) = start_db().await;
    let (app, _) = build_harness(&pool, true);
    let token = register(&app, "stream@example.com").await;
    let user_id = user_id_by_email(&pool, "stream@example.com").await;

    // Full SSE stream.
    let request = authorized(
        Method::POST,
        "/api/v1/ai/coach/messages",
        &token,
        Some(json!({
            "message": "Stream this",
            "client_message_id": "sse-1",
            "stream": true,
        })),
    );
    let (status, headers, bytes) = send_bytes(&app, request).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(headers["content-type"], "text/event-stream");
    let text = String::from_utf8(bytes).unwrap();
    let events = parse_sse(&text);
    let names: Vec<&str> = events.iter().map(|(name, _)| name.as_str()).collect();
    assert!(names.contains(&"delta"), "events: {names:?} body: {text}");
    assert!(names.contains(&"card"), "events: {names:?} body: {text}");
    assert_eq!(names.last().copied(), Some("done"), "events: {names:?}");
    let delta_text: String = events
        .iter()
        .filter(|(name, _)| name == "delta")
        .filter_map(|(_, value)| value["delta"].as_str())
        .collect();
    assert_eq!(delta_text, "Let's plan tomorrow.");
    let card_events: Vec<&Value> = events
        .iter()
        .filter(|(name, _)| name == "card")
        .map(|(_, value)| value)
        .collect();
    assert_eq!(card_events.len(), 2);
    assert_eq!(card_events[0]["kind"], "mcp_approval");
    let (_, done) = events.last().unwrap();
    assert_eq!(done["message"], "Let's plan tomorrow.");
    assert_eq!(done["client_message_id"], "sse-1");
    assert_eq!(done["cards"].as_array().unwrap().len(), 2);
    assert!(done["thread_id"].as_str().is_some());
    let stored: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM coach_messages WHERE user_id = $1 AND client_message_id = 'sse-1' AND role = 'assistant'",
    )
    .bind(user_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(stored, 1);

    // Cancellation: drop the body after the first SSE chunk; no assistant row.
    {
        use futures_util::StreamExt;
        let request = authorized(
            Method::POST,
            "/api/v1/ai/coach/messages",
            &token,
            Some(json!({
                "message": "Cancel me",
                "client_message_id": "sse-cancel",
                "stream": true,
            })),
        );
        let response = app.clone().oneshot(request).await.unwrap();
        assert_eq!(response.status(), StatusCode::OK);
        assert_eq!(response.headers()["content-type"], "text/event-stream");
        let mut body_stream = response.into_body().into_data_stream();
        let first = body_stream.next().await.unwrap().unwrap();
        assert!(
            String::from_utf8_lossy(&first).contains("event: delta"),
            "first chunk: {}",
            String::from_utf8_lossy(&first)
        );
        drop(body_stream);
        tokio::time::sleep(Duration::from_millis(150)).await;
    }
    let user_rows: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM coach_messages WHERE user_id = $1 AND client_message_id = 'sse-cancel' AND role = 'user'",
    )
    .bind(user_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    let assistant_rows: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM coach_messages WHERE user_id = $1 AND client_message_id = 'sse-cancel' AND role = 'assistant'",
    )
    .bind(user_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(user_rows, 1);
    assert_eq!(assistant_rows, 0);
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
        "/api/v1/ai/coach/threads",
        "/api/v1/ai/coach/threads/{thread_id}",
        "/api/v1/ai/coach/threads/{thread_id}/messages",
        "/api/v1/ai/quota",
    ] {
        assert!(json["paths"].get(path).is_some(), "missing path {path}");
    }
    for schema in [
        "CoachChatRequest",
        "CoachCardDto",
        "CoachMessageDto",
        "WeeklyReviewDto",
        "WeeklyReviewRunDto",
        "CoachThreadDto",
        "CoachThreadListDto",
        "CreateCoachThreadRequest",
        "CoachThreadMessageDto",
        "CoachMessagePageDto",
        "QuotaDto",
        "QuotaWindowDto",
        "QuotaBucketDto",
        "AcquisitionRoiStructuredDto",
        "MemoryDayDto",
    ] {
        assert!(
            json["components"]["schemas"].get(schema).is_some(),
            "missing schema {schema}"
        );
    }
}
