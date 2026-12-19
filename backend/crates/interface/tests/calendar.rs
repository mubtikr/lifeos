//! TASK-205B acceptance proofs: Ownership Guardrail (external coworker
//! meeting without `lifeos_event_id` → automated cleanup/mutation refused
//! with 403 `guardrail_not_owner`), LifeOS-owned event create/update/delete,
//! idempotent proposal write, tenancy isolation, and the Horizon busy/event
//! window — against real PostgreSQL + a stub Google Calendar API server.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    collections::HashMap,
    path::PathBuf,
    sync::{Arc, Mutex},
    time::Duration,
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
use chrono::{DateTime, TimeZone, Utc};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::connectors::calendar::{
    CalendarOAuth, CalendarPorts, CalendarProvider, CalendarRegistrationRepository, CalendarService,
};
use lifeos_application::connectors::TokenVault;
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::connectors::calendar::{
    GoogleCalendarConfig, GoogleCalendarDeps, GoogleCalendarProvider, GoogleOAuthConfig,
    HttpGoogleOAuth, PgCalendarConnectionRepository, PgCalendarOAuthStateStore,
    PgCalendarProposalRepository, PgCalendarRegistrationRepository,
};
use lifeos_infrastructure::connectors::vault::GOOGLE_CALENDAR_NAME_PREFIX;
use lifeos_infrastructure::connectors::{AesGcmVault, SystemClock};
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

fn at(hour: u32, minute: u32) -> DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 12, 15, hour, minute, 0).unwrap()
}

fn rfc3339(instant: DateTime<Utc>) -> String {
    instant.to_rfc3339_opts(chrono::SecondsFormat::Secs, true)
}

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
    requests: Mutex<Vec<(String, String)>>,
    inserts: Mutex<u32>,
}

impl GoogleStub {
    fn record(&self, method: &str, path: &str) {
        self.requests
            .lock()
            .unwrap()
            .push((method.to_owned(), path.to_owned()));
    }

    fn requests(&self) -> Vec<(String, String)> {
        self.requests.lock().unwrap().clone()
    }

    fn seed_event(&self, id: &str, event: Value) {
        self.events.lock().unwrap().insert(id.to_owned(), event);
    }

    fn insert_count(&self) -> u32 {
        *self.inserts.lock().unwrap()
    }
}

