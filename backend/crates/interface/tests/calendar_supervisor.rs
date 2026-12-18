//! TASK-501 acceptance proofs against real PostgreSQL + a stub Google Calendar
//! API server: Level 1 propose never writes the external calendar, approving a
//! proposal writes an idempotent `[LifeOS]` event with `lifeos_event_id` in
//! <3s and transitions the proposal to `approved`, the Idempotency-Key header
//! is mandatory, non-pending proposals conflict, and `proposal.new` fans out
//! over the WebSocket room.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    collections::HashMap,
    path::PathBuf,
    sync::{Arc, Mutex},
    time::{Duration, Instant},
};

use async_trait::async_trait;
use axum::{
    body::{Body, Bytes},
    extract::{Path, Query, State},
    http::{header, HeaderMap, Method, Request, StatusCode},
    response::{IntoResponse, Response},
    routing::{get, post},
    Json, Router,
};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::calendar_supervisor::{CalendarSupervisorPorts, CalendarSupervisorService};
use lifeos_application::connectors::calendar::{
    CalendarOAuth, CalendarPorts, CalendarProvider, CalendarRegistrationRepository, CalendarService,
};
use lifeos_application::connectors::TokenVault;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::calendar_supervisor::{
    CalendarSupervisorCalendarGateway, PgFocusCurveSource, PgSupervisorProposalRepository,
    PgSupervisorRulesRepository, TracingSupervisorEventPublisher,
};
use lifeos_infrastructure::connectors::calendar::{
    GoogleCalendarConfig, GoogleCalendarDeps, GoogleCalendarProvider, GoogleOAuthConfig,
    HttpGoogleOAuth, PgCalendarProposalRepository, PgCalendarRegistrationRepository,
};
use lifeos_infrastructure::connectors::vault::GOOGLE_CALENDAR_NAME_PREFIX;
use lifeos_infrastructure::connectors::{AesGcmVault, SystemClock};
use lifeos_infrastructure::health_habits::{
    PgDailyReadinessRepository, PgReadinessWindowRepository,
};
use lifeos_infrastructure::identity::PgIdentityStore;
use lifeos_interface::ws::WsHub;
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

/// Prints one real request/response capture for the Doc 09 v3.5 network
/// evidence bundle (run with `--nocapture`).
fn evidence(label: &str, status: StatusCode, body: &Value) {
    eprintln!("EVIDENCE {label} => {} {body}", status.as_u16());
}

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [9u8; 32];
const VAULT_KEY: [u8; 32] = [5u8; 32];

// ---------------------------------------------------------------------------
// Containers + stub Google Calendar API
// ---------------------------------------------------------------------------

async fn start_pg() -> (ContainerAsync<GenericImage>, PgPool) {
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
    let url = format!("postgres://lifeos:lifeos@127.0.0.1:{port}/lifeos");
    let pool = loop {
        match PgPoolOptions::new().max_connections(5).connect(&url).await {
            Ok(pool) => break pool,
            Err(_) => tokio::time::sleep(Duration::from_millis(300)).await,
        }
    };
    let migrations = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations)
        .unwrap()
        .filter_map(|entry| entry.ok().map(|entry| entry.path()))
        .filter(|path| path.to_string_lossy().ends_with(".up.sql"))
        .collect();
    files.sort();
    for path in files {
        let sql = std::fs::read_to_string(&path).unwrap();
        sqlx::raw_sql(sqlx::AssertSqlSafe(sql))
            .execute(&pool)
            .await
            .unwrap();
    }
    (container, pool)
}

#[derive(Default)]
struct GoogleStub {
    events: Mutex<HashMap<String, Value>>,
    busy: Mutex<Vec<Value>>,
    inserts: Mutex<u32>,
}

impl GoogleStub {
    fn insert_count(&self) -> u32 {
        *self.inserts.lock().unwrap()
    }
}

