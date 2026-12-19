//! Testcontainers integration tests for the connector adapters: AES-256-GCM
//! vault, SQLx repositories, ClickUp client against a stub server, and the
//! apalis sync runtime over real Valkey + PostgreSQL.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::{
    collections::HashMap,
    path::PathBuf,
    sync::{
        atomic::{AtomicBool, Ordering},
        Arc, Mutex,
    },
    time::Duration,
};

use async_trait::async_trait;
use axum::{
    extract::{Path, Query, State},
    response::IntoResponse,
    routing::{get, post},
    Json, Router,
};
use chrono::{DateTime, Utc};
use lifeos_application::connectors::{
    ConnectorAdapter, ConnectorAdapterFactory, ConnectorClock, ConnectorCredentials,
    ConnectorPorts, ConnectorRateLimiter, ConnectorRegistrationRepository, ConnectorService,
    ExternalTaskRepository, NewExternalTask, RegisterWorkspace, SyncCursorStore, TokenVault,
    UpsertOutcome,
};
use lifeos_domain::connectors::{
    ExternalTaskStatus, Mutation, MutationList, NetError, SyncCursor, TaskPriorityHint,
    WebhookEndpoint, WorkspaceTag,
};
use lifeos_domain::identity::PillarKey;
use redis::Client as RedisClient;
use serde_json::{json, Value};
use sqlx::{postgres::PgPoolOptions, PgPool};
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::apalis_jobs::spawn_connector_sync_runtime;
use super::clickup::{
    CircuitBreaker, ClickUpAdapterFactory, ClickUpConfig, ClickUpConnector, ClickUpDeps,
    ClickUpWebhookCodec,
};
use super::config::ConnectorSettings;
use super::cursor_store::ValkeySyncCursorStore;
use super::event_publisher::TracingConnectorEventPublisher;
use super::external_task_repo::PgExternalTaskRepository;
use super::rate_limiter::InMemoryRateLimiter;
use super::registration_repo::PgConnectorRegistrationRepository;
use super::vault::AesGcmVault;
use super::SystemClock;

// ---------------------------------------------------------------------------
// Test harness: containers, stub ClickUp server, fixtures
// ---------------------------------------------------------------------------

fn migrations_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations")
}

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
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations_dir())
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

async fn start_valkey() -> (ContainerAsync<GenericImage>, String) {
    let container = GenericImage::new("valkey/valkey", "8-alpine")
        .with_exposed_port(6379_u16.tcp())
        .with_wait_for(WaitFor::seconds(2))
        .start()
        .await
        .unwrap();
    let port = container.get_host_port_ipv4(6379).await.unwrap();
    (container, format!("redis://127.0.0.1:{port}"))
}