fn stub_router(state: Arc<GoogleStub>) -> Router {
    Router::new()
        .route("/token", post(stub_token))
        .route("/revoke", post(stub_revoke))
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

/// Unsigned stub ID token carrying `email = stub-user@example.com` so the
/// email-claim parsing path is exercised end-to-end.
const STUB_ID_TOKEN: &str = "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJlbWFpbCI6InN0dWItdXNlckBleGFtcGxlLmNvbSIsImVtYWlsX3ZlcmlmaWVkIjp0cnVlfQ.sig";
const STUB_ID_TOKEN_SECOND: &str = "eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJlbWFpbCI6InNlY29uZEBleGFtcGxlLmNvbSIsImVtYWlsX3ZlcmlmaWVkIjp0cnVlfQ.sig";

async fn stub_token(body: Bytes) -> Response {
    let form = String::from_utf8_lossy(&body);
    if form.contains("code=bad-code") {
        return (
            StatusCode::BAD_REQUEST,
            Json(json!({ "error": "invalid_grant", "error_description": "Bad Request" })),
        )
            .into_response();
    }
    let refresh_token = if form.contains("grant_type=refresh_token") {
        Value::Null
    } else {
        json!("stub-refresh-token")
    };
    let id_token = if form.contains("code=second-code") {
        STUB_ID_TOKEN_SECOND
    } else {
        STUB_ID_TOKEN
    };
    Json(json!({
        "access_token": "stub-access-token",
        "token_type": "Bearer",
        "expires_in": 3600,
        "refresh_token": refresh_token,
        "id_token": id_token
    }))
    .into_response()
}

async fn stub_revoke(State(state): State<Arc<GoogleStub>>, body: Bytes) -> StatusCode {
    state.record("POST", "/revoke");
    let form = String::from_utf8_lossy(&body);
    assert!(
        form.contains("token=stub-refresh-token"),
        "revocation must send the stored refresh token"
    );
    StatusCode::OK
}

async fn stub_freebusy(State(state): State<Arc<GoogleStub>>) -> Json<Value> {
    state.record("POST", "/freeBusy");
    let busy = state.busy.lock().unwrap().clone();
    Json(json!({ "calendars": { "primary": { "busy": busy } } }))
}

async fn stub_list_events(
    State(state): State<Arc<GoogleStub>>,
    Query(_query): Query<HashMap<String, String>>,
) -> Json<Value> {
    state.record("GET", "/events");
    let events: Vec<Value> = state.events.lock().unwrap().values().cloned().collect();
    Json(json!({ "items": events }))
}

async fn stub_create_event(
    State(state): State<Arc<GoogleStub>>,
    Json(payload): Json<Value>,
) -> impl IntoResponse {
    state.record("POST", "/events");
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
    state.record("GET", &format!("/events/{event_id}"));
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
    state.record("PATCH", &format!("/events/{event_id}"));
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
    state.record("DELETE", &format!("/events/{event_id}"));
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
    let mut builder = Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"));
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
    token: String,
    user_id: Uuid,
}

fn external_event_payload(
    id: &str,
    title: &str,
    start: DateTime<Utc>,
    end: DateTime<Utc>,
) -> Value {
    json!({
        "id": id,
        "summary": title,
        "start": { "dateTime": rfc3339(start) },
        "end": { "dateTime": rfc3339(end) }
    })
}

fn owned_event_payload(
    id: &str,
    title: &str,
    lifeos_event_id: Uuid,
    start: DateTime<Utc>,
    end: DateTime<Utc>,
) -> Value {
    let mut payload = external_event_payload(id, title, start, end);
    payload["extendedProperties"] = json!({
        "private": { "lifeos_event_id": format!("lifeos:{lifeos_event_id}") }
    });
    payload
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
        provider,
        oauth,
        registrations,
        oauth_states: Arc::new(PgCalendarOAuthStateStore::new(pool.clone())),
        connections: Arc::new(PgCalendarConnectionRepository::new(pool.clone())),
        proposals: Arc::new(PgCalendarProposalRepository::new(pool.clone())),
        vault,
        clock,
    }));
    let app = router(AppState::default().with_auth(auth).with_calendar(calendar));
    let token = register_user(&app, "calendar@example.com").await;
    let user_id: Uuid =
        sqlx::query_scalar("SELECT id FROM users WHERE email = 'calendar@example.com'")
            .fetch_one(&pool)
            .await
            .unwrap();
    Harness {
        _pg: pg,
        pool,
        app,
        stub,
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
    evidence(
        "GET /api/v1/connectors/google-calendar/authorize-url",
        status,
        &auth,
    );
    let url = auth["url"].as_str().unwrap().to_owned();
    assert!(url.contains("client_id=test-client-id"), "url: {url}");
    let state = auth["state"].as_str().unwrap().to_owned();
    assert_eq!(state.len(), 64, "high-entropy state must be 64 hex chars");
    assert!(state.chars().all(|ch| ch.is_ascii_hexdigit()));
    assert!(
        !state.contains(&harness.user_id.to_string()),
        "state must not embed the user id"
    );
    assert!(
        auth["expires_at"].is_string(),
        "authorize-url must return expires_at"
    );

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
    evidence(
        "POST /api/v1/connectors/google-calendar/callback",
        status,
        &body,
    );
    assert_eq!(body["connected"], json!(true));
    assert_eq!(body["email"], json!("stub-user@example.com"));
    assert_eq!(body["calendar_id"], json!("primary"));
    assert!(body["connected_at"].is_string());
    assert_eq!(body["token_expired"], json!(false));
    assert_eq!(body["last_error"], Value::Null);

    let (status, _, status_body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/status",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(status_body["connected"], json!(true));
    assert_eq!(status_body["email"], json!("stub-user@example.com"));
    assert_eq!(status_body["calendar_id"], json!("primary"));
}

async fn seed_proposal(pool: &PgPool, user_id: Uuid, status: &str, title: &str) -> Uuid {
    let id = Uuid::new_v4();
    sqlx::query(
        "INSERT INTO calendar_proposals \
           (id, user_id, source_module, title, proposed_start, proposed_end, rationale, status) \
         VALUES ($1, $2, 'time_focus', $3, $4, $5, 'post-Asr free gap', $6)",
    )
    .bind(id)
    .bind(user_id)
    .bind(title)
    .bind(at(14, 0))
    .bind(at(15, 0))
    .bind(status)
    .execute(pool)
    .await
    .unwrap();
    id
}

// ---------------------------------------------------------------------------
// AC-1: external coworker meeting without lifeos_event_id → 403 guardrail
// ---------------------------------------------------------------------------

#[tokio::test]
async fn external_event_mutation_returns_403_problem_details() {
    let harness = setup().await;
    connect_google(&harness).await;
    harness.stub.seed_event(
        "coworker-meeting",
        external_event_payload("coworker-meeting", "Coworker sync", at(9, 0), at(10, 0)),
    );

    // PATCH on the external event is refused with a 403 Problem Details body.
    let (status, headers, body) = send(
        &harness.app,
        bearer(
            Method::PATCH,
            "/api/v1/calendar/events/coworker-meeting",
            &harness.token,
            Some(json!({ "title": "Hijacked" })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::FORBIDDEN, "patch: {body}");
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok()),
        Some("application/problem+json")
    );
    assert_eq!(body["status"], json!(403));
    assert_eq!(body["code"], json!("guardrail_not_owner"));
    assert!(body["detail"]
        .as_str()
        .unwrap()
        .contains("coworker-meeting"));
    evidence(
        "PATCH /api/v1/calendar/events/coworker-meeting (external, no lifeos_event_id)",
        status,
        &body,
    );

    // DELETE on the external event is refused the same way.
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::DELETE,
            "/api/v1/calendar/events/coworker-meeting",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::FORBIDDEN, "delete: {body}");
    assert_eq!(body["code"], json!("guardrail_not_owner"));

    // Automated cleanup attempts to mutate the expired external meeting and
    // the guardrail rejects it with 403 (TASK-205B acceptance criterion 1).
    let (status, headers, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/cleanup",
            &harness.token,
            Some(json!({ "cutoff_iso": rfc3339(at(12, 0)) })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::FORBIDDEN, "cleanup: {body}");
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok()),
        Some("application/problem+json")
    );
    assert_eq!(body["status"], json!(403));
    assert_eq!(body["code"], json!("guardrail_not_owner"));
    evidence(
        "POST /api/v1/calendar/cleanup (automated cleanup vs external coworker meeting)",
        status,
        &body,
    );

    // The guardrail rejected before any provider mutation was sent.
    let mutations: Vec<(String, String)> = harness
        .stub
        .requests()
        .into_iter()
        .filter(|(method, _)| method == "PATCH" || method == "DELETE")
        .collect();
    assert!(
        mutations.is_empty(),
        "no provider mutation may be sent for an external event: {mutations:?}"
    );
    assert!(harness
        .stub
        .events
        .lock()
        .unwrap()
        .contains_key("coworker-meeting"));
}