fn stub_router(state: Arc<GoogleStub>) -> Router {
    Router::new()
        .route("/token", post(stub_token))
        .route("/calendar/v3/freeBusy", post(stub_freebusy))
        .route(
            "/calendar/v3/calendars/primary/events",
            get(stub_list_events).post(stub_create_event),
        )
        .route(
            "/calendar/v3/calendars/primary/events/{event_id}",
            get(stub_get_event)
                .patch(stub_patch_event)
                .delete(stub_delete_event),
        )
        .with_state(state)
}

async fn stub_token(body: Bytes) -> Json<Value> {
    let form = String::from_utf8_lossy(&body);
    let refresh_token = if form.contains("grant_type=refresh_token") {
        Value::Null
    } else {
        json!("stub-refresh-token")
    };
    Json(json!({
        "access_token": "stub-access-token",
        "token_type": "Bearer",
        "expires_in": 3600,
        "refresh_token": refresh_token
    }))
}

async fn stub_freebusy(State(state): State<Arc<GoogleStub>>) -> Json<Value> {
    let busy = state.busy.lock().unwrap().clone();
    Json(json!({ "calendars": { "primary": { "busy": busy } } }))
}

async fn stub_list_events(
    State(state): State<Arc<GoogleStub>>,
    Query(_query): Query<HashMap<String, String>>,
) -> Json<Value> {
    let events: Vec<Value> = state.events.lock().unwrap().values().cloned().collect();
    Json(json!({ "items": events }))
}

async fn stub_create_event(
    State(state): State<Arc<GoogleStub>>,
    Json(payload): Json<Value>,
) -> impl IntoResponse {
    let id = {
        let mut inserts = state.inserts.lock().unwrap();
        *inserts += 1;
        format!("google-evt-{}", *inserts)
    };
    let mut event = payload;
    event["id"] = json!(id);
    state.events.lock().unwrap().insert(id, event.clone());
    (StatusCode::OK, Json(event))
}

async fn stub_get_event(
    State(state): State<Arc<GoogleStub>>,
    Path(event_id): Path<String>,
) -> Response {
    match state.events.lock().unwrap().get(&event_id).cloned() {
        Some(event) => Json(event).into_response(),
        None => StatusCode::NOT_FOUND.into_response(),
    }
}

async fn stub_patch_event(
    State(state): State<Arc<GoogleStub>>,
    Path(event_id): Path<String>,
    Json(payload): Json<Value>,
) -> Response {
    let mut events = state.events.lock().unwrap();
    let Some(event) = events.get_mut(&event_id) else {
        return StatusCode::NOT_FOUND.into_response();
    };
    if let (Some(target), Some(patch)) = (event.as_object_mut(), payload.as_object()) {
        for (key, value) in patch {
            target.insert(key.clone(), value.clone());
        }
    }
    Json(event.clone()).into_response()
}

async fn stub_delete_event(
    State(state): State<Arc<GoogleStub>>,
    Path(event_id): Path<String>,
) -> StatusCode {
    if state.events.lock().unwrap().remove(&event_id).is_some() {
        StatusCode::NO_CONTENT
    } else {
        StatusCode::NOT_FOUND
    }
}

async fn start_stub(state: Arc<GoogleStub>) -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let app = stub_router(state);
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    format!("http://{addr}")
}

// ---------------------------------------------------------------------------
// Auth test doubles
// ---------------------------------------------------------------------------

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

