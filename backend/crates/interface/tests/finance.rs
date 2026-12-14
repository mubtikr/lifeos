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
use chrono::Utc;
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::finance::service::FinanceService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::finance::{
    PgAccountRepository, PgRecurringScheduleRepository, PgTransactionRepository,
    TracingFinanceEventPublisher,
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
    assert_eq!(ledger.as_array().unwrap().len(), 9);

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
    let rows = ledger.as_array().unwrap();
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
    assert_eq!(bob_ledger.as_array().unwrap().len(), 0, "tenancy");
    let (status, _, alice_ledger) = send(&app, get("/api/v1/finance/transactions", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        alice_ledger.as_array().unwrap().len(),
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
