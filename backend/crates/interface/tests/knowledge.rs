//! TASK-402A acceptance proofs over the real HTTP router, PostgreSQL and
//! Timescale containers: the 4-tier value-first waterfall (AC 1), the 5-day
//! unused renewal audit emitting `subscription.unused_warning` with annual
//! savings math (AC 2), RFC 7807 edges and the OpenAPI contract.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use chrono::{Duration as ChronoDuration, Utc};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::health_habits::HabitService;
use lifeos_application::knowledge::events::KnowledgeEvent;
use lifeos_application::knowledge::ports::{
    CatalogResearchQueue, KnowledgeEventPublisher, NewCatalogItem, NewSubscription, SearchHit,
    SearchProvider, SubscriptionRepository,
};
use lifeos_application::knowledge::{KnowledgePorts, KnowledgeService};
use lifeos_domain::finance::money::Currency;
use lifeos_domain::knowledge::subscription::BillingCycle;
use lifeos_domain::knowledge::KnowledgeError;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::health_habits::{
    PgHabitLogRepository, PgHabitRepository, TracingHealthEventPublisher,
};
use lifeos_infrastructure::knowledge::{
    habit_creator::HabitServiceHabitCreator, spawn_knowledge_audit_runtime,
    task_exporter::UnavailablePrivateTaskCreator, PgAcquisitionRepository, PgBudgetReader,
    PgFinanceLedgerReader, PgKnowledgeItemRepository, PgSeasonReader, PgSubscriptionRepository,
    PgUsageTelemetryReader, TracingKnowledgeEventPublisher, UnavailableCatalogResearchQueue,
};
use lifeos_interface::{router, AppState};
use rust_decimal::Decimal;
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use std::str::FromStr;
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

struct StubSearch {
    calls: AtomicUsize,
    paid_hits: Vec<SearchHit>,
}

#[async_trait]
impl SearchProvider for StubSearch {
    async fn search(&self, query: &str) -> Result<Vec<SearchHit>, KnowledgeError> {
        self.calls.fetch_add(1, Ordering::SeqCst);
        if query.starts_with("price ") {
            Ok(self.paid_hits.clone())
        } else {
            Ok(Vec::new())
        }
    }
}

#[derive(Default)]
struct CapturingPublisher {
    events: Mutex<Vec<(Uuid, KnowledgeEvent)>>,
}