// ---------------------------------------------------------------------------
// Owned events: create from approved proposal, mutate, delete; idempotency
// ---------------------------------------------------------------------------

#[tokio::test]
async fn owned_event_update_and_delete_succeed() {
    let harness = setup().await;
    connect_google(&harness).await;
    let lifeos_id = Uuid::new_v4();
    harness.stub.seed_event(
        "owned-event-1",
        owned_event_payload(
            "owned-event-1",
            "LifeOS block",
            lifeos_id,
            at(9, 0),
            at(10, 0),
        ),
    );

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::PATCH,
            "/api/v1/calendar/events/owned-event-1",
            &harness.token,
            Some(json!({ "title": "Renamed block" })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "patch owned: {body}");
    assert_eq!(body["title"], json!("Renamed block"));
    assert_eq!(body["is_owned"], json!(true));
    assert_eq!(
        body["lifeos_event_id"],
        json!(format!("lifeos:{lifeos_id}"))
    );

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::DELETE,
            "/api/v1/calendar/events/owned-event-1",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "delete owned: {body}");
    assert_eq!(body["deleted"], json!(true));
    assert!(!harness
        .stub
        .events
        .lock()
        .unwrap()
        .contains_key("owned-event-1"));

    // Cleanup with only expired owned events deletes them.
    let owned_id = Uuid::new_v4();
    harness.stub.seed_event(
        "owned-expired",
        owned_event_payload("owned-expired", "Old block", owned_id, at(7, 0), at(8, 0)),
    );
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/cleanup",
            &harness.token,
            Some(json!({ "cutoff_iso": rfc3339(at(12, 0)) })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "cleanup owned: {body}");
    assert_eq!(body["deleted"], json!(1));
}

