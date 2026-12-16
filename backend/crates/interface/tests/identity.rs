//! TASK-101 acceptance proofs: the identity CRUD surface, Over-Constraint
//! Protection (AC1: RFC 7807 422 with the exact deficit), tenancy, idempotent
//! season-goal replacement (AC2 server half) and `identity.season_changed`.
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
use lifeos_application::identity::event::IdentityEvent;
use lifeos_application::identity::ports::IdentityEventPublisher;
use lifeos_application::identity::IdentityService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::identity::PgIdentityStore;
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tower::ServiceExt;
use uuid::Uuid;

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [11u8; 32];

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

/// Records every published event so the HTTP suite can prove
/// `identity.season_changed` gating.
#[derive(Default)]
struct RecordingPublisher {
    events: Mutex<Vec<(Uuid, IdentityEvent)>>,
}

#[async_trait]
impl IdentityEventPublisher for RecordingPublisher {
    async fn publish(&self, user_id: Uuid, event: IdentityEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

fn app(pool: &PgPool, publisher: Arc<RecordingPublisher>) -> Router {
    let identity = Arc::new(IdentityService::new(
        Arc::new(PgIdentityStore::new(pool.clone())),
        publisher,
    ));
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_identity(identity),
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

fn put_json(uri: &str, token: &str, body: &Value) -> Request<Body> {
    Request::builder()
        .method(Method::PUT)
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

fn post_empty(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

fn vision() -> Value {
    json!([
        {"pillar": "deen", "text": "An ordinary Tuesday anchored in Fajr"},
        {"pillar": "business", "text": "A shipped product with paying users"},
        {"pillar": "career", "text": "Verified craft, shipped weekly"},
        {"pillar": "health", "text": "Strong, rested, walking daily"},
        {"pillar": "finance", "text": "Six months of runway saved"},
        {"pillar": "family", "text": "Weekly calls and visits kept"},
        {"pillar": "growth", "text": "One finished book a month"}
    ])
}

fn profile_body(season: Option<&str>) -> Value {
    json!({
        "anti_vision_narrative": "The unlived Tuesday at 41: scrolling while the work stays unshipped.",
        "vision": vision(),
        "identity_statements": [
            "I am an engineer who ships verified code before consuming feeds"
        ],
        "active_season_name": season,
        "chronotype_preset": "post_fajr",
        "reality_audit": {
            "sleep_hours": "49",
            "job_hours": "45",
            "commute_hours": "5",
            "baseline_physiology_hours": "21",
            "non_negotiables_hours": "6",
            "health_baseline": "No chronic conditions",
            "non_negotiables": ["Fajr in jamaa"],
            "fixed_job_schedule": "Sun–Thu 09:00–18:00"
        }
    })
}

fn floors_body(pillars: &[(&str, &str)]) -> Value {
    json!({
        "pillars": pillars
            .iter()
            .map(|(key, hours)| json!({"pillar_key": key, "weekly_floor_hours": hours}))
            .collect::<Vec<_>>()
    })
}

fn goals_body() -> (Value, Uuid, Uuid) {
    let fight = Uuid::new_v4();
    let lever = Uuid::new_v4();
    (
        json!({
            "boss_fights": [
                {"id": fight, "pillar_key": "health", "title": "Run 100 km"}
            ],
            "daily_levers": [
                {"id": lever, "parent_id": fight, "title": "10-minute walk after Dhuhr"}
            ]
        }),
        fight,
        lever,
    )
}

fn assert_problem(headers: &axum::http::HeaderMap, body: &Value, code: &str) {
    let content_type = headers
        .get(header::CONTENT_TYPE)
        .and_then(|value| value.to_str().ok())
        .unwrap_or_default();
    assert!(
        content_type.starts_with("application/problem+json"),
        "expected RFC 7807 content type, got {content_type}"
    );
    assert_eq!(body["code"], code, "problem code: {body}");
}

#[tokio::test]
async fn put_profile_persists_and_returns_it() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = Arc::new(RecordingPublisher::default());
    let app = app(&pool, publisher);

    let token = register(&app, "identity-profile@lifeos.test").await;
    let (status, _, body) = send(
        &app,
        put_json(
            "/api/v1/identity/profile",
            &token,
            &profile_body(Some("Seed Capitalisation Sprint")),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "put profile: {body}");
    assert_eq!(body["active_season_name"], "Seed Capitalisation Sprint");
    assert_eq!(body["chronotype_preset"], "post_fajr");
    assert_eq!(body["vision_3yr"].as_array().unwrap().len(), 7);

    let (status, _, fetched) = send(&app, get("/api/v1/identity/profile", &token)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(fetched["id"], body["id"]);
    assert_eq!(fetched["reality_audit"]["sleep_hours"], "49");
}

#[tokio::test]
async fn a_profile_less_user_gets_a_problem_404() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let token = register(&app, "identity-empty@lifeos.test").await;
    let (status, headers, body) = send(&app, get("/api/v1/identity/profile", &token)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_problem(&headers, &body, "not_found");
}

#[tokio::test]
async fn put_pillars_over_the_audited_budget_returns_422_with_the_exact_deficit() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let token = register(&app, "identity-ac1@lifeos.test").await;

    let (status, _, body) = send(
        &app,
        put_json("/api/v1/identity/profile", &token, &profile_body(None)),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "audit submit: {body}");

    // 42.5 + 12 = 54.5 requested vs 48 discretionary → 6.5 hours over.
    let (status, headers, body) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &token,
            &floors_body(&[("health", "42.5"), ("deen", "12")]),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNPROCESSABLE_ENTITY,
        "over constraint: {body}"
    );
    assert_problem(&headers, &body, "over_constraint");
    let detail = body["detail"].as_str().unwrap_or_default();
    assert!(
        detail.contains("6.5"),
        "the exact deficit must appear in the problem detail: {detail}"
    );
}

#[tokio::test]
async fn floors_within_budget_persist_and_read_back() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let token = register(&app, "identity-floors@lifeos.test").await;
    let (status, _, body) = send(
        &app,
        put_json("/api/v1/identity/profile", &token, &profile_body(None)),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "audit submit: {body}");

    let (status, _, body) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &token,
            &floors_body(&[("health", "10"), ("deen", "8.5")]),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "floors: {body}");
    let (status, _, fetched) = send(&app, get("/api/v1/identity/pillars", &token)).await;
    assert_eq!(status, StatusCode::OK);
    let rows = fetched.as_array().unwrap();
    assert_eq!(rows.len(), 2);
    let health = rows
        .iter()
        .find(|row| row["pillar_key"] == "health")
        .unwrap();
    assert_eq!(health["weekly_floor_hours"], "10");
}

#[tokio::test]
async fn season_goals_replace_idempotently() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let token = register(&app, "identity-goals@lifeos.test").await;
    let (status, _, body) = send(
        &app,
        put_json("/api/v1/identity/profile", &token, &profile_body(None)),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "audit submit: {body}");
    let (status, _, body) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &token,
            &floors_body(&[("health", "10")]),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "floors: {body}");