#[async_trait]
impl KnowledgeEventPublisher for CapturingPublisher {
    async fn publish(&self, user_id: Uuid, event: KnowledgeEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

struct KnowledgeHarness {
    router: Router,
    service: Arc<KnowledgeService>,
    publisher: Arc<CapturingPublisher>,
    search: Arc<StubSearch>,
    #[allow(dead_code)]
    redis_guard: Option<()>,
}

fn build_harness(pool: &PgPool, paid_hits: Vec<SearchHit>) -> KnowledgeHarness {
    let items = Arc::new(PgKnowledgeItemRepository::new(pool.clone()));
    let habits = Arc::new(HabitService::new(
        Arc::new(PgHabitRepository::new(pool.clone())),
        Arc::new(PgHabitLogRepository::new(pool.clone())),
        Arc::new(TracingHealthEventPublisher),
    ));
    let publisher = Arc::new(CapturingPublisher::default());
    let search = Arc::new(StubSearch {
        calls: AtomicUsize::new(0),
        paid_hits,
    });
    let queue: Arc<dyn CatalogResearchQueue> = Arc::new(UnavailableCatalogResearchQueue);
    let service = Arc::new(KnowledgeService::new(KnowledgePorts {
        items: items.clone(),
        experiments: items,
        subscriptions: Arc::new(PgSubscriptionRepository::new(pool.clone())),
        acquisitions: Arc::new(PgAcquisitionRepository::new(pool.clone())),
        seasons: Arc::new(PgSeasonReader::new(pool.clone())),
        ledger: Arc::new(PgFinanceLedgerReader::new(pool.clone())),
        telemetry: Arc::new(PgUsageTelemetryReader::new(pool.clone())),
        budgets: Arc::new(PgBudgetReader::new(pool.clone())),
        habits: Arc::new(HabitServiceHabitCreator::new(habits, pool.clone())),
        tasks: Arc::new(UnavailablePrivateTaskCreator),
        search: search.clone(),
        events: publisher.clone(),
        research_queue: queue,
    }));
    let _ = TracingKnowledgeEventPublisher;
    let router = router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_knowledge(Arc::clone(&service)),
    );
    KnowledgeHarness {
        router,
        service,
        publisher,
        search,
        redis_guard: None,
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

fn dec(raw: &str) -> Decimal {
    Decimal::from_str(raw).unwrap()
}

#[tokio::test]
async fn acquire_research_returns_tier1_and_tier2_with_exact_roi_card() {
    let (_pg, pool) = start_db().await;
    let harness = build_harness(
        &pool,
        vec![SearchHit {
            title: "Paid Persuasion Bootcamp".to_owned(),
            url: "https://paid.example/persuasion".to_owned(),
            snippet: "paid".to_owned(),
        }],
    );
    let (token, user) = (
        register(&harness.router, "knowledge-ac1@example.com").await,
        user_id_by_email(&pool, "knowledge-ac1@example.com").await,
    );
    let pillar_id: Uuid = sqlx::query_scalar(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1::uuid, 'business') RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO identity_profiles (user_id, active_season_name) VALUES ($1::uuid, 'Build My Business')",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO goals (user_id, pillar_id, hierarchy_level, title) \
         VALUES ($1::uuid, $2, 2, 'Launch B2B pricing and persuasion engine')",
    )
    .bind(user)
    .bind(pillar_id)
    .execute(&pool)
    .await
    .unwrap();

    let (status, _, item) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/items",
            &token,
            Some(json!({
                "item_type": "book",
                "title": "The Lean Startup",
                "topics": ["pricing", "startup"],
                "progress_pct": "40"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "create item: {item}");
    assert!(
        dec(item["goal_relevance_score"].as_str().unwrap()) >= dec("0.7"),
        "item moving the active season scores high: {item}"
    );
    let item_id = item["id"].as_str().unwrap();

    let (status, _, subscription) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/subscriptions",
            &token,
            Some(json!({
                "provider_name": "almentor.net",
                "cost": "299.0000",
                "currency": "EGP",
                "billing_cycle": "monthly",
                "next_renewal_date": "2026-12-21"
            })),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CREATED,
        "register subscription: {subscription}"
    );
    let subscription_id = Uuid::parse_str(subscription["id"].as_str().unwrap()).unwrap();
    let subscriptions = PgSubscriptionRepository::new(pool.clone());
    subscriptions
        .replace_catalog_items(
            user,
            subscription_id,
            &[NewCatalogItem {
                course_title: "Executive Presence & Persuasion".to_owned(),
                url: Some("https://almentor.net/course/persuasion".to_owned()),
                topics: vec!["persuasion".to_owned(), "presence".to_owned()],
            }],
        )
        .await
        .unwrap();

    let (status, _, catalog) = send(
        &harness.router,
        authorized(
            Method::GET,
            &format!("/api/v1/knowledge/subscriptions/{subscription_id}/catalog"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(catalog.as_array().unwrap().len(), 1);

    let (status, _, owned) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/acquire-research",
            &token,
            Some(json!({"query_topic": "learn pricing"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "tier 1: {owned}");
    assert_eq!(owned["tier_resolved"], "tier_1_owned");
    assert_eq!(owned["owned_hits"].as_array().unwrap().len(), 1);
    assert_eq!(owned["subscription_hits"].as_array().unwrap().len(), 0);
    assert!(
        owned["paid_option"].is_null(),
        "never recommends a paid duplicate"
    );
    assert!(owned["budget_ok"].is_null());

    let (status, _, included) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/acquire-research",
            &token,
            Some(json!({"query_topic": "learn persuasion"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "tier 2: {included}");
    assert_eq!(included["tier_resolved"], "tier_2_active_subscription");
    assert_eq!(included["subscription_hits"].as_array().unwrap().len(), 1);
    assert_eq!(
        included["subscription_hits"][0]["provider_name"],
        "almentor.net"
    );
    assert_eq!(included["subscription_hits"][0]["cost"], "299.0000");
    assert!(
        included["paid_option"].is_null(),
        "never recommends a paid duplicate"
    );
    assert_eq!(
        harness.search.calls.load(Ordering::SeqCst),
        0,
        "AC 1: Tier 1/2 resolution must never hit web search"
    );

    let (status, _, patched) = send(
        &harness.router,
        authorized(
            Method::PATCH,
            &format!("/api/v1/knowledge/items/{item_id}"),
            &token,
            Some(json!({"progress_pct": "75"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(dec(patched["progress_pct"].as_str().unwrap()), dec("75"));
    let (status, _, chunk) = send(
        &harness.router,
        authorized(
            Method::POST,
            &format!("/api/v1/knowledge/items/{item_id}/chunks"),
            &token,
            Some(json!({"content": "Chapter 4: pricing experiments validate willingness to pay"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "chunk: {chunk}");
}

#[tokio::test]
async fn unused_subscription_audit_via_daily_runtime_emits_warning_event() {
    let (_pg, pool) = start_db().await;
    let harness = build_harness(&pool, Vec::new());
    let token = register(&harness.router, "knowledge-ac2@example.com").await;
    let user = user_id_by_email(&pool, "knowledge-ac2@example.com").await;
    let renewal = (Utc::now() + ChronoDuration::days(5)).date_naive();
    PgSubscriptionRepository::new(pool.clone())
        .create_subscription(
            user,
            &NewSubscription {
                primary_category_id: None,
                provider_name: "almentor.net".to_owned(),
                cost: dec("299.0000"),
                currency: Currency::Egp,
                billing_cycle: BillingCycle::Monthly,
                next_renewal_date: Some(renewal),
            },
        )
        .await
        .unwrap();

    spawn_knowledge_audit_runtime(Arc::clone(&harness.service), Duration::from_millis(50));
    let mut emitted = Vec::new();
    for _ in 0..40 {
        emitted = harness.publisher.events.lock().unwrap().clone();
        if !emitted.is_empty() {
            break;
        }
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    assert_eq!(
        emitted.len(),
        1,
        "subscription.unused_warning must fire once"
    );
    assert_eq!(emitted[0].0, user);
    match &emitted[0].1 {
        KnowledgeEvent::SubscriptionUnusedWarning {
            provider,
            renewal_date,
            cost,
            currency,
            annual_savings,
        } => {
            assert_eq!(provider, "almentor.net");
            assert_eq!(*renewal_date, renewal);
            assert_eq!(*cost, dec("299.0000"));
            assert_eq!(*currency, Currency::Egp);
            assert_eq!(
                *annual_savings,
                dec("3588.0000"),
                "299 × 12 = 3588 EGP/year"
            );
        }
        KnowledgeEvent::SubscriptionCatalogIndexed { .. } => panic!("unexpected catalog event"),
    }
    let (status, _, listed) = send(
        &harness.router,
        authorized(Method::GET, "/api/v1/knowledge/subscriptions", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(listed[0]["catalog_items"], 0);
    assert_eq!(
        dec(listed[0]["subscription"]["last_30d_usage_min"]
            .as_str()
            .unwrap()),
        Decimal::ZERO,
        "audit refreshed last_30d_usage_min from Module 2 telemetry"
    );
    tokio::time::sleep(Duration::from_millis(150)).await;
    assert_eq!(
        harness.publisher.events.lock().unwrap().len(),
        1,
        "same renewal window must not re-emit"
    );
}

#[tokio::test]
async fn convert_experiment_endpoints_cover_micro_habit_and_typed_clickup_unavailable() {
    let (_pg, pool) = start_db().await;
    let harness = build_harness(&pool, Vec::new());
    let token = register(&harness.router, "knowledge-convert@example.com").await;
    let user = user_id_by_email(&pool, "knowledge-convert@example.com").await;
    sqlx::query(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1::uuid, 'growth') RETURNING id",
    )
    .bind(user)
    .fetch_one(&pool)
    .await
    .unwrap();
    let (_, _, item) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/items",
            &token,
            Some(json!({"item_type": "book", "title": "The Lean Startup", "topics": ["pricing"]})),
        ),
    )
    .await;
    let item_id = item["id"].as_str().unwrap().to_owned();

    let (status, _, experiment) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/experiments",
            &token,
            Some(json!({
                "knowledge_item_id": item_id,
                "target": "seven_day_experiment",
                "title": "Run a 7-day pricing experiment"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "experiment: {experiment}");
    assert_eq!(
        experiment["experiment"]["experiment_type"],
        "seven_day_experiment"
    );
    assert!(experiment["experiment"]["linked_entity_id"].is_null());

    let (status, _, habit) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/experiments",
            &token,
            Some(json!({
                "knowledge_item_id": item_id,
                "target": "micro_habit",
                "title": "Ask one customer a pricing question"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "micro-habit: {habit}");
    assert!(habit["linked_entity_id"].is_string());

    let (status, headers, clickup) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/experiments",
            &token,
            Some(json!({
                "knowledge_item_id": item_id,
                "target": "clickup_task",
                "title": "Pricing task",
                "notes": "from chapter 3"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(clickup["code"], "knowledge.clickup_export_unavailable");

    let (status, _, listed) = send(
        &harness.router,
        authorized(Method::GET, "/api/v1/knowledge/experiments", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(listed.as_array().unwrap().len(), 2);
}

#[tokio::test]
async fn knowledge_routes_require_bearer_auth_and_return_rfc7807_problem_details() {
    let (_pg, pool) = start_db().await;
    let harness = build_harness(&pool, Vec::new());

    let (status, headers, problem) = send(
        &harness.router,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/knowledge/items")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert!(status == StatusCode::UNAUTHORIZED || status == StatusCode::BAD_REQUEST);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json",
        "unauthenticated requests get RFC 7807: {problem}"
    );

    let token = register(&harness.router, "knowledge-rfc7807@example.com").await;
    let (status, headers, bad) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/items",
            &token,
            Some(json!({"item_type": "scroll", "title": "Bad type"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(bad["code"], "invalid_request");

    let (status, _, missing) = send(
        &harness.router,
        authorized(
            Method::PATCH,
            &format!("/api/v1/knowledge/items/{}", Uuid::new_v4()),
            &token,
            Some(json!({"progress_pct": "10"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(missing["code"], "not_found");

    let (status, _, blank) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/acquire-research",
            &token,
            Some(json!({"query_topic": "   "})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(blank["code"], "invalid_request");
}

#[tokio::test]
async fn waterfall_tier4_reports_paid_option_and_budget_flag_over_http() {
    let (_pg, pool) = start_db().await;
    let harness = build_harness(
        &pool,
        vec![SearchHit {
            title: "Pricing Masterclass".to_owned(),
            url: "https://udemy.com/pricing-masterclass".to_owned(),
            snippet: "Regionally priced at 499 EGP".to_owned(),
        }],
    );
    let token = register(&harness.router, "knowledge-tier4@example.com").await;
    let user = user_id_by_email(&pool, "knowledge-tier4@example.com").await;
    sqlx::query(
        "INSERT INTO budgets (user_id, intent_bucket, monthly_limit, currency) \
         VALUES ($1::uuid, 'self_growth', 500.0000, 'EGP')",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    let (status, _, outcome) = send(
        &harness.router,
        authorized(
            Method::POST,
            "/api/v1/knowledge/acquire-research",
            &token,
            Some(json!({"query_topic": "learn pricing"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "tier 4: {outcome}");
    assert_eq!(outcome["tier_resolved"], "tier_4_cheapest_paid");
    assert_eq!(outcome["paid_option"]["title"], "Pricing Masterclass");
    assert_eq!(outcome["paid_option"]["price"], "499 EGP");
    assert_eq!(outcome["budget"]["remaining"], "500.0000");
    assert_eq!(outcome["budget_ok"], true);
    assert!(harness.search.calls.load(Ordering::SeqCst) >= 2);
}

#[tokio::test]
async fn openapi_document_includes_knowledge_paths_and_schemas() {
    let (_pg, pool) = start_db().await;
    let harness = build_harness(&pool, Vec::new());
    let (status, _, document) = send(
        &harness.router,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/openapi.json")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(document["paths"]["/api/v1/knowledge/acquire-research"].is_object());
    assert!(document["paths"]["/api/v1/knowledge/items"].is_object());
    assert!(document["paths"]["/api/v1/knowledge/subscriptions/sync"].is_object());
    assert!(document["components"]["schemas"]["AcquireResearchResponse"].is_object());
    assert!(document["components"]["schemas"]["CreateItemRequest"].is_object());
}
