//! TASK-504A acceptance proofs over the real HTTP router + WebSocket hub +
//! PostgreSQL/pgvector (+ Valkey Streams) Testcontainers and a real rmcp
//! mock Chess.com MCP server.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::borrow::Cow;
use std::future::Future;
use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Arc;
use std::time::Duration;

use async_trait::async_trait;
use axum::{
    body::Body,
    http::{header, Method, Request, StatusCode},
    Router,
};
use chrono::{Duration as ChronoDuration, Utc};
use futures_util::{SinkExt, StreamExt};
use lifeos_application::auth::{
    AuthError, AuthService, AuthStore, CredentialsHasher, EmailSender, PairingStore, RateLimiter,
    TokenIssuer,
};
use lifeos_application::mcp_hub::ports::{
    McpCredentialVault, McpTransport, ToolEmbedder, ToolIndexStore,
};
use lifeos_application::mcp_hub::{McpHubConfig, McpHubPorts, McpHubService};
use lifeos_domain::mcp_hub::McpHubError;
use lifeos_infrastructure::auth::{
    Argon2Hasher, Ed25519Issuer, PgAuthStore, RedisPairingStore, RedisRateLimiter,
};
use lifeos_infrastructure::mcp_hub::{
    HttpOAuth21Client, McpHubSettings, PgApprovalStore, PgGoalBindingStore, PgHabitVerifier,
    PgMcpCredentialVault, PgMcpEventPublisher, PgMcpServerStore, PgMetricStore, PgToolIndexStore,
    RmcpHttpTransport,
};
use lifeos_interface::mcp_hub::ws_tunnel::{
    spawn_mac_manifest_listener, HubApprovalNotifier, HubMacStdioTunnel,
};
use lifeos_interface::ws::WsHub;
use lifeos_interface::{router, AppState};
use rmcp::handler::server::ServerHandler;
use rmcp::model::{
    CallToolRequestParams, CallToolResponse, CallToolResult, ErrorData, JsonObject,
    ListToolsResult, PaginatedRequestParams, ProtocolVersion, ServerCapabilities, ServerConfig,
    Tool, ToolAnnotations,
};
use rmcp::service::{MaybeSendFuture, RequestContext, RoleServer};
use rmcp::transport::streamable_http_server::{
    session::local::LocalSessionManager, StreamableHttpServerConfig, StreamableHttpService,
};
use serde_json::{json, Value};
use sqlx::postgres::PgPoolOptions;
use sqlx::PgPool;
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use tokio_tungstenite::tungstenite::client::IntoClientRequest;
use tokio_tungstenite::tungstenite::Message;
use tokio_util::sync::CancellationToken;
use tower::ServiceExt;
use uuid::Uuid;

const PASSWORD: &str = "correct horse battery";
const TEST_SEED: [u8; 32] = [9u8; 32];

// ---------- containers ----------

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

async fn connect_pg(url: &str) -> PgPool {
    for _ in 0..120 {
        if let Ok(pool) = PgPoolOptions::new().max_connections(6).connect(url).await {
            return pool;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    panic!("postgres never became ready");
}

async fn apply_up_migrations(pool: &PgPool) {
    let migrations = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let mut files: Vec<PathBuf> = std::fs::read_dir(migrations)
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

// ---------- auth fakes ----------

struct NoEmail;

#[async_trait]
impl EmailSender for NoEmail {
    async fn send_reset_code(&self, _email: &str, _code: &str) -> Result<(), AuthError> {
        Ok(())
    }
}

// ---------- embedder stub (deterministic 1024-dim vectors) ----------

struct StubEmbedder;

#[async_trait]
impl ToolEmbedder for StubEmbedder {
    async fn embed(&self, text: &str) -> Result<Vec<f32>, McpHubError> {
        let mut vector = vec![0.0_f32; 1024];
        let hash: usize = text.bytes().map(usize::from).sum();
        vector[hash % 1024] = 1.0;
        Ok(vector)
    }
}

// ---------- mock Chess.com MCP server (real rmcp Streamable HTTP) ----------

#[derive(Clone)]
struct MockChessServer {
    calls: Arc<AtomicUsize>,
}

impl ServerHandler for MockChessServer {
    fn get_info(&self) -> ServerConfig {
        ServerConfig::new(ServerCapabilities::builder().enable_tools().build())
    }

    fn supported_protocol_versions(&self) -> Cow<'static, [ProtocolVersion]> {
        Cow::Borrowed(&[ProtocolVersion::V_2026_07_28])
    }

    fn list_tools(
        &self,
        _request: Option<PaginatedRequestParams>,
        _context: RequestContext<RoleServer>,
    ) -> impl Future<Output = Result<ListToolsResult, ErrorData>> + MaybeSendFuture + '_ {
        let tools = vec![
            Tool::new(
                "get_chess_stats",
                "Read the player's rapid rating from Chess.com",
                JsonObject::new(),
            )
            .annotate(ToolAnnotations::new().read_only(true)),
            Tool::new(
                "log_game",
                "Log a played game and result",
                JsonObject::new(),
            )
            .annotate(ToolAnnotations::new().read_only(false)),
        ];
        std::future::ready(Ok(ListToolsResult {
            tools,
            ..Default::default()
        }))
    }

    fn call_tool(
        &self,
        request: CallToolRequestParams,
        _context: RequestContext<RoleServer>,
    ) -> impl Future<Output = Result<CallToolResponse, ErrorData>> + MaybeSendFuture + '_ {
        self.calls.fetch_add(1, Ordering::SeqCst);
        let result = match request.name.as_ref() {
            "get_chess_stats" => CallToolResult::structured(json!({"rapid": {"rating": 485}})),
            "log_game" => CallToolResult::structured(json!({"logged": true})),
            other => CallToolResult::structured(json!({"echo": other})),
        };
        std::future::ready(Ok(CallToolResponse::Complete(result)))
    }
}

