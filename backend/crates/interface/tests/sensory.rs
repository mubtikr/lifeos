//! TASK-505A acceptance proofs over real Axum routes + Testcontainers
//! PostgreSQL: Doc 07 fixtures 1-3, idempotent ingest, zero raw-audio retention,
//! post-meeting triage approval (ClickUp draft + Calendar proposal), 3-line
//! HUD brief, tenancy, WS ingest, Sanctuary Privacy Engine (prayer/private
//! room), Pause Listening, Forget Last 5 Min, Arabic/English voice commands,
//! LiveKit room token and opt-in encrypted voiceprints.
#![allow(
    clippy::unwrap_used,
    clippy::expect_used,
    clippy::panic,
    clippy::too_many_lines
)]

use std::{path::PathBuf, sync::Arc, sync::Mutex, time::Duration};

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use base64::engine::general_purpose::STANDARD;
use base64::Engine as _;
use chrono::{DateTime, Duration as ChronoDuration, TimeZone, Utc};
use futures_util::{SinkExt as _, StreamExt as _};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::sensory::ports::{
    RawAudioBuffer, SensoryClock, SensoryEventSink, SensoryStore,
};
use lifeos_application::sensory::{InMemoryRawAudioBuffer, LiveKitConfig, SensoryService};
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::sensory::PgSensoryStore;
use lifeos_interface::sensory::HubSensoryEvents;
use lifeos_interface::ws::WsHub;
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tokio_tungstenite::tungstenite::client::IntoClientRequest as _;
use tokio_tungstenite::tungstenite::Message as WsMessage;
use tower::ServiceExt;
use uuid::Uuid;

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [9u8; 32];
const FIXTURE_BY_ME: &str = "تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح إن شاء الله";
const FIXTURE_TO_ME: &str = "دينا قالت هتبعت الـ Q3 roadmap يوم الجمعة";
const FIXTURE_SMALLTALK: &str = "الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟";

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
        if let Ok(pool) = PgPoolOptions::new().max_connections(8).connect(url).await {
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

struct TestClock {
    now: Mutex<DateTime<Utc>>,
}

impl TestClock {
    fn new(now: DateTime<Utc>) -> Arc<Self> {
        Arc::new(Self {
            now: Mutex::new(now),
        })
    }

    fn advance_minutes(&self, minutes: i64) {
        let mut guard = self.now.lock().unwrap();
        *guard += ChronoDuration::minutes(minutes);
    }
}

impl SensoryClock for TestClock {
    fn now(&self) -> DateTime<Utc> {
        *self.now.lock().unwrap()
    }
}

fn app(pool: &PgPool, clock: Arc<TestClock>, audio: Arc<InMemoryRawAudioBuffer>) -> Router {
    let store: Arc<dyn SensoryStore> = Arc::new(PgSensoryStore::new(pool.clone()));
    let audio_port: Arc<dyn RawAudioBuffer> = audio;
    let clock_port: Arc<dyn SensoryClock> = clock;
    let events: Arc<dyn SensoryEventSink> =
        Arc::new(HubSensoryEvents::new(Arc::new(WsHub::default())));
    let service = Arc::new(SensoryService::new(store, audio_port, clock_port, events));
    router(
        AppState::default()
            .with_auth(auth_service(pool))
            .with_sensory(service)
            .with_livekit(Arc::new(LiveKitConfig::new(
                "wss://livekit.example.test",
                "test-key",
                "test-secret",
            ))),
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

async fn register(app: &Router, email: &str) -> String {
    let (status, body) = send(
        app,
        Request::builder()
            .method(Method::POST)
            .uri("/api/v1/auth/register")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(
                json!({"email": email, "password": PASSWORD, "display_name": "Sensory"})
                    .to_string(),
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

fn put_json(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::PUT)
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

fn post_empty(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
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

async fn register_device(app: &Router, token: &str, name: &str, modality: &str) -> Value {
    let (status, body) = send(
        app,
        post_json(
            "/api/v1/sensory/devices",
            token,
            json!({
                "device_name": name,
                "modality": modality,
                "mute_schedules": [
                    {"label": "Work", "start_minute": 540, "end_minute": 1020, "days": [0, 1, 2, 3, 4]}
                ]
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "register device: {body}");
    body
}

fn ingest_body(device_id: &str, sequence_id: &str, text: &str, audio: Vec<u8>) -> Value {
    json!({
        "device_id": device_id,
        "sequence_id": sequence_id,
        "meeting_title": "Product sync",
        "utterances": [{
            "sequence_id": format!("{sequence_id}-u1"),
            "text": text,
            "speaker_role_or_id": "me",
            "source_modality": "mic"
        }],
        "audio_chunks_base64": [STANDARD.encode(audio)]
    })
}

async fn ingest(app: &Router, token: &str, body: Value) -> (StatusCode, Value) {
    let (status, response) = send(app, post_json("/api/v1/sensory/ingest", token, body)).await;
    (status, response)
}

async fn count(pool: &PgPool, sql: &str, user_id: Uuid) -> i64 {
    sqlx::query_scalar::<_, i64>(sqlx::AssertSqlSafe(sql.to_owned()))
        .bind(user_id)
        .fetch_one(pool)
        .await
        .unwrap()
}

async fn serve(app: &Router) -> std::net::SocketAddr {
    let listener = tokio::net::TcpListener::bind(("127.0.0.1", 0))
        .await
        .unwrap();
    let addr = listener.local_addr().unwrap();
    let app = app.clone();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    addr
}

#[tokio::test]
async fn sensory_bus_end_to_end_acceptance() {
    let (_container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;

    let clock = TestClock::new(Utc.with_ymd_and_hms(2026, 12, 18, 10, 0, 0).unwrap());
    let audio = Arc::new(InMemoryRawAudioBuffer::new());
    let app = app(&pool, Arc::clone(&clock), Arc::clone(&audio));

    let token_a = register(&app, "sensory-a@example.com").await;
    let token_b = register(&app, "sensory-b@example.com").await;
    let user_a = user_id_by_email(&pool, "sensory-a@example.com").await;
    let user_b = user_id_by_email(&pool, "sensory-b@example.com").await;

    // ---- Device registration + dashboard streaming state ----
    let device_a = register_device(&app, &token_a, "Living Room Mic", "mic").await;
    let device_a_id = device_a["id"].as_str().unwrap().to_owned();
    assert_eq!(device_a["status"], "listening");
    assert_eq!(device_a["modality"], "mic");
    let device_b = register_device(&app, &token_b, "Office Mic", "mic").await;
    let device_b_id = device_b["id"].as_str().unwrap().to_owned();

    let (status, dashboard) = send(&app, get("/api/v1/sensory/dashboard", &token_a)).await;
    assert_eq!(status, StatusCode::OK, "dashboard: {dashboard}");
    assert_eq!(dashboard["streaming"], true);
    assert_eq!(dashboard["retention_mode"], "zero_raw_audio");
    assert_eq!(dashboard["preferences"]["listening_paused"], false);
    assert_eq!(dashboard["devices"].as_array().unwrap().len(), 1);

    // Tenancy: B cannot touch A's device.
    let (status, problem) = send(
        &app,
        patch_json(
            &format!("/api/v1/sensory/devices/{device_a_id}"),
            &token_b,
            json!({"device_name": "Hijacked"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "sensory_not_found");

    // ---- Doc 07 fixture 1: commitment_by_me -> distilled + proposal ----
    let (status, outcome) = ingest(
        &app,
        &token_a,
        ingest_body(&device_a_id, "seq-1", FIXTURE_BY_ME, vec![7_u8; 4096]),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "fixture1: {outcome}");
    assert_eq!(outcome["status"], "distilled");
    assert_eq!(outcome["duplicate"], false);
    assert_eq!(outcome["kept_utterances"], 1);
    assert_eq!(outcome["dropped_in_ram"], 0);
    assert_eq!(outcome["system2_tokens_spent"], 1);
    assert_eq!(outcome["commitment_ids"].as_array().unwrap().len(), 1);
    assert_eq!(outcome["proposal_ids"].as_array().unwrap().len(), 1);
    assert_eq!(outcome["raw_audio_bytes_wiped"], 4096);
    assert!(!outcome["raw_audio_purged_at"].is_null());
    let proposal_1_id = outcome["proposal_ids"][0].as_str().unwrap().to_owned();
    let commitment_1_id = outcome["commitment_ids"][0].as_str().unwrap().to_owned();
    assert_eq!(audio.buffered_bytes(user_a).await, 0);

    let ingest_row: (String, Value, Option<DateTime<Utc>>) = sqlx::query_as(
        "SELECT status, utterances, raw_audio_purged_at FROM sensory_ingest_events \
         WHERE user_id = $1 AND sequence_id = 'seq-1'",
    )
    .bind(user_a)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(ingest_row.0, "distilled");
    assert_eq!(ingest_row.1, json!([]));
    assert!(ingest_row.2.is_some());

    let commitment_row: (String, String, Option<Uuid>, Option<String>) = sqlx::query_as(
        "SELECT c.direction, c.status, c.relationship_id, r.name \
         FROM commitments c JOIN relationships r ON r.id = c.relationship_id \
         WHERE c.user_id = $1 AND c.id = $2",
    )
    .bind(user_a)
    .bind(Uuid::parse_str(&commitment_1_id).unwrap())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(commitment_row.0, "owed_by_me");
    assert_eq!(commitment_row.1, "proposed");
    assert_eq!(commitment_row.3.as_deref(), Some("خالد"));
    let khaled_rel_id = commitment_row.2.unwrap();

    let proposal_row: (String, String, Option<String>, Value) = sqlx::query_as(
        "SELECT kind, status, person_name, payload FROM sensory_proposals \
         WHERE user_id = $1 AND id = $2",
    )
    .bind(user_a)
    .bind(Uuid::parse_str(&proposal_1_id).unwrap())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(proposal_row.0, "commitment_by_me");
    assert_eq!(proposal_row.1, "pending");
    assert_eq!(proposal_row.2.as_deref(), Some("خالد"));
    assert_eq!(proposal_row.3["clickup_task"]["action"], "create_task");
    assert_eq!(proposal_row.3["clickup_task"]["connector"], "clickup");
    assert!(proposal_row.3["calendar_proposal"]["id"].is_string());

    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM meeting_transcripts WHERE user_id = $1",
            user_a
        )
        .await,
        1
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM sensory_proposals WHERE user_id = $1",
            user_a
        )
        .await,
        1
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM memory_facts WHERE user_id = $1 AND participants @> ARRAY['خالد']",
            user_a
        )
        .await,
        1
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM memory_facts WHERE user_id = $1 AND raw_media_purged_at IS NOT NULL",
            user_a
        )
        .await,
        1
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM calendar_proposals WHERE user_id = $1 AND source_module = 'sensory' AND status = 'pending'",
            user_a
        )
        .await,
        1
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM relationships WHERE user_id = $1 AND name = 'خالد' AND ring = 'professional_network'",
            user_a
        )
        .await,
        1
    );

    // ---- Idempotent retry on the same sequence id ----
    let (status, retry) = ingest(
        &app,
        &token_a,
        ingest_body(&device_a_id, "seq-1", FIXTURE_BY_ME, vec![7_u8; 4096]),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "retry: {retry}");
    assert_eq!(retry["duplicate"], true);
    assert_eq!(retry["status"], "distilled");
    assert_eq!(
        retry["proposal_ids"][0].as_str(),
        Some(proposal_1_id.as_str())
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM commitments WHERE user_id = $1",
            user_a
        )
        .await,
        1
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM sensory_ingest_events WHERE user_id = $1",
            user_a
        )
        .await,
        1
    );

    // ---- Doc 07 fixture 2: commitment_to_me -> Waiting For ----
    let (status, outcome2) = ingest(
        &app,
        &token_a,
        ingest_body(&device_a_id, "seq-2", FIXTURE_TO_ME, Vec::new()),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "fixture2: {outcome2}");
    assert_eq!(outcome2["status"], "distilled");
    assert_eq!(outcome2["kept_utterances"], 1);
    assert_eq!(outcome2["system2_tokens_spent"], 1);
    let proposal_2_id = outcome2["proposal_ids"][0].as_str().unwrap().to_owned();
    let commitment_2_id = outcome2["commitment_ids"][0].as_str().unwrap().to_owned();
    let commitment2: (String, String, String) = sqlx::query_as(
        "SELECT c.direction, c.status, r.name FROM commitments c \
         JOIN relationships r ON r.id = c.relationship_id \
         WHERE c.user_id = $1 AND c.id = $2",
    )
    .bind(user_a)
    .bind(Uuid::parse_str(&commitment_2_id).unwrap())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(commitment2.0, "waiting_for");
    assert_eq!(commitment2.1, "proposed");
    assert_eq!(commitment2.2, "دينا");
    let proposal2: (String, Option<String>) = sqlx::query_as(
        "SELECT kind, person_name FROM sensory_proposals WHERE user_id = $1 AND id = $2",
    )
    .bind(user_a)
    .bind(Uuid::parse_str(&proposal_2_id).unwrap())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(proposal2.0, "commitment_to_me");
    assert_eq!(proposal2.1.as_deref(), Some("دينا"));

    // ---- Doc 07 fixture 3: smalltalk dropped in RAM with 0 System 2 tokens ----
    let facts_before = count(
        &pool,
        "SELECT COUNT(*) FROM memory_facts WHERE user_id = $1",
        user_a,
    )
    .await;
    let (status, outcome3) = ingest(
        &app,
        &token_a,
        ingest_body(&device_a_id, "seq-3", FIXTURE_SMALLTALK, vec![3_u8; 2048]),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "fixture3: {outcome3}");
    assert_eq!(outcome3["status"], "dropped_in_ram");
    assert_eq!(outcome3["kept_utterances"], 0);
    assert_eq!(outcome3["dropped_in_ram"], 1);
    assert_eq!(outcome3["system2_tokens_spent"], 0);
    assert!(outcome3["proposal_ids"].as_array().unwrap().is_empty());
    assert!(outcome3["commitment_ids"].as_array().unwrap().is_empty());
    assert_eq!(outcome3["raw_audio_bytes_wiped"], 2048);
    assert_eq!(audio.buffered_bytes(user_a).await, 0);
    let dropped_row: (String, Value, Option<DateTime<Utc>>) = sqlx::query_as(
        "SELECT status, utterances, raw_audio_purged_at FROM sensory_ingest_events \
         WHERE user_id = $1 AND sequence_id = 'seq-3'",
    )
    .bind(user_a)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(dropped_row.0, "dropped_in_ram");
    assert_eq!(dropped_row.1, json!([]));
    assert!(dropped_row.2.is_some());
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM memory_facts WHERE user_id = $1",
            user_a
        )
        .await,
        facts_before
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM commitments WHERE user_id = $1",
            user_a
        )
        .await,
        2
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM sensory_proposals WHERE user_id = $1",
            user_a
        )
        .await,
        2
    );

    // ---- Post-meeting triage list + 1-tap approve (ClickUp draft + Calendar) ----
    let (status, proposals) = send(
        &app,
        get("/api/v1/sensory/proposals?status=pending", &token_a),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "proposals: {proposals}");
    assert_eq!(proposals.as_array().unwrap().len(), 2);

    let (status, approved) = send(
        &app,
        post_empty(
            &format!("/api/v1/sensory/proposals/{proposal_1_id}/approve"),
            &token_a,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "approve: {approved}");
    assert_eq!(approved["status"], "approved");
    let task_id = approved["external_task_id"].as_str().unwrap().to_owned();
    assert!(!task_id.is_empty());
    assert!(!approved["approved_at"].is_null());

    let task_row: (String, String, String, String) = sqlx::query_as(
        "SELECT workspace_tag, external_id, status, sync_state FROM external_tasks \
         WHERE user_id = $1 AND id = $2",
    )
    .bind(user_a)
    .bind(Uuid::parse_str(&task_id).unwrap())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(task_row.0, "clickup");
    assert_eq!(task_row.1, format!("clickup-draft-{proposal_1_id}"));
    assert_eq!(task_row.2, "pending_sync");
    assert_eq!(task_row.3, "pending");

    let updated_commitment: (String, Option<Uuid>) = sqlx::query_as(
        "SELECT status, linked_task_id FROM commitments WHERE user_id = $1 AND id = $2",
    )
    .bind(user_a)
    .bind(Uuid::parse_str(&commitment_1_id).unwrap())
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(updated_commitment.0, "open");
    assert_eq!(
        updated_commitment.1,
        Some(Uuid::parse_str(&task_id).unwrap())
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM calendar_proposals WHERE user_id = $1 AND source_module = 'sensory' AND status = 'approved'",
            user_a
        )
        .await,
        1
    );

    // Re-approval is rejected as validation (400).
    let (status, problem) = send(
        &app,
        post_empty(
            &format!("/api/v1/sensory/proposals/{proposal_1_id}/approve"),
            &token_a,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "sensory_validation_error");

    // ---- Commitments listing ----
    let (status, waiting) = send(
        &app,
        get(
            "/api/v1/sensory/commitments?direction=waiting_for",
            &token_a,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "commitments: {waiting}");
    assert_eq!(waiting.as_array().unwrap().len(), 1);
    assert_eq!(waiting[0]["person_name"], "دينا");

    // ---- 3-line HUD brief (5-second pre-meeting recall) ----
    let (status, brief) = send(
        &app,
        get(&format!("/api/v1/people/{khaled_rel_id}/brief"), &token_a),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "brief: {brief}");
    assert_eq!(brief["person_name"], "خالد");
    assert_eq!(brief["role"], "professional_network");
    assert_eq!(brief["role_label"], "Professional contact");
    let lines = brief["brief_lines"].as_array().unwrap();
    assert_eq!(lines.len(), 3);
    assert!(lines[0].as_str().unwrap().contains("خالد"));
    assert!(lines[1].as_str().unwrap().contains("Last conversation"));
    assert!(lines[2].as_str().unwrap().contains("You owe"));
    assert_eq!(brief["open_promises"].as_array().unwrap().len(), 1);
    assert!(!brief["recent_facts"].as_array().unwrap().is_empty());

    // ---- LiveKit self-hosted room token ----
    let (status, token_body) = send(
        &app,
        post_json("/api/v1/sensory/livekit/token", &token_a, json!({})),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "livekit: {token_body}");
    assert_eq!(token_body["url"], "wss://livekit.example.test");
    assert_eq!(token_body["room"], format!("sensory-{user_a}"));
    let jwt = token_body["token"].as_str().unwrap();
    assert_eq!(jwt.split('.').count(), 3);
    use base64::engine::general_purpose::URL_SAFE_NO_PAD;
    let header: Value = serde_json::from_slice(
        &URL_SAFE_NO_PAD
            .decode(jwt.split('.').next().unwrap())
            .unwrap(),
    )
    .unwrap();
    assert_eq!(header["alg"], "HS256");
    let claims: Value = serde_json::from_slice(
        &URL_SAFE_NO_PAD
            .decode(jwt.split('.').nth(1).unwrap())
            .unwrap(),
    )
    .unwrap();
    assert_eq!(claims["sub"], user_a.to_string());
    assert_eq!(claims["video"]["roomJoin"], true);
    let (status, token_with_device) = send(
        &app,
        post_json(
            "/api/v1/sensory/livekit/token",
            &token_a,
            json!({"device_id": device_a_id, "room": "sync-room"}),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "livekit device: {token_with_device}"
    );
    assert_eq!(token_with_device["room"], "sync-room");
    let (status, problem) = send(
        &app,
        post_json(
            "/api/v1/sensory/livekit/token",
            &token_a,
            json!({"device_id": Uuid::new_v4().to_string()}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "sensory_not_found");

    // ---- Opt-in encrypted local voiceprint ----
    let (status, problem) = send(
        &app,
        post_json(
            &format!("/api/v1/sensory/relationships/{khaled_rel_id}/voiceprint"),
            &token_a,
            json!({"encrypted_voiceprint_base64": STANDARD.encode([1_u8; 64]), "opt_in": false}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "sensory_validation_error");
    let (status, voiceprint) = send(
        &app,
        post_json(
            &format!("/api/v1/sensory/relationships/{khaled_rel_id}/voiceprint"),
            &token_a,
            json!({"encrypted_voiceprint_base64": STANDARD.encode([1_u8; 64]), "opt_in": true}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "voiceprint: {voiceprint}");
    assert_eq!(voiceprint["local_only"], true);
    let speaker_profiles = sqlx::query_scalar::<_, i64>(
        "SELECT COUNT(*) FROM speaker_profiles WHERE user_id = $1 AND relationship_id = $2 \
         AND opt_in_consent_at IS NOT NULL",
    )
    .bind(user_a)
    .bind(khaled_rel_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(speaker_profiles, 1);

    // ---- Authenticated WebSocket ingest ----
    let addr = serve(&app).await;
    let mut request = format!("ws://{addr}/api/v1/sensory/ingest/ws")
        .into_client_request()
        .unwrap();
    request.headers_mut().insert(
        "authorization",
        format!("Bearer {token_a}").parse().unwrap(),
    );
    let (mut socket, _) = tokio_tungstenite::connect_async(request).await.unwrap();
    let ws_body = ingest_body(&device_a_id, "seq-ws", FIXTURE_TO_ME, vec![5_u8; 512]);
    socket
        .send(WsMessage::Text(ws_body.to_string().into()))
        .await
        .unwrap();
    let reply = tokio::time::timeout(Duration::from_secs(5), socket.next())
        .await
        .expect("ws reply in time")
        .unwrap()
        .unwrap();
    let ws_json: Value = match reply {
        WsMessage::Text(text) => serde_json::from_str(&text).unwrap(),
        other => panic!("unexpected ws message: {other:?}"),
    };
    assert_eq!(ws_json["status"], "distilled", "ws reply: {ws_json}");
    assert_eq!(ws_json["kept_utterances"], 1);
    assert!(!ws_json["proposal_ids"][0].is_null());
    let _ = socket.close(None).await;

    // ---- Tenancy on B: no proposals, commitments or briefs from A ----
    let (status, b_proposals) = send(&app, get("/api/v1/sensory/proposals", &token_b)).await;
    assert_eq!(status, StatusCode::OK);
    assert!(b_proposals.as_array().unwrap().is_empty());
    let (status, problem) = send(
        &app,
        get(&format!("/api/v1/people/{khaled_rel_id}/brief"), &token_b),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "sensory_not_found");
    let (status, problem) = send(
        &app,
        post_empty(
            &format!("/api/v1/sensory/proposals/{proposal_2_id}/approve"),
            &token_b,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "sensory_not_found");
    let (status, problem) = ingest(
        &app,
        &token_b,
        ingest_body(&device_a_id, "b-cross", FIXTURE_TO_ME, Vec::new()),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "sensory_not_found");

    // ---- User B: Pause Listening wipes uncommitted buffers/audio live ----
    let (status, paused_ingest) = ingest(
        &app,
        &token_b,
        ingest_body(&device_b_id, "b-seq-1", FIXTURE_BY_ME, vec![9_u8; 1024]),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "B ingest: {paused_ingest}");
    assert_eq!(paused_ingest["status"], "distilled");
    assert_eq!(audio.buffered_bytes(user_b).await, 0);
    let uncommitted = audio
        .store(
            user_b,
            Uuid::parse_str(&device_b_id).unwrap(),
            "uncommitted-buffer",
            &[vec![8_u8; 1536]],
        )
        .await;
    assert_eq!(uncommitted, 1536);
    let (status, pause) = send(&app, post_empty("/api/v1/sensory/pause", &token_b)).await;
    assert_eq!(status, StatusCode::OK, "pause: {pause}");
    assert_eq!(pause["listening_paused"], true);
    assert_eq!(pause["status"], "paused");
    assert!(pause["purge"]["events_wiped"].as_u64().unwrap() >= 1);
    assert!(pause["purge"]["transcripts_wiped"].as_u64().unwrap() >= 1);
    assert!(pause["purge"]["facts_wiped"].as_u64().unwrap() >= 1);
    assert!(pause["purge"]["commitments_wiped"].as_u64().unwrap() >= 1);
    assert!(pause["purge"]["raw_audio_bytes_wiped"].as_u64().unwrap() >= 1536);
    assert_eq!(audio.buffered_bytes(user_b).await, 0);
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM sensory_proposals WHERE user_id = $1",
            user_b
        )
        .await,
        0
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM commitments WHERE user_id = $1",
            user_b
        )
        .await,
        0
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM sensory_ingest_events WHERE user_id = $1 AND status = 'forgotten' AND utterances = '[]'::jsonb AND raw_audio_purged_at IS NOT NULL",
            user_b
        )
        .await,
        1
    );
    let (status, dashboard_b) = send(&app, get("/api/v1/sensory/dashboard", &token_b)).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(dashboard_b["streaming"], false);
    assert_eq!(dashboard_b["preferences"]["listening_paused"], true);
    assert_eq!(dashboard_b["devices"][0]["status"], "paused");

    let (status, problem) = ingest(
        &app,
        &token_b,
        ingest_body(&device_b_id, "b-paused", FIXTURE_TO_ME, Vec::new()),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(problem["code"], "sensory_listening_paused");

    let (status, resumed) = send(&app, post_empty("/api/v1/sensory/resume", &token_b)).await;
    assert_eq!(status, StatusCode::OK, "resume: {resumed}");
    assert_eq!(resumed["listening_paused"], false);
    assert_eq!(resumed["status"], "listening");
    let (_, dashboard_b) = send(&app, get("/api/v1/sensory/dashboard", &token_b)).await;
    assert_eq!(dashboard_b["streaming"], true);
    assert_eq!(dashboard_b["devices"][0]["status"], "listening");

    // ---- Forget Last 5 Min purge ----
    let (status, before_forget) = ingest(
        &app,
        &token_b,
        ingest_body(&device_b_id, "b-forget", FIXTURE_BY_ME, vec![4_u8; 777]),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "B forget seed: {before_forget}");
    assert_eq!(before_forget["raw_audio_bytes_wiped"], 777);
    let uncommitted_forget = audio
        .store(
            user_b,
            Uuid::parse_str(&device_b_id).unwrap(),
            "uncommitted-forget",
            &[vec![6_u8; 888]],
        )
        .await;
    assert_eq!(uncommitted_forget, 888);
    clock.advance_minutes(1);
    let (status, forgotten) = send(
        &app,
        post_empty("/api/v1/sensory/forget-last-5-minutes", &token_b),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "forget: {forgotten}");
    assert_eq!(forgotten["status"], "forgotten");
    assert_eq!(forgotten["listening_paused"], false);
    assert!(forgotten["purge"]["events_wiped"].as_u64().unwrap() >= 1);
    assert!(forgotten["purge"]["facts_wiped"].as_u64().unwrap() >= 1);
    assert!(
        forgotten["purge"]["raw_audio_bytes_wiped"]
            .as_u64()
            .unwrap()
            >= 888
    );
    assert_eq!(audio.buffered_bytes(user_b).await, 0);
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM commitments WHERE user_id = $1",
            user_b
        )
        .await,
        0
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM sensory_proposals WHERE user_id = $1",
            user_b
        )
        .await,
        0
    );
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM memory_facts WHERE user_id = $1",
            user_b
        )
        .await,
        0
    );

    // ---- Voice commands: pause (Arabic) and forget (English) ----
    let (status, voice_pause) = ingest(
        &app,
        &token_b,
        ingest_body(
            &device_b_id,
            "b-voice-pause",
            "يا لايف أوس وقف الاستماع",
            vec![1_u8; 100],
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "voice pause: {voice_pause}");
    assert_eq!(voice_pause["status"], "voice_paused");
    assert_eq!(voice_pause["voice_command"], "pause_listening");
    assert_eq!(voice_pause["listening_paused"], true);
    assert!(voice_pause["raw_audio_bytes_wiped"].as_u64().unwrap() >= 100);
    let (_, dashboard_b) = send(&app, get("/api/v1/sensory/dashboard", &token_b)).await;
    assert_eq!(dashboard_b["streaming"], false);
    assert_eq!(dashboard_b["devices"][0]["status"], "paused");
    let (status, resumed) = send(&app, post_empty("/api/v1/sensory/resume", &token_b)).await;
    assert_eq!(status, StatusCode::OK, "resume after voice: {resumed}");
    assert_eq!(resumed["status"], "listening");

    let (status, voice_forget) = ingest(
        &app,
        &token_b,
        ingest_body(
            &device_b_id,
            "b-voice-forget",
            "LifeOS forget the last 5 minutes",
            vec![1_u8; 64],
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "voice forget: {voice_forget}");
    assert_eq!(voice_forget["status"], "voice_forgotten");
    assert_eq!(voice_forget["voice_command"], "forget_last_5_minutes");
    assert_eq!(voice_forget["listening_paused"], false);

    // ---- Sanctuary Privacy Engine: prayer window + private room ----
    let local_minute = {
        let local = clock.now() + ChronoDuration::minutes(120);
        let hour = chrono::Timelike::hour(&local);
        let minute = chrono::Timelike::minute(&local);
        u16::try_from(hour * 60 + minute).unwrap()
    };
    let (status, prefs) = send(
        &app,
        put_json(
            "/api/v1/sensory/preferences",
            &token_b,
            json!({
                "policy": {
                    "utc_offset_minutes": 120,
                    "prayer_windows": [
                        {"start_minute": local_minute.saturating_sub(10), "end_minute": local_minute + 10}
                    ],
                    "sleep_window": null,
                    "private_rooms": []
                }
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "prefs: {prefs}");
    assert_eq!(prefs["retention_mode"], "zero_raw_audio");
    assert_eq!(
        prefs["policy"]["prayer_windows"].as_array().unwrap().len(),
        1
    );

    let (_, dashboard_b) = send(&app, get("/api/v1/sensory/dashboard", &token_b)).await;
    assert_eq!(dashboard_b["active_sanctuary_reason"], "prayer_window");
    assert_eq!(dashboard_b["streaming"], false);

    let (status, problem) = ingest(
        &app,
        &token_b,
        ingest_body(&device_b_id, "b-prayer", FIXTURE_TO_ME, vec![2_u8; 256]),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(problem["code"], "sensory_sanctuary_muted");
    let (_, dashboard_b) = send(&app, get("/api/v1/sensory/dashboard", &token_b)).await;
    assert_eq!(dashboard_b["devices"][0]["status"], "sanctuary_muted");

    // Setting status listening while sanctuary is active is coerced back.
    let (status, device_after_patch) = send(
        &app,
        patch_json(
            &format!("/api/v1/sensory/devices/{device_b_id}"),
            &token_b,
            json!({"status": "listening"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "patch device: {device_after_patch}");
    assert_eq!(device_after_patch["status"], "sanctuary_muted");

    // Invalid policy minutes are rejected as RFC 7807 validation errors.
    let (status, problem) = send(
        &app,
        put_json(
            "/api/v1/sensory/preferences",
            &token_b,
            json!({
                "policy": {
                    "utc_offset_minutes": 120,
                    "prayer_windows": [{"start_minute": 1500, "end_minute": 10}],
                    "sleep_window": null,
                    "private_rooms": []
                }
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "sensory_validation_error");

    // Clear prayer windows, enable private room "Bedroom".
    let (status, prefs) = send(
        &app,
        put_json(
            "/api/v1/sensory/preferences",
            &token_b,
            json!({
                "policy": {
                    "utc_offset_minutes": 120,
                    "prayer_windows": [],
                    "sleep_window": null,
                    "private_rooms": ["Bedroom"]
                }
            }),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "prefs private: {prefs}");
    let (status, device_after_patch) = send(
        &app,
        patch_json(
            &format!("/api/v1/sensory/devices/{device_b_id}"),
            &token_b,
            json!({"status": "listening"}),
        ),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "device listen: {device_after_patch}"
    );
    assert_eq!(device_after_patch["status"], "listening");

    let mut private_room_body =
        ingest_body(&device_b_id, "b-bedroom", FIXTURE_TO_ME, vec![1_u8; 32]);
    private_room_body["room"] = json!("bedroom");
    let (status, problem) = ingest(&app, &token_b, private_room_body).await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(problem["code"], "sensory_sanctuary_muted");
    let (_, dashboard_b) = send(&app, get("/api/v1/sensory/dashboard", &token_b)).await;
    assert_eq!(dashboard_b["devices"][0]["status"], "paused");

    // Resume and ingest from a non-private room succeeds.
    let (status, resumed) = send(&app, post_empty("/api/v1/sensory/resume", &token_b)).await;
    assert_eq!(status, StatusCode::OK, "resume private: {resumed}");
    assert_eq!(resumed["status"], "listening");
    let mut office_body = ingest_body(&device_b_id, "b-office", FIXTURE_SMALLTALK, vec![1_u8; 32]);
    office_body["room"] = json!("office");
    let (status, office_outcome) = ingest(&app, &token_b, office_body).await;
    assert_eq!(status, StatusCode::OK, "office ingest: {office_outcome}");
    assert_eq!(office_outcome["status"], "dropped_in_ram");
    assert_eq!(office_outcome["system2_tokens_spent"], 0);
    assert_eq!(audio.buffered_bytes(user_b).await, 0);

    // Keep A's data intact after all B privacy operations (tenancy isolation).
    assert_eq!(
        count(
            &pool,
            "SELECT COUNT(*) FROM commitments WHERE user_id = $1",
            user_a
        )
        .await,
        3
    );
}