#[tokio::test]
async fn approved_proposal_is_written_with_lifeos_event_id_tag() {
    let harness = setup().await;
    connect_google(&harness).await;
    let proposal_id =
        seed_proposal(&harness.pool, harness.user_id, "approved", "Car oil change").await;

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/events",
            &harness.token,
            Some(json!({ "proposal_id": proposal_id })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "schedule: {body}");
    evidence(
        "POST /api/v1/calendar/events (approved proposal -> Google insert)",
        status,
        &body,
    );
    let expected_tag = format!("lifeos:{proposal_id}");
    assert_eq!(body["event"]["lifeos_event_id"], json!(expected_tag));
    assert_eq!(body["event"]["is_owned"], json!(true));
    assert_eq!(body["event"]["title"], json!("Car oil change"));
    let provider_event_id = body["event"]["provider_event_id"]
        .as_str()
        .unwrap()
        .to_owned();
    assert_eq!(harness.stub.insert_count(), 1);

    // The stored Google event carries the idempotent ownership tag.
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

    // calendar_proposals row is stamped with provider id + LifeOS tag UUID.
    let row: (Option<String>, Option<Uuid>) = sqlx::query_as(
        "SELECT external_event_id, lifeos_event_id FROM calendar_proposals \
         WHERE user_id = $1 AND id = $2",
    )
    .bind(harness.user_id)
    .bind(proposal_id)
    .fetch_one(&harness.pool)
    .await
    .unwrap();
    assert_eq!(row.0.as_deref(), Some(provider_event_id.as_str()));
    assert_eq!(row.1, Some(proposal_id));

    // Retrying the same proposal is idempotent: no duplicate insert.
    let (status, _, retry) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/events",
            &harness.token,
            Some(json!({ "proposal_id": proposal_id })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "retry: {retry}");
    assert_eq!(
        retry["event"]["provider_event_id"],
        json!(provider_event_id)
    );
    assert_eq!(harness.stub.insert_count(), 1);

    // A pending proposal is refused (approval-first, Doc 02 §2.4).
    let pending_id = seed_proposal(&harness.pool, harness.user_id, "pending", "Unapproved").await;
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/events",
            &harness.token,
            Some(json!({ "proposal_id": pending_id })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "pending: {body}");
    assert_eq!(harness.stub.insert_count(), 1);

    // The created LifeOS event can be patched and deleted afterwards.
    let (status, _, patched) = send(
        &harness.app,
        bearer(
            Method::PATCH,
            &format!("/api/v1/calendar/events/{provider_event_id}"),
            &harness.token,
            Some(json!({ "title": "Car oil change & inspection" })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "patch created: {patched}");
    assert_eq!(patched["title"], json!("Car oil change & inspection"));
    assert_eq!(patched["is_owned"], json!(true));

    let (status, _, deleted) = send(
        &harness.app,
        bearer(
            Method::DELETE,
            &format!("/api/v1/calendar/events/{provider_event_id}"),
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "delete created: {deleted}");
    assert_eq!(deleted["deleted"], json!(true));
}

// ---------------------------------------------------------------------------
// Tenancy + Horizon window
// ---------------------------------------------------------------------------

#[tokio::test]
async fn calendar_queries_are_tenanted_by_user() {
    let harness = setup().await;
    connect_google(&harness).await;
    let proposal_id = seed_proposal(&harness.pool, harness.user_id, "approved", "Owner only").await;

    // Second user: registered but not connected.
    let other_token = register_user(&harness.app, "other-calendar@example.com").await;

    let (status, _, status_body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/status",
            &other_token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(status_body["connected"], json!(false));

    // Other user cannot read the first user's calendar window.
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::GET,
            &format!(
                "/api/v1/calendar/busy?start_iso={}&end_iso={}",
                "2026-12-15T00:00:00Z", "2026-12-16T00:00:00Z"
            ),
            &other_token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "other busy: {body}");
    assert_eq!(body["code"], json!("calendar_not_connected"));

    // Other user cannot write the first user's proposal.
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/calendar/events",
            &other_token,
            Some(json!({ "proposal_id": proposal_id })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "other schedule: {body}");
    assert_eq!(harness.stub.insert_count(), 0);
}

#[tokio::test]
async fn busy_window_returns_freebusy_blocks_and_events() {
    let harness = setup().await;
    connect_google(&harness).await;
    let lifeos_id = Uuid::new_v4();
    harness.stub.seed_event(
        "coworker-meeting",
        external_event_payload("coworker-meeting", "Coworker sync", at(9, 0), at(10, 0)),
    );
    harness.stub.seed_event(
        "owned-event-1",
        owned_event_payload(
            "owned-event-1",
            "LifeOS block",
            lifeos_id,
            at(11, 0),
            at(12, 0),
        ),
    );
    harness.stub.busy.lock().unwrap().push(json!({
        "start": rfc3339(at(9, 0)),
        "end": rfc3339(at(10, 0))
    }));

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/calendar/busy?start_iso=2026-12-15T00:00:00Z&end_iso=2026-12-16T00:00:00Z",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "busy: {body}");
    evidence(
        "GET /api/v1/calendar/busy?start_iso=2026-12-15T00:00:00Z&end_iso=2026-12-16T00:00:00Z",
        status,
        &body,
    );
    let busy = body["busy"].as_array().unwrap();
    assert_eq!(busy.len(), 1);
    assert_eq!(busy[0]["start"], json!(rfc3339(at(9, 0))));
    assert_eq!(busy[0]["calendar_id"], json!("primary"));

    let events = body["events"].as_array().unwrap();
    assert_eq!(events.len(), 2);
    let external = events
        .iter()
        .find(|event| event["provider_event_id"] == json!("coworker-meeting"))
        .unwrap();
    assert_eq!(external["is_owned"], json!(false));
    assert_eq!(external["lifeos_event_id"], Value::Null);
    let owned = events
        .iter()
        .find(|event| event["provider_event_id"] == json!("owned-event-1"))
        .unwrap();
    assert_eq!(owned["is_owned"], json!(true));
    assert_eq!(
        owned["lifeos_event_id"],
        json!(format!("lifeos:{lifeos_id}"))
    );

    // Invalid range / bad timestamp give RFC 7807 400 responses.
    let (status, _, bad) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/calendar/busy?start_iso=yesterday&end_iso=tomorrow",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "bad query: {bad}");
}

#[tokio::test]
async fn oauth_callback_rejects_mismatched_state() {
    let harness = setup().await;
    let (status, headers, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/connectors/google-calendar/callback",
            &harness.token,
            Some(json!({ "code": "auth-code", "state": "someone-else:nonce" })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok()),
        Some("application/problem+json")
    );
    assert_eq!(body["code"], json!("invalid_state"));
    evidence(
        "POST /api/v1/connectors/google-calendar/callback (mismatched state)",
        status,
        &body,
    );
}

fn sha256_hex(value: &str) -> String {
    use sha2::Digest as _;
    sha2::Sha256::digest(value.as_bytes())
        .iter()
        .map(|byte| format!("{byte:02x}"))
        .collect()
}

/// Raw request helper for HTML responses (the shared `send` helper expects
/// JSON, which is not what the browser callback returns).
async fn send_text(app: &Router, request: Request<Body>) -> (StatusCode, HeaderMap, String) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let headers = response.headers().clone();
    let bytes = axum::body::to_bytes(response.into_body(), usize::MAX)
        .await
        .unwrap();
    (
        status,
        headers,
        String::from_utf8_lossy(&bytes).into_owned(),
    )
}

async fn authorize_state(app: &Router, token: &str) -> String {
    let (status, _, auth) = send(
        app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/authorize-url",
            token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "authorize-url: {auth}");
    auth["state"].as_str().unwrap().to_owned()
}

#[tokio::test]
async fn oauth_state_is_single_use_and_bound_to_user() {
    let harness = setup().await;
    let other_token = register_user(&harness.app, "other-oauth@example.com").await;

    // State issued for the first user cannot be redeemed by another user.
    let state = authorize_state(&harness.app, &harness.token).await;
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/connectors/google-calendar/callback",
            &other_token,
            Some(json!({ "code": "auth-code-1", "state": state })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "cross user: {body}");
    assert_eq!(body["code"], json!("invalid_state"));

    // The burned state cannot be replayed by its rightful owner either.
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
    assert_eq!(status, StatusCode::BAD_REQUEST, "cross user replay: {body}");
    assert_eq!(body["code"], json!("invalid_state"));

    // A fresh state works exactly once.
    let fresh = authorize_state(&harness.app, &harness.token).await;
    assert_ne!(fresh, state);
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/connectors/google-calendar/callback",
            &harness.token,
            Some(json!({ "code": "auth-code-1", "state": fresh })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "fresh state: {body}");
    assert_eq!(body["connected"], json!(true));

    let (status, _, replay) = send(
        &harness.app,
        bearer(
            Method::POST,
            "/api/v1/connectors/google-calendar/callback",
            &harness.token,
            Some(json!({ "code": "auth-code-1", "state": fresh })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "replay: {replay}");
    assert_eq!(replay["code"], json!("invalid_state"));

    // Other user remains disconnected (state was bound to user A only).
    let (status, _, other_status) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/status",
            &other_token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(other_status["connected"], json!(false));
}

#[tokio::test]
async fn oauth_state_expiry_is_reported_as_state_expired() {
    let harness = setup().await;
    let state = "expired-state-token-value";
    sqlx::query(
        "INSERT INTO google_oauth_states (state_hash, user_id, expires_at, created_at) \
         VALUES ($1, $2, NOW() - INTERVAL '1 minute', NOW() - INTERVAL '11 minutes')",
    )
    .bind(sha256_hex(state))
    .bind(harness.user_id)
    .execute(&harness.pool)
    .await
    .unwrap();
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
    assert_eq!(status, StatusCode::BAD_REQUEST, "expired: {body}");
    assert_eq!(body["code"], json!("state_expired"));

    // Raw state values are never persisted — only their SHA-256 hash.
    let stored: Vec<String> =
        sqlx::query_scalar("SELECT state_hash FROM google_oauth_states WHERE user_id = $1")
            .bind(harness.user_id)
            .fetch_all(&harness.pool)
            .await
            .unwrap();
    assert!(stored.iter().any(|hash| hash == &sha256_hex(state)));
    assert!(stored.iter().all(|hash| hash != state));
}

#[tokio::test]
async fn browser_callback_get_handles_success_denial_and_exchange_failure() {
    let harness = setup().await;

    // Error query: access_denied renders a safe HTML page.
    let (status, headers, html) = send_text(
        &harness.app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/connectors/google-calendar/callback?error=access_denied&state=whatever")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok()),
        Some("text/html; charset=utf-8")
    );
    assert!(html.contains("access_denied"), "html: {html}");
    assert!(html.contains("Google Calendar connection cancelled"));
    assert!(!html.contains("stub-access-token"));

    // Missing state / missing code errors render safe HTML too.
    let (status, _, html) = send_text(
        &harness.app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/connectors/google-calendar/callback?code=abc")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert!(html.contains("invalid_state"), "html: {html}");

    let state = authorize_state(&harness.app, &harness.token).await;
    let (status, _, html) = send_text(
        &harness.app,
        Request::builder()
            .method(Method::GET)
            .uri(format!(
                "/api/v1/connectors/google-calendar/callback?state={state}"
            ))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert!(html.contains("invalid_request"), "html: {html}");

    // Provider rejection maps to oauth_exchange_failed (502) and stores nothing.
    let failing_state = authorize_state(&harness.app, &harness.token).await;
    let (status, _, html) = send_text(
        &harness.app,
        Request::builder()
            .method(Method::GET)
            .uri(format!(
                "/api/v1/connectors/google-calendar/callback?code=bad-code&state={failing_state}"
            ))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_GATEWAY, "html: {html}");
    assert!(html.contains("oauth_exchange_failed"), "html: {html}");
    let (status, _, status_body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/status",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(status_body["connected"], json!(false));

    // Happy path: GET callback completes the connect without any bearer JWT.
    let browser_state = authorize_state(&harness.app, &harness.token).await;
    let (status, headers, html) = send_text(
        &harness.app,
        Request::builder()
            .method(Method::GET)
            .uri(format!(
                "/api/v1/connectors/google-calendar/callback?code=auth-code-1&state={browser_state}"
            ))
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "html: {html}");
    assert_eq!(
        headers
            .get(header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok()),
        Some("text/html; charset=utf-8")
    );
    assert!(html.contains("Google Calendar connected"));
    assert!(html.contains("stub-user@example.com"));
    assert!(!html.contains("stub-access-token"));
    assert!(!html.contains("stub-refresh-token"));

    let (status, _, status_body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/status",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(status_body["connected"], json!(true));
    assert_eq!(status_body["email"], json!("stub-user@example.com"));
    assert_eq!(status_body["calendar_id"], json!("primary"));
}

#[tokio::test]
async fn disconnect_revokes_tokens_clears_vault_and_status() {
    let harness = setup().await;
    connect_google(&harness).await;

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::DELETE,
            "/api/v1/connectors/google-calendar",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "disconnect: {body}");
    assert_eq!(body["connected"], json!(false));
    assert_eq!(body["email"], Value::Null);
    assert_eq!(body["calendar_id"], Value::Null);

    // Best-effort revocation hit the provider with the stored refresh token.
    assert!(harness
        .stub
        .requests()
        .iter()
        .any(|(method, path)| method == "POST" && path == "/revoke"));

    // Registration row, connection metadata and vault entries are cleared.
    let registrations: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM mcp_servers WHERE user_id = $1")
            .bind(harness.user_id)
            .fetch_one(&harness.pool)
            .await
            .unwrap();
    assert_eq!(registrations, 0);
    let connections: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM google_calendar_connections WHERE user_id = $1")
            .bind(harness.user_id)
            .fetch_one(&harness.pool)
            .await
            .unwrap();
    assert_eq!(connections, 0);
    let credentials: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM mcp_servers WHERE user_id = $1 AND auth_encrypted IS NOT NULL",
    )
    .bind(harness.user_id)
    .fetch_one(&harness.pool)
    .await
    .unwrap();
    assert_eq!(credentials, 0);

    let (status, _, status_body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/status",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(status_body["connected"], json!(false));
    assert_eq!(status_body["token_expired"], json!(false));

    // Disconnect is idempotent and requires authentication.
    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::DELETE,
            "/api/v1/connectors/google-calendar",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "second disconnect: {body}");
    let (status, _, _) = send(
        &harness.app,
        Request::builder()
            .method(Method::DELETE)
            .uri("/api/v1/connectors/google-calendar")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn multiple_google_connections_list_and_disconnect_individually() {
    let harness = setup().await;
    let connect = |code: &'static str| {
        let app = harness.app.clone();
        let token = harness.token.clone();
        async move {
            let (status, _, auth) = send(
                &app,
                bearer(
                    Method::GET,
                    "/api/v1/connectors/google-calendar/authorize-url",
                    &token,
                    None,
                ),
            )
            .await;
            assert_eq!(status, StatusCode::OK, "authorize-url: {auth}");
            let state = auth["state"].as_str().unwrap().to_owned();
            let (status, _, body) = send(
                &app,
                bearer(
                    Method::POST,
                    "/api/v1/connectors/google-calendar/callback",
                    &token,
                    Some(json!({ "code": code, "state": state })),
                ),
            )
            .await;
            assert_eq!(status, StatusCode::OK, "callback {code}: {body}");
            body
        }
    };
    let first = connect("auth-code").await;
    let second = connect("second-code").await;
    assert_eq!(first["email"], json!("stub-user@example.com"));
    assert_eq!(second["email"], json!("second@example.com"));
    let first_id = first["connection_id"].as_str().unwrap().to_owned();
    let second_id = second["connection_id"].as_str().unwrap().to_owned();
    assert_ne!(first_id, second_id);

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/connections",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "list: {body}");
    assert_eq!(body["connections"].as_array().unwrap().len(), 2);

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::DELETE,
            &format!("/api/v1/connectors/google-calendar/connections/{second_id}"),
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "disconnect one: {body}");
    let remaining = body["connections"].as_array().unwrap();
    assert_eq!(remaining.len(), 1);
    assert_eq!(remaining[0]["connection_id"], json!(first_id));

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::GET,
            "/api/v1/connectors/google-calendar/status",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body["connected"], json!(true));
    assert_eq!(body["email"], json!("stub-user@example.com"));

    let (status, _, body) = send(
        &harness.app,
        bearer(
            Method::DELETE,
            "/api/v1/connectors/google-calendar",
            &harness.token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "disconnect all: {body}");
    assert_eq!(body["connected"], json!(false));
}