    let (goals, fight, lever) = goals_body();
    let (status, _, first) = send(&app, put_json("/api/v1/identity/goals", &token, &goals)).await;
    assert_eq!(status, StatusCode::OK, "goals: {first}");
    let (status, _, second) = send(&app, put_json("/api/v1/identity/goals", &token, &goals)).await;
    assert_eq!(status, StatusCode::OK, "idempotent replay: {second}");
    assert_eq!(first, second, "replace-set replays identically");

    let (status, _, fetched) = send(&app, get("/api/v1/identity/goals", &token)).await;
    assert_eq!(status, StatusCode::OK);
    let rows = fetched.as_array().unwrap();
    assert_eq!(rows.len(), 2, "no duplicates after replay");
    assert!(rows.iter().any(|row| row["id"] == fight.to_string()));
    assert!(rows.iter().any(|row| row["id"] == lever.to_string()));
    assert!(rows.iter().any(|row| row["hierarchy_level"] == 2));
    assert!(rows.iter().any(|row| row["hierarchy_level"] == 3));
}

#[tokio::test]
async fn season_changed_is_emitted_on_first_set_and_change_only() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = Arc::new(RecordingPublisher::default());
    let app = app(&pool, publisher.clone());
    let token = register(&app, "identity-season@lifeos.test").await;

    let mut body = profile_body(Some("Relational Repair"));
    let (status, _, stored) = send(&app, put_json("/api/v1/identity/profile", &token, &body)).await;
    assert_eq!(status, StatusCode::OK, "first season: {stored}");
    assert_eq!(publisher.events.lock().unwrap().len(), 1, "first set emits");

    // Identical resubmission: no new event.
    let (status, _, _) = send(&app, put_json("/api/v1/identity/profile", &token, &body)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        publisher.events.lock().unwrap().len(),
        1,
        "an unchanged season emits nothing"
    );

    body["active_season_name"] = json!("Seed Capitalisation Sprint");
    let (status, _, _) = send(&app, put_json("/api/v1/identity/profile", &token, &body)).await;
    assert_eq!(status, StatusCode::OK);
    let events = publisher.events.lock().unwrap().clone();
    assert_eq!(events.len(), 2, "a changed season emits again");
    assert_eq!(
        events[1].1,
        IdentityEvent::SeasonChanged {
            season_name: "Seed Capitalisation Sprint".to_owned()
        }
    );
}

