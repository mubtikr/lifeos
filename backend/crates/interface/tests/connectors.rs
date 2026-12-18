//! TASK-205A acceptance proofs: multi-workspace ClickUp ingest isolation
//! (`workspace_tag` + `pillar_key` without cross-contamination), status and
//! focus-time push-back to the exact source workspace, idempotent delta sync,
//! signed webhooks, RFC 7807 errors, and secret redaction — against real
//! PostgreSQL + a stub ClickUp HTTP server.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    collections::HashMap,
    path::PathBuf,
    sync::{Arc, Mutex},
    time::Duration,
};

use async_trait::async_trait;
use axum::{
    body::Body,
    extract::{Path, Query, State},
    http::{header, HeaderMap, Method, Request, StatusCode},
    response::IntoResponse,
    routing::{get, post},
    Json, Router,
};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::connectors::{
    ConnectorPorts, ConnectorService, ConnectorServiceError, SyncCursorStore, TokenVault,
};
use lifeos_infrastructure::auth::{Argon2Hasher, Ed25519Issuer, PgAuthStore};
use lifeos_infrastructure::connectors::{
    AesGcmVault, ClickUpAdapterFactory, ClickUpConfig, ClickUpWebhookCodec,
    PgConnectorRegistrationRepository, PgExternalTaskRepository, SystemClock,
    TracingConnectorEventPublisher,
};
use lifeos_interface::{router, AppState};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tower::ServiceExt;
use uuid::Uuid;

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [9u8; 32];
const VAULT_KEY: [u8; 32] = [5u8; 32];

// ---------------------------------------------------------------------------
// Containers, stub ClickUp server, harness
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

#[derive(Debug, Clone)]
struct RecordedRequest {
    method: String,
    path: String,
    body: Option<Value>,
}

#[derive(Default)]
struct StubState {
    teams: Mutex<HashMap<String, Vec<Vec<Value>>>>,
    task_details: Mutex<HashMap<String, Value>>,
    requests: Mutex<Vec<RecordedRequest>>,
}

impl StubState {
    fn record(&self, method: &str, path: &str, body: Option<Value>) {
        self.requests.lock().unwrap().push(RecordedRequest {
            method: method.to_owned(),
            path: path.to_owned(),
            body,
        });
    }

    fn requests(&self) -> Vec<RecordedRequest> {
        self.requests.lock().unwrap().clone()
    }
}

fn stub_router(state: Arc<StubState>) -> Router {
    Router::new()
        .route("/api/v2/list/{list_id}/task", get(stub_list_tasks))
        .route("/api/v2/team/{team_id}/webhook", post(stub_create_webhook))
        .route(
            "/api/v2/task/{task_id}",
            get(stub_get_task).put(stub_update_task),
        )
        .route("/api/v2/task/{task_id}/time", post(stub_log_time))
        .route("/api/v2/oauth/token", post(stub_oauth_token))
        .with_state(state)
}

async fn stub_list_tasks(
    State(state): State<Arc<StubState>>,
    Path(list_id): Path<String>,
    Query(query): Query<HashMap<String, String>>,
) -> impl IntoResponse {
    state.record("GET", &format!("/api/v2/list/{list_id}/task"), None);
    let page: usize = query
        .get("page")
        .and_then(|value| value.parse().ok())
        .unwrap_or(0);
    let lists = state.teams.lock().unwrap();
    let tasks = lists
        .get(&list_id)
        .and_then(|pages| pages.get(page))
        .cloned()
        .unwrap_or_default();
    Json(json!({ "tasks": tasks, "last_page": true }))
}

async fn stub_create_webhook(
    State(state): State<Arc<StubState>>,
    Path(team_id): Path<String>,
    Json(body): Json<Value>,
) -> impl IntoResponse {
    state.record(
        "POST",
        &format!("/api/v2/team/{team_id}/webhook"),
        Some(body),
    );
    Json(
        json!({ "id": "hook-123", "webhook": { "id": "hook-123", "secret": "clickup-webhook-secret" } }),
    )
}

