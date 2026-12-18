//! TASK-203A acceptance proofs: 100% accuracy on the 10 Doc 07 §4.1 fixtures,
//! idempotent capture (AC2), self-transfer dedup, tenancy and the RFC 7807
//! contract of the finance edge.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, sync::Arc, time::Duration};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use chrono::{Months, NaiveDate, Utc};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::finance::service::FinanceService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::finance::{
    PgAccountRepository, PgBudgetRepository, PgCategoryRepository, PgRecurringScheduleRepository,
    PgShortcutEventRepository, PgTransactionRepository, TracingFinanceEventPublisher,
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

fn finance_service(pool: &PgPool) -> Arc<FinanceService> {
    Arc::new(FinanceService::new(
        Arc::new(PgAccountRepository::new(pool.clone())),
        Arc::new(PgTransactionRepository::new(pool.clone())),
        Arc::new(PgRecurringScheduleRepository::new(pool.clone())),
        Arc::new(PgBudgetRepository::new(pool.clone())),
        Arc::new(PgCategoryRepository::new(pool.clone())),
        Arc::new(PgShortcutEventRepository::new(pool.clone())),
        Arc::new(TracingFinanceEventPublisher),
    ))
}

fn app(pool: &PgPool) -> Router {
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_finance(finance_service(pool)),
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
fn post_json(uri: &str, token: &str, body: Value, idempotency_key: Option<&str>) -> Request<Body> {
    let mut builder = Request::builder()
        .method(Method::POST)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .header("X-Device-Id", "33333333-3333-3333-3333-333333333333");
    if let Some(key) = idempotency_key {
        builder = builder.header("Idempotency-Key", key);
    }
    builder.body(Body::from(body.to_string())).unwrap()
}

fn get(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::GET)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

async fn create_account(
    app: &Router,
    token: &str,
    name: &str,
    account_type: &str,
    currency: &str,
) -> Value {
    let (status, _, body) = send(
        app,
        post_json(
            "/api/v1/finance/accounts",
            token,
            json!({"name": name, "account_type": account_type, "currency": currency}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "create account: {body}");
    body
}

async fn create_account_with_opening(
    app: &Router,
    token: &str,
    name: &str,
    account_type: &str,
    currency: &str,
    opening_balance: &str,
) -> Value {
    let (status, _, body) = send(
        app,
        post_json(
            "/api/v1/finance/accounts",
            token,
            json!({
                "name": name,
                "account_type": account_type,
                "currency": currency,
                "opening_balance": opening_balance
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "create account: {body}");
    body
}

#[allow(clippy::needless_pass_by_value)]
fn patch_json(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::PATCH)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::from(body.to_string()))
        .unwrap()
}

#[allow(clippy::needless_pass_by_value)]
fn put_json(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::PUT)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::from(body.to_string()))
        .unwrap()
}

fn delete_req(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::DELETE)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

fn dec(value: &Value) -> Decimal {
    Decimal::from_str(value.as_str().expect("decimal serialized as string")).unwrap()
}

async fn db_balance(pool: &PgPool, account_id: &str) -> String {
    sqlx::query_scalar("SELECT balance::text FROM accounts WHERE id = $1::uuid")
        .bind(account_id)
        .fetch_one(pool)
        .await
        .unwrap()
}

async fn seed_category(pool: &PgPool, email: &str, name: &str, slug: &str) -> String {
    let user_id: String = sqlx::query_scalar("SELECT id::text FROM users WHERE email = $1")
        .bind(email)
        .fetch_one(pool)
        .await
        .unwrap();
    let pillar_id: String = sqlx::query_scalar(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1::uuid, 'wealth') \
         ON CONFLICT (user_id, pillar_key) DO UPDATE SET pillar_key = EXCLUDED.pillar_key \
         RETURNING id::text",
    )
    .bind(&user_id)
    .fetch_one(pool)
    .await
    .unwrap();
    sqlx::query_scalar(
        "INSERT INTO life_categories (user_id, pillar_id, name, slug) \
         VALUES ($1::uuid, $2::uuid, $3, $4) RETURNING id::text",
    )
    .bind(&user_id)
    .bind(&pillar_id)
    .bind(name)
    .bind(slug)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn capture_sms(app: &Router, token: &str, key: &str, text: &str) -> (StatusCode, Value) {
    let (status, _, body) = send(
        app,
        post_json(
            "/api/v1/finance/capture",
            token,
            json!({"source": {"source_kind": "sms", "raw_text": text}}),
            Some(key),
        ),
    )
    .await;
    (status, body)
}

fn assert_fixture(body: &Value, direction: &str, amount: &str, currency: &str) {
    assert_eq!(body["transaction"]["direction"], direction);
    let stored = body["transaction"]["amount"]
        .as_str()
        .unwrap_or_else(|| panic!("amount must be a decimal string: {body}"));
    assert_eq!(
        Decimal::from_str(stored).unwrap(),
        Decimal::from_str(amount).unwrap(),
        "exact Decimal amount"
    );
    assert_eq!(body["transaction"]["currency"], currency);
    assert_eq!(body["replayed"], false);
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn canonical_ten_fixtures_capture_with_100_percent_accuracy() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "fixtures@example.com").await;

    let cib = create_account(&app, &token, "CIB Checking", "bank", "EGP").await;
    let _wallet = create_account(&app, &token, "Vodafone Cash", "wallet", "EGP").await;
    let usd_card = create_account(&app, &token, "USD Card", "credit_card", "USD").await;

    // Fixture 13 — Banque Misr debit (AR).
    let (status, body) = capture_sms(
        &app,
        &token,
        "f1",
        "تم خصم مبلغ 450.00 ج.م من بطاقتك المنتهية بـ 4821 لدى ZAYED COFFEE الرصيد المتاح 12,350.50 ج.م",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "debit", "450.00", "EGP");
    assert_eq!(body["transaction"]["merchant"], "ZAYED COFFEE");
    assert_eq!(body["transaction"]["intent_bucket"], "lifestyle_want");

    // Fixture 14 — Banque Misr credit (EN).
    let (status, body) = capture_sms(
        &app,
        &token,
        "f2",
        "Your account ending 9912 has been credited with EGP 25,000.00. Available balance EGP 41,200.00",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "credit", "25000.00", "EGP");

    // Fixture 15 — CIB card purchase (EN) → CIB account by institution token.
    let (status, body) = capture_sms(
        &app,
        &token,
        "f3",
        "Your CIB card ending 1104 was used for EGP 1,240.75 at WATANIYA PETROL on 12/12/2026",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "debit", "1240.75", "EGP");
    assert_eq!(body["transaction"]["merchant"], "WATANIYA PETROL");
    assert_eq!(body["transaction"]["intent_bucket"], "essential_need");
    assert_eq!(body["transaction"]["account_id"], cib["id"]);

    // Fixture 16 — NBE debit (AR).
    let (status, body) = capture_sms(
        &app,
        &token,
        "f4",
        "تم سحب مبلغ 800 جم من حسابكم لدى البنك الاهلي المصري",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "debit", "800", "EGP");
    assert_eq!(
        body["transaction"]["merchant"],
        Value::Null,
        "the bank itself is not a merchant (Doc 07 §4.1-16)"
    );

    // Fixture 17 — InstaPay outgoing (EN).
    let (status, body) = capture_sms(
        &app,
        &token,
        "f5",
        "InstaPay: You transferred EGP 1,500.00 to ahmed.ali@instapay Ref 982341",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "debit", "1500.00", "EGP");
    assert_eq!(body["transaction"]["counterparty"], "ahmed.ali@instapay");
    assert_eq!(body["transaction"]["triage_status"], "pending_review");

    // Fixture 18 — InstaPay incoming (AR).
    let (status, body) = capture_sms(
        &app,
        &token,
        "f6",
        "انستاباي: تم ايداع مبلغ 3,200.00 جنيه من mohamed@instapay في حسابك",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "credit", "3200.00", "EGP");
    assert_eq!(body["transaction"]["counterparty"], "mohamed@instapay");

    // Fixture 19 — Vodafone Cash outgoing (AR).
    let (status, body) = capture_sms(
        &app,
        &token,
        "f7",
        "تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح. رصيدك الحالي 1,120 جنيه",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "debit", "350", "EGP");
    assert_eq!(body["transaction"]["counterparty"], "01012345678");

    // Fixture 20 — Vodafone Cash deposit (AR).
    let (status, body) = capture_sms(
        &app,
        &token,
        "f8",
        "تم ايداع مبلغ 2,000 جنيه في محفظة فودافون كاش بنجاح",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "credit", "2000", "EGP");

    // Fixture 21 — USD SaaS charge (EN) → explicit USD account.
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &token,
            json!({
                "source": {"source_kind": "sms", "raw_text": "Card 4821 charged USD 10.00 at OPENCODE.AI"},
                "account_id": usd_card["id"]
            }),
            Some("f9"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_fixture(&body, "debit", "10.00", "USD");
    assert_eq!(body["transaction"]["merchant"], "OPENCODE.AI");

    // Ledger: every fixture landed exactly once.
    let (status, _, ledger) = send(&app, get("/api/v1/finance/transactions", &token)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(ledger["items"].as_array().unwrap().len(), 9);
    assert!(ledger["next_cursor"].is_null());

    // Exact NUMERIC(18,4) balances: CIB = -450 +25,000 -1,240.75 -800 -1,500
    // +3,200 = 24,209.25; wallet = -350 +2,000 = 1,650.
    let cib_balance: String =
        sqlx::query_scalar("SELECT balance::text FROM accounts WHERE id = $1::uuid")
            .bind(cib["id"].as_str().unwrap())
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(cib_balance, "24209.2500");
    let wallet_balance: String =
        sqlx::query_scalar("SELECT balance::text FROM accounts WHERE id = $1::uuid")
            .bind(body_account_id(&app, &token, "Vodafone Cash").await)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(wallet_balance, "1650.0000");
}

async fn body_account_id(app: &Router, token: &str, name: &str) -> String {
    let (status, _, accounts) = send(app, get("/api/v1/finance/accounts", token)).await;
    assert_eq!(status, StatusCode::OK);
    accounts
        .as_array()
        .unwrap()
        .iter()
        .find(|account| account["name"] == name)
        .map_or_else(
            || panic!("account {name} not found in {accounts}"),
            |account| account["id"].as_str().unwrap().to_owned(),
        )
}

#[tokio::test]
async fn fixture_10_internal_self_transfer_dedups_with_zero_net_spend() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "transfer-pair@example.com").await;
    let bank = create_account(&app, &token, "Bank Checking", "bank", "EGP").await;
    let wallet = create_account(&app, &token, "Vodafone Cash", "wallet", "EGP").await;

    let structured = |direction: &str, account: &Value| {
        json!({
            "source": {
                "source_kind": "structured",
                "direction": direction,
                "amount": "2000.00",
                "currency": "EGP",
                "merchant": "Vodafone Cash",
                "counterparty": "01012345678"
            },
            "account_id": account["id"]
        })
    };
    let (status, _, debit) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &token,
            structured("debit", &bank),
            Some("fixture-10-bank"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{debit}");
    let (status, _, credit) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &token,
            structured("credit", &wallet),
            Some("fixture-10-wallet"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{credit}");

    // Must link via transfer_pair_id with intent_bucket internal_transfer.
    assert_eq!(credit["transaction"]["intent_bucket"], "internal_transfer");
    assert_eq!(
        credit["transaction"]["transfer_pair_id"],
        debit["transaction"]["id"]
    );
    let (_, _, ledger) = send(&app, get("/api/v1/finance/transactions", &token)).await;
    let rows = ledger["items"].as_array().unwrap();
    assert_eq!(rows.len(), 2);
    let debit_row = rows.iter().find(|row| row["direction"] == "debit").unwrap();
    assert_eq!(debit_row["intent_bucket"], "internal_transfer");
    assert_eq!(debit_row["transfer_pair_id"], credit["transaction"]["id"]);

    // 0 net spending impact: +2,000 and -2,000 cancel exactly.
    let net: String = sqlx::query_scalar(
        "SELECT SUM(CASE direction WHEN 'debit' THEN -amount ELSE amount END)::text \
         FROM transactions WHERE user_id = (SELECT id FROM users WHERE email = 'transfer-pair@example.com')",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(Decimal::from_str(&net).unwrap(), Decimal::ZERO);
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn duplicate_capture_with_same_idempotency_key_adjusts_balance_once() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "idempotent@example.com").await;
    let account = create_account(&app, &token, "Main Bank", "bank", "EGP").await;

    let sms = "تم سحب مبلغ 800 جم من حسابكم لدى البنك الاهلي المصري";
    let (first_status, first) = capture_sms(&app, &token, "same-key", sms).await;
    assert_eq!(first_status, StatusCode::CREATED, "{first}");
    let (second_status, second) = capture_sms(&app, &token, "same-key", sms).await;
    assert_eq!(
        second_status,
        StatusCode::OK,
        "replay returns 200: {second}"
    );
    assert_eq!(second["replayed"], true);
    assert_eq!(first["transaction"]["id"], second["transaction"]["id"]);

    let balance: String =
        sqlx::query_scalar("SELECT balance::text FROM accounts WHERE id = $1::uuid")
            .bind(account["id"].as_str().unwrap())
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(balance, "-800.0000", "balance adjusted exactly once");

    let rows: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM transactions WHERE user_id = (SELECT id FROM users WHERE email = 'idempotent@example.com')")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(rows, 1, "one row only");
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn finance_edge_is_rfc7807_and_strictly_tenanted() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let alice = register(&app, "alice@example.com").await;
    let bob = register(&app, "bob@example.com").await;
    let alice_account = create_account(&app, &alice, "Alice Bank", "bank", "EGP").await;

    // Missing Idempotency-Key → 400 problem.
    let (status, headers, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({"source": {"source_kind": "sms", "raw_text": "تم سحب مبلغ 800 جم من حسابكم"}}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "idempotency_key_required");
    assert_eq!(body["instance"], "/api/v1/finance/capture");

    // Missing X-Device-Id → 400 problem (Doc 07 §3.1-3 headers).
    let (status, headers, body) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/finance/capture")
            .header(header::CONTENT_TYPE, "application/json")
            .header(header::AUTHORIZATION, format!("Bearer {alice}"))
            .header("Idempotency-Key", "no-device")
            .body(Body::from(
                json!({"source": {"source_kind": "sms", "raw_text": "تم سحب مبلغ 800 جم من حسابكم"}})
                    .to_string(),
            ))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "device_id_required");

    // Unparseable SMS → 422 problem.
    let (status, headers, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({"source": {"source_kind": "sms", "raw_text": "Good morning, don't forget the milk"}}),
            Some("edge-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "unparseable_sms");

    // Invalid currency → 400 problem.
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({
                "source": {
                    "source_kind": "structured",
                    "direction": "debit",
                    "amount": "10.00",
                    "currency": "GBP"
                }
            }),
            Some("edge-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "invalid_request");

    // Captures are scoped per user: Bob sees nothing of Alice's.
    let _ = capture_sms(&app, &alice, "edge-3", "تم سحب مبلغ 800 جم من حسابكم").await;
    let (status, _, bob_accounts) = send(&app, get("/api/v1/finance/accounts", &bob)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(bob_accounts.as_array().unwrap().len(), 0);
    let (status, _, bob_ledger) = send(&app, get("/api/v1/finance/transactions", &bob)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(bob_ledger["items"].as_array().unwrap().len(), 0, "tenancy");
    let (status, _, alice_ledger) = send(&app, get("/api/v1/finance/transactions", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        alice_ledger["items"].as_array().unwrap().len(),
        1,
        "alice keeps hers"
    );

    // Cross-tenant recurrence: Bob may not attach Alice's account.
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &bob,
            json!({
                "direction": "bill",
                "title": "Stolen rent",
                "amount": "8000.00",
                "currency": "EGP",
                "cadence": "monthly",
                "anchor_date": "2026-12-20",
                "account_id": alice_account["id"]
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(body["code"], "not_found");

    // Instance without finance services → 503 problem, not an empty body.
    let bare = router(AppState::default().with_auth(auth_service(&pool)));
    let (status, headers, body) = send(
        &bare,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({"source": {"source_kind": "sms", "raw_text": "x"}}),
            Some("edge-4"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], "finance_unavailable");
}

#[tokio::test]
async fn recurring_schedules_expose_the_72h_pre_charge_window() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "recurring@example.com").await;

    let soon = (Utc::now().date_naive() + chrono::Duration::days(1)).to_string();
    let far = (Utc::now().date_naive() + chrono::Duration::days(30)).to_string();

    let create = |title: &str, anchor: &str| {
        json!({
            "direction": "bill",
            "title": title,
            "amount": "8000.00",
            "currency": "EGP",
            "cadence": "monthly",
            "anchor_date": anchor,
            "alert_lead_hours": 72
        })
    };
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &token,
            create("Rent", &soon),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{body}");
    assert_eq!(body["next_due_date"], soon.as_str());
    assert_eq!(body["alert_lead_hours"], 72);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &token,
            create("Annual license", &far),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);

    let (status, _, alerts) = send(&app, get("/api/v1/finance/recurring/alerts", &token)).await;
    assert_eq!(status, StatusCode::OK);
    let alerts = alerts.as_array().unwrap();
    assert_eq!(alerts.len(), 1, "only the schedule inside 72h alerts");
    assert_eq!(alerts[0]["schedule"]["title"], "Rent");
    assert!(alerts[0]["hours_until_due"].as_i64().unwrap() <= 72);
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn accounts_patch_delete_reconcile_contract() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let alice = register(&app, "accounts@example.com").await;
    let bob = register(&app, "accounts-bob@example.com").await;

    let account = create_account(&app, &alice, "  Cash Wallet  ", "cash", "EGP").await;
    assert_eq!(account["name"], "Cash Wallet", "names are trimmed");
    assert_eq!(dec(&account["balance"]), Decimal::ZERO);
    let account_id = account["id"].as_str().unwrap().to_owned();
    let account_uri = format!("/api/v1/finance/accounts/{account_id}");
    let bob_account = create_account(&app, &bob, "Bob Bank", "bank", "EGP").await;
    let bob_account_id = bob_account["id"].as_str().unwrap().to_owned();
    let bob_account_uri = format!("/api/v1/finance/accounts/{bob_account_id}");

    // PATCH validation.
    let (status, _, body) = send(
        &app,
        patch_json(&account_uri, &alice, json!({"name": "   "})),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");
    let (status, _, _) = send(
        &app,
        patch_json(&account_uri, &alice, json!({"account_type": "crypto"})),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        patch_json(&account_uri, &alice, json!({"currency": "GBP"})),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);

    // Cross-tenant PATCH and reconcile are hidden as 404.
    let (status, _, _) = send(
        &app,
        patch_json(&bob_account_uri, &alice, json!({"name": "Stolen"})),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, _) = send(
        &app,
        post_json(
            &format!("{bob_account_uri}/reconcile"),
            &alice,
            json!({"actual_balance": "10.00"}),
            Some("stolen"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // Rename + retype; currency may change while the account is empty.
    let (status, _, renamed) = send(
        &app,
        patch_json(
            &account_uri,
            &alice,
            json!({"name": "  Wallet 2  ", "account_type": "WALLET", "currency": "USD"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{renamed}");
    assert_eq!(renamed["name"], "Wallet 2");
    assert_eq!(renamed["account_type"], "wallet");
    assert_eq!(renamed["currency"], "USD");
    let (status, _, restored) = send(
        &app,
        patch_json(&account_uri, &alice, json!({"currency": "EGP"})),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{restored}");
    assert_eq!(restored["currency"], "EGP");

    // Reconcile upward creates an auditable idempotent credit adjustment.
    let reconcile_uri = format!("{account_uri}/reconcile");
    let (status, _, up) = send(
        &app,
        post_json(
            &reconcile_uri,
            &alice,
            json!({"actual_balance": "1250.50", "note": "counted cash"}),
            Some("rec-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{up}");
    assert_eq!(up["replayed"], false);
    assert_eq!(
        dec(&up["account"]["balance"]),
        Decimal::from_str("1250.50").unwrap()
    );
    let adjustment = &up["adjustment"];
    assert_eq!(adjustment["direction"], "credit");
    assert_eq!(
        dec(&adjustment["amount"]),
        Decimal::from_str("1250.50").unwrap()
    );
    assert_eq!(adjustment["merchant"], "Balance adjustment");
    assert_eq!(adjustment["source"], "adjustment");
    assert_eq!(adjustment["triage_status"], "confirmed");
    assert_eq!(adjustment["note"], "counted cash");
    let adjustment_id = adjustment["id"].as_str().unwrap().to_owned();
    assert_eq!(db_balance(&pool, &account_id).await, "1250.5000");

    // Replaying the same Idempotency-Key returns the same adjustment.
    let (status, _, replay) = send(
        &app,
        post_json(
            &reconcile_uri,
            &alice,
            json!({"actual_balance": "999.00"}),
            Some("rec-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{replay}");
    assert_eq!(replay["replayed"], true);
    assert_eq!(replay["adjustment"]["id"], adjustment_id.as_str());
    assert_eq!(
        dec(&replay["account"]["balance"]),
        Decimal::from_str("1250.50").unwrap()
    );

    // Reconcile downward books a debit adjustment for the difference.
    let (status, _, down) = send(
        &app,
        post_json(
            &reconcile_uri,
            &alice,
            json!({"actual_balance": "1000.00"}),
            Some("rec-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{down}");
    assert_eq!(down["adjustment"]["direction"], "debit");
    assert_eq!(
        dec(&down["adjustment"]["amount"]),
        Decimal::from_str("250.50").unwrap()
    );
    assert_eq!(
        dec(&down["account"]["balance"]),
        Decimal::from_str("1000").unwrap()
    );

    // A zero delta is a no-op without an adjustment row.
    let (status, _, flat) = send(
        &app,
        post_json(
            &reconcile_uri,
            &alice,
            json!({"actual_balance": "1000.00"}),
            Some("rec-3"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{flat}");
    assert_eq!(flat["adjustment"], Value::Null);
    assert_eq!(flat["replayed"], false);

    // Negative actual balances are rejected.
    let (status, _, body) = send(
        &app,
        post_json(
            &reconcile_uri,
            &alice,
            json!({"actual_balance": "-5.00"}),
            Some("rec-4"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");

    // Currency is immutable once transactions exist; deleting is refused while linked.
    let (status, _, body) = send(
        &app,
        patch_json(&account_uri, &alice, json!({"currency": "USD"})),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY, "{body}");
    assert_eq!(body["code"], "currency_immutable");
    let (status, _, body) = send(&app, delete_req(&account_uri, &alice)).await;
    assert_eq!(status, StatusCode::CONFLICT, "{body}");
    assert_eq!(body["code"], "account_has_transactions");

    // Tenancy on delete, then a clean delete on a fresh empty account.
    let (status, _, _) = send(&app, delete_req(&account_uri, &bob)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let empty = create_account(&app, &alice, "Temp Wallet", "wallet", "EGP").await;
    let empty_id = empty["id"].as_str().unwrap().to_owned();
    let empty_uri = format!("/api/v1/finance/accounts/{empty_id}");
    let (status, _, _) = send(&app, delete_req(&empty_uri, &alice)).await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _, _) = send(&app, delete_req(&empty_uri, &alice)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let adjustment_count: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM transactions WHERE account_id = $1::uuid")
            .bind(&account_id)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(
        adjustment_count, 2,
        "only the two non-zero adjustments were booked"
    );
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn transactions_and_transfers_contract() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let alice = register(&app, "ledger@example.com").await;
    let bob = register(&app, "ledger-bob@example.com").await;

    let cash = create_account(&app, &alice, "Cash Wallet", "cash", "EGP").await;
    let bank = create_account(&app, &alice, "Main Bank", "bank", "EGP").await;
    let usd_card = create_account(&app, &alice, "USD Card", "credit_card", "USD").await;
    let bob_bank = create_account(&app, &bob, "Bob Bank", "bank", "EGP").await;
    let cash_id = cash["id"].as_str().unwrap().to_owned();
    let bank_id = bank["id"].as_str().unwrap().to_owned();
    let bob_bank_id = bob_bank["id"].as_str().unwrap().to_owned();
    let category_id = seed_category(&pool, "ledger@example.com", "Rides", "rides").await;

    // Create a manual transaction with full metadata.
    let (status, _, txn1) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id,
                "direction": "debit",
                "amount": "50.00",
                "currency": "EGP",
                "merchant": "تاكسي",
                "counterparty": "uber",
                "intent_bucket": "essential_need",
                "primary_category_id": category_id,
                "note": "ride home",
                "occurred_at": "2026-12-10T10:00:00Z"
            }),
            Some("tx-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{txn1}");
    assert_eq!(txn1["account_name"], "Cash Wallet");
    assert_eq!(txn1["merchant"], "تاكسي");
    assert_eq!(txn1["counterparty"], "uber");
    assert_eq!(txn1["source"], "manual");
    assert_eq!(txn1["triage_status"], "confirmed");
    assert_eq!(txn1["impulse_flag"], false);
    assert_eq!(txn1["note"], "ride home");
    assert_eq!(txn1["primary_category_id"], category_id.as_str());
    assert!(txn1["transfer_pair_id"].is_null());
    let txn1_id = txn1["id"].as_str().unwrap().to_owned();
    assert_eq!(db_balance(&pool, &cash_id).await, "-50.0000");

    // Replaying the idempotency key returns the same row without touching balances.
    let (status, _, replay) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id,
                "direction": "debit",
                "amount": "50.00",
                "currency": "EGP",
                "merchant": "تاكسي",
                "occurred_at": "2026-12-10T10:00:00Z"
            }),
            Some("tx-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{replay}");
    assert_eq!(replay["id"], txn1_id.as_str());
    assert_eq!(db_balance(&pool, &cash_id).await, "-50.0000");

    // Validation and tenancy errors.
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id, "direction": "debit", "amount": "0", "currency": "EGP"
            }),
            Some("bad-amount"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id, "direction": "debit", "amount": "10.00", "currency": "GBP"
            }),
            Some("bad-currency"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": bob_bank_id,
                "direction": "debit",
                "amount": "10.00",
                "currency": "EGP"
            }),
            Some("bad-account"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id,
                "direction": "debit",
                "amount": "10.00",
                "currency": "EGP",
                "primary_category_id": "00000000-0000-0000-0000-0000000000aa"
            }),
            Some("bad-category"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id,
                "direction": "debit",
                "amount": "10.00",
                "currency": "EGP",
                "occurred_at": "2030-01-01T00:00:00Z"
            }),
            Some("future"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id, "direction": "debit", "amount": "10.00", "currency": "EGP"
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "idempotency_key_required");

    // Late-night lifestyle debit in Cairo time is flagged as impulse.
    let (status, _, txn2) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": cash_id,
                "direction": "debit",
                "amount": "450.00",
                "currency": "EGP",
                "merchant": "قهوة زايد",
                "intent_bucket": "lifestyle_want",
                "occurred_at": "2026-12-12T21:30:00Z"
            }),
            Some("tx-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{txn2}");
    assert_eq!(txn2["impulse_flag"], true, "23:30 Cairo is late night");
    let txn2_id = txn2["id"].as_str().unwrap().to_owned();

    // Arabic search folds ta marbuta and returns only matching rows.
    let (status, _, found) = send(
        &app,
        get(
            "/api/v1/finance/transactions?q=%D9%82%D9%87%D9%88%D9%87",
            &alice,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{found}");
    let items = found["items"].as_array().unwrap();
    assert_eq!(items.len(), 1);
    assert_eq!(items[0]["id"], txn2_id.as_str());
    assert!(found["next_cursor"].is_null());

    // Newest-first keyset pagination with an opaque cursor.
    let (status, _, page1) = send(&app, get("/api/v1/finance/transactions?limit=1", &alice)).await;
    assert_eq!(status, StatusCode::OK, "{page1}");
    let page1_items = page1["items"].as_array().unwrap();
    assert_eq!(page1_items.len(), 1);
    assert_eq!(page1_items[0]["id"], txn2_id.as_str());
    let cursor = page1["next_cursor"]
        .as_str()
        .expect("second page cursor")
        .to_owned();
    let (status, _, page2) = send(
        &app,
        get(
            &format!("/api/v1/finance/transactions?limit=1&cursor={cursor}"),
            &alice,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{page2}");
    let page2_items = page2["items"].as_array().unwrap();
    assert_eq!(page2_items.len(), 1);
    assert_eq!(page2_items[0]["id"], txn1_id.as_str());
    assert!(page2["next_cursor"].is_null());

    // Filters: intent bucket, direction, account, category and date range.
    let (status, _, filtered) = send(
        &app,
        get(
            &format!(
                "/api/v1/finance/transactions?account_id={cash_id}&intent_bucket=essential_need&direction=debit"
            ),
            &alice,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{filtered}");
    let filtered_items = filtered["items"].as_array().unwrap();
    assert_eq!(filtered_items.len(), 1);
    assert_eq!(filtered_items[0]["id"], txn1_id.as_str());
    let (status, _, by_category) = send(
        &app,
        get(
            &format!("/api/v1/finance/transactions?category_id={category_id}"),
            &alice,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{by_category}");
    assert_eq!(by_category["items"].as_array().unwrap().len(), 1);
    let (status, _, by_day) = send(
        &app,
        get(
            "/api/v1/finance/transactions?from=2026-12-12&to=2026-12-12",
            &alice,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{by_day}");
    let by_day_items = by_day["items"].as_array().unwrap();
    assert_eq!(by_day_items.len(), 1);
    assert_eq!(by_day_items[0]["id"], txn2_id.as_str());

    // Bad query parameters.
    let (status, _, _) = send(&app, get("/api/v1/finance/transactions?limit=0", &alice)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        get("/api/v1/finance/transactions?cursor=not-a-cursor", &alice),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        get(
            "/api/v1/finance/transactions?from=2026-12-12&to=2026-12-10",
            &alice,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);

    // PATCH reclassifies, clears nullable fields and recomputes impulse.
    let txn2_uri = format!("/api/v1/finance/transactions/{txn2_id}");
    let (status, _, patched) = send(
        &app,
        patch_json(
            &txn2_uri,
            &alice,
            json!({
                "intent_bucket": "essential_need", "note": "reclassified", "merchant": null
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{patched}");
    assert_eq!(patched["intent_bucket"], "essential_need");
    assert_eq!(patched["merchant"], Value::Null);
    assert_eq!(patched["note"], "reclassified");
    assert_eq!(patched["impulse_flag"], false);
    assert_eq!(
        patched["triage_status"], "confirmed",
        "supplying a bucket confirms"
    );
    let (status, _, _) = send(
        &app,
        patch_json(&txn2_uri, &alice, json!({"intent_bucket": "fun"})),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(&app, patch_json(&txn2_uri, &bob, json!({"note": "hijack"}))).await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // Bulk triage: partial success reports stable failure codes.
    let (status, _, txn3) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": bank_id,
                "direction": "debit",
                "amount": "120.00",
                "currency": "EGP",
                "merchant": "Bookshop",
                "intent_bucket": "lifestyle_want",
                "occurred_at": "2026-12-11T10:00:00Z"
            }),
            Some("tx-3"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{txn3}");
    let txn3_id = txn3["id"].as_str().unwrap().to_owned();
    let (status, _, _) = send(
        &app,
        patch_json(
            &format!("/api/v1/finance/transactions/{txn3_id}"),
            &alice,
            json!({"triage_status": "pending_review"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let missing = "00000000-0000-0000-0000-000000000009";
    let bulk_body = json!({"items": [
        {"transaction_id": txn3_id, "intent_bucket": "self_growth", "note": "confirmed in bulk"},
        {"transaction_id": missing, "intent_bucket": "self_growth"}
    ]});
    let (status, _, bulk) = send(
        &app,
        post_json(
            "/api/v1/finance/triage/confirm",
            &alice,
            bulk_body.clone(),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{bulk}");
    assert_eq!(bulk["confirmed"].as_array().unwrap().len(), 1);
    assert_eq!(bulk["confirmed"][0]["id"], txn3_id.as_str());
    assert_eq!(bulk["confirmed"][0]["intent_bucket"], "self_growth");
    assert_eq!(bulk["confirmed"][0]["triage_status"], "confirmed");
    assert_eq!(bulk["confirmed"][0]["note"], "confirmed in bulk");
    assert_eq!(bulk["failed"].as_array().unwrap().len(), 1);
    assert_eq!(bulk["failed"][0]["transaction_id"], missing);
    assert_eq!(bulk["failed"][0]["code"], "not_found");
    let (status, _, replay_bulk) = send(
        &app,
        post_json("/api/v1/finance/triage/confirm", &alice, bulk_body, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{replay_bulk}");
    assert_eq!(replay_bulk["confirmed"][0]["id"], txn3_id.as_str());
    assert_eq!(replay_bulk["failed"][0]["code"], "not_found");
    let too_many: Vec<Value> = (0..51)
        .map(|_| json!({"transaction_id": txn3_id, "intent_bucket": "self_growth"}))
        .collect();
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/triage/confirm",
            &alice,
            json!({"items": too_many}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);

    // DELETE reverses the balance delta and is tenanted.
    let txn1_uri = format!("/api/v1/finance/transactions/{txn1_id}");
    let (status, _, _) = send(&app, delete_req(&txn1_uri, &alice)).await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    assert_eq!(db_balance(&pool, &cash_id).await, "-450.0000");
    let (status, _, _) = send(&app, delete_req(&txn1_uri, &alice)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, _) = send(
        &app,
        delete_req(&format!("/api/v1/finance/transactions/{txn3_id}"), &bob),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // Transfer: atomic paired legs with internal_transfer bucket and source transfer.
    let (status, _, transfer) = send(
        &app,
        post_json(
            "/api/v1/finance/transfers",
            &alice,
            json!({
                "from_account_id": bank_id,
                "to_account_id": cash_id,
                "amount": "500.00",
                "currency": "EGP",
                "note": "top up",
                "occurred_at": "2026-12-13T10:00:00Z"
            }),
            Some("tr-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{transfer}");
    assert_eq!(transfer["replayed"], false);
    let out = &transfer["out"];
    let incoming = &transfer["in"];
    assert_eq!(out["account_id"], bank_id.as_str());
    assert_eq!(out["direction"], "debit");
    assert_eq!(out["intent_bucket"], "internal_transfer");
    assert_eq!(out["source"], "transfer");
    assert_eq!(out["merchant"], "Cash Wallet");
    assert_eq!(incoming["account_id"], cash_id.as_str());
    assert_eq!(incoming["direction"], "credit");
    assert_eq!(incoming["intent_bucket"], "internal_transfer");
    assert_eq!(incoming["merchant"], "Main Bank");
    assert_eq!(out["transfer_pair_id"], incoming["id"]);
    assert_eq!(incoming["transfer_pair_id"], out["id"]);
    assert_eq!(db_balance(&pool, &bank_id).await, "-620.0000");
    assert_eq!(db_balance(&pool, &cash_id).await, "50.0000");

    // Replay returns the same legs without double-charging.
    let (status, _, transfer_replay) = send(
        &app,
        post_json(
            "/api/v1/finance/transfers",
            &alice,
            json!({
                "from_account_id": bank_id,
                "to_account_id": cash_id,
                "amount": "500.00",
                "currency": "EGP"
            }),
            Some("tr-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{transfer_replay}");
    assert_eq!(transfer_replay["replayed"], true);
    assert_eq!(transfer_replay["out"]["id"], out["id"]);
    assert_eq!(transfer_replay["in"]["id"], incoming["id"]);
    assert_eq!(db_balance(&pool, &bank_id).await, "-620.0000");
    assert_eq!(db_balance(&pool, &cash_id).await, "50.0000");

    // Transfer legs cannot be reclassified away from internal_transfer.
    let out_id = out["id"].as_str().unwrap().to_owned();
    let (status, _, body) = send(
        &app,
        patch_json(
            &format!("/api/v1/finance/transactions/{out_id}"),
            &alice,
            json!({"intent_bucket": "essential_need"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY, "{body}");
    assert_eq!(body["code"], "transfer_leg_immutable");

    // Transfer validation errors.
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/transfers",
            &alice,
            json!({
                "from_account_id": usd_card["id"],
                "to_account_id": bank_id,
                "amount": "10.00",
                "currency": "USD"
            }),
            Some("tr-usd"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY, "{body}");
    assert_eq!(body["code"], "currency_mismatch");
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/transfers",
            &alice,
            json!({
                "from_account_id": bank_id,
                "to_account_id": bank_id,
                "amount": "10.00",
                "currency": "EGP"
            }),
            Some("tr-same"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/transfers",
            &alice,
            json!({
                "from_account_id": bank_id,
                "to_account_id": bob_bank_id,
                "amount": "10.00",
                "currency": "EGP"
            }),
            Some("tr-bob"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/transfers",
            &alice,
            json!({
                "from_account_id": bank_id,
                "to_account_id": cash_id,
                "amount": "10.00",
                "currency": "EGP"
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "idempotency_key_required");

    // ?pair=true removes both legs and restores both balances.
    let (status, _, _) = send(
        &app,
        delete_req(
            &format!("/api/v1/finance/transactions/{out_id}?pair=true"),
            &alice,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _, _) = send(
        &app,
        delete_req(&format!("/api/v1/finance/transactions/{out_id}"), &alice),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(db_balance(&pool, &bank_id).await, "-120.0000");
    assert_eq!(db_balance(&pool, &cash_id).await, "-450.0000");
    let internal_rows: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM transactions \
         WHERE user_id = (SELECT id FROM users WHERE email = 'ledger@example.com') \
           AND intent_bucket = 'internal_transfer'",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(internal_rows, 0, "both transfer legs removed");
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn dry_run_and_arabic_quick_add_contract() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let alice = register(&app, "quickadd@example.com").await;
    let bob = register(&app, "quickadd-bob@example.com").await;

    let cash = create_account(&app, &alice, "Cash Wallet", "cash", "EGP").await;
    let bank = create_account(&app, &alice, "Main Bank", "bank", "EGP").await;
    let cib = create_account(&app, &alice, "CIB Checking", "bank", "EGP").await;
    let bob_bank = create_account(&app, &bob, "Bob Bank", "bank", "EGP").await;
    let cash_id = cash["id"].as_str().unwrap().to_owned();
    let bank_id = bank["id"].as_str().unwrap().to_owned();
    let cib_id = cib["id"].as_str().unwrap().to_owned();
    let bob_bank_id = bob_bank["id"].as_str().unwrap().to_owned();
    let category_id = seed_category(&pool, "quickadd@example.com", "Transport", "transport").await;

    // Dry-run: Arabic-Indic quick-add parses with zero writes.
    let (status, _, dry_quick) = send(
        &app,
        post_json(
            "/api/v1/finance/capture/dry-run",
            &alice,
            json!({"source": {"source_kind": "quick_add", "text": "٥٠ تاكسي كاش"}}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{dry_quick}");
    assert_eq!(dry_quick["direction"], "debit");
    assert_eq!(dec(&dry_quick["amount"]), Decimal::from_str("50").unwrap());
    assert_eq!(dry_quick["currency"], "EGP");
    assert_eq!(dry_quick["merchant"], "تاكسي");
    assert_eq!(dry_quick["intent_bucket"], "essential_need");
    assert_eq!(dry_quick["triage_status"], "auto");
    assert_eq!(dry_quick["account_id"], cash_id.as_str());
    assert_eq!(dry_quick["account_name"], "Cash Wallet");
    assert_eq!(dry_quick["account_confidence"], "high");
    assert_eq!(dry_quick["institution"], Value::Null);
    assert_eq!(dry_quick["parse_errors"], json!([]));

    // Dry-run: bank SMS resolves institution + merchant + intent.
    let (status, _, dry_sms) = send(
        &app,
        post_json(
            "/api/v1/finance/capture/dry-run",
            &alice,
            json!({
                "source": {
                    "source_kind": "sms",
                    "raw_text": "Your CIB card ending 1104 was used for EGP 1,240.75 at WATANIYA PETROL on 12/12/2026"
                }
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{dry_sms}");
    assert_eq!(dry_sms["direction"], "debit");
    assert_eq!(
        dec(&dry_sms["amount"]),
        Decimal::from_str("1240.75").unwrap()
    );
    assert_eq!(dry_sms["merchant"], "WATANIYA PETROL");
    assert_eq!(dry_sms["intent_bucket"], "essential_need");
    assert_eq!(dry_sms["triage_status"], "auto");
    assert_eq!(dry_sms["institution"], "cib");
    assert_eq!(dry_sms["account_id"], cib_id.as_str());
    assert_eq!(dry_sms["account_name"], "CIB Checking");
    assert_eq!(dry_sms["account_confidence"], "high");

    // Dry-run edge cases leave the read model untouched.
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture/dry-run",
            &alice,
            json!({
                "source": {
                    "source_kind": "sms",
                    "raw_text": "Good morning, don't forget the milk"
                }
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY, "{body}");
    assert_eq!(body["code"], "unparseable_sms");
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/capture/dry-run",
            &alice,
            json!({"source": {"source_kind": "sms", "raw_text": "   "}}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/capture/dry-run",
            &alice,
            json!({"source": {"source_kind": "quick_add", "text": "٠ تاكسي"}}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture/dry-run",
            &alice,
            json!({"source": {"source_kind": "quick_add", "text": "تاكسي كاش"}}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY, "{body}");
    assert_eq!(body["code"], "unparseable_sms");
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/capture/dry-run",
            &alice,
            json!({
                "source": {"source_kind": "quick_add", "text": "50 تاكسي كاش"},
                "account_id": bob_bank_id
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, ledger) = send(&app, get("/api/v1/finance/transactions", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        ledger["items"].as_array().unwrap().len(),
        0,
        "dry-run writes nothing"
    );
    assert_eq!(db_balance(&pool, &cash_id).await, "0.0000");
    assert_eq!(db_balance(&pool, &bank_id).await, "0.0000");
    assert_eq!(db_balance(&pool, &cib_id).await, "0.0000");

    // Real capture: the documented Arabic quick-add stores EGP 50 essential taxi.
    let (status, _, captured) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({"source": {"source_kind": "quick_add", "text": "٥٠ تاكسي كاش"}}),
            Some("qa-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{captured}");
    assert_eq!(captured["replayed"], false);
    let txn = &captured["transaction"];
    assert_eq!(txn["direction"], "debit");
    assert_eq!(dec(&txn["amount"]), Decimal::from_str("50").unwrap());
    assert_eq!(txn["currency"], "EGP");
    assert_eq!(txn["merchant"], "تاكسي");
    assert_eq!(txn["intent_bucket"], "essential_need");
    assert_eq!(txn["triage_status"], "auto");
    assert_eq!(txn["source"], "capture");
    assert_eq!(txn["account_id"], cash_id.as_str());
    assert_eq!(txn["impulse_flag"], false);
    assert_eq!(db_balance(&pool, &cash_id).await, "-50.0000");

    // Structured capture persists note, category and occurred_at.
    let (status, _, structured) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({
                "source": {
                    "source_kind": "structured",
                    "direction": "credit",
                    "amount": "250.00",
                    "currency": "EGP",
                    "merchant": "Refund",
                    "intent_bucket": "essential_need",
                    "primary_category_id": category_id,
                    "note": "returned item",
                    "occurred_at": "2026-12-15T10:00:00Z"
                },
                "account_id": bank_id
            }),
            Some("st-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{structured}");
    let structured_txn = &structured["transaction"];
    assert_eq!(structured_txn["direction"], "credit");
    assert_eq!(
        dec(&structured_txn["amount"]),
        Decimal::from_str("250").unwrap()
    );
    assert_eq!(structured_txn["merchant"], "Refund");
    assert_eq!(structured_txn["intent_bucket"], "essential_need");
    assert_eq!(structured_txn["primary_category_id"], category_id.as_str());
    assert_eq!(structured_txn["note"], "returned item");
    assert_eq!(structured_txn["triage_status"], "confirmed");
    assert_eq!(structured_txn["source"], "capture");
    assert_eq!(structured_txn["account_id"], bank_id.as_str());
    assert!(structured_txn["created_at"]
        .as_str()
        .unwrap()
        .starts_with("2026-12-15T10:00:00"));
    assert_eq!(db_balance(&pool, &bank_id).await, "250.0000");

    // Rejections: zero amounts, crossed tenancy and keyless captures.
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({
                "source": {
                    "source_kind": "structured",
                    "direction": "debit",
                    "amount": "0",
                    "currency": "EGP"
                }
            }),
            Some("st-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({"source": {"source_kind": "quick_add", "text": "0 taxi cash"}}),
            Some("qa-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({
                "source": {"source_kind": "quick_add", "text": "10 taxi cash"},
                "account_id": bob_bank_id
            }),
            Some("qa-stolen"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // Quick-add direction override flips a charity payment to income.
    let (status, _, credit) = send(
        &app,
        post_json(
            "/api/v1/finance/capture",
            &alice,
            json!({
                "source": {
                    "source_kind": "quick_add",
                    "text": "100 صدقة",
                    "direction": "credit"
                }
            }),
            Some("qa-3"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{credit}");
    let credit_txn = &credit["transaction"];
    assert_eq!(credit_txn["direction"], "credit");
    assert_eq!(credit_txn["intent_bucket"], "charity_family");
    assert_eq!(credit_txn["merchant"], "صدقة");
    assert_eq!(credit_txn["triage_status"], "auto");
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn recurring_bill_lifecycle_contract() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let alice = register(&app, "bills@example.com").await;
    let bob = register(&app, "bills-bob@example.com").await;

    let bank = create_account(&app, &alice, "Main Bank", "bank", "EGP").await;
    let bank_id = bank["id"].as_str().unwrap().to_owned();
    let bob_bank = create_account(&app, &bob, "Bob Bank", "bank", "EGP").await;
    let today = Utc::now().date_naive();
    let monthly_anchor = (today + chrono::Duration::days(2)).to_string();
    let weekly_anchor = (today + chrono::Duration::days(1)).to_string();

    let (status, _, rent) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &alice,
            json!({
                "direction": "bill",
                "title": "Rent",
                "amount": "8000.00",
                "currency": "EGP",
                "account_id": bank_id,
                "cadence": "monthly",
                "anchor_date": monthly_anchor,
                "alert_lead_hours": 72
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{rent}");
    assert_eq!(rent["next_due_date"], monthly_anchor.as_str());
    assert_eq!(rent["active"], true);
    let rent_id = rent["id"].as_str().unwrap().to_owned();
    let rent_uri = format!("/api/v1/finance/recurring/{rent_id}");

    let (status, _, cleaning) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &alice,
            json!({
                "direction": "bill",
                "title": "Cleaning",
                "amount": "200.00",
                "currency": "EGP",
                "account_id": bank_id,
                "cadence": "weekly",
                "anchor_date": weekly_anchor
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{cleaning}");
    assert_eq!(cleaning["next_due_date"], weekly_anchor.as_str());
    assert_eq!(cleaning["alert_lead_hours"], 72, "defaults to 72h");
    let cleaning_id = cleaning["id"].as_str().unwrap().to_owned();
    let cleaning_uri = format!("/api/v1/finance/recurring/{cleaning_id}");

    // Validation and tenancy on create.
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &alice,
            json!({
                "direction": "bill",
                "title": "Bad",
                "amount": "0",
                "currency": "EGP",
                "cadence": "monthly",
                "anchor_date": monthly_anchor
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &alice,
            json!({
                "direction": "bill",
                "title": "Bad",
                "amount": "10.00",
                "currency": "EGP",
                "cadence": "daily",
                "anchor_date": monthly_anchor
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &alice,
            json!({
                "direction": "bill",
                "title": "Bad",
                "amount": "10.00",
                "currency": "EGP",
                "cadence": "monthly",
                "anchor_date": "20-12-2026"
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &alice,
            json!({
                "direction": "bill",
                "title": "Stolen",
                "amount": "10.00",
                "currency": "EGP",
                "cadence": "monthly",
                "anchor_date": monthly_anchor,
                "account_id": bob_bank["id"]
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // List + active validation.
    let (status, _, listed) = send(&app, get("/api/v1/finance/recurring", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(listed.as_array().unwrap().len(), 2);
    let (status, _, _) = send(&app, get("/api/v1/finance/recurring?active=bogus", &alice)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);

    // PATCH edits fields without moving the due date.
    let (status, _, patched) = send(
        &app,
        patch_json(
            &rent_uri,
            &alice,
            json!({"title": "Rent (flat)", "amount": "8500.00"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{patched}");
    assert_eq!(patched["title"], "Rent (flat)");
    assert_eq!(dec(&patched["amount"]), Decimal::from_str("8500").unwrap());
    assert_eq!(patched["next_due_date"], monthly_anchor.as_str());
    let (status, _, _) = send(&app, patch_json(&rent_uri, &alice, json!({"amount": "-1"}))).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        patch_json(&rent_uri, &bob, json!({"title": "Hijack"})),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // Pay monthly bill: books one confirmed recurring transaction and advances a month.
    let pay_rent_uri = format!("{rent_uri}/pay");
    let (status, _, paid) = send(
        &app,
        post_json(
            &pay_rent_uri,
            &alice,
            json!({"note": "December rent"}),
            Some("pay-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{paid}");
    assert_eq!(paid["replayed"], false);
    let expected_next = NaiveDate::parse_from_str(&monthly_anchor, "%Y-%m-%d")
        .unwrap()
        .checked_add_months(Months::new(1))
        .unwrap()
        .to_string();
    assert_eq!(paid["schedule"]["next_due_date"], expected_next.as_str());
    let paid_txn = &paid["transaction"];
    assert_eq!(paid_txn["direction"], "debit");
    assert_eq!(dec(&paid_txn["amount"]), Decimal::from_str("8500").unwrap());
    assert_eq!(paid_txn["source"], "recurring");
    assert_eq!(paid_txn["triage_status"], "confirmed");
    assert_eq!(paid_txn["merchant"], "Rent (flat)");
    assert_eq!(paid_txn["note"], "December rent");
    assert_eq!(paid_txn["account_id"], bank_id.as_str());
    assert_eq!(db_balance(&pool, &bank_id).await, "-8500.0000");

    // Replaying the same key is a no-op: same transaction, schedule and balance.
    let (status, _, replay) = send(
        &app,
        post_json(&pay_rent_uri, &alice, json!({}), Some("pay-1")),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{replay}");
    assert_eq!(replay["replayed"], true);
    assert_eq!(replay["transaction"]["id"], paid_txn["id"]);
    assert_eq!(replay["schedule"]["next_due_date"], expected_next.as_str());
    assert_eq!(db_balance(&pool, &bank_id).await, "-8500.0000");

    // Pay weekly bill with an amount override.
    let pay_cleaning_uri = format!("{cleaning_uri}/pay");
    let (status, _, paid_weekly) = send(
        &app,
        post_json(
            &pay_cleaning_uri,
            &alice,
            json!({"amount": "250.00"}),
            Some("pay-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{paid_weekly}");
    let weekly_next = (NaiveDate::parse_from_str(&weekly_anchor, "%Y-%m-%d").unwrap()
        + chrono::Duration::days(7))
    .to_string();
    assert_eq!(
        paid_weekly["schedule"]["next_due_date"],
        weekly_next.as_str()
    );
    assert_eq!(
        dec(&paid_weekly["transaction"]["amount"]),
        Decimal::from_str("250").unwrap()
    );
    assert_eq!(db_balance(&pool, &bank_id).await, "-8750.0000");

    // USD bill cannot be paid from an EGP-only account.
    let (status, _, usd_schedule) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &alice,
            json!({
                "direction": "bill",
                "title": "USD SaaS",
                "amount": "10.00",
                "currency": "USD",
                "cadence": "monthly",
                "anchor_date": monthly_anchor
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{usd_schedule}");
    let usd_id = usd_schedule["id"].as_str().unwrap();
    let (status, _, body) = send(
        &app,
        post_json(
            &format!("/api/v1/finance/recurring/{usd_id}/pay"),
            &alice,
            json!({}),
            Some("pay-3"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY, "{body}");
    assert_eq!(body["code"], "currency_mismatch");

    // Bob cannot pay, edit or delete Alice's schedule.
    let (status, _, _) = send(
        &app,
        post_json(&pay_rent_uri, &bob, json!({}), Some("bob-pay")),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, _) = send(&app, delete_req(&rent_uri, &bob)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // Toggle active and filter.
    let (status, _, toggled) = send(
        &app,
        patch_json(&cleaning_uri, &alice, json!({"active": false})),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{toggled}");
    assert_eq!(toggled["active"], false);
    let (_, _, inactive) = send(&app, get("/api/v1/finance/recurring?active=false", &alice)).await;
    let inactive_rows = inactive.as_array().unwrap();
    assert_eq!(inactive_rows.len(), 1);
    assert_eq!(inactive_rows[0]["id"], cleaning_id.as_str());

    // Delete lifecycle + pay errors.
    let (status, _, _) = send(&app, delete_req(&rent_uri, &alice)).await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _, _) = send(&app, delete_req(&rent_uri, &alice)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, _) = send(
        &app,
        post_json(&pay_rent_uri, &alice, json!({}), Some("pay-4")),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, body) = send(
        &app,
        post_json(&format!("{cleaning_uri}/pay"), &alice, json!({}), None),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "idempotency_key_required");
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn summary_exact_decimal_excludes_transfers_and_isolates_currencies() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "summary@example.com").await;

    let bank =
        create_account_with_opening(&app, &token, "Main Bank", "bank", "EGP", "10000.00").await;
    let cash =
        create_account_with_opening(&app, &token, "Cash Wallet", "cash", "EGP", "500.00").await;
    let usd = create_account_with_opening(&app, &token, "USD Vault", "bank", "USD", "300.00").await;
    assert_eq!(dec(&bank["balance"]), Decimal::from_str("10000").unwrap());

    // 300 EGP essential need.
    let (status, _, essential) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &token,
            json!({
                "account_id": bank["id"],
                "direction": "debit",
                "amount": "300.00",
                "currency": "EGP",
                "merchant": "Metro",
                "intent_bucket": "essential_need",
                "occurred_at": "2026-12-15T10:00:00Z"
            }),
            Some("s-1"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{essential}");

    // 450 EGP late-night lifestyle want (impulse, still counted).
    let (status, _, impulse) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &token,
            json!({
                "account_id": cash["id"],
                "direction": "debit",
                "amount": "450.00",
                "currency": "EGP",
                "merchant": "Late Coffee",
                "intent_bucket": "lifestyle_want",
                "occurred_at": "2026-12-12T21:30:00Z"
            }),
            Some("s-2"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{impulse}");
    assert_eq!(impulse["impulse_flag"], true);

    // 25,000 EGP income.
    let (status, _, income) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &token,
            json!({
                "account_id": bank["id"],
                "direction": "credit",
                "amount": "25000.00",
                "currency": "EGP",
                "merchant": "Salary",
                "occurred_at": "2026-12-14T10:00:00Z"
            }),
            Some("s-3"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{income}");

    // 10 USD essential need isolated to USD summaries.
    let (status, _, usd_expense) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &token,
            json!({
                "account_id": usd["id"],
                "direction": "debit",
                "amount": "10.00",
                "currency": "USD",
                "merchant": "Cloud",
                "intent_bucket": "essential_need",
                "occurred_at": "2026-12-15T10:00:00Z"
            }),
            Some("s-4"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{usd_expense}");

    // 100 EGP essential need parked in pending review.
    let (status, _, pending) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &token,
            json!({
                "account_id": bank["id"],
                "direction": "debit",
                "amount": "100.00",
                "currency": "EGP",
                "merchant": "Pharmacy",
                "intent_bucket": "essential_need",
                "occurred_at": "2026-12-16T10:00:00Z"
            }),
            Some("s-5"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{pending}");
    let pending_id = pending["id"].as_str().unwrap().to_owned();
    let (status, _, _) = send(
        &app,
        patch_json(
            &format!("/api/v1/finance/transactions/{pending_id}"),
            &token,
            json!({"triage_status": "pending_review"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);

    // A 1,000 EGP transfer must not move income, expense or buckets.
    let (status, _, transfer) = send(
        &app,
        post_json(
            "/api/v1/finance/transfers",
            &token,
            json!({
                "from_account_id": bank["id"],
                "to_account_id": cash["id"],
                "amount": "1000.00",
                "currency": "EGP",
                "occurred_at": "2026-12-16T12:00:00Z"
            }),
            Some("s-transfer"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{transfer}");

    // Bills due in December only (the January bill is out of range).
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &token,
            json!({
                "direction": "bill",
                "title": "Rent",
                "amount": "8000.00",
                "currency": "EGP",
                "cadence": "monthly",
                "anchor_date": "2026-12-20"
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/recurring",
            &token,
            json!({
                "direction": "bill",
                "title": "Annual License",
                "amount": "100.00",
                "currency": "EGP",
                "cadence": "monthly",
                "anchor_date": "2027-01-15"
            }),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);

    let (status, _, summary) = send(
        &app,
        get(
            "/api/v1/finance/summary?currency=EGP&month=2026-12&runway_months=3",
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{summary}");
    assert_eq!(summary["currency"], "EGP");
    assert_eq!(
        dec(&summary["total_balance"]),
        Decimal::from_str("34650").unwrap()
    );
    let balances = summary["balances_by_currency"].as_array().unwrap();
    assert_eq!(balances.len(), 2);
    let egp = balances
        .iter()
        .find(|entry| entry["currency"] == "EGP")
        .unwrap();
    assert_eq!(dec(&egp["balance"]), Decimal::from_str("34650").unwrap());
    let usd_entry = balances
        .iter()
        .find(|entry| entry["currency"] == "USD")
        .unwrap();
    assert_eq!(
        dec(&usd_entry["balance"]),
        Decimal::from_str("290").unwrap()
    );
    assert_eq!(
        dec(&summary["month"]["income"]),
        Decimal::from_str("25000").unwrap()
    );
    assert_eq!(
        dec(&summary["month"]["expense"]),
        Decimal::from_str("850").unwrap()
    );
    assert_eq!(
        dec(&summary["month"]["net"]),
        Decimal::from_str("24150").unwrap()
    );
    let buckets = summary["bucket_totals"].as_array().unwrap();
    assert_eq!(buckets.len(), 5, "five canonical spending buckets");
    let essential = buckets
        .iter()
        .find(|bucket| bucket["bucket"] == "essential_need")
        .unwrap();
    assert_eq!(dec(&essential["total"]), Decimal::from_str("400").unwrap());
    assert_eq!(essential["share_bps"], 4706);
    let lifestyle = buckets
        .iter()
        .find(|bucket| bucket["bucket"] == "lifestyle_want")
        .unwrap();
    assert_eq!(dec(&lifestyle["total"]), Decimal::from_str("450").unwrap());
    assert_eq!(lifestyle["share_bps"], 5294);
    let runway = &summary["runway"];
    assert_eq!(runway["months_tenths"], 1223);
    assert_eq!(
        dec(&runway["liquid_reserves"]),
        Decimal::from_str("34650").unwrap()
    );
    assert_eq!(
        dec(&runway["monthly_overhead"]),
        Decimal::from_str("283.3333").unwrap()
    );
    assert_eq!(runway["window_months"], 3);
    assert_eq!(runway["has_overhead"], true);
    assert_eq!(summary["pending_triage_count"], 1);
    assert_eq!(summary["bills_due_count"], 1);

    // USD summary isolates USD balances, spend and buckets.
    let (status, _, usd_summary) = send(
        &app,
        get(
            "/api/v1/finance/summary?currency=USD&month=2026-12&runway_months=3",
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{usd_summary}");
    assert_eq!(
        dec(&usd_summary["total_balance"]),
        Decimal::from_str("290").unwrap()
    );
    assert_eq!(dec(&usd_summary["month"]["income"]), Decimal::ZERO);
    assert_eq!(
        dec(&usd_summary["month"]["expense"]),
        Decimal::from_str("10").unwrap()
    );
    let usd_buckets = usd_summary["bucket_totals"].as_array().unwrap();
    let usd_essential = usd_buckets
        .iter()
        .find(|bucket| bucket["bucket"] == "essential_need")
        .unwrap();
    assert_eq!(
        dec(&usd_essential["total"]),
        Decimal::from_str("10").unwrap()
    );
    assert_eq!(usd_essential["share_bps"], 10000);

    // Query validation.
    let (status, _, _) = send(&app, get("/api/v1/finance/summary?currency=GBP", &token)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(&app, get("/api/v1/finance/summary?month=2026-13", &token)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(&app, get("/api/v1/finance/summary?runway_months=0", &token)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        get("/api/v1/finance/summary?runway_months=25", &token),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);

    // A fresh user gets a well-formed empty summary.
    let bob = register(&app, "summary-bob@example.com").await;
    let (status, _, empty) = send(
        &app,
        get("/api/v1/finance/summary?currency=EGP&month=2026-12", &bob),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{empty}");
    assert_eq!(dec(&empty["total_balance"]), Decimal::ZERO);
    assert_eq!(empty["balances_by_currency"], json!([]));
    assert_eq!(dec(&empty["month"]["income"]), Decimal::ZERO);
    assert_eq!(dec(&empty["month"]["expense"]), Decimal::ZERO);
    assert_eq!(dec(&empty["month"]["net"]), Decimal::ZERO);
    let empty_buckets = empty["bucket_totals"].as_array().unwrap();
    assert_eq!(empty_buckets.len(), 5);
    assert!(empty_buckets.iter().all(|bucket| bucket["share_bps"] == 0));
    assert_eq!(empty["runway"]["has_overhead"], false);
    assert_eq!(empty["runway"]["months_tenths"], 0);
    assert_eq!(empty["pending_triage_count"], 0);
    assert_eq!(empty["bills_due_count"], 0);
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn budgets_categories_shortcuts_templates_and_events_contract() {
    let (_pg, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let alice = register(&app, "templates@example.com").await;
    let bob = register(&app, "templates-bob@example.com").await;

    // Budgets: GET empty, PUT upsert, validation, tenancy.
    let (status, _, empty) = send(&app, get("/api/v1/finance/budgets", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(empty, json!([]));
    let (status, _, budget) = send(
        &app,
        put_json(
            "/api/v1/finance/budgets/essential_need",
            &alice,
            json!({"monthly_limit": "1500.00", "currency": "EGP"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{budget}");
    assert_eq!(budget["intent_bucket"], "essential_need");
    assert_eq!(
        dec(&budget["monthly_limit"]),
        Decimal::from_str("1500").unwrap()
    );
    assert_eq!(budget["currency"], "EGP");
    let budget_id = budget["id"].as_str().unwrap().to_owned();
    let (status, _, upserted) = send(
        &app,
        put_json(
            "/api/v1/finance/budgets/essential_need",
            &alice,
            json!({"monthly_limit": "2000.00", "currency": "EGP"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{upserted}");
    assert_eq!(
        upserted["id"],
        budget_id.as_str(),
        "upsert keeps one row per bucket"
    );
    assert_eq!(
        dec(&upserted["monthly_limit"]),
        Decimal::from_str("2000").unwrap()
    );
    let (status, _, listed) = send(&app, get("/api/v1/finance/budgets", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    let listed_rows = listed.as_array().unwrap();
    assert_eq!(listed_rows.len(), 1);
    assert_eq!(
        dec(&listed_rows[0]["monthly_limit"]),
        Decimal::from_str("2000").unwrap()
    );
    let (status, _, body) = send(
        &app,
        put_json(
            "/api/v1/finance/budgets/internal_transfer",
            &alice,
            json!({"monthly_limit": "10.00", "currency": "EGP"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    let (status, _, _) = send(
        &app,
        put_json(
            "/api/v1/finance/budgets/bogus",
            &alice,
            json!({"monthly_limit": "10.00", "currency": "EGP"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (status, _, _) = send(
        &app,
        put_json(
            "/api/v1/finance/budgets/essential_need",
            &alice,
            json!({"monthly_limit": "0", "currency": "EGP"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    let (_, _, bob_budgets) = send(&app, get("/api/v1/finance/budgets", &bob)).await;
    assert_eq!(bob_budgets, json!([]));

    // Categories: seeded rows are listed per user only.
    let (_, _, empty_categories) = send(&app, get("/api/v1/finance/categories", &alice)).await;
    assert_eq!(empty_categories, json!([]));
    let category_id = seed_category(&pool, "templates@example.com", "Rides", "rides").await;
    let (status, _, categories) = send(&app, get("/api/v1/finance/categories", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    let category_rows = categories.as_array().unwrap();
    assert_eq!(category_rows.len(), 1);
    assert_eq!(category_rows[0]["id"], category_id.as_str());
    assert_eq!(category_rows[0]["name"], "Rides");
    assert_eq!(category_rows[0]["slug"], "rides");
    let (_, _, bob_categories) = send(&app, get("/api/v1/finance/categories", &bob)).await;
    assert_eq!(bob_categories, json!([]));

    // Shortcut templates: allowlisted catalog requires auth and rejects unknowns.
    let no_auth = Request::builder()
        .method(Method::GET)
        .uri("/api/v1/finance/shortcuts/templates")
        .body(Body::empty())
        .unwrap();
    let (status, _, _) = send(&app, no_auth).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    let (status, _, templates) =
        send(&app, get("/api/v1/finance/shortcuts/templates", &alice)).await;
    assert_eq!(status, StatusCode::OK, "{templates}");
    let template_rows = templates.as_array().unwrap();
    assert_eq!(template_rows.len(), 6, "five shipped templates plus QNB");
    let qnb = template_rows
        .iter()
        .find(|template| template["type"] == "qnb")
        .expect("QNB template listed");
    assert_eq!(qnb["institution"], "QNB Alahli");
    assert!(qnb["display_name_ar"]
        .as_str()
        .is_some_and(|name| !name.is_empty()));
    assert!(qnb["sender_ids"]
        .as_array()
        .unwrap()
        .contains(&json!("QNB")));
    assert!(qnb["trigger_keywords_ar"]
        .as_array()
        .is_some_and(|keywords| !keywords.is_empty()));
    assert!(qnb["artifact_ref"].as_str().unwrap().contains("qnb"));
    assert!(qnb["install_url"].is_null());
    let (status, _, one) = send(&app, get("/api/v1/finance/shortcuts/templates/qnb", &alice)).await;
    assert_eq!(status, StatusCode::OK, "{one}");
    assert_eq!(one["type"], "qnb");
    let (status, _, body) = send(
        &app,
        get("/api/v1/finance/shortcuts/templates/does_not_exist", &alice),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(body["code"], "not_found");

    // Shortcut events: device header required, events applied idempotently.
    let bank = create_account(&app, &alice, "Main Bank", "bank", "EGP").await;
    let (status, _, tx_a) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": bank["id"],
                "direction": "debit",
                "amount": "25.00",
                "currency": "EGP",
                "merchant": "Baker",
                "intent_bucket": "essential_need",
                "occurred_at": "2026-12-15T10:00:00Z"
            }),
            Some("ev-tx-a"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{tx_a}");
    let tx_a_id = tx_a["id"].as_str().unwrap().to_owned();
    let (status, _, _) = send(
        &app,
        patch_json(
            &format!("/api/v1/finance/transactions/{tx_a_id}"),
            &alice,
            json!({"triage_status": "pending_review"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let (status, _, tx_b) = send(
        &app,
        post_json(
            "/api/v1/finance/transactions",
            &alice,
            json!({
                "account_id": bank["id"],
                "direction": "debit",
                "amount": "15.00",
                "currency": "EGP",
                "merchant": "Kiosk",
                "intent_bucket": "lifestyle_want",
                "occurred_at": "2026-12-15T11:00:00Z"
            }),
            Some("ev-tx-b"),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{tx_b}");
    let tx_b_id = tx_b["id"].as_str().unwrap().to_owned();

    let no_device = Request::builder()
        .method(Method::POST)
        .uri("/api/v1/finance/shortcuts/events")
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {alice}"))
        .body(Body::from(json!({"events": []}).to_string()))
        .unwrap();
    let (status, _, body) = send(&app, no_device).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(body["code"], "device_id_required");

    let missing = "00000000-0000-0000-0000-000000000009";
    let events_body = json!({"events": [
        {
            "id": "evt-1",
            "type": "review_action",
            "action": "confirm",
            "transaction_id": tx_a_id,
            "occurred_at_iso": "2026-12-17T10:00:00Z"
        },
        {
            "client_event_id": "evt-2",
            "type": "review_action",
            "action": "edit",
            "transaction_id": tx_b_id,
            "occurred_at_iso": "2026-12-17T10:05:00Z"
        },
        {
            "id": "evt-3",
            "type": "review_action",
            "action": "confirm",
            "transaction_id": missing,
            "occurred_at_iso": "2026-12-17T10:06:00Z"
        }
    ]});
    let (status, _, outcome) = send(
        &app,
        post_json(
            "/api/v1/finance/shortcuts/events",
            &alice,
            events_body.clone(),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{outcome}");
    assert_eq!(outcome["applied"], 2);
    assert_eq!(outcome["skipped"], 1);
    let (_, _, ledger) = send(&app, get("/api/v1/finance/transactions", &alice)).await;
    let rows = ledger["items"].as_array().unwrap();
    let row_a = rows
        .iter()
        .find(|row| row["id"] == tx_a_id.as_str())
        .unwrap();
    assert_eq!(row_a["triage_status"], "confirmed");
    let row_b = rows
        .iter()
        .find(|row| row["id"] == tx_b_id.as_str())
        .unwrap();
    assert_eq!(row_b["triage_status"], "pending_review");

    // Replaying the same event ids is a no-op.
    let (status, _, replay) = send(
        &app,
        post_json(
            "/api/v1/finance/shortcuts/events",
            &alice,
            events_body,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{replay}");
    assert_eq!(replay["applied"], 0);
    assert_eq!(replay["skipped"], 3);

    // Bad timestamps and unknown actions are skipped without applying.
    let (status, _, bad_outcome) = send(
        &app,
        post_json(
            "/api/v1/finance/shortcuts/events",
            &alice,
            json!({"events": [
                {
                    "id": "evt-4",
                    "type": "review_action",
                    "action": "confirm",
                    "transaction_id": tx_a_id,
                    "occurred_at_iso": "not-a-date"
                },
                {
                    "id": "evt-5",
                    "type": "review_action",
                    "action": "archive",
                    "transaction_id": tx_a_id,
                    "occurred_at_iso": "2026-12-17T10:00:00Z"
                }
            ]}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{bad_outcome}");
    assert_eq!(bad_outcome["applied"], 0);
    assert_eq!(bad_outcome["skipped"], 2);

    // Foreign transactions are skipped for another user.
    let (status, _, bob_outcome) = send(
        &app,
        post_json(
            "/api/v1/finance/shortcuts/events",
            &bob,
            json!({"events": [
                {
                    "id": "evt-6",
                    "type": "review_action",
                    "action": "confirm",
                    "transaction_id": tx_a_id,
                    "occurred_at_iso": "2026-12-17T10:00:00Z"
                }
            ]}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{bob_outcome}");
    assert_eq!(bob_outcome["applied"], 0);
    assert_eq!(bob_outcome["skipped"], 1);

    // More than 100 events is rejected.
    let too_many: Vec<Value> = (0..101)
        .map(|index| {
            json!({
                "id": format!("bulk-{index}"),
                "type": "review_action",
                "action": "confirm",
                "transaction_id": tx_a_id,
                "occurred_at_iso": "2026-12-17T10:00:00Z"
            })
        })
        .collect();
    let (status, _, _) = send(
        &app,
        post_json(
            "/api/v1/finance/shortcuts/events",
            &alice,
            json!({"events": too_many}),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
}