async fn send(app: &Router, request: Request<Body>) -> (StatusCode, HeaderMap, Value) {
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

async fn register_user(app: &Router, email: &str) -> String {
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

fn bearer(method: Method, uri: &str, token: &str, body: Option<Value>) -> Request<Body> {
    bearer_with_key(method, uri, token, None, body)
}

fn bearer_with_key(
    method: Method,
    uri: &str,
    token: &str,
    idempotency_key: Option<&str>,
    body: Option<Value>,
) -> Request<Body> {
    let mut builder = Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"));
    if let Some(key) = idempotency_key {
        builder = builder.header("Idempotency-Key", key);
    }
    if let Some(payload) = body {
        builder = builder.header(header::CONTENT_TYPE, "application/json");
        builder.body(Body::from(payload.to_string())).unwrap()
    } else {
        builder.body(Body::empty()).unwrap()
    }
}

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

struct Harness {
    _pg: ContainerAsync<GenericImage>,
    pool: PgPool,
    app: Router,
    stub: Arc<GoogleStub>,
    hub: Arc<WsHub>,
    token: String,
    user_id: Uuid,
}

async fn setup() -> Harness {
    let (pg, pool) = start_pg().await;
    let stub = Arc::new(GoogleStub::default());
    let base = start_stub(Arc::clone(&stub)).await;

    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new(TEST_SEED, "lifeos", 900));
    let auth = Arc::new(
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
    );

    let clock: Arc<dyn lifeos_application::connectors::ConnectorClock> = Arc::new(SystemClock);
    let oauth: Arc<dyn CalendarOAuth> = Arc::new(HttpGoogleOAuth::new(
        GoogleOAuthConfig::new(
            format!("{base}/auth"),
            format!("{base}/token"),
            Some("test-client-id".to_owned()),
            Some("test-client-secret".to_owned()),
            "http://lifeos.test/callback",
        ),
        Arc::clone(&clock),
    ));
    let registrations: Arc<dyn CalendarRegistrationRepository> =
        Arc::new(PgCalendarRegistrationRepository::new(pool.clone()));
    let vault: Arc<dyn TokenVault> = Arc::new(
        AesGcmVault::new(pool.clone(), VAULT_KEY).with_name_prefix(GOOGLE_CALENDAR_NAME_PREFIX),
    );
    let provider: Arc<dyn CalendarProvider> = Arc::new(GoogleCalendarProvider::new(
        GoogleCalendarConfig::new(format!("{base}/calendar/v3")),
        GoogleCalendarDeps {
            vault: Arc::clone(&vault),
            registrations: Arc::clone(&registrations),
            oauth: Arc::clone(&oauth),
            clock: Arc::clone(&clock),
        },
    ));
    let calendar = Arc::new(CalendarService::new(CalendarPorts {
        provider: Arc::clone(&provider),
        oauth,
        registrations,
        oauth_states: Arc::new(
            lifeos_infrastructure::connectors::calendar::PgCalendarOAuthStateStore::new(
                pool.clone(),
            ),
        ),
        connections: Arc::new(
            lifeos_infrastructure::connectors::calendar::PgCalendarConnectionRepository::new(
                pool.clone(),
            ),
        ),
        proposals: Arc::new(PgCalendarProposalRepository::new(pool.clone())),
        vault,
        clock: Arc::clone(&clock),
    }));
    let supervisor = Arc::new(CalendarSupervisorService::new(CalendarSupervisorPorts {
        proposals: Arc::new(PgSupervisorProposalRepository::new(pool.clone())),
        calendar: Arc::new(CalendarSupervisorCalendarGateway::new(
            provider,
            Arc::clone(&calendar),
        )),
        profile: Arc::new(PgIdentityStore::new(pool.clone())),
        readiness: Arc::new(PgDailyReadinessRepository::new(pool.clone())),
        sleep_windows: Arc::new(PgReadinessWindowRepository::new(pool.clone())),
        focus_curve: Arc::new(PgFocusCurveSource::new(pool.clone())),
        rules: Arc::new(PgSupervisorRulesRepository::new(pool.clone())),
        events: Arc::new(TracingSupervisorEventPublisher),
        clock,
    }));
    let hub = Arc::new(WsHub::default());
    let app = router(
        AppState::default()
            .with_hub(Arc::clone(&hub))
            .with_auth(auth)
            .with_calendar(Arc::clone(&calendar))
            .with_calendar_supervisor(supervisor),
    );
    let token = register_user(&app, "supervisor@example.com").await;
    let user_id: Uuid =
        sqlx::query_scalar("SELECT id FROM users WHERE email = 'supervisor@example.com'")
            .fetch_one(&pool)
            .await
            .unwrap();
    Harness {
        _pg: pg,
        pool,
        app,
        stub,
        hub,
        token,
        user_id,
    }
}

async fn connect_google(harness: &Harness) {
    let (status, _, auth) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/authorize-url",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "authorize-url: {auth}");
    let state = auth["state"].as_str().unwrap().to_owned();
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/connectors/google-calendar/callback",
            &harness.token,
            Some(json!({ "code": "auth-code-1", "state": state })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "callback: {body}");
    assert_eq!(body["connected"], json!(true));
}

fn propose_body(title: &str, profile: &str) -> Value {
    json!({
        "source_module": "time_focus",
        "title": title,
        "cognitive_profile": profile,
        "duration_minutes": 60
    })
}

async fn propose(harness: &Harness, title: &str) -> Value {
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/proposals",
            &harness.token,
            Some(propose_body(title, "deep_creative")),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "propose: {body}");
    evidence("POST /api/v1/calendar/proposals", status, &body);
    body
}