struct MockMcpServer {
    url: String,
    calls: Arc<AtomicUsize>,
    shutdown: CancellationToken,
}

async fn start_mock_chess_server() -> MockMcpServer {
    let calls = Arc::new(AtomicUsize::new(0));
    let server_calls = Arc::clone(&calls);
    let shutdown = CancellationToken::new();
    let service: StreamableHttpService<MockChessServer, LocalSessionManager> =
        StreamableHttpService::new(
            move || {
                Ok(MockChessServer {
                    calls: Arc::clone(&server_calls),
                })
            },
            Default::default(),
            StreamableHttpServerConfig::default()
                .with_legacy_session_mode(false)
                .with_json_response(true)
                .with_cancellation_token(shutdown.child_token()),
        );
    let app = Router::new().route_service("/mcp", service);
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    let shutdown_for_task = shutdown.clone();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app)
            .with_graceful_shutdown(async move { shutdown_for_task.cancelled_owned().await })
            .await;
    });
    MockMcpServer {
        url: format!("http://{address}/mcp"),
        calls,
        shutdown,
    }
}

// ---------- harness ----------

struct Harness {
    app: Router,
    service: Arc<McpHubService>,
    pool: PgPool,
    valkey_url: String,
    _pg: ContainerAsync<GenericImage>,
    _valkey: ContainerAsync<GenericImage>,
}

