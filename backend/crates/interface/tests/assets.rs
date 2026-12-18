//! TASK-503A acceptance proofs: market sanitizer fixtures, valuation cache and
//! cooldown, guardrails, TCO auto-link, maintenance proposals and tenancy.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, sync::Arc, time::Duration};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use lifeos_application::assets::AssetsService;
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::finance::service::FinanceService;
use lifeos_infrastructure::assets::{
    PgAssetRepository, PgMaintenanceProposalSink, UnconfiguredMarketValuationProvider,
};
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

async fn apply_up_migrations(pool: &PgPool) {
    let mut files: Vec<PathBuf> =
        std::fs::read_dir(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations"))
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

fn assets_service(pool: &PgPool) -> Arc<AssetsService> {
    Arc::new(AssetsService::new(
        Arc::new(PgAssetRepository::new(pool.clone())),
        Arc::new(UnconfiguredMarketValuationProvider),
        Arc::new(PgMaintenanceProposalSink::new(pool.clone())),
    ))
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
            .with_assets(assets_service(pool))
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
        serde_json::from_slice(&bytes).expect("non-empty bodies are JSON")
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

fn post_json(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::from(body.to_string()))
        .unwrap()
}

fn get(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::GET)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

fn dec(value: &Value) -> Decimal {
    Decimal::from_str(value.as_str().expect("decimal serialized as string")).unwrap()
}

fn listing(title: &str, price: &str, url: &str, source: &str) -> Value {
    json!({
        "title": title,
        "description": title,
        "raw_price": price,
        "url": url,
        "source": source
    })
}

#[tokio::test]
async fn market_sanitizer_fixtures_hold_over_http() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "assets-sanitizer@example.com").await;

    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/assets/valuation/preview",
            &token,
            json!({
                "listings": [
                    listing("سبرانزا A113 موديل 2012 مقدم 65,000 وقسط شهري", "65000", "https://www.facebook.com/marketplace/item/1", "facebook"),
                    listing("Toyota Corolla 2018", "123456", "https://www.dubizzle.com.eg/1", "dubizzle"),
                    listing("Hyundai Elantra 2019", "1", "https://www.dubizzle.com.eg/2", "dubizzle")
                ]
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_GATEWAY, "all-junk band: {body}");
    assert_eq!(body["code"], "valuation_unavailable");

    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/assets/valuation/preview",
            &token,
            json!({
                "listings": [
                    listing("سبرانزا A113 موديل 2012 مقدم 65,000 وقسط شهري", "65000", "https://www.facebook.com/marketplace/item/1", "facebook"),
                    listing("Hyundai Elantra 2019", "245000", "https://www.dubizzle.com.eg/1", "dubizzle"),
                    listing("Hyundai Elantra 2020", "260000", "https://www.facebook.com/marketplace/item/2", "facebook"),
                    listing("Hyundai Elantra 2020 full option", "265000", "https://www.dubizzle.com.eg/3", "dubizzle"),
                    listing("Hyundai Elantra 2021", "275000", "https://www.facebook.com/marketplace/item/4", "facebook"),
                    listing("Hyundai Elantra 2021 low km", "290000", "https://www.dubizzle.com.eg/5", "dubizzle")
                ]
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "fixture band: {body}");
    assert_eq!(dec(&body["low"]), Decimal::from(245000));
    assert_eq!(dec(&body["median"]), Decimal::from(265000));
    assert_eq!(dec(&body["high"]), Decimal::from(290000));
    assert_eq!(body["sample_count"], 5);
    assert_eq!(body["rejected_count"], 1);
    assert_eq!(body["source_urls"].as_array().unwrap().len(), 5);
}

#[tokio::test]
async fn assets_flow_guardrails_maintenance_and_tenancy() {
    let (_container, pg_url) = start_pg().await;
    let pool = connect(&pg_url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool);
    let token = register(&app, "assets-owner@example.com").await;
    let other = register(&app, "assets-other@example.com").await;

    let (status, _, account) = send(
        &app,
        post_json(
            "/api/v1/finance/accounts",
            &token,
            json!({
                "name": "Cash",
                "account_type": "cash",
                "currency": "EGP",
                "opening_balance": "350000"
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "account: {account}");
    let account_id = account["id"].as_str().unwrap().to_owned();

    let listings = json!([
        listing(
            "Hyundai Elantra 2019",
            "245000",
            "https://www.dubizzle.com.eg/1",
            "dubizzle"
        ),
        listing(
            "Hyundai Elantra 2020",
            "260000",
            "https://www.facebook.com/marketplace/item/2",
            "facebook"
        ),
        listing(
            "Hyundai Elantra 2020 full option",
            "265000",
            "https://www.dubizzle.com.eg/3",
            "dubizzle"
        ),
        listing(
            "Hyundai Elantra 2021",
            "275000",
            "https://www.facebook.com/marketplace/item/4",
            "facebook"
        ),
        listing(
            "Hyundai Elantra 2021 low km",
            "290000",
            "https://www.dubizzle.com.eg/5",
            "dubizzle"
        )
    ]);
    let (status, _, asset) = send(
        &app,
        post_json(
            "/api/v1/assets",
            &token,
            json!({
                "asset_class": "vehicle",
                "make": "Hyundai",
                "model": "Elantra",
                "year": 2020,
                "metadata": {"condition_grade": "excellent"},
                "purchase_price": "300000",
                "initial_market_listings": listings
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "create asset: {asset}");
    let asset_id = asset["id"].as_str().unwrap().to_owned();
    assert_eq!(dec(&asset["market_value_low"]), Decimal::from(245000));
    assert_eq!(dec(&asset["market_value_median"]), Decimal::from(265000));
    assert_eq!(dec(&asset["market_value_high"]), Decimal::from(290000));
    assert_eq!(asset["asset_behavior"], "depreciating");

    let (status, headers, body) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri(format!("/api/v1/assets/{asset_id}/revalue"))
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::TOO_MANY_REQUESTS, "cooldown: {body}");
    assert_eq!(body["code"], "valuation_cooldown");
    assert!(headers.get("retry-after").is_some());

    let (status, _, body) = send(
        &app,
        post_json(
            "/api/v1/assets",
            &token,
            json!({
                "asset_class": "vehicle",
                "make": "Fiat",
                "model": "Corolla",
                "year": 2012,
                "metadata": {},
                "initial_market_listings": [
                    listing("Fiat Corolla 2012", "260000", "https://www.dubizzle.com.eg/9", "dubizzle")
                ]
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    let trade_in_id = body["id"].as_str().unwrap().to_owned();

    let (status, _, goal) = send(
        &app,
        post_json(
            "/api/v1/assets/goals",
            &token,
            json!({
                "target_title": "Upgrade to SUV",
                "trade_in_asset_id": trade_in_id,
                "target_median_price": "450000",
                "monthly_essential_expenses": "20000",
                "monthly_income": "20000",
                "new_monthly_operating_cost": "1000"
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "goal: {goal}");
    assert_eq!(goal["safe_to_buy_verdict"], "BLOCKED_OVEREXTENDED");
    let report = &goal["guardrail_report"];
    assert_eq!(dec(&report["emergency_cash_floor"]), Decimal::from(120000));
    assert_eq!(
        dec(&report["safe_to_buy_net_worth"]),
        Decimal::from(1500000)
    );
    assert_eq!(report["asset_cap_ok"], false);
    assert_eq!(
        dec(&report["trade_in_gap"]["net_cash_gap"]),
        dec(&json!("201400"))
    );

    let (status, _, eval) = send(
        &app,
        post_json(
            "/api/v1/assets/guardrails/evaluate",
            &token,
            json!({
                "net_worth": "600000",
                "liquid_cash": "350000",
                "monthly_essential_expenses": "20000",
                "target_price": "450000",
                "current_resale_value": "260000",
                "monthly_income": "100000",
                "new_monthly_operating_cost": "2000"
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "evaluate: {eval}");
    assert_eq!(eval["report"]["verdict"], "BLOCKED_OVEREXTENDED");
    assert_eq!(
        dec(&eval["report"]["safe_to_buy_net_worth"]),
        Decimal::from(1500000)
    );

    let (status, _, maintenance) = send(
        &app,
        post_json(
            &format!("/api/v1/assets/{asset_id}/maintenance"),
            &token,
            json!({
                "task_name": "Oil change",
                "interval_km": 5000,
                "interval_days": 180,
                "next_due_date": "2026-12-25"
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "maintenance: {maintenance}");
    let (status, _, sync) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/assets/maintenance/sync")
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "sync: {sync}");
    assert_eq!(sync["due_count"], 1);
    assert_eq!(sync["created_count"], 1);
    let (_, _, again) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/assets/maintenance/sync")
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(again["created_count"], 0);
    let proposals: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM calendar_proposals WHERE source_module = 'assets_maintenance'",
    )
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(proposals, 1);

    let user_id: uuid::Uuid =
        sqlx::query_scalar("SELECT user_id FROM accounts WHERE id = $1::uuid")
            .bind(&account_id)
            .fetch_one(&pool)
            .await
            .unwrap();
    for (merchant, amount, key) in [
        ("Wataniya", "4000", "fuel-1"),
        ("Coffee Shop", "80", "coffee-1"),
        ("Mechanic", "60000", "repair-1"),
    ] {
        sqlx::query(
            "INSERT INTO transactions (user_id, account_id, direction, amount, currency, egp_equivalent, balance_amount, merchant, idempotency_key, created_at) \
             VALUES ($1, $2::uuid, 'debit', $3::numeric, 'EGP', $3::numeric, 0, $4, $5, NOW())",
        )
        .bind(user_id)
        .bind(&account_id)
        .bind(amount)
        .bind(merchant)
        .bind(key)
        .execute(&pool)
        .await
        .unwrap();
    }
    let (status, _, linked) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri(format!("/api/v1/assets/{asset_id}/auto-link"))
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "auto link: {linked}");
    assert_eq!(
        linked["linked_transaction_ids"].as_array().unwrap().len(),
        2
    );
    assert_eq!(linked["skipped_count"], 1);

    let (status, _, overview) = send(&app, get("/api/v1/assets/overview", &token)).await;
    assert_eq!(status, StatusCode::OK, "overview: {overview}");
    let found = overview["assets"]
        .as_array()
        .unwrap()
        .iter()
        .find(|item| item["id"] == asset_id.as_str())
        .unwrap();
    assert_eq!(dec(&found["monthly_tco"]), Decimal::from(64000));
    assert_eq!(found["money_pit"]["flagged"], true);
    assert_eq!(
        dec(&overview["allocation"]["liquid_cash"]),
        Decimal::from(350000)
    );
    assert_eq!(
        dec(&overview["allocation"]["depreciating_assets"]),
        Decimal::from(525000)
    );
    assert_eq!(
        dec(&overview["allocation"]["total_net_worth"]),
        Decimal::from(875000)
    );
    assert_eq!(overview["goals"].as_array().unwrap().len(), 1);

    let (status, _, other_overview) = send(&app, get("/api/v1/assets/overview", &other)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(other_overview["assets"].as_array().unwrap().len(), 0);
    let (status, _, _) = send(
        &app,
        Request::builder()
            .method(Method::DELETE)
            .uri(format!("/api/v1/assets/{asset_id}"))
            .header(header::AUTHORIZATION, format!("Bearer {other}"))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    let bare = router(AppState::default().with_auth(auth_service(&pool)));
    let (status, _, unavailable) = send(&bare, get("/api/v1/assets/overview", &token)).await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE);
    assert_eq!(unavailable["code"], "assets_unavailable");

    let (status, _, _) = send(&app, get("/api/v1/assets/overview", "not-a-token")).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
}