// ---------------------------------------------------------------------------
// Level 1 propose: never silently writes Google; publishes WS proposal.new
// ---------------------------------------------------------------------------

#[tokio::test]
async fn propose_creates_pending_proposal_without_google_write_and_publishes_ws() {
    let harness = setup().await;
    connect_google(&harness).await;
    let mut receiver = harness.hub.subscribe(harness.user_id);

    let body = propose(&harness, "Build MVP checkout flow").await;
    assert_eq!(body["proposal"]["status"], json!("pending"));
    assert_eq!(body["auto_blocked"], json!(false));
    assert_eq!(body["proposal"]["source_module"], json!("time_focus"));
    assert_eq!(
        body["proposal"]["cognitive_profile"],
        json!("deep_creative")
    );
    let candidates = body["candidates"].as_array().unwrap();
    assert!(!candidates.is_empty());
    assert_eq!(
        body["proposal"]["proposed_start"], candidates[0]["start"],
        "the persisted slot is the top-ranked alternative"
    );
    assert!(body["proposal"]["rationale"]
        .as_str()
        .unwrap()
        .contains("curve fit"));
    // Level 1 Propose & Ask: zero provider inserts before approval.
    assert_eq!(harness.stub.insert_count(), 0);

    // The proposal is stored as pending in calendar_proposals.
    let proposal_id = body["proposal"]["id"]
        .as_str()
        .unwrap()
        .parse::<Uuid>()
        .unwrap();
    let status: String =
        sqlx::query_scalar("SELECT status FROM calendar_proposals WHERE user_id = $1 AND id = $2")
            .bind(harness.user_id)
            .bind(proposal_id)
            .fetch_one(&harness.pool)
            .await
            .unwrap();
    assert_eq!(status, "pending");

    // proposal.new was fanned out to the user's WebSocket room.
    let envelope = tokio::time::timeout(Duration::from_secs(2), receiver.recv())
        .await
        .unwrap()
        .unwrap();
    let decoded: Value = serde_json::from_str(&envelope).unwrap();
    assert_eq!(decoded["type"], json!("proposal.new"));
    assert_eq!(decoded["payload"]["id"], json!(proposal_id.to_string()));

    // Listing shows the pending proposal.
    let (status, _, list) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/calendar/proposals?status=pending",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "list: {list}");
    assert_eq!(list["proposals"].as_array().unwrap().len(), 1);
    assert_eq!(list["proposals"][0]["id"], json!(proposal_id.to_string()));
}

// ---------------------------------------------------------------------------
// AC2: approving writes an idempotent [LifeOS] event <3s and transitions
// ---------------------------------------------------------------------------