async fn stub_get_task(
    State(state): State<Arc<StubState>>,
    Path(task_id): Path<String>,
) -> impl IntoResponse {
    state.record("GET", &format!("/api/v2/task/{task_id}"), None);
    match state.task_details.lock().unwrap().get(&task_id).cloned() {
        Some(task) => Json(task).into_response(),
        None => (
            StatusCode::NOT_FOUND,
            Json(json!({ "err": "task not found" })),
        )
            .into_response(),
    }
}

async fn stub_update_task(
    State(state): State<Arc<StubState>>,
    Path(task_id): Path<String>,
    Json(body): Json<Value>,
) -> impl IntoResponse {
    state.record("PUT", &format!("/api/v2/task/{task_id}"), Some(body));
    Json(json!({ "id": task_id }))
}

async fn stub_log_time(
    State(state): State<Arc<StubState>>,
    Path(task_id): Path<String>,
    Json(body): Json<Value>,
) -> impl IntoResponse {
    state.record("POST", &format!("/api/v2/task/{task_id}/time"), Some(body));
    Json(json!({ "data": {} }))
}

async fn stub_oauth_token() -> impl IntoResponse {
    Json(json!({ "access_token": "fresh-token", "expires_in": 3600 }))
}

async fn start_stub(state: Arc<StubState>) -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let app = stub_router(state);
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    format!("http://{addr}/api/v2")
}

fn sample_task(id: &str, name: &str, status: &str) -> Value {
    json!({
        "id": id,
        "name": name,
        "due_date": null,
        "date_updated": "1797379260000",
        "status": { "status": status, "type": "open" },
        "priority": null
    })
}

struct MemoryCursors {
    entries: Mutex<HashMap<Uuid, String>>,
}

impl MemoryCursors {
    fn new() -> Self {
        Self {
            entries: Mutex::new(HashMap::new()),
        }
    }
}

#[async_trait]
impl SyncCursorStore for MemoryCursors {
    async fn get(&self, connector_id: Uuid) -> Result<Option<String>, ConnectorServiceError> {
        Ok(self.entries.lock().unwrap().get(&connector_id).cloned())
    }

    async fn set(&self, connector_id: Uuid, cursor: &str) -> Result<(), ConnectorServiceError> {
        self.entries
            .lock()
            .unwrap()
            .insert(connector_id, cursor.to_owned());
        Ok(())
    }