#[tokio::test]
async fn a_partial_second_floor_put_is_checked_against_the_union() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let token = register(&app, "identity-union@lifeos.test").await;
    let (status, _, body) = send(
        &app,
        put_json("/api/v1/identity/profile", &token, &profile_body(None)),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "audit submit: {body}");
    let (status, _, body) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &token,
            &floors_body(&[("health", "10")]),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "first floors: {body}");

    // 10 stored + 40 submitted = 50 > 48 discretionary: the union must fail,
    // even though this request alone is under the budget.
    let (status, headers, body) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &token,
            &floors_body(&[("deen", "40")]),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY, "union: {body}");
    assert_problem(&headers, &body, "over_constraint");
    let detail = body["detail"].as_str().unwrap_or_default();
    assert!(detail.contains('2'), "2-hour deficit expected: {detail}");
}

#[tokio::test]
async fn a_stage_two_resubmission_keeps_the_named_season() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = Arc::new(RecordingPublisher::default());
    let app = app(&pool, publisher.clone());
    let token = register(&app, "identity-resume@lifeos.test").await;

    let (status, _, stored) = send(
        &app,
        put_json(
            "/api/v1/identity/profile",
            &token,
            &profile_body(Some("Seed Capitalisation Sprint")),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "first profile: {stored}");
    let profile_id = stored["id"].clone();

    // Stage 2 resubmission omits the season (the wizard sends null).
    let (status, _, resent) = send(
        &app,
        put_json("/api/v1/identity/profile", &token, &profile_body(None)),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "resubmission: {resent}");
    assert_eq!(
        resent["active_season_name"], "Seed Capitalisation Sprint",
        "a Stage 2 resubmission must not erase the season"
    );
    assert_eq!(resent["id"], profile_id, "one row per user");

    let (count,): (i64,) = sqlx::query_as(
        "SELECT COUNT(*) FROM identity_profiles WHERE user_id = (SELECT user_id FROM identity_profiles WHERE id = $1::uuid)",
    )
    .bind(stored["id"].as_str().unwrap_or_default().parse::<uuid::Uuid>().unwrap())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(count, 1, "profile upsert must never duplicate rows");
    assert_eq!(
        publisher.events.lock().unwrap().len(),
        1,
        "only the first season set emits"
    );
}