async fn insert_user(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO users (email, password_hash_argon2id, timezone) VALUES ($1, 'hash', 'Africa/Cairo') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

#[derive(Debug, Clone)]
struct RecordedRequest {
    method: String,
    path: String,
    query: String,
    body: Option<Value>,
}

#[derive(Default)]
struct StubState {
    /// Pages of ClickUp task objects returned by `GET /list/{id}/task`.
    pages: Mutex<Vec<Vec<Value>>>,
    requests: Mutex<Vec<RecordedRequest>>,
    /// When set, list pulls answer HTTP 500 (circuit-breaker tests).
    fail: AtomicBool,
    /// Whether the OAuth token response includes `expires_in`.
    oauth_include_expires: AtomicBool,
    /// Single-task snapshots served by `GET /task/{id}` (webhook resolution).
    task_details: Mutex<HashMap<String, Value>>,
}

impl StubState {
    fn record(&self, method: &str, path: &str, query: &str, body: Option<Value>) {
        self.requests.lock().unwrap().push(RecordedRequest {
            method: method.to_owned(),
            path: path.to_owned(),
            query: query.to_owned(),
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
    raw_query: axum::extract::RawQuery,
) -> axum::response::Response {
    state.record(
        "GET",
        &format!("/api/v2/list/{list_id}/task"),
        raw_query.0.as_deref().unwrap_or(""),
        None,
    );
    if list_id == "slow-list" {
        tokio::time::sleep(Duration::from_millis(150)).await;
    }
    if state.fail.load(Ordering::SeqCst) {
        return (
            axum::http::StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({ "err": "stub failure" })),
        )
            .into_response();
    }
    let page: usize = query
        .get("page")
        .and_then(|value| value.parse().ok())
        .unwrap_or(0);
    let pages = state.pages.lock().unwrap();
    let tasks = pages.get(page).cloned().unwrap_or_default();
    let last_page = page + 1 >= pages.len().max(1);
    Json(json!({ "tasks": tasks, "last_page": last_page })).into_response()
}

async fn stub_create_webhook(
    State(state): State<Arc<StubState>>,
    Path(team_id): Path<String>,
    Json(body): Json<Value>,
) -> impl IntoResponse {
    state.record(
        "POST",
        &format!("/api/v2/team/{team_id}/webhook"),
        "",
        Some(body),
    );
    Json(
        json!({ "id": "hook-123", "webhook": { "id": "hook-123", "secret": "clickup-webhook-secret" } }),
    )
}

async fn stub_get_task(
    State(state): State<Arc<StubState>>,
    Path(task_id): Path<String>,
) -> axum::response::Response {
    state.record("GET", &format!("/api/v2/task/{task_id}"), "", None);
    match state.task_details.lock().unwrap().get(&task_id).cloned() {
        Some(task) => Json(task).into_response(),
        None => (
            axum::http::StatusCode::NOT_FOUND,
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
    state.record("PUT", &format!("/api/v2/task/{task_id}"), "", Some(body));
    Json(json!({ "id": task_id }))
}

async fn stub_log_time(
    State(state): State<Arc<StubState>>,
    Path(task_id): Path<String>,
    Json(body): Json<Value>,
) -> impl IntoResponse {
    state.record(
        "POST",
        &format!("/api/v2/task/{task_id}/time"),
        "",
        Some(body),
    );
    Json(json!({ "data": {} }))
}

async fn stub_oauth_token(
    State(state): State<Arc<StubState>>,
    axum::Form(form): axum::Form<HashMap<String, String>>,
) -> impl IntoResponse {
    state.record(
        "POST",
        "/api/v2/oauth/token",
        "",
        Some(serde_json::to_value(form).unwrap()),
    );
    if state.oauth_include_expires.load(Ordering::SeqCst) {
        Json(json!({ "access_token": "fresh-token", "expires_in": 3600 }))
    } else {
        Json(json!({ "access_token": "fresh-token" }))
    }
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
        "due_date": "1797379200000",
        "date_updated": "1797379260000",
        "status": { "status": status, "type": "open" },
        "priority": { "id": "2", "priority": "high" }
    })
}

fn credentials(workspace_tag: &str, pillar_key: &str, team_id: &str) -> ConnectorCredentials {
    ConnectorCredentials {
        workspace_tag: workspace_tag.to_owned(),
        pillar_key: pillar_key.to_owned(),
        api_token: "test-token".to_owned(),
        refresh_token: None,
        expires_at_unix: None,
        webhook_secret: "registration-secret".to_owned(),
        team_id: team_id.to_owned(),
        list_ids: vec!["list-1".to_owned()],
        webhook_endpoint: None,
        oauth_client_id: None,
        oauth_client_secret: None,
    }
}

struct FixedClock;

impl ConnectorClock for FixedClock {
    fn now(&self) -> DateTime<Utc> {
        DateTime::from_timestamp(1_797_379_200, 0).unwrap()
    }
}

struct NoopVault;

#[async_trait]
impl TokenVault for NoopVault {
    async fn store(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
        _credentials: &ConnectorCredentials,
    ) -> Result<(), lifeos_domain::connectors::AuthError> {
        Ok(())
    }

    async fn load(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
    ) -> Result<Option<ConnectorCredentials>, lifeos_domain::connectors::AuthError> {
        Ok(None)
    }

    async fn delete(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
    ) -> Result<(), lifeos_domain::connectors::AuthError> {
        Ok(())
    }
}

fn clickup_connector(
    credentials: ConnectorCredentials,
    base_url: &str,
    config_override: Option<ClickUpConfig>,
) -> ClickUpConnector {
    clickup_connector_with_limiter(
        credentials,
        base_url,
        config_override,
        Arc::new(InMemoryRateLimiter::per_minute(1_000)),
    )
}

fn clickup_connector_with_limiter(
    credentials: ConnectorCredentials,
    base_url: &str,
    config_override: Option<ClickUpConfig>,
    limiter: Arc<dyn ConnectorRateLimiter>,
) -> ClickUpConnector {
    let vault: Arc<dyn TokenVault> = Arc::new(NoopVault);
    let config = config_override.unwrap_or_else(|| ClickUpConfig::new(base_url));
    let breaker = Arc::new(CircuitBreaker::new(
        config.breaker_failure_threshold,
        config.breaker_open_for,
    ));
    ClickUpConnector::new(
        Uuid::from_u128(1),
        Uuid::from_u128(2),
        credentials,
        config,
        ClickUpDeps {
            vault,
            limiter,
            clock: Arc::new(FixedClock),
            breaker,
        },
    )
    .unwrap()
}

// ---------------------------------------------------------------------------
// Vault + repositories (real PostgreSQL)
// ---------------------------------------------------------------------------

#[tokio::test]
async fn aes_gcm_vault_roundtrip_and_tamper_rejection() {
    let (_pg, pool) = start_pg().await;
    let user_a = insert_user(&pool, "conn-vault-a@example.com").await;
    let user_b = insert_user(&pool, "conn-vault-b@example.com").await;
    let connector_id: Uuid = sqlx::query_scalar(
        "INSERT INTO mcp_servers (user_id, name, transport, endpoint_or_cmd) \
         VALUES ($1, 'clickup:career_income', 'streamable_http', 'https://api.clickup.com') RETURNING id",
    )
    .bind(user_a)
    .fetch_one(&pool)
    .await
    .unwrap();
    let vault = AesGcmVault::new(pool.clone(), [7u8; 32]);
    let creds = credentials("career_income", "career", "team-work");

    vault.store(user_a, connector_id, &creds).await.unwrap();
    let blob: Vec<u8> = sqlx::query_scalar("SELECT auth_encrypted FROM mcp_servers WHERE id = $1")
        .bind(connector_id)
        .fetch_one(&pool)
        .await
        .unwrap();
    assert!(!blob.windows(9).any(|window| window == b"test-token"));
    assert_eq!(
        vault.load(user_a, connector_id).await.unwrap(),
        Some(creds.clone())
    );
    // Tenancy: another user cannot load this registration's vault entry.
    assert_eq!(vault.load(user_b, connector_id).await.unwrap(), None);

    let mut tampered = blob;
    let last = tampered.len() - 1;
    tampered[last] ^= 0xFF;
    sqlx::query("UPDATE mcp_servers SET auth_encrypted = $2 WHERE id = $1")
        .bind(connector_id)
        .bind(&tampered)
        .execute(&pool)
        .await
        .unwrap();
    assert!(matches!(
        vault.load(user_a, connector_id).await,
        Err(lifeos_domain::connectors::AuthError::Vault(_))
    ));

    vault.delete(user_a, connector_id).await.unwrap();
    assert_eq!(vault.load(user_a, connector_id).await.unwrap(), None);
}

#[tokio::test]
async fn registration_repo_tenanted_crud_on_mcp_servers() {
    let (_pg, pool) = start_pg().await;
    let user_a = insert_user(&pool, "conn-reg-a@example.com").await;
    let user_b = insert_user(&pool, "conn-reg-b@example.com").await;
    let repo = PgConnectorRegistrationRepository::new(pool.clone());
    let tag = WorkspaceTag::parse("career_income").unwrap();

    let id = repo.create(user_a, &tag).await.unwrap();
    assert_eq!(repo.list_ids(user_a).await.unwrap(), vec![id]);
    assert!(repo.list_ids(user_b).await.unwrap().is_empty());
    assert!(repo.exists(user_a, id).await.unwrap());
    assert!(!repo.exists(user_b, id).await.unwrap());
    assert_eq!(repo.owner_of(id).await.unwrap(), Some(user_a));
    let all = repo.list_all().await.unwrap();
    assert!(all
        .iter()
        .any(|reference| reference.user_id == user_a && reference.connector_id == id));
    assert!(!repo.delete(user_b, id).await.unwrap());
    assert!(repo.delete(user_a, id).await.unwrap());
    assert_eq!(repo.owner_of(id).await.unwrap(), None);
}

#[tokio::test]
async fn external_task_repo_upsert_dedup_and_tenancy() {
    let (_pg, pool) = start_pg().await;
    let user_a = insert_user(&pool, "conn-task-a@example.com").await;
    let user_b = insert_user(&pool, "conn-task-b@example.com").await;
    let registrations = PgConnectorRegistrationRepository::new(pool.clone());
    let conn_a = registrations
        .create(user_a, &WorkspaceTag::parse("career_income").unwrap())
        .await
        .unwrap();
    let conn_b = registrations
        .create(user_a, &WorkspaceTag::parse("business_mission").unwrap())
        .await
        .unwrap();
    let repo = PgExternalTaskRepository::new(pool.clone());

    let task = NewExternalTask {
        connector_id: conn_a,
        workspace_tag: "career_income".to_owned(),
        external_id: "t1".to_owned(),
        pillar_key: "career".to_owned(),
        title: "One".to_owned(),
        due_at: None,
        status: "open".to_owned(),
        priority: None,
        list_name: None,
        url: None,
        description: None,
        assignee_name: None,
        completed_at: None,
        parent_id: None,
    };
    let UpsertOutcome::Inserted(task_id) = repo.upsert(user_a, &task).await.unwrap() else {
        panic!("first upsert must insert");
    };
    assert_eq!(
        repo.upsert(user_a, &task).await.unwrap(),
        UpsertOutcome::Unchanged(task_id)
    );
    let mut changed = task.clone();
    changed.title = "One (edited)".to_owned();
    assert_eq!(
        repo.upsert(user_a, &changed).await.unwrap(),
        UpsertOutcome::Updated(task_id)
    );

    let mut other_workspace = task.clone();
    other_workspace.connector_id = conn_b;
    other_workspace.workspace_tag = "business_mission".to_owned();
    other_workspace.pillar_key = "business".to_owned();
    let UpsertOutcome::Inserted(other_id) = repo.upsert(user_a, &other_workspace).await.unwrap()
    else {
        panic!("same external id in another workspace is a separate row");
    };
    assert_ne!(task_id, other_id);

    let all = repo.list_for_user(user_a, None).await.unwrap();
    assert_eq!(all.len(), 2);
    let career = repo
        .list_for_user(user_a, Some("career_income"))
        .await
        .unwrap();
    assert_eq!(career.len(), 1);
    assert_eq!(career[0].pillar_key, "career");
    assert!(repo.list_for_user(user_b, None).await.unwrap().is_empty());
    assert!(repo.get_for_user(user_b, task_id).await.unwrap().is_none());
    assert!(!repo
        .update_status(user_b, task_id, "complete")
        .await
        .unwrap());
    assert!(repo
        .update_status(user_a, task_id, "complete")
        .await
        .unwrap());
    let completed = repo.get_for_user(user_a, task_id).await.unwrap().unwrap();
    assert_eq!(completed.status, "complete");

    // Concurrent first-ingest of the same key serializes on the advisory lock:
    // exactly one insert wins and the duplicate observes the committed row.
    let concurrent = NewExternalTask {
        external_id: "race-key".to_owned(),
        ..task.clone()
    };
    let (left, right) = tokio::join!(
        repo.upsert(user_a, &concurrent),
        repo.upsert(user_a, &concurrent)
    );
    let outcomes = vec![left.unwrap(), right.unwrap()];
    let inserted = outcomes
        .iter()
        .filter(|outcome| matches!(outcome, UpsertOutcome::Inserted(_)))
        .count();
    assert_eq!(inserted, 1, "outcomes: {outcomes:?}");
    assert!(outcomes
        .iter()
        .all(|outcome| outcome.task_id() == outcomes[0].task_id()));
}

// ---------------------------------------------------------------------------
// ClickUp client against the stub server
// ---------------------------------------------------------------------------

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn clickup_client_maps_deltas_webhooks_and_mutations() {
    let state = Arc::new(StubState::default());
    *state.pages.lock().unwrap() = vec![
        vec![sample_task("t1", "First", "complete")],
        vec![sample_task("t2", "Second", "in progress")],
    ];
    state
        .task_details
        .lock()
        .unwrap()
        .insert("t1".to_owned(), sample_task("t1", "First", "complete"));
    let base_url = start_stub(state.clone()).await;
    let connector = clickup_connector(
        credentials("career_income", "career", "team-work"),
        &base_url,
        None,
    );

    let first = connector.pull_deltas(&SyncCursor::initial()).await.unwrap();
    assert_eq!(first.tasks.len(), 1);
    assert_eq!(first.tasks[0].external_id, "t1");
    assert_eq!(first.tasks[0].status, ExternalTaskStatus::Complete);
    assert_eq!(first.tasks[0].priority_hint, Some(TaskPriorityHint::High));
    assert!(first.tasks[0].due_at.is_some());
    let next = first.next_cursor.expect("first page must carry a cursor");
    assert_eq!(next.page, 1);
    let second = connector.pull_deltas(&next).await.unwrap();
    assert_eq!(second.tasks.len(), 1);
    assert_eq!(second.tasks[0].status, ExternalTaskStatus::InProgress);
    let advanced = second
        .next_cursor
        .expect("last page must advance the updated_since cursor");
    assert_eq!(advanced.page, 0);
    assert_eq!(
        advanced.updated_since.map(|at| at.timestamp_millis()),
        Some(1_797_379_260_000)
    );
    // The next pass carries date_updated_gt for the advanced cursor.
    let third = connector.pull_deltas(&advanced).await.unwrap();
    assert_eq!(third.tasks.len(), 1);
    let list_requests: Vec<RecordedRequest> = state
        .requests()
        .into_iter()
        .filter(|request| request.method == "GET")
        .collect();
    assert_eq!(list_requests.len(), 3);
    assert_eq!(list_requests[0].path, "/api/v2/list/list-1/task");
    assert!(list_requests[0].query.contains("include_closed=true"));
    assert!(list_requests[0].query.contains("page=0"));
    assert!(list_requests[1].query.contains("page=1"));
    assert!(list_requests[2]
        .query
        .contains("date_updated_gt=1797379260000"));

    let endpoint =
        WebhookEndpoint::parse("https://api.lifeos.app/api/v1/connectors/clickup/webhook/abc")
            .unwrap();
    let hook = connector.register_webhook(&endpoint).await.unwrap();
    assert_eq!(hook.as_str(), "hook-123");
    let webhook_request = state
        .requests()
        .into_iter()
        .find(|request| request.path.ends_with("/webhook"))
        .expect("webhook registration request recorded");
    assert_eq!(webhook_request.path, "/api/v2/team/team-work/webhook");
    assert_eq!(
        webhook_request.body.unwrap()["endpoint"],
        "https://api.lifeos.app/api/v1/connectors/clickup/webhook/abc"
    );

    let ack = connector
        .push_mutations(MutationList::new(vec![
            Mutation::SetStatus {
                external_id: "t1".to_owned(),
                status: ExternalTaskStatus::Complete,
            },
            Mutation::LogFocus {
                external_id: "t1".to_owned(),
                duration_secs: 1500,
                started_at: DateTime::from_timestamp(1_797_379_200, 0).unwrap(),
            },
        ]))
        .await
        .unwrap();
    assert!(ack.accepts("t1"));
    assert!(ack.is_fully_accepted());
    assert_eq!(ack.accepted.len(), 2);
    let requests = state.requests();
    let status_request = requests
        .iter()
        .find(|request| request.method == "PUT")
        .expect("status PUT recorded");
    assert_eq!(status_request.path, "/api/v2/task/t1");
    assert_eq!(status_request.body.as_ref().unwrap()["status"], "complete");
    let time_request = requests
        .iter()
        .find(|request| request.path.ends_with("/time"))
        .expect("time POST recorded");
    assert_eq!(time_request.body.as_ref().unwrap()["duration"], "1500000");

    // Timeout → typed NetError::Timeout (single attempt for determinism).
    let fast_config = ClickUpConfig::new(&base_url)
        .with_timeouts(Duration::from_millis(100), Duration::from_millis(20))
        .with_retry_policy(1, Duration::from_millis(1));
    let mut slow_credentials = credentials("career_income", "career", "team-work");
    slow_credentials.list_ids = vec!["slow-list".to_owned()];
    let slow = clickup_connector(slow_credentials, &base_url, Some(fast_config));
    assert_eq!(
        slow.pull_deltas(&SyncCursor::initial()).await,
        Err(NetError::Timeout)
    );

    // Real ClickUp webhook payload: task_id + history_items only; the
    // service resolves the task snapshot through GET /task/{id}.
    let codec = ClickUpWebhookCodec;
    let body = serde_json::to_vec(&json!({
        "event": "taskUpdated",
        "webhook_id": "hook-123",
        "task_id": "t1",
        "history_items": [{"field": "status", "before": "open", "after": "complete"}]
    }))
    .unwrap();
    let ids = lifeos_application::connectors::ConnectorWebhookCodec::decode_task_ids(&codec, &body)
        .unwrap();
    assert_eq!(ids, vec!["t1".to_owned()]);
    let fetched = connector.fetch_task("t1").await.unwrap();
    assert_eq!(fetched.external_id, "t1");
    assert_eq!(fetched.status, ExternalTaskStatus::Complete);
}

#[tokio::test]
async fn rate_budget_blocks_second_http_call_in_batch() {
    let state = Arc::new(StubState::default());
    let base_url = start_stub(state.clone()).await;
    let connector = clickup_connector_with_limiter(
        credentials("career_income", "career", "team-work"),
        &base_url,
        None,
        Arc::new(InMemoryRateLimiter::per_minute(1)),
    );
    let result = connector
        .push_mutations(MutationList::new(vec![
            Mutation::SetStatus {
                external_id: "t1".to_owned(),
                status: ExternalTaskStatus::Complete,
            },
            Mutation::SetStatus {
                external_id: "t2".to_owned(),
                status: ExternalTaskStatus::Complete,
            },
        ]))
        .await;
    assert!(matches!(
        result,
        Err(NetError::RateLimited {
            retry_after_secs: 60
        })
    ));
    let puts = state
        .requests()
        .into_iter()
        .filter(|request| request.method == "PUT")
        .count();
    assert_eq!(puts, 1, "budget of one must block the second HTTP call");
}

#[tokio::test]
async fn oauth_refresh_without_expires_in_succeeds_and_persists() {
    let state = Arc::new(StubState::default());
    state.oauth_include_expires.store(false, Ordering::SeqCst);
    let base_url = start_stub(state.clone()).await;
    let mut creds = credentials("career_income", "career", "team-work");
    creds.api_token = "expired-token".to_owned();
    creds.refresh_token = Some("refresh-token".to_owned());
    creds.expires_at_unix = Some(0);
    creds.oauth_client_id = Some("client-id".to_owned());
    creds.oauth_client_secret = Some("client-secret".to_owned());
    let connector = clickup_connector(creds, &base_url, None);

    let session = connector.authenticate().await.unwrap();
    assert_eq!(session.access_token, "fresh-token");
    assert_eq!(session.expires_at, None);
    // The refreshed session is cached: no second token request.
    let again = connector.authenticate().await.unwrap();
    assert_eq!(again.access_token, "fresh-token");
    let token_requests = state
        .requests()
        .into_iter()
        .filter(|request| request.path == "/api/v2/oauth/token")
        .count();
    assert_eq!(token_requests, 1);
}

#[tokio::test]
async fn circuit_breaker_opens_and_recovers() {
    let state = Arc::new(StubState::default());
    state.fail.store(true, Ordering::SeqCst);
    *state.pages.lock().unwrap() = vec![vec![sample_task("t1", "First", "open")]];
    let base_url = start_stub(state.clone()).await;
    let config = ClickUpConfig::new(&base_url)
        .with_retry_policy(1, Duration::from_millis(1))
        .with_breaker(1, Duration::from_millis(80));
    let connector = clickup_connector(
        credentials("career_income", "career", "team-work"),
        &base_url,
        Some(config),
    );
    assert_eq!(
        connector.pull_deltas(&SyncCursor::initial()).await,
        Err(NetError::Status { status: 500 })
    );
    let attempts_before = state
        .requests()
        .into_iter()
        .filter(|request| request.method == "GET")
        .count();
    assert_eq!(attempts_before, 1);

    // Circuit open: refused locally without touching the stub.
    assert!(matches!(
        connector.pull_deltas(&SyncCursor::initial()).await,
        Err(NetError::CircuitOpen { .. })
    ));
    let attempts_open = state
        .requests()
        .into_iter()
        .filter(|request| request.method == "GET")
        .count();
    assert_eq!(attempts_open, 1);

    // Half-open probe succeeds once the platform recovers.
    state.fail.store(false, Ordering::SeqCst);
    tokio::time::sleep(Duration::from_millis(120)).await;
    let healed = connector.pull_deltas(&SyncCursor::initial()).await.unwrap();
    assert_eq!(healed.tasks.len(), 1);
    assert!(connector.pull_deltas(&SyncCursor::initial()).await.is_ok());
}

struct StaticVault {
    credentials: ConnectorCredentials,
}

#[async_trait]
impl TokenVault for StaticVault {
    async fn store(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
        _credentials: &ConnectorCredentials,
    ) -> Result<(), lifeos_domain::connectors::AuthError> {
        Ok(())
    }

    async fn load(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
    ) -> Result<Option<ConnectorCredentials>, lifeos_domain::connectors::AuthError> {
        Ok(Some(self.credentials.clone()))
    }

    async fn delete(
        &self,
        _user_id: Uuid,
        _connector_id: Uuid,
    ) -> Result<(), lifeos_domain::connectors::AuthError> {
        Ok(())
    }
}

#[tokio::test]
async fn circuit_breaker_persists_across_factory_calls() {
    let state = Arc::new(StubState::default());
    state.fail.store(true, Ordering::SeqCst);
    *state.pages.lock().unwrap() = vec![vec![sample_task("t1", "First", "open")]];
    let base_url = start_stub(state.clone()).await;
    let vault: Arc<dyn TokenVault> = Arc::new(StaticVault {
        credentials: credentials("career_income", "career", "team-work"),
    });
    let factory = ClickUpAdapterFactory::new(
        vault,
        Arc::new(InMemoryRateLimiter::per_minute(1_000)),
        Arc::new(FixedClock),
        ClickUpConfig::new(&base_url)
            .with_retry_policy(1, Duration::from_millis(1))
            .with_breaker(1, Duration::from_millis(80)),
    );
    let user = Uuid::from_u128(1);
    let connector_id = Uuid::from_u128(2);

    let first = factory.adapter_for(user, connector_id).await.unwrap();
    assert_eq!(
        first.pull_deltas(&SyncCursor::initial()).await,
        Err(NetError::Status { status: 500 })
    );
    // A fresh adapter built by the factory shares the open breaker state.
    let second = factory.adapter_for(user, connector_id).await.unwrap();
    assert!(matches!(
        second.pull_deltas(&SyncCursor::initial()).await,
        Err(NetError::CircuitOpen { .. })
    ));
    let attempts = state
        .requests()
        .into_iter()
        .filter(|request| request.method == "GET")
        .count();
    assert_eq!(attempts, 1, "open breaker must not reach the platform");

    state.fail.store(false, Ordering::SeqCst);
    tokio::time::sleep(Duration::from_millis(120)).await;
    let third = factory.adapter_for(user, connector_id).await.unwrap();
    assert_eq!(
        third
            .pull_deltas(&SyncCursor::initial())
            .await
            .unwrap()
            .tasks
            .len(),
        1
    );
}

// ---------------------------------------------------------------------------
// apalis sync runtime end-to-end (PostgreSQL + Valkey + stub ClickUp)
// ---------------------------------------------------------------------------

#[tokio::test]
#[allow(clippy::too_many_lines)]
async fn sync_jobs_run_through_apalis_and_ingest_once() {
    let (_pg, pool) = start_pg().await;
    let (_vk, valkey_url) = start_valkey().await;
    let state = Arc::new(StubState::default());
    *state.pages.lock().unwrap() = vec![
        vec![sample_task("t1", "Work task", "open")],
        vec![sample_task("t2", "Work task 2", "in progress")],
    ];
    let base_url = start_stub(state.clone()).await;
    let user = insert_user(&pool, "conn-apalis@example.com").await;

    let vault: Arc<dyn TokenVault> = Arc::new(AesGcmVault::new(pool.clone(), [9u8; 32]));
    let registrations: Arc<dyn ConnectorRegistrationRepository> =
        Arc::new(PgConnectorRegistrationRepository::new(pool.clone()));
    let cursor_store: Arc<dyn SyncCursorStore> = Arc::new(ValkeySyncCursorStore::new(
        RedisClient::open(valkey_url.clone()).unwrap(),
    ));
    let limiter: Arc<dyn ConnectorRateLimiter> = Arc::new(InMemoryRateLimiter::per_minute(1_000));
    let service = Arc::new(ConnectorService::new(ConnectorPorts {
        registrations: Arc::clone(&registrations),
        vault: Arc::clone(&vault),
        tasks: Arc::new(PgExternalTaskRepository::new(pool.clone())),
        adapters: Arc::new(ClickUpAdapterFactory::new(
            Arc::clone(&vault),
            limiter,
            Arc::new(SystemClock),
            ClickUpConfig::new(base_url.clone()),
        )),
        events: Arc::new(TracingConnectorEventPublisher),
        cursors: cursor_store,
        webhooks: Arc::new(ClickUpWebhookCodec),
        clock: Arc::new(SystemClock),
        discovery: None,
        oauth: None,
    }));

    let summary = service
        .register_workspace(
            user,
            RegisterWorkspace {
                workspace_tag: WorkspaceTag::parse("career_income").unwrap(),
                pillar_key: PillarKey::Career,
                api_token: "test-token".to_owned(),
                refresh_token: None,
                expires_at: None,
                team_id: "team-work".to_owned(),
                list_ids: vec!["list-1".to_owned()],
                webhook_base_url: "https://api.lifeos.app".to_owned(),
                oauth_client_id: None,
                oauth_client_secret: None,
                display_name: None,
                team_name: None,
            },
        )
        .await
        .unwrap();
    assert_eq!(summary.pillar_key, "career");

    let settings =
        ConnectorSettings::from_values([9u8; 32], Duration::from_millis(200), 1_000, 2, base_url);
    let handles = spawn_connector_sync_runtime(
        settings,
        &valkey_url,
        Arc::clone(&service),
        Arc::clone(&registrations),
    )
    .await
    .unwrap();

    // Two pages are ingested across scheduler ticks (cursor page 0 → page 1 →
    // clear), then repeated ticks replay both pages idempotently.
    let mut ingested = 0usize;
    for _ in 0..60 {
        ingested = service.list_tasks(user, None).await.unwrap().len();
        if ingested == 2 {
            break;
        }
        tokio::time::sleep(Duration::from_millis(250)).await;
    }
    assert_eq!(ingested, 2, "sync runtime must ingest both pages");
    tokio::time::sleep(Duration::from_millis(900)).await;
    let tasks = service.list_tasks(user, None).await.unwrap();
    assert_eq!(tasks.len(), 2, "repeated sync ticks must stay idempotent");
    assert!(tasks
        .iter()
        .all(|task| task.workspace_tag == "career_income"
            && task.pillar_key == "career"
            && task.connector_id == summary.connector_id));
    handles.abort();
}