#[tokio::test]
async fn approve_writes_google_once_with_lifeos_event_id_and_transitions() {
    let harness = setup().await;
    connect_google(&harness).await;
    let proposed = propose(&harness, "Car oil change & inspection").await;
    let proposal_id = proposed["proposal"]["id"].as_str().unwrap().to_owned();
    assert_eq!(harness.stub.insert_count(), 0);

    let approve_uri = format!("/api/v1/calendar/proposals/{proposal_id}/approve");
    let started = Instant::now();
    let (status, _, body) = send(
        &harness.app,
        bearer_with_key(
            Method::POST,
            &approve_uri,
            &harness.token,
            Some("approve-key-1"),
            None,
        ),
    )
    .await;
    let elapsed = started.elapsed();
    assert_eq!(status, StatusCode::OK, "approve: {body}");
    evidence("POST /api/v1/calendar/proposals/:id/approve", status, &body);
    assert!(
        elapsed < Duration::from_secs(3),
        "approve took {elapsed:?}; AC2 requires <3s"
    );

    // Proposal transitioned to approved with the deterministic ownership tag.
    let expected_tag = format!("lifeos:{proposal_id}");
    assert_eq!(body["proposal"]["status"], json!("approved"));
    assert_eq!(body["proposal"]["lifeos_event_id"], json!(expected_tag));
    assert_eq!(body["event"]["lifeos_event_id"], json!(expected_tag));
    assert_eq!(body["event"]["is_owned"], json!(true));
    assert_eq!(body["event"]["title"], json!("Car oil change & inspection"));
    let provider_event_id = body["event"]["provider_event_id"]
        .as_str()
        .unwrap()
        .to_owned();
    assert_eq!(harness.stub.insert_count(), 1);

    // The Google event carries the idempotent extendedProperties tag.
    let stored = harness
        .stub
        .events
        .lock()
        .unwrap()
        .get(&provider_event_id)
        .cloned()
        .unwrap();
    assert_eq!(
        stored["extendedProperties"]["private"]["lifeos_event_id"],
        json!(expected_tag)
    );

    // The calendar_proposals row is approved and stamped.
    let row: (String, Option<String>, Option<Uuid>) = sqlx::query_as(
        "SELECT status, external_event_id, lifeos_event_id FROM calendar_proposals \
         WHERE user_id = $1 AND id = $2",
    )
    .bind(harness.user_id)
    .bind(proposal_id.parse::<Uuid>().unwrap())
    .fetch_one(&harness.pool)
    .await
    .unwrap();
    assert_eq!(row.0, "approved");
    assert_eq!(row.1.as_deref(), Some(provider_event_id.as_str()));
    assert_eq!(
        row.2.map(|id| id.to_string()).as_deref(),
        Some(proposal_id.as_str())
    );

    // Replaying the approval (same Idempotency-Key) is single-write.
    let (status, _, replay) = send(
        &harness.app,
        bearer_with_key(
            Method::POST,
            &approve_uri,
            &harness.token,
            Some("approve-key-1"),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "replay: {replay}");
    assert_eq!(
        replay["event"]["provider_event_id"],
        json!(provider_event_id)
    );
    assert_eq!(harness.stub.insert_count(), 1, "no duplicate Google insert");
}

#[tokio::test]
async fn approve_requires_idempotency_key() {
    let harness = setup().await;
    connect_google(&harness).await;
    let proposed = propose(&harness, "Deep work block").await;
    let proposal_id = proposed["proposal"]["id"].as_str().unwrap().to_owned();

    let (status, headers, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            &format!("/api/v1/calendar/proposals/{proposal_id}/approve"),
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "missing key: {body}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap().to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], json!("idempotency_key_required"));
    assert_eq!(harness.stub.insert_count(), 0);
}

#[tokio::test]
async fn approve_missing_or_non_pending_proposal_returns_problem_details() {
    let harness = setup().await;
    connect_google(&harness).await;

    // Unknown proposal → 404 RFC 7807.
    let (status, headers, body) = send(
        &harness.app,
        bearer_with_key(
            Method::POST,
            &format!("/api/v1/calendar/proposals/{}/approve", Uuid::new_v4()),
            &harness.token,
            Some("key-missing"),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "missing: {body}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap().to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(body["code"], json!("not_found"));

    // Dismissed proposal cannot be approved → 409 proposal_not_pending.
    let proposed = propose(&harness, "Dismissed block").await;
    let proposal_id = proposed["proposal"]["id"].as_str().unwrap().to_owned();
    let (status, _, dismissed) = send(
        &harness.app,
        bearer(
            Method::POST,
            &format!("/api/v1/calendar/proposals/{proposal_id}/dismiss"),
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "dismiss: {dismissed}");
    assert_eq!(dismissed["status"], json!("dismissed"));

    let (status, _, body) = send(
        &harness.app,
        bearer_with_key(
            Method::POST,
            &format!("/api/v1/calendar/proposals/{proposal_id}/approve"),
            &harness.token,
            Some("key-dismissed"),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "dismissed approve: {body}");
    assert_eq!(body["code"], json!("proposal_not_pending"));
    assert_eq!(harness.stub.insert_count(), 0);
}

#[tokio::test]
async fn shift_dismiss_and_list_by_status_flow() {
    let harness = setup().await;
    connect_google(&harness).await;
    let proposed = propose(&harness, "Family call").await;
    let old_id = proposed["proposal"]["id"].as_str().unwrap().to_owned();

    let (status, _, shifted) = send(
        &harness.app,
        bearer(
            Method::POST,
            &format!("/api/v1/calendar/proposals/{old_id}/shift"),
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "shift: {shifted}");
    assert_eq!(shifted["previous_proposal_id"], json!(old_id));
    assert_eq!(shifted["previous_status"], json!("shifted"));
    assert_eq!(shifted["proposal"]["status"], json!("pending"));
    let new_id = shifted["proposal"]["id"].as_str().unwrap().to_owned();
    assert_ne!(new_id, old_id);

    let (status, _, dismissed) = send(
        &harness.app,
        bearer(
            Method::POST,
            &format!("/api/v1/calendar/proposals/{new_id}/dismiss"),
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "dismiss: {dismissed}");
    assert_eq!(dismissed["status"], json!("dismissed"));

    let (status, _, list) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/calendar/proposals?status=shifted",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(list["proposals"].as_array().unwrap().len(), 1);
    assert_eq!(list["proposals"][0]["id"], json!(old_id));

    let (status, _, _) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/calendar/proposals?status=bogus",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(harness.stub.insert_count(), 0);
}

#[tokio::test]
async fn propose_validates_profile_pillar_and_rebalance_reports_no_trigger() {
    let harness = setup().await;
    connect_google(&harness).await;

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/proposals",
            &harness.token,
            Some(propose_body("Bad profile", "night_owl")),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "profile: {body}");
    assert_eq!(body["code"], json!("invalid_request"));

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/proposals",
            &harness.token,
            Some(json!({
                "source_module": "time_focus",
                "title": "Bad decimal",
                "cognitive_profile": "deep_creative",
                "goal_impact": "1.5",
                "pillar": "wellness"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "pillar: {body}");
    assert_eq!(body["code"], json!("invalid_request"));

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/rebalance",
            &harness.token,
            Some(json!({})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "rebalance: {body}");
    assert_eq!(body["triggered"], json!(false));
    assert!(body["shifts"].as_array().unwrap().is_empty());
}

#[tokio::test]
async fn unauthenticated_requests_are_rejected() {
    let harness = setup().await;
    let (status, _, _) = send(
        &harness.app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/calendar/proposals")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn proposals_are_tenant_isolated_between_users() {
    let harness = setup().await;
    connect_google(&harness).await;
    let proposed = propose(&harness, "Private deep work").await;
    let proposal_id = proposed["proposal"]["id"].as_str().unwrap().to_owned();

    // A second user cannot see or approve the first user's proposal.
    let other_token = register_user(&harness.app, "other@example.com").await;
    let (status, _, list) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/calendar/proposals",
            &other_token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "other list: {list}");
    assert!(list["proposals"].as_array().unwrap().is_empty());

    let (status, _, body) = send(
        &harness.app,
        bearer_with_key(
            Method::POST,
            &format!("/api/v1/calendar/proposals/{proposal_id}/approve"),
            &other_token,
            Some("other-key"),
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "other approve: {body}");
    assert_eq!(body["code"], json!("not_found"));
    assert_eq!(
        harness.stub.insert_count(),
        0,
        "another user must never trigger the calendar write"
    );
}
