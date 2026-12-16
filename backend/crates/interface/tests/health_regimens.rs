//! TASK-304A acceptance proofs: Doc 07 §4.5 fixtures #33–#36 over the real
//! HTTP router plus tenancy, idempotency and RFC 7807 envelopes.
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
use chrono::{Datelike, Utc};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::health_habits::ports::{HealthEvent, HealthEventPublisher};
use lifeos_application::health_habits::RegimenService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::health_habits::{
    PgLabResultRepository, PgRegimenLogRepository, PgRegimenRepository,
};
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
        if let Ok(pool) = PgPoolOptions::new().max_connections(6).connect(url).await {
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

#[derive(Clone, Default)]
struct RecordingPublisher {
    events: Arc<Mutex<Vec<(Uuid, HealthEvent)>>>,
}

impl RecordingPublisher {
    fn events_for(&self, user_id: Uuid) -> Vec<HealthEvent> {
        self.events
            .lock()
            .unwrap()
            .iter()
            .filter(|(owner, _)| *owner == user_id)
            .map(|(_, event)| event.clone())
            .collect()
    }
}

#[async_trait]
impl HealthEventPublisher for RecordingPublisher {
    async fn publish(&self, user_id: Uuid, event: HealthEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

fn app(pool: &PgPool, publisher: &RecordingPublisher) -> Router {
    let regimens = RegimenService::new(
        Arc::new(PgRegimenRepository::new(pool.clone())),
        Arc::new(PgRegimenLogRepository::new(pool.clone())),
        Arc::new(PgLabResultRepository::new(pool.clone())),
        Arc::new(publisher.clone()),
    );
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_regimens(Arc::new(regimens)),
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

async fn send(app: &Router, request: Request<Body>) -> (StatusCode, Value) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap();
    let body = if bytes.is_empty() {
        Value::Null
    } else {
        serde_json::from_slice(&bytes).expect("every non-empty response body must be JSON")
    };
    (status, body)
}

async fn send_raw(app: &Router, request: Request<Body>) -> (StatusCode, String, Value) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let content_type = response
        .headers()
        .get(header::CONTENT_TYPE)
        .and_then(|value| value.to_str().ok())
        .unwrap_or_default()
        .to_owned();
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap();
    let body = if bytes.is_empty() {
        Value::Null
    } else {
        serde_json::from_slice(&bytes).unwrap_or(Value::Null)
    };
    (status, content_type, body)
}

async fn user_id_by_email(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind(email)
        .fetch_one(pool)
        .await
        .unwrap()
}

async fn register_in(app: &Router, pool: &PgPool, email: &str, timezone: &str) -> String {
    let (status, body) = send(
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
    sqlx::query("UPDATE users SET timezone = $2 WHERE email = $1")
        .bind(email)
        .bind(timezone)
        .execute(pool)
        .await
        .unwrap();
    body["access_token"].as_str().unwrap().to_owned()
}

async fn register(app: &Router, pool: &PgPool, email: &str) -> String {
    register_in(app, pool, email, "UTC").await
}

fn json_request(method: Method, uri: &str, token: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .header(header::CONTENT_TYPE, "application/json");
    match body {
        Some(body) => builder.body(Body::from(body.to_string())).unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    }
}

fn t4_payload() -> Value {
    json!({
        "name": "Levothyroxine 50mcg",
        "regimen_type": "prescription_critical",
        "active_ingredients": ["levothyroxine"],
        "dosage_amount": "50",
        "dosage_unit": "mcg",
        "timing_anchor": "upon_waking_fasted",
        "food_rule": "empty_stomach",
        "fasted_buffer_min": 45,
        "brand_consistency_required": true,
        "pills_remaining": 8,
        "pack_size": 30,
        "refill_threshold_days": 7,
        "estimated_pack_cost_egp": "265.0000"
    })
}

fn multivitamin_payload() -> Value {
    json!({
        "name": "Limitless Man",
        "regimen_type": "daily_supplement",
        "active_ingredients": ["calcium", "iron", "magnesium", "zinc", "vitamin_d"],
        "timing_anchor": "with_breakfast",
        "food_rule": "with_fatty_meal",
        "pills_remaining": 30,
        "pack_size": 60,
        "refill_threshold_days": 7,
        "estimated_pack_cost_egp": "450.0000"
    })
}

async fn create_regimen(app: &Router, token: &str, payload: Value) -> Value {
    let (status, body) = send(
        app,
        json_request(
            Method::POST,
            "/api/v1/health/regimens",
            token,
            Some(payload),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "create regimen: {body}");
    body
}

/// Doc 07 §4.5 fixture #34 over HTTP.
#[tokio::test]
async fn create_t4_then_limitless_man_returns_conflict_warning_and_safe_stack_proposal() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, &publisher);
    let token = register(&app, &pool, "fixture34@lifeos.local").await;
    let user_id = user_id_by_email(&pool, "fixture34@lifeos.local").await;

    let t4 = create_regimen(&app, &token, t4_payload()).await;
    assert_eq!(t4["regimen"]["active_ingredients"][0], "levothyroxine");
    assert!(t4["warnings"].as_array().unwrap().is_empty());

    let multi = create_regimen(&app, &token, multivitamin_payload()).await;
    let warnings = multi["warnings"].as_array().unwrap();
    assert_eq!(warnings.len(), 1, "{multi}");
    assert_eq!(warnings[0]["code"], "ABSORPTION_CONFLICT");
    assert_eq!(warnings[0]["required_gap_minutes"], 240);
    assert!(warnings[0]["message"]
        .as_str()
        .unwrap()
        .contains("Educational safety check"));
    assert!(multi["disclaimer"]
        .as_str()
        .unwrap()
        .contains("always confirm dosing changes"));
    let proposals = multi["proposals"].as_array().unwrap();
    assert_eq!(proposals.len(), 1, "{multi}");
    assert_eq!(proposals[0]["proposed_anchor"], "with_main_meal");
    let today = Utc::now().date_naive();
    assert_eq!(
        proposals[0]["proposed_time"],
        format!("{today}T11:00:00+00:00")
    );
    let events = publisher.events_for(user_id);
    assert!(events.iter().any(|event| matches!(
        event,
        HealthEvent::RegimenInteractionWarning { code, .. } if code == "ABSORPTION_CONFLICT"
    )));
}

/// Doc 07 §4.5 fixture #33 + #36 over HTTP, with idempotent replay and restock.
#[tokio::test]
async fn log_taken_returns_safe_time_decrements_stock_and_replays_idempotently() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, &publisher);
    let token = register(&app, &pool, "fixture33@lifeos.local").await;
    let user_id = user_id_by_email(&pool, "fixture33@lifeos.local").await;
    let t4 = create_regimen(&app, &token, t4_payload()).await;
    let regimen_id = t4["regimen"]["id"].as_str().unwrap().to_owned();

    let log_body = json!({
        "scheduled_for": "2026-12-16T07:00:00Z",
        "taken_at": "2026-12-16T07:00:00Z",
        "action": "taken",
        "client_event_id": "evt-t4-1"
    });
    let (status, body) = send(
        &app,
        json_request(
            Method::POST,
            &format!("/api/v1/health/regimens/{regimen_id}/logs"),
            &token,
            Some(log_body.clone()),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    assert_eq!(body["safe_coffee_meal_at"], "2026-12-16T07:45:00+00:00");
    assert_eq!(body["log"]["status"], "taken");
    assert_eq!(body["pills_remaining"], 7);
    assert!(body["refill_due"].as_bool().unwrap(), "{body}");
    assert!(body["persisted"].as_bool().unwrap());
    let events = publisher.events_for(user_id);
    assert_eq!(
        events
            .iter()
            .filter(|event| matches!(event, HealthEvent::RegimenRefillDue { .. }))
            .count(),
        1
    );
    assert!(events.iter().any(|event| matches!(
        event,
        HealthEvent::RegimenTaken { safe_coffee_meal_at: Some(at), .. }
            if at.to_rfc3339() == "2026-12-16T07:45:00+00:00"
    )));

    // Idempotent replay: same log, no double decrement, no new events.
    let (status, replay) = send(
        &app,
        json_request(
            Method::POST,
            &format!("/api/v1/health/regimens/{regimen_id}/logs"),
            &token,
            Some(log_body),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{replay}");
    assert_eq!(replay["log"]["id"], body["log"]["id"]);
    assert!(!replay["persisted"].as_bool().unwrap());
    assert_eq!(publisher.events_for(user_id).len(), events.len());
    let (_, stored) = send(
        &app,
        json_request(
            Method::GET,
            &format!("/api/v1/health/regimens/{regimen_id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(stored["pills_remaining"], 7);

    // 1-tap restock (+30 pills).
    let (status, restocked) = send(
        &app,
        json_request(
            Method::POST,
            &format!("/api/v1/health/regimens/{regimen_id}/restock"),
            &token,
            Some(json!({"pills_added": 30})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{restocked}");
    assert_eq!(restocked["pills_remaining"], 37);
}

/// Doc 07 §4.5 fixture #35 over HTTP.
#[tokio::test]
async fn late_log_response_contains_shifted_slot_with_shifted_by_conflict_true() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, &publisher);
    let token = register(&app, &pool, "fixture35@lifeos.local").await;
    let t4 = create_regimen(&app, &token, t4_payload()).await;
    let multi = create_regimen(&app, &token, multivitamin_payload()).await;
    let t4_id = t4["regimen"]["id"].as_str().unwrap().to_owned();
    let multi_id = multi["regimen"]["id"].as_str().unwrap().to_owned();

    // Fixture #35 has the Limitless Man reminder at 13:00 (main meal).
    let (status, patched) = send(
        &app,
        json_request(
            Method::PATCH,
            &format!("/api/v1/health/regimens/{multi_id}"),
            &token,
            Some(json!({"timing_anchor": "with_main_meal"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{patched}");

    let (status, late) = send(
        &app,
        json_request(
            Method::POST,
            &format!("/api/v1/health/regimens/{t4_id}/logs"),
            &token,
            Some(json!({
                "scheduled_for": "2026-12-16T07:00:00Z",
                "taken_at": "2026-12-16T10:30:00Z",
                "action": "taken",
                "client_event_id": "evt-t4-late"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{late}");
    assert_eq!(late["log"]["status"], "late");
    let shifts = late["ripple_shifts"].as_array().unwrap();
    assert_eq!(shifts.len(), 1, "{late}");
    assert_eq!(shifts[0]["regimen_id"], multi_id);
    assert_eq!(
        shifts[0]["original_scheduled_for"],
        "2026-12-16T13:00:00+00:00"
    );
    assert_eq!(shifts[0]["new_scheduled_for"], "2026-12-16T14:30:00+00:00");

    // Logging the multivitamin for its 13:00 slot persists the shift flag.
    let (status, multi_log) = send(
        &app,
        json_request(
            Method::POST,
            &format!("/api/v1/health/regimens/{multi_id}/logs"),
            &token,
            Some(json!({
                "scheduled_for": "2026-12-16T13:00:00Z",
                "taken_at": "2026-12-16T14:30:00Z",
                "action": "taken",
                "client_event_id": "evt-multi-1"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{multi_log}");
    assert_eq!(
        multi_log["log"]["scheduled_for"],
        "2026-12-16T14:30:00+00:00"
    );
    assert!(multi_log["log"]["shifted_by_conflict"].as_bool().unwrap());
    assert_eq!(
        multi_log["log"]["status"], "taken",
        "a dose taken at its shifted safe time is on time"
    );

    // The stack endpoint reflects the shifted slot too.
    let (status, stack) = send(
        &app,
        json_request(
            Method::GET,
            "/api/v1/health/regimens/stack?date=2026-12-16",
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{stack}");
    let slots = stack["slots"].as_array().unwrap();
    let multi_slot = slots
        .iter()
        .find(|slot| slot["regimen_id"] == multi_id)
        .unwrap();
    assert_eq!(multi_slot["scheduled_for"], "2026-12-16T14:30:00+00:00");
    assert!(multi_slot["shifted_by_conflict"].as_bool().unwrap());
}

#[tokio::test]
async fn ramadan_mode_and_lab_tracking_roundtrip_over_http() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, &publisher);
    let token = register(&app, &pool, "ramadan-labs@lifeos.local").await;
    let t4_regimen = create_regimen(&app, &token, t4_payload()).await;
    let _multi = create_regimen(&app, &token, multivitamin_payload()).await;

    let (status, body) = send(
        &app,
        json_request(
            Method::POST,
            "/api/v1/health/regimens/ramadan-mode",
            &token,
            Some(json!({"date": "2026-03-01", "apply": true})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{body}");
    assert!(body["is_ramadan"].as_bool().unwrap());
    let adaptations = body["adaptations"].as_array().unwrap();
    assert_eq!(adaptations.len(), 2);
    assert!(adaptations
        .iter()
        .any(|item| item["adapted_anchor"] == "pre_suhoor_fasted"));
    assert!(adaptations
        .iter()
        .any(|item| item["adapted_anchor"] == "post_iftar_bedtime"));

    // Non-Ramadan date is rejected with RFC 7807.
    let (status, bad) = send(
        &app,
        json_request(
            Method::POST,
            "/api/v1/health/regimens/ramadan-mode",
            &token,
            Some(json!({"date": "2026-12-12", "apply": false})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{bad}");
    assert_eq!(bad["code"], "invalid_request");

    let (status, lab) = send(
        &app,
        json_request(
            Method::POST,
            "/api/v1/health/labs/results",
            &token,
            Some(json!({
                "panel_name": "Thyroid Panel",
                "biomarker_key": "TSH",
                "value": "2.5",
                "unit": "mIU/L",
                "ref_low": "0.4",
                "ref_high": "4.0",
                "tested_at": "2026-12-16T08:00:00Z",
                "next_due_date": "2027-03-01",
                "notes": "Morning fasting sample"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "{lab}");
    assert_eq!(lab["biomarker_key"], "tsh");
    assert_eq!(lab["value"], "2.5");

    let (status, listed) = send(
        &app,
        json_request(
            Method::GET,
            "/api/v1/health/labs/results?biomarker=tsh",
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{listed}");
    assert_eq!(listed["results"].as_array().unwrap().len(), 1);

    let (status, summary) = send(
        &app,
        json_request(Method::GET, "/api/v1/health/labs/summary", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{summary}");
    let markdown = summary["markdown"].as_str().unwrap();
    assert!(markdown.contains("tsh"), "{markdown}");
    assert!(markdown.contains("0.4 – 4"), "{markdown}");
    assert!(markdown.contains("2027-03-01"), "{markdown}");
    assert!(
        markdown.contains("always confirm dosing changes"),
        "{markdown}"
    );

    // Lab detail / patch / delete CRUD.
    let lab_id = lab["id"].as_str().unwrap();
    let (status, detail) = send(
        &app,
        json_request(
            Method::GET,
            &format!("/api/v1/health/labs/results/{lab_id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{detail}");
    assert_eq!(detail["biomarker_key"], "tsh");
    let (status, patched) = send(
        &app,
        json_request(
            Method::PATCH,
            &format!("/api/v1/health/labs/results/{lab_id}"),
            &token,
            Some(json!({"value": "3.1", "notes": "  recheck  "})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{patched}");
    assert_eq!(patched["value"], "3.1");
    assert_eq!(patched["notes"], "recheck");
    let (status, bad_patch) = send(
        &app,
        json_request(
            Method::PATCH,
            &format!("/api/v1/health/labs/results/{lab_id}"),
            &token,
            Some(json!({"ref_low": "9.0"})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{bad_patch}");
    let (status, _) = send(
        &app,
        json_request(
            Method::DELETE,
            &format!("/api/v1/health/labs/results/{lab_id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);

    // Log delete (adherence correction).
    let regimen_id = t4_regimen["regimen"]["id"].as_str().unwrap();
    let (status, t4_log) = send(
        &app,
        json_request(
            Method::POST,
            &format!("/api/v1/health/regimens/{regimen_id}/logs"),
            &token,
            Some(json!({
                "scheduled_for": "2026-12-17T07:00:00Z",
                "taken_at": "2026-12-17T07:00:00Z",
                "action": "taken",
                "client_event_id": "evt-del"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{t4_log}");
    let log_id = t4_log["log"]["id"].as_str().unwrap();
    let (status, _) = send(
        &app,
        json_request(
            Method::DELETE,
            &format!("/api/v1/health/regimens/{regimen_id}/logs/{log_id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, missing) = send(
        &app,
        json_request(
            Method::DELETE,
            &format!("/api/v1/health/regimens/{regimen_id}/logs/{log_id}"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{missing}");
}

#[tokio::test]
async fn regimens_are_tenant_isolated_across_two_registered_users() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, &publisher);
    let owner = register(&app, &pool, "regimen-owner@lifeos.local").await;
    let other = register(&app, &pool, "regimen-other@lifeos.local").await;
    let t4 = create_regimen(&app, &owner, t4_payload()).await;
    let id = t4["regimen"]["id"].as_str().unwrap().to_owned();

    let (status, list) = send(
        &app,
        json_request(Method::GET, "/api/v1/health/regimens", &other, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(list.as_array().unwrap().is_empty(), "{list}");

    let (status, body) = send(
        &app,
        json_request(
            Method::GET,
            &format!("/api/v1/health/regimens/{id}"),
            &other,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");
    assert_eq!(body["code"], "not_found");

    let (status, body) = send(
        &app,
        json_request(
            Method::POST,
            &format!("/api/v1/health/regimens/{id}/logs"),
            &other,
            Some(json!({
                "scheduled_for": "2026-12-16T07:00:00Z",
                "taken_at": "2026-12-16T07:00:00Z",
                "action": "taken",
                "client_event_id": "evt-other"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");

    let (status, _) = send(
        &app,
        json_request(
            Method::DELETE,
            &format!("/api/v1/health/regimens/{id}"),
            &other,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn unauthenticated_and_malformed_requests_return_rfc7807_problem_json() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, &publisher);
    let token = register(&app, &pool, "rfc7807@lifeos.local").await;

    // Missing bearer token.
    let (status, content_type, body) = send_raw(
        &app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/health/regimens")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "{body}");
    assert!(
        content_type.contains("application/problem+json"),
        "{content_type}"
    );
    assert!(
        body["type"].is_string() && body["code"].is_string(),
        "{body}"
    );

    // Unknown regimen_type.
    let mut bad_type = t4_payload();
    bad_type["regimen_type"] = json!("unknown_tier");
    let (status, body) = send(
        &app,
        json_request(
            Method::POST,
            "/api/v1/health/regimens",
            &token,
            Some(bad_type),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert_eq!(body["code"], "invalid_request");
    assert!(body["detail"].as_str().unwrap().contains("regimen_type"));

    // Blank name.
    let mut blank = t4_payload();
    blank["name"] = json!("   ");
    let (status, body) = send(
        &app,
        json_request(Method::POST, "/api/v1/health/regimens", &token, Some(blank)),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");

    // Out-of-range fasted buffer.
    let mut bad_buffer = t4_payload();
    bad_buffer["fasted_buffer_min"] = json!(5);
    let (status, body) = send(
        &app,
        json_request(
            Method::POST,
            "/api/v1/health/regimens",
            &token,
            Some(bad_buffer),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");

    // Malformed JSON body keeps the RFC 7807 envelope.
    let (status, content_type, body) = send_raw(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/health/regimens")
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from("{not json"))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
    assert!(
        content_type.contains("application/problem+json"),
        "{content_type}"
    );
    assert_eq!(body["code"], "invalid_request");

    // Unknown id.
    let (status, body) = send(
        &app,
        json_request(
            Method::GET,
            &format!("/api/v1/health/regimens/{}", Uuid::new_v4()),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{body}");

    // PATCH rejects negative inventory/cost values just like create.
    let created = create_regimen(&app, &token, t4_payload()).await;
    let id = created["regimen"]["id"].as_str().unwrap();
    for patch in [
        json!({"pills_remaining": -5}),
        json!({"pack_size": -1}),
        json!({"refill_threshold_days": -3}),
        json!({"estimated_pack_cost_egp": "-10"}),
    ] {
        let (status, body) = send(
            &app,
            json_request(
                Method::PATCH,
                &format!("/api/v1/health/regimens/{id}"),
                &token,
                Some(patch),
            ),
        )
        .await;
        assert_eq!(status, StatusCode::BAD_REQUEST, "{body}");
        assert_eq!(body["code"], "invalid_request");
    }
}

#[tokio::test]
async fn cairo_user_nominal_anchor_and_day_bounds_are_timezone_aware() {
    use chrono::TimeZone;
    use chrono_tz::Africa::Cairo;

    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = RecordingPublisher::default();
    let app = app(&pool, &publisher);
    let token = register_in(&app, &pool, "cairo@lifeos.local", "Africa/Cairo").await;
    let _t4 = create_regimen(&app, &token, t4_payload()).await;
    let multi = create_regimen(&app, &token, multivitamin_payload()).await;
    let warnings = multi["warnings"].as_array().unwrap();
    assert_eq!(warnings.len(), 1, "{multi}");
    let proposals = multi["proposals"].as_array().unwrap();
    assert_eq!(proposals.len(), 1, "{multi}");
    // 07:00 Africa/Cairo + 4h = 11:00 Africa/Cairo expressed in UTC.
    let today_cairo = Utc::now().with_timezone(&Cairo).date_naive();
    let expected_local = Cairo
        .with_ymd_and_hms(
            today_cairo.year(),
            today_cairo.month(),
            today_cairo.day(),
            11,
            0,
            0,
        )
        .single()
        .unwrap();
    let expected_utc = expected_local.with_timezone(&Utc).to_rfc3339();
    assert_eq!(proposals[0]["proposed_time"], expected_utc);
}

#[tokio::test]
async fn openapi_contract_includes_all_new_health_regimen_paths() {
    let document = lifeos_interface::openapi::ApiDoc::document();
    let value = serde_json::to_value(&document).unwrap();
    let paths = value["paths"].as_object().unwrap();
    for path in [
        "/api/v1/health/regimens",
        "/api/v1/health/regimens/stack",
        "/api/v1/health/regimens/logs",
        "/api/v1/health/regimens/ramadan-mode",
        "/api/v1/health/regimens/{regimen_id}",
        "/api/v1/health/regimens/{regimen_id}/logs",
        "/api/v1/health/regimens/{regimen_id}/restock",
        "/api/v1/health/regimens/{regimen_id}/logs/{log_id}",
        "/api/v1/health/labs/results",
        "/api/v1/health/labs/results/{lab_id}",
        "/api/v1/health/labs/summary",
    ] {
        assert!(paths.contains_key(path), "missing path {path}");
    }
    let schemas = value["components"]["schemas"].as_object().unwrap();
    for schema in [
        "RegimenDto",
        "RegimenMutationResponse",
        "InteractionWarningDto",
        "StackProposalDto",
        "LogDoseResponse",
        "DayStackResponse",
        "RamadanModeResponse",
        "LabResultDto",
        "ListLabResultsResponse",
        "LabSummaryResponse",
        "UpdateLabResultRequest",
    ] {
        assert!(schemas.contains_key(schema), "missing schema {schema}");
    }
}
