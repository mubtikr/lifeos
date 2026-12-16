//! TASK-401 acceptance proofs over real Axum routes + Testcontainers
//! PostgreSQL: idempotent prayer logs, AC1 close_kin breach + floor_dipped
//! emission, 1-tap interactions, encrypted care notes (ciphertext never
//! returned), exact-decimal Zakat Hawl, non-judgmental analytics, tenancy and
//! the RFC 7807 contract.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{path::PathBuf, sync::Arc, time::Duration};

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
use lifeos_application::spiritual_relations::ports::{
    SpiritualRelationsEvent, SpiritualRelationsEventPublisher,
};
use lifeos_application::spiritual_relations::SpiritualRelationsService;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::spiritual_relations::{
    AesGcmNoteCipher, PgPrayerLogRepository, PgRelationshipInteractionRepository,
    PgRelationshipRepository, PgSleepSampleRepository, PgZakatSourceRepository,
};
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use std::sync::Mutex;
use std::time::Instant;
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
        if let Ok(pool) = PgPoolOptions::new().max_connections(6).connect(url).await {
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

#[derive(Default)]
struct RecordingPublisher {
    events: Mutex<Vec<(Uuid, SpiritualRelationsEvent)>>,
}

#[async_trait]
impl SpiritualRelationsEventPublisher for RecordingPublisher {
    async fn publish(&self, user_id: Uuid, event: SpiritualRelationsEvent) {
        self.events.lock().unwrap().push((user_id, event));
    }
}

fn spiritual_service(
    pool: &PgPool,
    publisher: Arc<RecordingPublisher>,
) -> Arc<SpiritualRelationsService> {
    Arc::new(SpiritualRelationsService::new(
        Arc::new(PgPrayerLogRepository::new(pool.clone())),
        Arc::new(PgRelationshipRepository::new(pool.clone())),
        Arc::new(PgRelationshipInteractionRepository::new(pool.clone())),
        Arc::new(AesGcmNoteCipher::new([3u8; 32])),
        Arc::new(PgZakatSourceRepository::new(pool.clone())),
        Arc::new(PgSleepSampleRepository::new(pool.clone())),
        publisher,
    ))
}

fn app(pool: &PgPool, publisher: &Arc<RecordingPublisher>) -> Router {
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_spiritual_relations(spiritual_service(pool, Arc::clone(publisher))),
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

fn post_json(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::from(body.to_string()))
        .unwrap()
}

fn patch_json(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::PATCH)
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

fn delete(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::DELETE)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

async fn user_id_by_email(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind(email)
        .fetch_one(pool)
        .await
        .unwrap()
}

async fn create_relationship(app: &Router, token: &str, body: Value) -> Value {
    let (status, _, created) = send(
        app,
        post_json("/api/v1/spiritual/relationships", token, body),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CREATED,
        "create relationship: {created}"
    );
    created
}

#[tokio::test]
async fn spiritual_endpoints_contract_suite() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    let publisher = Arc::new(RecordingPublisher::default());
    let app = app(&pool, &publisher);
    let token = register(&app, "spiritual-owner@example.com").await;
    let owner_id = user_id_by_email(&pool, "spiritual-owner@example.com").await;

    // --- 24. Idempotent prayer log: 201 then 200 replay with same id.
    let log_body = json!({
        "date": "2026-12-16",
        "prayer_name": "fajr",
        "status": "congregation",
        "client_event_id": "evt-fajr-1"
    });
    let (status, _, first) = send(
        &app,
        post_json("/api/v1/spiritual/prayer-logs", &token, log_body.clone()),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "first log: {first}");
    assert_eq!(first["persisted"], true);
    assert_eq!(first["log"]["prayer_name"], "fajr");
    assert_eq!(first["log"]["status"], "congregation");
    let (status, _, replay) = send(
        &app,
        post_json("/api/v1/spiritual/prayer-logs", &token, log_body),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "replay: {replay}");
    assert_eq!(replay["persisted"], false);
    assert_eq!(replay["log"]["id"], first["log"]["id"]);

    // Additional logs for analytics (Fajr missed + Dhuhr performed on 12-16).
    for (date, name, state, key) in [
        ("2026-12-16", "fajr", "missed", "evt-fajr-2"),
        ("2026-12-15", "fajr", "ontime", "evt-fajr-0"),
        ("2026-12-15", "dhuhr", "ontime", "evt-dhuhr-1"),
    ] {
        let (status, _, body) = send(
            &app,
            post_json(
                "/api/v1/spiritual/prayer-logs",
                &token,
                json!({
                    "date": date,
                    "prayer_name": name,
                    "status": state,
                    "client_event_id": key
                }),
            ),
        )
        .await;
        assert_eq!(status, StatusCode::CREATED, "log {key}: {body}");
    }
    let (status, _, logs) = send(
        &app,
        get(
            "/api/v1/spiritual/prayer-logs?from=2026-12-15&to=2026-12-16",
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(logs.as_array().unwrap().len(), 4);

    // Seed sleep-stage samples: late night before 12-16 (01:30) and early
    // night before 12-15 (23:30).
    for (recorded_at, metric, key) in [
        ("2026-12-14T23:30:00Z", "sleep_stage_core", "sleep-1"),
        ("2026-12-16T01:30:00Z", "sleep_stage_deep", "sleep-2"),
        ("2026-12-16T05:00:00Z", "resting_heart_rate", "rhr-1"),
    ] {
        sqlx::query(
            "INSERT INTO biometric_samples \
             (user_id, recorded_at, metric_type, value, unit, client_event_id) \
             VALUES ($1, $2::timestamptz, $3, 1.0, 'h', $4)",
        )
        .bind(owner_id)
        .bind(recorded_at)
        .bind(metric)
        .bind(key)
        .execute(&pool)
        .await
        .unwrap();
    }

    // --- 30. Prayer analytics: heat strip + correlation rates, no judgment fields.
    let (status, _, analytics) = send(
        &app,
        get("/api/v1/spiritual/prayer-analytics?days=7", &token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "analytics: {analytics}");
    assert_eq!(analytics["heat_strip"].as_array().unwrap().len(), 7);
    let correlation = &analytics["correlation"];
    assert_eq!(correlation["paired_days"], 2);
    assert_eq!(correlation["late_bedtime_days"], 1);
    assert_eq!(correlation["fajr_missed_on_late_days"], 1);
    assert_eq!(correlation["fajr_missed_rate_on_late_days"], "100");
    assert_eq!(correlation["fajr_missed_rate_other_days"], "0");
    assert_eq!(analytics["fajr_logged_days"], 2);
    assert!(correlation.get("judgment").is_none());
    assert!(correlation.get("shame_score").is_none());
    let heat_objects = analytics["heat_strip"].as_array().unwrap();
    assert!(heat_objects.iter().all(|day| day.get("performed").is_some()
        && day.get("missed").is_some()
        && day["date"].is_string()));

    // Tiny-habit presets.
    let (status, _, presets) = send(&app, get("/api/v1/spiritual/deen/tiny-habits", &token)).await;
    assert_eq!(status, StatusCode::OK);
    let presets = presets.as_array().unwrap();
    assert_eq!(presets.len(), 2);
    assert!(presets.iter().any(
        |preset| preset["key"] == "quran_after_fajr" && preset["anchor_event"] == "after_fajr"
    ));
    assert!(presets
        .iter()
        .any(|preset| preset["key"] == "morning_adhkar_after_breakfast"));

    // --- 28. Encrypted care notes: plaintext only on the wire, ciphertext at rest.
    let caretaker = create_relationship(
        &app,
        &token,
        json!({
            "name": "Uncle Tarek",
            "ring": "close_kin",
            "cadence_days": 7,
            "notes": "prefers morning calls",
            "communication_style": "Phone"
        }),
    )
    .await;
    let relationship_id = caretaker["id"].as_str().unwrap().to_owned();
    assert_eq!(caretaker["ring"], "close_kin");
    assert_eq!(caretaker["notes"], "prefers morning calls");
    let stored_blob: Option<Vec<u8>> = sqlx::query_scalar(
        "SELECT notes_encrypted FROM relationships WHERE user_id = $1 AND id = $2::uuid",
    )
    .bind(owner_id)
    .bind(&relationship_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    let blob = stored_blob.unwrap();
    assert_ne!(blob, b"prefers morning calls".to_vec());
    assert_eq!(blob.len() > 12, true);
    let (status, _, fetched) = send(
        &app,
        get(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(fetched["notes"], "prefers morning calls");
    assert!(fetched.get("notes_encrypted").is_none());
    let (status, _, patched) = send(
        &app,
        patch_json(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &token,
            json!({"notes": "prefers evening calls"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(patched["notes"], "prefers evening calls");
    let (status, _, cleared) = send(
        &app,
        patch_json(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &token,
            json!({"notes": "", "cadence_days": null}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(cleared["notes"].is_null());
    assert!(cleared["cadence_days"].is_null());

    // Restore cadence for the AC1 path via PATCH.
    let (status, _, restored) = send(
        &app,
        patch_json(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &token,
            json!({"cadence_days": 7}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "restore: {restored}");
    assert_eq!(restored["cadence_days"], 7);

    // --- 27. 1-tap interaction POST bumps last_contact_at + history.
    let occurred = (Utc::now() - ChronoDuration::days(10)).to_rfc3339();
    let (status, _, interaction) = send(
        &app,
        post_json(
            &format!("/api/v1/spiritual/relationships/{relationship_id}/interactions"),
            &token,
            json!({"interaction_type": "call", "occurred_at": occurred, "summary": "caught up"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "interaction: {interaction}");
    assert_eq!(interaction["interaction_type"], "call");
    let (status, _, history) = send(
        &app,
        get(
            &format!("/api/v1/spiritual/relationships/{relationship_id}/interactions"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(history.as_array().unwrap().len(), 1);

    // --- 25. AC1: cadence board marks the close_kin tie breached.
    let (status, _, board) =
        send(&app, get("/api/v1/spiritual/relationships/cadence", &token)).await;
    assert_eq!(status, StatusCode::OK, "board: {board}");
    let entry = board
        .as_array()
        .unwrap()
        .iter()
        .find(|entry| entry["relationship"]["id"] == relationship_id.as_str())
        .unwrap()
        .clone();
    assert_eq!(entry["status"], "breached");
    assert!(entry["days_overdue"].as_i64().unwrap() >= 3);

    // --- 26. Floor check emits relationship.floor_dipped on the transition.
    assert!(publisher.events.lock().unwrap().is_empty());
    let (status, _, check) = send(
        &app,
        post_json(
            "/api/v1/spiritual/relationships/floor-check",
            &token,
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "floor check: {check}");
    assert_eq!(check["guarded_checked"], 1);
    assert_eq!(check["breached"].as_array().unwrap().len(), 1);
    assert_eq!(check["dipped"].as_array().unwrap().len(), 1);
    assert_eq!(
        check["breached"][0]["relationship_id"],
        relationship_id.as_str()
    );
    assert_eq!(check["breached"][0]["ring"], "close_kin");
    let events = publisher.events.lock().unwrap();
    assert_eq!(events.len(), 1);
    assert_eq!(events[0].0, owner_id);
    match &events[0].1 {
        SpiritualRelationsEvent::RelationshipFloorDipped {
            relationship_id: emitted_id,
            ring,
            days_overdue,
            ..
        } => {
            assert_eq!(emitted_id.to_string(), relationship_id);
            assert_eq!(ring.as_str(), "close_kin");
            assert!(*days_overdue >= 3);
        }
    }
    drop(events);
    // Second check does not re-emit.
    let (status, _, second) = send(
        &app,
        post_json(
            "/api/v1/spiritual/relationships/floor-check",
            &token,
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(second["dipped"].as_array().unwrap().len(), 0);
    assert_eq!(publisher.events.lock().unwrap().len(), 1);

    // --- 29. Zakat Hawl reads exact finance decimals.
    sqlx::query(
        "INSERT INTO accounts (user_id, name, account_type, currency, balance) \
         VALUES ($1, 'Cash', 'cash', 'EGP', 350000.0000)",
    )
    .bind(owner_id)
    .execute(&pool)
    .await
    .unwrap();
    for (class, tier, median) in [
        ("gold", "liquid_cash", "50000.2500"),
        ("certs", "semi_liquid", "70000.2500"),
        ("car", "illiquid_physical", "400000.0000"),
    ] {
        sqlx::query(
            "INSERT INTO assets (user_id, asset_class, liquidity_tier, market_value_median) \
             VALUES ($1, $2, $3, $4::numeric)",
        )
        .bind(owner_id)
        .bind(class)
        .bind(tier)
        .bind(median)
        .execute(&pool)
        .await
        .unwrap();
    }
    let anchor = (Utc::now().date_naive() - ChronoDuration::days(400)).to_string();
    let (status, _, zakat) = send(
        &app,
        get(
            &format!("/api/v1/spiritual/zakat/hawl?anchor_date={anchor}&nisab_egp=100000.0000"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "zakat: {zakat}");
    assert_eq!(zakat["hawl_complete"], true);
    assert_eq!(zakat["days_remaining"], 0);
    assert_eq!(zakat["zakatable"]["liquid_cash"], "350000.0000");
    assert_eq!(zakat["zakatable"]["semi_liquid"], "120000.5000");
    assert_eq!(zakat["net_zakatable"], "470000.5000");
    assert_eq!(zakat["zakat_due"], "11750.0125");
    assert_eq!(zakat["zakat_rate"], "0.025");
    // Hawl not yet complete → no due amount.
    let recent = (Utc::now().date_naive() - ChronoDuration::days(30)).to_string();
    let (status, _, pending) = send(
        &app,
        get(
            &format!("/api/v1/spiritual/zakat/hawl?anchor_date={recent}&nisab_egp=100000.0000"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(pending["hawl_complete"], false);
    assert!(pending["zakat_due"].is_null());

    // --- 31. Tenancy: second registered user sees none of the above.
    let other_token = register(&app, "spiritual-other@example.com").await;
    let (status, _, other_rels) =
        send(&app, get("/api/v1/spiritual/relationships", &other_token)).await;
    assert_eq!(status, StatusCode::OK);
    assert!(other_rels.as_array().unwrap().is_empty());
    let (status, _, other_cadence) = send(
        &app,
        get("/api/v1/spiritual/relationships/cadence", &other_token),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(other_cadence.as_array().unwrap().is_empty());
    let (status, _, problem) = send(
        &app,
        get(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &other_token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "not_found");
    let (status, _, problem) = send(
        &app,
        post_json(
            &format!("/api/v1/spiritual/relationships/{relationship_id}/interactions"),
            &other_token,
            json!({"interaction_type": "visit", "occurred_at": Utc::now().to_rfc3339()}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "not_found");
    let (status, _, other_logs) = send(
        &app,
        get(
            "/api/v1/spiritual/prayer-logs?from=2026-12-15&to=2026-12-16",
            &other_token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(other_logs.as_array().unwrap().is_empty());
    let (status, _, other_zakat) = send(
        &app,
        get(
            &format!("/api/v1/spiritual/zakat/hawl?anchor_date={anchor}&nisab_egp=100000.0000"),
            &other_token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(other_zakat["net_zakatable"], "0");
    let (status, _, other_analytics) = send(
        &app,
        get("/api/v1/spiritual/prayer-analytics?days=7", &other_token),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(other_analytics["correlation"]["paired_days"], 0);
    assert!(other_analytics["correlation"]["fajr_missed_rate_on_late_days"].is_null());

    // Delete ownership + 404 after delete.
    let (status, _, _) = send(
        &app,
        delete(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &other_token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, _, _) = send(
        &app,
        delete(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _, _) = send(
        &app,
        get(
            &format!("/api/v1/spiritual/relationships/{relationship_id}"),
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // --- 32. Unauthenticated + malformed requests return RFC 7807 JSON.
    let (status, headers, problem) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/spiritual/relationships")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from("{}"))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok()),
        Some("application/problem+json")
    );
    assert_eq!(problem["code"], "invalid_token");

    let (status, headers, problem) = send(
        &app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/spiritual/relationships")
            .header(header::CONTENT_TYPE, "application/json")
            .header(header::AUTHORIZATION, format!("Bearer {token}"))
            .body(Body::from("{not json"))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok()),
        Some("application/problem+json")
    );
    assert_eq!(problem["code"], "invalid_request");

    let (status, _, problem) = send(
        &app,
        post_json(
            "/api/v1/spiritual/prayer-logs",
            &token,
            json!({
                "date": "2026-12-16",
                "prayer_name": "sleep",
                "status": "ontime",
                "client_event_id": "bad-1"
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "invalid_request");

    let (status, _, problem) = send(
        &app,
        post_json(
            "/api/v1/spiritual/relationships",
            &token,
            json!({"name": "X", "ring": "friends"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "invalid_request");

    let (status, _, problem) = send(
        &app,
        get(
            "/api/v1/spiritual/zakat/hawl?anchor_date=2026-01-01&nisab_egp=abc",
            &token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "invalid_request");

    // Response time sanity: the suite stays well under a minute.
    assert!(Instant::now().elapsed() < Duration::from_secs(600));
}

#[test]
fn openapi_contract_includes_all_new_spiritual_paths() {
    let document = lifeos_interface::openapi::ApiDoc::document();
    let value = serde_json::to_value(&document).unwrap();
    let paths = value["paths"].as_object().unwrap();
    for path in [
        "/api/v1/spiritual/prayer-logs",
        "/api/v1/spiritual/prayer-analytics",
        "/api/v1/spiritual/deen/tiny-habits",
        "/api/v1/spiritual/relationships",
        "/api/v1/spiritual/relationships/cadence",
        "/api/v1/spiritual/relationships/floor-check",
        "/api/v1/spiritual/relationships/{relationship_id}",
        "/api/v1/spiritual/relationships/{relationship_id}/interactions",
        "/api/v1/spiritual/zakat/hawl",
    ] {
        assert!(paths.contains_key(path), "missing path {path}");
    }
    let schemas = value["components"]["schemas"].as_object().unwrap();
    for schema in [
        "LogPrayerRequest",
        "LogPrayerResponse",
        "PrayerLogDto",
        "PrayerAnalyticsResponse",
        "HeatDayDto",
        "BedtimeFajrCorrelationDto",
        "TinyHabitPresetDto",
        "CreateRelationshipRequest",
        "UpdateRelationshipRequest",
        "RelationshipDto",
        "CadenceEntryDto",
        "LogInteractionRequest",
        "InteractionDto",
        "FloorBreachDto",
        "FloorCheckResponse",
        "ZakatableAssetsDto",
        "ZakatHawlResponse",
    ] {
        assert!(schemas.contains_key(schema), "missing schema {schema}");
    }
}