    async fn clear(&self, connector_id: Uuid) -> Result<(), ConnectorServiceError> {
        self.entries.lock().unwrap().remove(&connector_id);
        Ok(())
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

fn bearer_post(uri: &str, token: &str, body: Value) -> Request<Body> {
    Request::builder()
        .method(Method::POST)
        .uri(uri)
        .header(header::CONTENT_TYPE, "application/json")
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::from(body.to_string()))
        .unwrap()
}

fn bearer_get(uri: &str, token: &str) -> Request<Body> {
    Request::builder()
        .method(Method::GET)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"))
        .body(Body::empty())
        .unwrap()
}

/// RFC 2104 HMAC-SHA256 rendered as lowercase hex (mirrors the production
/// verifier in `infrastructure::connectors::clickup::webhook`).
fn hmac_sha256_hex(secret: &str, message: &[u8]) -> String {
    let mut block_key = [0u8; 64];
    let key = secret.as_bytes();
    if key.len() > 64 {
        block_key[..32].copy_from_slice(&Sha256::digest(key));
    } else {
        block_key[..key.len()].copy_from_slice(key);
    }
    let mut inner_pad = [0x36u8; 64];
    let mut outer_pad = [0x5cu8; 64];
    for index in 0..64 {
        inner_pad[index] ^= block_key[index];
        outer_pad[index] ^= block_key[index];
    }
    let mut inner = Sha256::new();
    inner.update(inner_pad);
    inner.update(message);
    let inner_digest = inner.finalize();
    let mut outer = Sha256::new();
    outer.update(outer_pad);
    outer.update(inner_digest);
    let digest = outer.finalize();
    digest.iter().map(|byte| format!("{byte:02x}")).collect()
}

struct Harness {
    _pg: ContainerAsync<GenericImage>,
    pool: PgPool,
    app: Router,
    stub: Arc<StubState>,
    token: String,
    user_id: Uuid,
}

async fn setup() -> Harness {
    let (pg, pool) = start_pg().await;
    let stub = Arc::new(StubState::default());
    {
        let mut lists = stub.teams.lock().unwrap();
        lists.insert(
            "list-career_income".to_owned(),
            vec![vec![sample_task("work-task", "Ship invoice", "open")]],
        );
        lists.insert(
            "list-business_mission".to_owned(),
            vec![vec![sample_task("private-task", "Design venture", "open")]],
        );
        let mut details = stub.task_details.lock().unwrap();
        details.insert(
            "work-task".to_owned(),
            sample_task("work-task", "Ship invoice", "open"),
        );
        details.insert(
            "private-task".to_owned(),
            sample_task("private-task", "Design venture", "open"),
        );
    }
    let base_url = start_stub(stub.clone()).await;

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

    let vault: Arc<dyn TokenVault> = Arc::new(AesGcmVault::new(pool.clone(), VAULT_KEY));
    let limiter: Arc<dyn lifeos_application::connectors::ConnectorRateLimiter> =
        Arc::new(lifeos_infrastructure::connectors::InMemoryRateLimiter::per_minute(1_000));
    let service = Arc::new(ConnectorService::new(ConnectorPorts {
        registrations: Arc::new(PgConnectorRegistrationRepository::new(pool.clone())),
        vault: Arc::clone(&vault),
        tasks: Arc::new(PgExternalTaskRepository::new(pool.clone())),
        adapters: Arc::new(ClickUpAdapterFactory::new(
            Arc::clone(&vault),
            limiter,
            Arc::new(SystemClock),
            ClickUpConfig::new(base_url),
        )),
        events: Arc::new(TracingConnectorEventPublisher),
        cursors: Arc::new(MemoryCursors::new()),
        webhooks: Arc::new(ClickUpWebhookCodec),
        clock: Arc::new(SystemClock),
        discovery: None,
        oauth: None,
    }));
    let app = router(AppState::default().with_auth(auth).with_connectors(service));
    let token = register_user(&app, "connectors@example.com").await;
    let user_id: Uuid =
        sqlx::query_scalar("SELECT id FROM users WHERE email = 'connectors@example.com'")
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

async fn register_workspace(
    app: &Router,
    token: &str,
    workspace_tag: &str,
    pillar_key: &str,
    api_token: &str,
    team_id: &str,
) -> (StatusCode, HeaderMap, Value) {
    send(
        app,
        bearer_post(
            "/api/v1/connectors/clickup/workspaces",
            token,
            json!({
                "workspace_tag": workspace_tag,
                "pillar_key": pillar_key,
                "api_token": api_token,
                "team_id": team_id,
                "list_ids": [format!("list-{workspace_tag}")],
                "webhook_base_url": "http://lifeos.test"
            }),
        ),
    )
    .await
}

async fn sync(app: &Router, token: &str, connector_id: Uuid) -> Value {
    let (status, _, body) = send(
        app,
        bearer_post(
            &format!("/api/v1/connectors/clickup/workspaces/{connector_id}/sync"),
            token,
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "sync: {body}");
    body
}

// ---------------------------------------------------------------------------
// AC: two connected workspaces ingest isolated workspace_tag + pillar_key,
// and completing a task pushes status to the exact source workspace.
// ---------------------------------------------------------------------------

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn two_workspaces_ingest_in_isolated_workspace_tags_and_pillars() {
    let harness = setup().await;
    let (status, _, work) = register_workspace(
        &harness.app,
        &harness.token,
        "career_income",
        "career",
        "work-token",
        "team-work",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "work register: {work}");
    let (status, _, private) = register_workspace(
        &harness.app,
        &harness.token,
        "business_mission",
        "business",
        "private-token",
        "team-private",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "private register: {private}");
    let work_id = Uuid::parse_str(work["connector_id"].as_str().unwrap()).unwrap();
    let private_id = Uuid::parse_str(private["connector_id"].as_str().unwrap()).unwrap();
    assert_ne!(work_id, private_id);

    // Delta sync for the Work workspace through the HTTP surface, scoped to
    // the configured list only.
    let work_summary = sync(&harness.app, &harness.token, work_id).await;
    assert_eq!(work_summary["ingested"], 1);
    assert!(harness.stub.requests().iter().any(|request| {
        request.method == "GET" && request.path == "/api/v2/list/list-career_income/task"
    }));

    // Webhook ingest for the Private workspace, signed with ClickUp's
    // returned webhook secret (HMAC-SHA256 over the raw body).
    let vault = AesGcmVault::new(harness.pool.clone(), VAULT_KEY);
    let credentials = vault
        .load(harness.user_id, private_id)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(credentials.webhook_secret, "clickup-webhook-secret");
    let webhook_body = serde_json::to_vec(&json!({
        "event": "taskUpdated",
        "webhook_id": "hook-123",
        "task_id": "private-task",
        "history_items": [{"field": "status", "before": "open", "after": "open"}]
    }))
    .unwrap();
    let signature = hmac_sha256_hex(&credentials.webhook_secret, &webhook_body);
    let webhook = Request::builder()
        .method(Method::POST)
        .uri(format!("/api/v1/connectors/clickup/webhook/{private_id}"))
        .header(header::CONTENT_TYPE, "application/json")
        .header("X-Signature", signature)
        .body(Body::from(webhook_body.clone()))
        .unwrap();
    let (status, _, summary) = send(&harness.app, webhook).await;
    assert_eq!(status, StatusCode::OK, "webhook: {summary}");
    assert_eq!(summary["ingested"], 1);

    // Both workspaces' tasks coexist with isolated workspace_tag + pillar_key.
    let (status, _, list) = send(
        &harness.app,
        bearer_get("/api/v1/connectors/external-tasks", &harness.token),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "list: {list}");
    let tasks = list["tasks"].as_array().unwrap();
    assert_eq!(tasks.len(), 2);
    for task in tasks {
        match task["workspace_tag"].as_str().unwrap() {
            "career_income" => {
                assert_eq!(task["pillar_key"], "career");
                assert_eq!(task["connector_id"], work_id.to_string());
                assert_eq!(task["external_id"], "work-task");
                assert_eq!(task["title"], "Ship invoice");
            }
            "business_mission" => {
                assert_eq!(task["pillar_key"], "business");
                assert_eq!(task["connector_id"], private_id.to_string());
                assert_eq!(task["external_id"], "private-task");
                assert_eq!(task["title"], "Design venture");
            }
            other => panic!("unexpected workspace tag {other}"),
        }
    }

    // Filtering by workspace_tag isolates the Work workspace.
    let (status, _, filtered) = send(
        &harness.app,
        bearer_get(
            "/api/v1/connectors/external-tasks?workspace_tag=career_income",
            &harness.token,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let filtered_tasks = filtered["tasks"].as_array().unwrap();
    assert_eq!(filtered_tasks.len(), 1);
    assert_eq!(filtered_tasks[0]["external_id"], "work-task");
    assert_eq!(filtered_tasks[0]["pillar_key"], "career");

    // Re-running the delta sync is idempotent: no new row, no duplicate tag.
    let replay = sync(&harness.app, &harness.token, work_id).await;
    assert_eq!(replay["ingested"], 0);
    assert_eq!(replay["skipped"], 1);
    let count: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM external_tasks WHERE user_id = $1")
        .bind(harness.user_id)
        .fetch_one(&harness.pool)
        .await
        .unwrap();
    assert_eq!(count, 2);

    // A signed webhook for a task outside the workspace's configured list is
    // skipped — it never picks up this workspace's tag/pillar.
    harness.stub.task_details.lock().unwrap().insert(
        "outside-task".to_owned(),
        json!({
            "id": "outside-task",
            "name": "Other workspace task",
            "due_date": null,
            "date_updated": "1797379260000",
            "status": { "status": "open", "type": "open" },
            "priority": null,
            "list": { "id": "list-someone-else", "name": "Other" }
        }),
    );
    let outside_body = serde_json::to_vec(&json!({
        "event": "taskUpdated",
        "webhook_id": "hook-123",
        "task_id": "outside-task",
        "history_items": []
    }))
    .unwrap();
    let outside_signature = hmac_sha256_hex(&credentials.webhook_secret, &outside_body);
    let outside_request = Request::builder()
        .method(Method::POST)
        .uri(format!("/api/v1/connectors/clickup/webhook/{private_id}"))
        .header(header::CONTENT_TYPE, "application/json")
        .header("X-Signature", outside_signature)
        .body(Body::from(outside_body))
        .unwrap();
    let (status, _, outside_summary) = send(&harness.app, outside_request).await;
    assert_eq!(status, StatusCode::OK, "outside webhook: {outside_summary}");
    assert_eq!(outside_summary["ingested"], 0);
    assert_eq!(outside_summary["skipped"], 1);
    let count_after: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM external_tasks WHERE user_id = $1")
            .bind(harness.user_id)
            .fetch_one(&harness.pool)
            .await
            .unwrap();
    assert_eq!(count_after, 2);

    // A forged webhook signature is rejected and writes nothing.
    let forged = Request::builder()
        .method(Method::POST)
        .uri(format!("/api/v1/connectors/clickup/webhook/{private_id}"))
        .header(header::CONTENT_TYPE, "application/json")
        .header("X-Signature", "deadbeef")
        .body(Body::from(webhook_body))
        .unwrap();
    let (status, headers, problem) = send(&harness.app, forged).await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(problem["code"], "invalid_webhook_signature");
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn completing_a_task_pushes_status_to_the_exact_source_workspace() {
    let harness = setup().await;
    let (_, _, work) = register_workspace(
        &harness.app,
        &harness.token,
        "career_income",
        "career",
        "work-token",
        "team-work",
    )
    .await;
    let (_, _, private) = register_workspace(
        &harness.app,
        &harness.token,
        "business_mission",
        "business",
        "private-token",
        "team-private",
    )
    .await;
    let work_id = Uuid::parse_str(work["connector_id"].as_str().unwrap()).unwrap();
    let private_id = Uuid::parse_str(private["connector_id"].as_str().unwrap()).unwrap();
    sync(&harness.app, &harness.token, work_id).await;
    sync(&harness.app, &harness.token, private_id).await;

    let (_, _, list) = send(
        &harness.app,
        bearer_get("/api/v1/connectors/external-tasks", &harness.token),
    )
    .await;
    let tasks = list["tasks"].as_array().unwrap();
    let work_task = tasks
        .iter()
        .find(|task| task["workspace_tag"] == "career_income")
        .unwrap();
    let private_task = tasks
        .iter()
        .find(|task| task["workspace_tag"] == "business_mission")
        .unwrap();
    let work_task_id = work_task["id"].as_str().unwrap();

    // Completing the Work task pushes the status mutation to the Work
    // workspace only — the Private workspace receives nothing.
    let (status, _, completed) = send(
        &harness.app,
        bearer_post(
            &format!("/api/v1/connectors/external-tasks/{work_task_id}/complete"),
            &harness.token,
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "complete: {completed}");
    assert_eq!(completed["status"], "complete");
    assert_eq!(completed["workspace_tag"], "career_income");
    let puts: Vec<RecordedRequest> = harness
        .stub
        .requests()
        .into_iter()
        .filter(|request| request.method == "PUT")
        .collect();
    assert_eq!(puts.len(), 1, "exactly one status push expected");
    assert_eq!(puts[0].path, "/api/v2/task/work-task");
    assert_eq!(puts[0].body.as_ref().unwrap()["status"], "complete");

    // Focus time logged on the Private task hits the Private workspace only.
    let private_task_id = private_task["id"].as_str().unwrap();
    let (status, _, ack) = send(
        &harness.app,
        bearer_post(
            &format!("/api/v1/connectors/external-tasks/{private_task_id}/focus-time"),
            &harness.token,
            json!({"duration_secs": 1500, "started_at": "2026-12-15T09:00:00Z"}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "focus: {ack}");
    assert!(ack["accepted"]
        .as_array()
        .unwrap()
        .iter()
        .any(|id| id == "private-task"));
    let times: Vec<RecordedRequest> = harness
        .stub
        .requests()
        .into_iter()
        .filter(|request| request.path.ends_with("/time"))
        .collect();
    assert_eq!(times.len(), 1);
    assert_eq!(times[0].path, "/api/v2/task/private-task/time");

    // Rows stay isolated: only the Work task is complete.
    let rows: Vec<(String, String)> = sqlx::query_as(
        "SELECT workspace_tag, status FROM external_tasks WHERE user_id = $1 ORDER BY workspace_tag",
    )
    .bind(harness.user_id)
    .fetch_all(&harness.pool)
    .await
    .unwrap();
    assert_eq!(
        rows,
        vec![
            ("business_mission".to_owned(), "open".to_owned()),
            ("career_income".to_owned(), "complete".to_owned()),
        ]
    );
}

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn connector_errors_are_rfc7807_and_responses_never_leak_tokens() {
    let harness = setup().await;
    let secret_token = "work-token-secret-xyz";
    let (status, headers, created) = register_workspace(
        &harness.app,
        &harness.token,
        "career_income",
        "career",
        secret_token,
        "team-work",
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/json"
    );
    let created_text = created.to_string();
    assert!(!created_text.contains(secret_token));
    assert!(!created_text.contains("webhook_secret"));
    let work_id = Uuid::parse_str(created["connector_id"].as_str().unwrap()).unwrap();

    let (status, _, list) = send(
        &harness.app,
        bearer_get("/api/v1/connectors/clickup/workspaces", &harness.token),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(list["workspaces"][0]["workspace_tag"], "career_income");
    assert!(!list.to_string().contains(secret_token));

    // Invalid workspace tag → 400 RFC 7807.
    let (status, headers, problem) = register_workspace(
        &harness.app,
        &harness.token,
        "Career Income",
        "career",
        "token",
        "team-work",
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "problem: {problem}");
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert_eq!(problem["code"], "invalid_request");
    assert_eq!(problem["status"], 400);

    // Unknown pillar key → 400.
    let (status, _, problem) = register_workspace(
        &harness.app,
        &harness.token,
        "career_income",
        "wellness",
        "token",
        "team-work",
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);
    assert_eq!(problem["code"], "invalid_request");

    // Unauthenticated list → 401 from the AuthUser extractor.
    let (status, headers, problem) = send(
        &harness.app,
        Request::builder()
            .uri("/api/v1/connectors/external-tasks")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(
        headers.get(header::CONTENT_TYPE).unwrap(),
        "application/problem+json"
    );
    assert!(problem.get("type").is_some());
    assert!(problem.get("title").is_some());
    assert!(problem.get("detail").is_some());
    assert!(problem.get("instance").is_some());
    assert!(problem.get("code").is_some());

    // Unknown connector / task → 404 problem envelopes.
    let unknown = Uuid::new_v4();
    let (status, _, problem) = send(
        &harness.app,
        bearer_post(
            &format!("/api/v1/connectors/clickup/workspaces/{unknown}/sync"),
            &harness.token,
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "not_found");
    let (status, _, problem) = send(
        &harness.app,
        bearer_post(
            &format!("/api/v1/connectors/external-tasks/{unknown}/complete"),
            &harness.token,
            json!({}),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "not_found");

    // Unknown connector on the webhook route → 404 before any signature work.
    let (status, _, problem) = send(
        &harness.app,
        Request::builder()
            .method(Method::POST)
            .uri(format!("/api/v1/connectors/clickup/webhook/{unknown}"))
            .header(header::CONTENT_TYPE, "application/json")
            .header("X-Signature", "deadbeef")
            .body(Body::from("{}"))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["code"], "not_found");

    // Registered connector without a signature header → 401 problem.
    let (status, _, problem) = send(
        &harness.app,
        Request::builder()
            .method(Method::POST)
            .uri(format!("/api/v1/connectors/clickup/webhook/{work_id}"))
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from("{}"))
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    assert_eq!(problem["code"], "invalid_webhook_signature");
}