async fn fixture() -> Harness {
    let (pg, url) = start_pg().await;
    let pool = connect_pg(&url).await;
    apply_up_migrations(&pool).await;
    let (valkey, valkey_url) = start_valkey().await;
    let redis = redis::Client::open(valkey_url.clone()).unwrap();

    let store: Arc<dyn AuthStore> = Arc::new(PgAuthStore::new(pool.clone()));
    let hasher: Arc<dyn CredentialsHasher> = Arc::new(Argon2Hasher::new("test-pepper"));
    let tokens: Arc<dyn TokenIssuer> = Arc::new(Ed25519Issuer::new(TEST_SEED, "lifeos", 900));
    let limiter: Arc<dyn RateLimiter> = Arc::new(RedisRateLimiter::new(redis.clone()));
    let pairing: Arc<dyn PairingStore> = Arc::new(RedisPairingStore::new(redis));
    let auth = Arc::new(
        AuthService::new(
            store,
            hasher,
            tokens,
            30 * 24 * 60 * 60,
            Arc::new(NoEmail),
            limiter,
            pairing,
        )
        .unwrap(),
    );

    let hub = Arc::new(WsHub::default());
    let settings = McpHubSettings::from_values(
        Some(5),
        Some(5),
        Some(5),
        Some(2),
        Some(5),
        Some(24),
        Some(1),
    );
    let vault: Arc<dyn McpCredentialVault> =
        Arc::new(PgMcpCredentialVault::new(pool.clone(), [7u8; 32]));
    let rmcp_transport = Arc::new(RmcpHttpTransport::new(settings.clone(), Arc::clone(&vault)));
    let http_transport: Arc<dyn McpTransport> = rmcp_transport.clone();
    let tool_embedder: Arc<dyn ToolEmbedder> = Arc::new(StubEmbedder);
    let tool_index: Arc<dyn ToolIndexStore> = Arc::new(PgToolIndexStore::new(pool.clone()));
    let service = Arc::new(McpHubService::new(McpHubPorts {
        servers: Arc::new(PgMcpServerStore::new(pool.clone())),
        credentials: Arc::clone(&vault),
        http: http_transport,
        mac: Arc::new(HubMacStdioTunnel::new(Arc::clone(&hub))),
        embedder: Arc::clone(&tool_embedder),
        tools: tool_index,
        bindings: Arc::new(PgGoalBindingStore::new(pool.clone())),
        metrics: Arc::new(PgMetricStore::new(pool.clone())),
        approvals: Arc::new(PgApprovalStore::new(pool.clone())),
        events: Arc::new(PgMcpEventPublisher::new(&valkey_url, "lifeos:events")),
        notifier: Arc::new(HubApprovalNotifier::new(Arc::clone(&hub))),
        habits: Arc::new(PgHabitVerifier::new(pool.clone())),
        oauth: Arc::new(HttpOAuth21Client),
        config: McpHubConfig::default(),
    }));
    spawn_mac_manifest_listener(hub.as_ref(), Arc::clone(&service));
    let app = router(
        AppState::default()
            .with_auth(auth)
            .with_hub(Arc::clone(&hub))
            .with_mcp_hub(Arc::clone(&service)),
    );
    Harness {
        app,
        service,
        pool,
        valkey_url,
        _pg: pg,
        _valkey: valkey,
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

async fn register(app: &Router, pool: &PgPool, email: &str) -> (String, String) {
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
    let user_id: Uuid = sqlx::query_scalar("SELECT id FROM users WHERE email = $1")
        .bind(email)
        .fetch_one(pool)
        .await
        .unwrap();
    (
        body["access_token"].as_str().unwrap().to_owned(),
        user_id.to_string(),
    )
}

fn authorized(method: Method, uri: &str, token: &str, body: Option<Value>) -> Request<Body> {
    let builder = Request::builder()
        .method(method)
        .uri(uri)
        .header(header::AUTHORIZATION, format!("Bearer {token}"));
    match body {
        Some(body) => builder
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(body.to_string()))
            .unwrap(),
        None => builder.body(Body::empty()).unwrap(),
    }
}

async fn seed_goal(pool: &PgPool, user_id: &str, title: &str) -> Uuid {
    let user = Uuid::parse_str(user_id).unwrap();
    let pillar: Uuid = sqlx::query_scalar(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1, 'knowledge') \
         ON CONFLICT (user_id, pillar_key) DO UPDATE SET pillar_key = EXCLUDED.pillar_key \
         RETURNING id",
    )
    .bind(user)
    .fetch_one(pool)
    .await
    .unwrap();
    sqlx::query_scalar(
        "INSERT INTO goals (user_id, pillar_id, hierarchy_level, title, metric_target, metric_current) \
         VALUES ($1, $2, 1, $3, 1000, 0) RETURNING id",
    )
    .bind(user)
    .bind(pillar)
    .bind(title)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn register_chess_server(app: &Router, token: &str, endpoint: &str) -> Value {
    let (status, _, server) = send(
        app,
        authorized(
            Method::POST,
            "/api/v1/mcp/servers",
            token,
            Some(json!({
                "name": "chess",
                "transport": "streamable_http",
                "endpoint_or_cmd": endpoint,
                "trusted_local": true
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "register server: {server}");
    server
}

// ---------- T10: AC 1 end-to-end ----------

#[tokio::test]
async fn scheduled_poll_updates_goal_metric_current_and_records_snapshot_for_mock_chess_server() {
    let h = fixture().await;
    let mock = start_mock_chess_server().await;
    let (token, user_id) = register(&h.app, &h.pool, "chess-goal@example.com").await;
    let goal_id = seed_goal(&h.pool, &user_id, "Reach 1000 Rapid Rating").await;
    let server = register_chess_server(&h.app, &token, &mock.url).await;
    let server_id = server["id"].as_str().unwrap();

    // Discover: tools indexed with embeddings + read-only hints.
    let (status, _, discovered) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/discover"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "discover: {discovered}");
    assert_eq!(discovered["indexed_tools"], 2);
    let embedded: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM mcp_tools_cache WHERE user_id = $1::uuid AND embedding IS NOT NULL \
         AND vector_dims(embedding) = 1024",
    )
    .bind(&user_id)
    .fetch_one(&h.pool)
    .await
    .unwrap();
    assert_eq!(embedded, 2);
    let (status, _, tools) = send(
        &h.app,
        authorized(
            Method::GET,
            &format!("/api/v1/mcp/servers/{server_id}/tools"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{tools}");
    let tools = tools.as_array().unwrap();
    assert_eq!(tools.len(), 2);
    let log_game = tools
        .iter()
        .find(|tool| tool["name"] == "log_game")
        .unwrap();
    assert_eq!(log_game["read_only_hint"], false);
    let stats = tools
        .iter()
        .find(|tool| tool["name"] == "get_chess_stats")
        .unwrap();
    assert_eq!(stats["read_only_hint"], true);

    // Bind the goal to the mock Chess.com metric tool via JSONPath.
    let (status, _, binding) = send(
        &h.app,
        authorized(
            Method::POST,
            "/api/v1/mcp/goal-bindings",
            &token,
            Some(json!({
                "goal_id": goal_id,
                "server_id": server_id,
                "metric_tool": "get_chess_stats",
                "jsonpath_expr": "$.rapid.rating",
                "poll_interval_min": 60
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "binding: {binding}");
    assert_eq!(binding["goal_title"], "Reach 1000 Rapid Rating");

    // Scheduled poll tick runs the due binding.
    let polled = h.service.poll_due_bindings().await.unwrap();
    assert_eq!(polled, 1, "one due binding polled");

    // AC 1: goals.metric_current updated accurately and the trajectory point recorded.
    let (current, source): (Option<rust_decimal::Decimal>, String) = sqlx::query_as(
        "SELECT metric_current, metric_source_type FROM goals WHERE id = $1 AND user_id = $2::uuid",
    )
    .bind(goal_id)
    .bind(&user_id)
    .fetch_one(&h.pool)
    .await
    .unwrap();
    assert_eq!(current, Some(rust_decimal::Decimal::new(485, 0)));
    assert_eq!(source, "mcp_tool");
    let snapshots: Vec<(rust_decimal::Decimal,)> = sqlx::query_as(
        "SELECT metric_value FROM mcp_metric_snapshots WHERE user_id = $1::uuid AND binding_id = $2::uuid \
         ORDER BY recorded_at ASC",
    )
    .bind(&user_id)
    .bind(binding["id"].as_str().unwrap())
    .fetch_all(&h.pool)
    .await
    .unwrap();
    assert_eq!(snapshots.len(), 1);
    assert_eq!(snapshots[0].0, rust_decimal::Decimal::new(485, 0));

    // mcp.metric_updated landed on the Valkey Streams event bus.
    let mut connection = redis::Client::open(h.valkey_url.as_str())
        .unwrap()
        .get_multiplexed_async_connection()
        .await
        .unwrap();
    let mut entries: Vec<(String, Vec<String>)> = Vec::new();
    for _ in 0..40 {
        entries = redis::cmd("XRANGE")
            .arg("lifeos:events")
            .arg("-")
            .arg("+")
            .query_async(&mut connection)
            .await
            .unwrap();
        if !entries.is_empty() {
            break;
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    assert_eq!(entries.len(), 1, "one mcp.metric_updated event published");
    let flat = entries[0].1.join(" ");
    assert!(flat.contains("mcp_metric_updated"), "event payload: {flat}");
    assert!(
        flat.contains("Reach 1000 Rapid Rating"),
        "event payload: {flat}"
    );

    // A second due poll appends another trajectory point (trajectory, not overwrite).
    sqlx::query(
        "UPDATE mcp_metric_snapshots SET recorded_at = recorded_at - interval '2 hours' WHERE user_id = $1::uuid",
    )
    .bind(&user_id)
    .execute(&h.pool)
    .await
    .unwrap();
    assert_eq!(h.service.poll_due_bindings().await.unwrap(), 1);
    let count: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM mcp_metric_snapshots WHERE user_id = $1::uuid")
            .bind(&user_id)
            .fetch_one(&h.pool)
            .await
            .unwrap();
    assert_eq!(count, 2);

    mock.shutdown.cancel();
}

// ---------- T17: AC 2 over HTTP + WS approval card ----------

async fn serve_ws_app(app: &Router) -> std::net::SocketAddr {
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

async fn connect_ws(
    addr: std::net::SocketAddr,
    token: &str,
) -> tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>> {
    let mut request = format!("ws://{addr}/api/v1/ws")
        .into_client_request()
        .unwrap();
    request
        .headers_mut()
        .insert("authorization", format!("Bearer {token}").parse().unwrap());
    let (stream, _) = tokio_tungstenite::connect_async(request).await.unwrap();
    stream
}

#[tokio::test]
async fn invoke_endpoint_returns_202_approval_halt_and_confirm_executes_over_http() {
    let h = fixture().await;
    let mock = start_mock_chess_server().await;
    let (token, _user_id) = register(&h.app, &h.pool, "approval@example.com").await;
    let server = register_chess_server(&h.app, &token, &mock.url).await;
    let server_id = server["id"].as_str().unwrap().to_owned();
    let (status, _, _) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/discover"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK);

    let addr = serve_ws_app(&h.app).await;
    let mut socket = connect_ws(addr, &token).await;

    // AC 2: write tool requested → execution halts, 202 + Level 1 Approval Card.
    let (status, _, halted) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/invoke"),
            &token,
            Some(json!({"tool": "log_game", "arguments": {"result": "win"}})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::ACCEPTED, "invoke write tool: {halted}");
    assert_eq!(halted["status"], "approval_required");
    let approval_id = halted["approval_id"].as_str().unwrap().to_owned();
    assert_eq!(halted["card"]["kind"], "mcp_approval");
    assert_eq!(halted["card"]["server"], "chess");
    assert_eq!(halted["card"]["tool"], "log_game");
    assert_eq!(halted["card"]["arguments"], json!({"result": "win"}));
    assert_eq!(halted["card"]["read_only"], false);
    // Execution halted: the MCP server was never called.
    assert_eq!(
        mock.calls.load(Ordering::SeqCst),
        0,
        "write tool must not execute before approval"
    );

    // The Level 1 card was pushed to the user's live socket.
    let envelope = tokio::time::timeout(Duration::from_secs(3), socket.next())
        .await
        .unwrap()
        .unwrap()
        .unwrap();
    let Message::Text(text) = envelope else {
        panic!("expected a text envelope");
    };
    let pushed: Value = serde_json::from_str(text.as_str()).unwrap();
    assert_eq!(pushed["type"], "proposal.new");
    assert_eq!(pushed["payload"]["kind"], "mcp_approval");
    assert_eq!(pushed["payload"]["approval_id"], approval_id.as_str());
    assert_eq!(pushed["payload"]["tool"], "log_game");

    // Pending approval is listed until confirmed.
    let (status, _, pending) = send(
        &h.app,
        authorized(Method::GET, "/api/v1/mcp/approvals", &token, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(pending.as_array().unwrap().len(), 1);
    assert_eq!(pending[0]["status"], "pending");

    // Confirm executes the tool exactly once.
    let (status, _, executed) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/approvals/{approval_id}/confirm"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "confirm: {executed}");
    assert_eq!(executed["status"], "executed");
    assert_eq!(executed["result"]["logged"], true);
    assert_eq!(mock.calls.load(Ordering::SeqCst), 1);
    // Second confirm is a 409 conflict (already decided).
    let (status, headers, conflict) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/approvals/{approval_id}/confirm"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "{conflict}");
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(conflict["code"], "mcp_approval_not_pending");

    // Deny never executes.
    let (status, _, halted) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/invoke"),
            &token,
            Some(json!({"tool": "log_game", "arguments": {"result": "loss"}})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::ACCEPTED);
    let denied_id = halted["approval_id"].as_str().unwrap();
    let (status, _, _) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/approvals/{denied_id}/deny"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _, _) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/approvals/{denied_id}/confirm"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    assert_eq!(
        mock.calls.load(Ordering::SeqCst),
        1,
        "denied tool never executes"
    );

    // Read-only tools execute immediately without a card.
    let (status, _, executed) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/invoke"),
            &token,
            Some(json!({"tool": "get_chess_stats", "arguments": {}})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "{executed}");
    assert_eq!(executed["result"]["rapid"]["rating"], 485);
    assert_eq!(mock.calls.load(Ordering::SeqCst), 2);

    // Expired approvals never execute either.
    let (status, _, halted) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/invoke"),
            &token,
            Some(json!({"tool": "log_game", "arguments": {"result": "draw"}})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::ACCEPTED);
    let expired_id = halted["approval_id"].as_str().unwrap();
    sqlx::query("UPDATE mcp_tool_approvals SET expires_at = $2 WHERE id = $1::uuid")
        .bind(expired_id)
        .bind(Utc::now() - ChronoDuration::hours(1))
        .execute(&h.pool)
        .await
        .unwrap();
    let (status, _, expired) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/approvals/{expired_id}/confirm"),
            &token,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "{expired}");
    assert_eq!(
        mock.calls.load(Ordering::SeqCst),
        2,
        "expired approval never executes"
    );

    mock.shutdown.cancel();
}

// ---------- T11: Mac stdio tunnel roundtrip over WebSocket ----------

#[tokio::test]
async fn mac_stdio_tool_call_roundtrips_over_websocket_tunnel_with_announce_indexing() {
    let h = fixture().await;
    let (token, _user_id) = register(&h.app, &h.pool, "mac-bridge@example.com").await;
    let addr = serve_ws_app(&h.app).await;
    let mut companion = connect_ws(addr, &token).await;

    // Companion announces its local Stockfish analyzer MCP server on connect.
    let announce = json!({
        "type": "mcp.stdio_response",
        "payload": {
            "action": "announce",
            "servers": [{
                "name": "stockfish",
                "tools": [{
                    "name": "analyze",
                    "description": "Analyze the last chess game with Stockfish",
                    "input_schema": {"type": "object"},
                    "read_only_hint": true
                }]
            }]
        }
    });
    companion
        .send(Message::Text(announce.to_string().into()))
        .await
        .unwrap();

    // Wait until the backend indexed the announced manifest.
    let mut server_id = None;
    for _ in 0..40 {
        let (status, _, servers) = send(
            &h.app,
            authorized(Method::GET, "/api/v1/mcp/servers", &token, None),
        )
        .await;
        assert_eq!(status, StatusCode::OK);
        if let Some(server) = servers
            .as_array()
            .unwrap()
            .iter()
            .find(|server| server["name"] == "stockfish")
        {
            server_id = Some(server["id"].as_str().unwrap().to_owned());
            break;
        }
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    let server_id = server_id.expect("companion announce indexed the mac_stdio server");
    // The server row is committed before the announce listener finishes
    // embedding and indexing its tools; wait until the cache contains the tool.
    let mut tools = None;
    for _ in 0..40 {
        let (status, _, body) = send(
            &h.app,
            authorized(
                Method::GET,
                &format!("/api/v1/mcp/servers/{server_id}/tools"),
                &token,
                None,
            ),
        )
        .await;
        assert_eq!(status, StatusCode::OK);
        if body
            .as_array()
            .is_some_and(|list| list.iter().any(|tool| tool["name"] == "analyze"))
        {
            tools = Some(body);
            break;
        }
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    let tools = tools.expect("companion announce indexed the mac_stdio tool");
    assert_eq!(tools[0]["name"], "analyze");

    // Fake companion answers mcp.stdio_request envelopes with responses.
    let companion_task = tokio::spawn(async move {
        loop {
            let next = tokio::time::timeout(Duration::from_secs(10), companion.next()).await;
            let Ok(Some(Ok(Message::Text(text)))) = next else {
                break;
            };
            let envelope: Value = serde_json::from_str(text.as_str()).unwrap();
            if envelope["type"] == "mcp.stdio_request" {
                assert_eq!(envelope["payload"]["server"], "stockfish");
                assert_eq!(envelope["payload"]["tool"], "analyze");
                let response = json!({
                    "type": "mcp.stdio_response",
                    "payload": {
                        "request_id": envelope["payload"]["request_id"],
                        "server": "stockfish",
                        "ok": true,
                        "result": {"score": 0.42}
                    }
                });
                companion
                    .send(Message::Text(response.to_string().into()))
                    .await
                    .unwrap();
            }
        }
    });

    let (status, _, invoked) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/invoke"),
            &token,
            Some(json!({"tool": "analyze", "arguments": {"game_id": "g-1"}})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "mac stdio invoke: {invoked}");
    assert_eq!(invoked["status"], "executed");
    assert_eq!(invoked["result"]["score"], 0.42);
    companion_task.abort();
}

// ---------- T12: Mac offline fallback ----------

#[tokio::test]
async fn mac_stdio_metric_poll_falls_back_to_last_cached_snapshot_when_companion_is_offline() {
    let h = fixture().await;
    let (token, user_id) = register(&h.app, &h.pool, "mac-offline@example.com").await;
    let goal_id = seed_goal(&h.pool, &user_id, "Reach 1000 Rapid Rating").await;
    let (status, _, server) = send(
        &h.app,
        authorized(
            Method::POST,
            "/api/v1/mcp/servers",
            &token,
            Some(json!({"name": "stockfish", "transport": "mac_stdio", "trusted_local": true})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "mac server: {server}");
    let server_id = server["id"].as_str().unwrap().to_owned();
    // Seed a cached tool + a previous snapshot (the "last cached" value).
    sqlx::query(
        "INSERT INTO mcp_tools_cache (user_id, server_id, tool_name, description, input_schema, read_only_hint) \
         VALUES ($1::uuid, $2::uuid, 'analyze', 'Stockfish analysis', '{}'::jsonb, TRUE)",
    )
    .bind(&user_id)
    .bind(&server_id)
    .execute(&h.pool)
    .await
    .unwrap();
    let (status, _, binding) = send(
        &h.app,
        authorized(
            Method::POST,
            "/api/v1/mcp/goal-bindings",
            &token,
            Some(json!({
                "goal_id": goal_id,
                "server_id": server_id,
                "metric_tool": "analyze",
                "jsonpath_expr": "$.score",
                "poll_interval_min": 60
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "binding: {binding}");
    sqlx::query(
        "INSERT INTO mcp_metric_snapshots (user_id, binding_id, recorded_at, metric_value) \
         VALUES ($1::uuid, $2::uuid, NOW() - interval '2 hours', 0.5)",
    )
    .bind(&user_id)
    .bind(binding["id"].as_str().unwrap())
    .execute(&h.pool)
    .await
    .unwrap();
    sqlx::query("UPDATE goals SET metric_current = 0.5 WHERE id = $1")
        .bind(goal_id)
        .execute(&h.pool)
        .await
        .unwrap();

    // Companion offline: poll degrades gracefully — no new snapshot, metric unchanged.
    let polled = h.service.poll_due_bindings().await.unwrap();
    assert_eq!(polled, 0);
    let (current, count): (Option<rust_decimal::Decimal>, i64) = sqlx::query_as(
        "SELECT g.metric_current, \
                (SELECT COUNT(*) FROM mcp_metric_snapshots s WHERE s.user_id = g.user_id AND s.binding_id = $2::uuid) \
         FROM goals g WHERE g.id = $1",
    )
    .bind(goal_id)
    .bind(binding["id"].as_str().unwrap())
    .fetch_one(&h.pool)
    .await
    .unwrap();
    assert_eq!(current, Some(rust_decimal::Decimal::new(5, 1)));
    assert_eq!(count, 1);

    // Direct invoke while offline → 409 RFC 7807 mcp_mac_offline.
    let (status, headers, problem) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/invoke"),
            &token,
            Some(json!({"tool": "analyze", "arguments": {}})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "{problem}");
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(problem["code"], "mcp_mac_offline");
}

// ---------- T13: auth, tenancy, RFC 7807 edges ----------

#[tokio::test]
async fn mcp_endpoints_require_auth_enforce_tenancy_and_map_errors_to_rfc7807() {
    let h = fixture().await;
    let (token_a, _user_a) = register(&h.app, &h.pool, "mcp-owner-a@example.com").await;
    let (token_b, _user_b) = register(&h.app, &h.pool, "mcp-owner-b@example.com").await;

    // 401 without a bearer token (RFC 7807).
    let (status, headers, problem) = send(
        &h.app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/mcp/servers")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED, "{problem}");
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );

    // SSRF guard rejects a literal loopback endpoint without trusted_local.
    let (status, headers, problem) = send(
        &h.app,
        authorized(
            Method::POST,
            "/api/v1/mcp/servers",
            &token_a,
            Some(json!({
                "name": "internal",
                "transport": "streamable_http",
                "endpoint_or_cmd": "http://127.0.0.1:9999/mcp"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{problem}");
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(problem["code"], "mcp_ssrf_blocked");
    assert_eq!(problem["status"], 400);
    for field in ["type", "title", "status", "detail", "instance", "code"] {
        assert!(!problem[field].is_null(), "missing {field}: {problem}");
    }

    // Invalid transport + reserved connector prefix are 400s.
    for body in [
        json!({"name": "x", "transport": "carrier_pigeon"}),
        json!({"name": "clickup:evil", "transport": "streamable_http", "endpoint_or_cmd": "https://mcp.example/mcp"}),
    ] {
        let (status, _, problem) = send(
            &h.app,
            authorized(Method::POST, "/api/v1/mcp/servers", &token_a, Some(body)),
        )
        .await;
        assert_eq!(status, StatusCode::BAD_REQUEST, "{problem}");
        assert_eq!(problem["code"], "mcp_invalid_request");
    }

    // Owner A registers a server; Owner B cannot see, use or delete it.
    let (status, _, server_a) = send(
        &h.app,
        authorized(
            Method::POST,
            "/api/v1/mcp/servers",
            &token_a,
            Some(json!({
                "name": "chess",
                "transport": "streamable_http",
                "endpoint_or_cmd": "https://mcp.chess.example/mcp"
            })),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    let server_id = server_a["id"].as_str().unwrap();
    let (status, _, list_b) = send(
        &h.app,
        authorized(Method::GET, "/api/v1/mcp/servers", &token_b, None),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(
        list_b.as_array().unwrap().is_empty(),
        "tenancy leak: {list_b}"
    );
    for (method, uri) in [
        (Method::DELETE, format!("/api/v1/mcp/servers/{server_id}")),
        (
            Method::POST,
            format!("/api/v1/mcp/servers/{server_id}/discover"),
        ),
        (
            Method::GET,
            format!("/api/v1/mcp/servers/{server_id}/tools"),
        ),
    ] {
        let (status, headers, problem) =
            send(&h.app, authorized(method, &uri, &token_b, None)).await;
        assert_eq!(status, StatusCode::NOT_FOUND, "cross-user: {problem}");
        assert_eq!(
            headers["content-type"].to_str().unwrap(),
            "application/problem+json"
        );
        assert_eq!(problem["code"], "mcp_server_not_found");
    }

    // Unknown tool / approval errors map to 404 RFC 7807.
    let (status, _, problem) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/servers/{server_id}/invoke"),
            &token_a,
            Some(json!({"tool": "missing_tool", "arguments": {}})),
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{problem}");
    assert_eq!(problem["code"], "mcp_tool_not_found");
    let (status, _, problem) = send(
        &h.app,
        authorized(
            Method::POST,
            &format!("/api/v1/mcp/approvals/{}/confirm", Uuid::new_v4()),
            &token_a,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND, "{problem}");
    assert_eq!(problem["code"], "mcp_approval_not_found");

    // Malformed path UUIDs reject with RFC 7807 (not axum plain text).
    let (status, headers, problem) = send(
        &h.app,
        authorized(
            Method::POST,
            "/api/v1/mcp/approvals/not-a-uuid/confirm",
            &token_a,
            None,
        ),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "{problem}");
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(problem["code"], "invalid_request");

    // RFC 7807 envelope when the instance has no auth services wired: every
    // protected MCP route answers with a typed problem, never a bare body.
    let bare = router(AppState::default());
    let (status, headers, problem) = send(
        &bare,
        authorized(Method::GET, "/api/v1/mcp/servers", &token_a, None),
    )
    .await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE, "{problem}");
    assert_eq!(
        headers["content-type"].to_str().unwrap(),
        "application/problem+json"
    );
    assert_eq!(problem["code"], "auth_unavailable");

    // OpenAPI document carries the MCP paths.
    let (status, _, doc) = send(
        &h.app,
        Request::builder()
            .method(Method::GET)
            .uri("/api/v1/openapi.json")
            .body(Body::empty())
            .unwrap(),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let paths = doc["paths"].as_object().unwrap();
    for path in [
        "/api/v1/mcp/servers",
        "/api/v1/mcp/servers/{id}/invoke",
        "/api/v1/mcp/goal-bindings",
        "/api/v1/mcp/approvals/{id}/confirm",
    ] {
        assert!(paths.contains_key(path), "missing OpenAPI path {path}");
    }
    let schemas = doc["components"]["schemas"].as_object().unwrap();
    for schema in ["McpServerDto", "InvokeToolResponse", "McpApprovalDto"] {
        assert!(
            schemas.contains_key(schema),
            "missing OpenAPI schema {schema}"
        );
    }
}