#[tokio::test]
async fn identity_rows_are_tenanted() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let alice = register(&app, "identity-alice@lifeos.test").await;
    let bob = register(&app, "identity-bob@lifeos.test").await;

    let (status, _, _) = send(
        &app,
        put_json(
            "/api/v1/identity/profile",
            &alice,
            &profile_body(Some("Alice Season")),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let (status, _, _) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &alice,
            &floors_body(&[("health", "10")]),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);

    // Bob sees nothing of Alice's.
    let (status, headers, body) = send(&app, get("/api/v1/identity/profile", &bob)).await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_problem(&headers, &body, "not_found");
    let (status, _, body) = send(&app, get("/api/v1/identity/pillars", &bob)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body.as_array().unwrap().len(), 0);

    // Bob's write cannot reach Alice's rows either.
    let (status, _, _) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &bob,
            &floors_body(&[("deen", "4")]),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "Bob has no audit yet");
    let (status, _, fetched) = send(&app, get("/api/v1/identity/pillars", &alice)).await;
    assert_eq!(status, StatusCode::OK);
    let rows = fetched.as_array().unwrap();
    assert_eq!(rows.len(), 1);
    assert_eq!(rows[0]["weekly_floor_hours"], "10");
}

#[tokio::test]
async fn validation_errors_use_problem_details() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let token = register(&app, "identity-validation@lifeos.test").await;

    let mut body = profile_body(None);
    body["vision"] = json!([{"pillar": "wellness", "text": "unknown pillar"}]);
    let (status, headers, problem) =
        send(&app, put_json("/api/v1/identity/profile", &token, &body)).await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_problem(&headers, &problem, "invalid_request");
}

#[tokio::test]
async fn unauthenticated_requests_are_rejected() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    for uri in [
        "/api/v1/identity/profile",
        "/api/v1/identity/onboarding-status",
    ] {
        let request = Request::builder()
            .method(Method::GET)
            .uri(uri)
            .body(Body::empty())
            .unwrap();
        let (status, _, _) = send(&app, request).await;
        assert_eq!(status, StatusCode::UNAUTHORIZED, "GET {uri}");
    }
    let request = Request::builder()
        .method(Method::POST)
        .uri("/api/v1/identity/onboarding/complete")
        .body(Body::empty())
        .unwrap();
    let (status, _, _) = send(&app, request).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn onboarding_status_is_server_backed_and_complete_is_idempotent() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let app = app(&pool, Arc::new(RecordingPublisher::default()));
    let token = register(&app, "onboarding-status@lifeos.test").await;
    let other = register(&app, "onboarding-other@lifeos.test").await;

    // A brand-new account is not onboarded.
    let (status, _, body) = send(&app, get("/api/v1/identity/onboarding-status", &token)).await;
    assert_eq!(status, StatusCode::OK, "status: {body}");
    assert_eq!(body["completed"], false);
    assert!(body["completed_at"].is_null());

    // Completing before the three stages exist is refused calmly (409).
    let (status, headers, problem) = send(
        &app,
        post_empty("/api/v1/identity/onboarding/complete", &token),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_problem(&headers, &problem, "onboarding_incomplete");

    // Persist all three stages exactly as the wizard does.
    let (status, _, _) = send(
        &app,
        put_json(
            "/api/v1/identity/profile",
            &token,
            &profile_body(Some("Seed Capitalisation Sprint")),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let (status, _, _) = send(
        &app,
        put_json(
            "/api/v1/identity/pillars",
            &token,
            &floors_body(&[("health", "10")]),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let (goals, _, _) = goals_body();
    let (status, _, _) = send(&app, put_json("/api/v1/identity/goals", &token, &goals)).await;
    assert_eq!(status, StatusCode::OK);

    // Stamping succeeds and returns the server time.
    let (status, _, body) = send(
        &app,
        post_empty("/api/v1/identity/onboarding/complete", &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "complete: {body}");
    assert_eq!(body["completed"], true);
    let stamp = body["completed_at"].as_str().expect("stamp recorded");
    let (status, _, body) = send(&app, get("/api/v1/identity/onboarding-status", &token)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body["completed"], true);
    assert_eq!(body["completed_at"], stamp);

    // An idempotent replay keeps the original stamp.
    let (status, _, replay) = send(
        &app,
        post_empty("/api/v1/identity/onboarding/complete", &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(replay["completed_at"], stamp);

    // A second account on the same database is unaffected.
    let (status, _, body) = send(&app, get("/api/v1/identity/onboarding-status", &other)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body["completed"], false);
    let (status, headers, problem) = send(
        &app,
        post_empty("/api/v1/identity/onboarding/complete", &other),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_problem(&headers, &problem, "onboarding_incomplete");
}
