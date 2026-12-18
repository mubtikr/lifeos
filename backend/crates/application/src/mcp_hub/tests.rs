#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{DateTime, Duration, NaiveDate, Utc};
use lifeos_domain::mcp_hub::{ApprovalStatus, McpHubError, PendingApproval};
use rust_decimal::Decimal;
use serde_json::{json, Value};
use uuid::Uuid;

use super::ports::*;
use super::router::McpGoalScopedToolRouter;
use super::service::{InvokeOutcome, McpHubConfig, McpHubPorts, McpHubService};
use crate::ai_orchestrator::ports::ToolRegistry;

#[derive(Default)]
struct InMemoryServers {
    servers: Mutex<Vec<ServerRef>>,
}

#[async_trait]
impl McpServerStore for InMemoryServers {
    async fn insert(&self, user_id: Uuid, server: NewServer) -> Result<ServerRef, McpHubError> {
        let mut servers = self.servers.lock().unwrap();
        let existing = servers
            .iter()
            .find(|item| item.user_id == user_id && item.name == server.name)
            .cloned();
        if let Some(existing) = existing {
            return Ok(existing);
        }
        let created = ServerRef {
            id: Uuid::new_v4(),
            user_id,
            name: server.name,
            transport: server.transport,
            endpoint_or_cmd: server.endpoint_or_cmd,
            subscriptions_enabled: server.subscriptions_enabled,
            trusted_local: server.trusted_local,
            auth_config: server.auth_config,
        };
        servers.push(created.clone());
        Ok(created)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<ServerRef>, McpHubError> {
        Ok(self
            .servers
            .lock()
            .unwrap()
            .iter()
            .filter(|server| server.user_id == user_id)
            .cloned()
            .collect())
    }

    async fn get(&self, user_id: Uuid, server_id: Uuid) -> Result<Option<ServerRef>, McpHubError> {
        Ok(self
            .servers
            .lock()
            .unwrap()
            .iter()
            .find(|server| server.user_id == user_id && server.id == server_id)
            .cloned())
    }

    async fn find_by_name(
        &self,
        user_id: Uuid,
        name: &str,
    ) -> Result<Option<ServerRef>, McpHubError> {
        Ok(self
            .servers
            .lock()
            .unwrap()
            .iter()
            .find(|server| server.user_id == user_id && server.name == name)
            .cloned())
    }

    async fn delete(&self, user_id: Uuid, server_id: Uuid) -> Result<bool, McpHubError> {
        let mut servers = self.servers.lock().unwrap();
        let before = servers.len();
        servers.retain(|server| !(server.user_id == user_id && server.id == server_id));
        Ok(servers.len() != before)
    }

    async fn set_subscriptions(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        enabled: bool,
    ) -> Result<Option<ServerRef>, McpHubError> {
        let mut servers = self.servers.lock().unwrap();
        let Some(server) = servers
            .iter_mut()
            .find(|server| server.user_id == user_id && server.id == server_id)
        else {
            return Ok(None);
        };
        server.subscriptions_enabled = enabled;
        Ok(Some(server.clone()))
    }

    async fn list_subscription_servers(&self) -> Result<Vec<ServerRef>, McpHubError> {
        Ok(self
            .servers
            .lock()
            .unwrap()
            .iter()
            .filter(|server| server.subscriptions_enabled)
            .cloned()
            .collect())
    }
}

#[derive(Default)]
struct InMemoryCredentials {
    values: Mutex<HashMap<(Uuid, Uuid), McpAuthMaterial>>,
}

#[async_trait]
impl McpCredentialVault for InMemoryCredentials {
    async fn store(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        material: &McpAuthMaterial,
    ) -> Result<(), McpHubError> {
        self.values
            .lock()
            .unwrap()
            .insert((user_id, server_id), material.clone());
        Ok(())
    }

    async fn load(
        &self,
        user_id: Uuid,
        server_id: Uuid,
    ) -> Result<Option<McpAuthMaterial>, McpHubError> {
        Ok(self
            .values
            .lock()
            .unwrap()
            .get(&(user_id, server_id))
            .cloned())
    }

    async fn delete(&self, user_id: Uuid, server_id: Uuid) -> Result<(), McpHubError> {
        self.values.lock().unwrap().remove(&(user_id, server_id));
        Ok(())
    }
}

#[derive(Default)]
struct SpyTransport {
    calls: Mutex<Vec<(String, Value)>>,
    result: Mutex<Value>,
}

#[async_trait]
impl McpTransport for SpyTransport {
    async fn list_tools(
        &self,
        _server: &ServerRef,
        _auth: Option<&McpAuthMaterial>,
    ) -> Result<Vec<McpToolSpec>, McpHubError> {
        Ok(vec![
            McpToolSpec {
                name: "get_chess_stats".to_owned(),
                description: "Read rapid/blitz rating".to_owned(),
                input_schema: json!({"type": "object"}),
                read_only_hint: true,
            },
            McpToolSpec {
                name: "log_game".to_owned(),
                description: "Log a played game".to_owned(),
                input_schema: json!({"type": "object"}),
                read_only_hint: false,
            },
        ])
    }

    async fn call_tool(
        &self,
        _server: &ServerRef,
        _auth: Option<&McpAuthMaterial>,
        tool: &str,
        arguments: &Value,
    ) -> Result<Value, McpHubError> {
        self.calls
            .lock()
            .unwrap()
            .push((tool.to_owned(), arguments.clone()));
        Ok(self.result.lock().unwrap().clone())
    }
}

struct StubEmbedder;

#[async_trait]
impl ToolEmbedder for StubEmbedder {
    async fn embed(&self, _text: &str) -> Result<Vec<f32>, McpHubError> {
        Ok(vec![0.5; 1024])
    }
}

#[derive(Default)]
struct InMemoryTools {
    tools: Mutex<Vec<CachedTool>>,
    bound: Mutex<Vec<CachedTool>>,
    semantic: Mutex<Vec<CachedTool>>,
    last_query: Mutex<Option<String>>,
}

#[async_trait]
impl ToolIndexStore for InMemoryTools {
    async fn replace_tools(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tools: &[IndexedTool],
    ) -> Result<(), McpHubError> {
        let mut store = self.tools.lock().unwrap();
        store.retain(|tool| tool.server_id != server_id);
        let _ = user_id;
        for indexed in tools {
            store.push(CachedTool {
                id: Uuid::new_v4(),
                server_id,
                server_name: "spy".to_owned(),
                tool_name: indexed.spec.name.clone(),
                description: indexed.spec.description.clone(),
                input_schema: indexed.spec.input_schema.clone(),
                read_only_hint: indexed.spec.read_only_hint,
            });
        }
        Ok(())
    }

    async fn list(&self, _user_id: Uuid, server_id: Uuid) -> Result<Vec<CachedTool>, McpHubError> {
        Ok(self
            .tools
            .lock()
            .unwrap()
            .iter()
            .filter(|tool| tool.server_id == server_id)
            .cloned()
            .collect())
    }

    async fn find(
        &self,
        _user_id: Uuid,
        server_id: Uuid,
        tool_name: &str,
    ) -> Result<Option<CachedTool>, McpHubError> {
        Ok(self
            .tools
            .lock()
            .unwrap()
            .iter()
            .find(|tool| tool.server_id == server_id && tool.tool_name == tool_name)
            .cloned())
    }

    async fn bound_tools(
        &self,
        _user_id: Uuid,
        _goal_pillar: Option<&str>,
    ) -> Result<Vec<CachedTool>, McpHubError> {
        Ok(self.bound.lock().unwrap().clone())
    }

    async fn top_k_semantic(
        &self,
        _user_id: Uuid,
        _query_embedding: &[f32],
        limit: i64,
    ) -> Result<Vec<CachedTool>, McpHubError> {
        let Ok(limit) = usize::try_from(limit) else {
            return Ok(Vec::new());
        };
        let semantic = self.semantic.lock().unwrap();
        Ok(semantic.iter().take(limit).cloned().collect())
    }
}

impl InMemoryTools {
    fn cached(name: &str, read_only_hint: bool) -> CachedTool {
        CachedTool {
            id: Uuid::new_v4(),
            server_id: Uuid::nil(),
            server_name: "chess".to_owned(),
            tool_name: name.to_owned(),
            description: format!("{name} description"),
            input_schema: json!({"type": "object"}),
            read_only_hint,
        }
    }
}

#[derive(Default)]
struct InMemoryBindings {
    bindings: Mutex<Vec<GoalBinding>>,
    due: Mutex<Vec<GoalBinding>>,
}

#[async_trait]
impl GoalBindingStore for InMemoryBindings {
    async fn insert(&self, user_id: Uuid, binding: NewBinding) -> Result<GoalBinding, McpHubError> {
        let created = GoalBinding {
            id: Uuid::new_v4(),
            user_id,
            goal_id: binding.goal_id,
            goal_title: "Reach 1000 Rapid Rating".to_owned(),
            server_id: binding.server_id,
            metric_tool: binding.metric_tool,
            jsonpath_expr: binding.jsonpath_expr,
            analysis_tools: binding.analysis_tools,
            poll_interval_min: binding.poll_interval_min,
            habit_id: binding.habit_id,
        };
        self.bindings.lock().unwrap().push(created.clone());
        Ok(created)
    }

    async fn delete(&self, user_id: Uuid, binding_id: Uuid) -> Result<bool, McpHubError> {
        let mut bindings = self.bindings.lock().unwrap();
        let before = bindings.len();
        bindings.retain(|item| !(item.user_id == user_id && item.id == binding_id));
        Ok(bindings.len() != before)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<GoalBinding>, McpHubError> {
        Ok(self
            .bindings
            .lock()
            .unwrap()
            .iter()
            .filter(|item| item.user_id == user_id)
            .cloned()
            .collect())
    }

    async fn get(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
    ) -> Result<Option<GoalBinding>, McpHubError> {
        Ok(self
            .bindings
            .lock()
            .unwrap()
            .iter()
            .find(|item| item.user_id == user_id && item.id == binding_id)
            .cloned())
    }

    async fn due_bindings(&self, _now: DateTime<Utc>) -> Result<Vec<GoalBinding>, McpHubError> {
        Ok(self.due.lock().unwrap().clone())
    }
}

#[derive(Default)]
struct InMemoryMetrics {
    snapshots: Mutex<Vec<(Uuid, Uuid, Uuid, DateTime<Utc>, Decimal)>>,
    current: Mutex<Option<Decimal>>,
    target: Mutex<Option<Decimal>>,
}

#[async_trait]
impl MetricStore for InMemoryMetrics {
    async fn record_metric(
        &self,
        user_id: Uuid,
        goal_id: Uuid,
        binding_id: Uuid,
        recorded_at: DateTime<Utc>,
        value: Decimal,
    ) -> Result<Option<Decimal>, McpHubError> {
        self.snapshots
            .lock()
            .unwrap()
            .push((user_id, goal_id, binding_id, recorded_at, value));
        let mut current = self.current.lock().unwrap();
        let previous = *current;
        *current = Some(value);
        Ok(previous)
    }

    async fn list_snapshots(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
        limit: i64,
    ) -> Result<Vec<MetricSnapshotRecord>, McpHubError> {
        let snapshots = self.snapshots.lock().unwrap();
        let mut rows: Vec<MetricSnapshotRecord> = snapshots
            .iter()
            .filter(|(row_user, _, row_binding, _, _)| {
                *row_user == user_id && *row_binding == binding_id
            })
            .map(|(_, _, _, recorded_at, value)| MetricSnapshotRecord {
                recorded_at: *recorded_at,
                value: *value,
            })
            .collect();
        let limit = usize::try_from(limit).unwrap_or(usize::MAX);
        if rows.len() > limit {
            rows = rows.split_off(rows.len() - limit);
        }
        Ok(rows)
    }

    async fn goal_metrics(
        &self,
        _user_id: Uuid,
        _goal_id: Uuid,
    ) -> Result<Option<GoalMetricState>, McpHubError> {
        Ok(Some(GoalMetricState {
            metric_current: *self.current.lock().unwrap(),
            metric_target: *self.target.lock().unwrap(),
        }))
    }
}

#[derive(Default)]
struct InMemoryApprovals {
    rows: Mutex<Vec<ApprovalRecord>>,
}

#[async_trait]
impl ApprovalStore for InMemoryApprovals {
    async fn create(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tool_name: &str,
        arguments: &Value,
        expires_at: DateTime<Utc>,
    ) -> Result<ApprovalRecord, McpHubError> {
        let row = ApprovalRecord {
            id: Uuid::new_v4(),
            user_id,
            server_id,
            server_name: "chess".to_owned(),
            tool_name: tool_name.to_owned(),
            arguments: arguments.clone(),
            status: ApprovalStatus::Pending,
            expires_at,
        };
        self.rows.lock().unwrap().push(row.clone());
        Ok(row)
    }

    async fn get(
        &self,
        user_id: Uuid,
        approval_id: Uuid,
    ) -> Result<Option<ApprovalRecord>, McpHubError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .find(|row| row.user_id == user_id && row.id == approval_id)
            .cloned())
    }

    async fn decide(
        &self,
        user_id: Uuid,
        approval_id: Uuid,
        status: ApprovalStatus,
    ) -> Result<Option<ApprovalRecord>, McpHubError> {
        let mut rows = self.rows.lock().unwrap();
        let Some(row) = rows.iter_mut().find(|row| {
            row.user_id == user_id && row.id == approval_id && row.status == ApprovalStatus::Pending
        }) else {
            return Ok(None);
        };
        row.status = status;
        Ok(Some(row.clone()))
    }

    async fn list_pending(&self, user_id: Uuid) -> Result<Vec<ApprovalRecord>, McpHubError> {
        Ok(self
            .rows
            .lock()
            .unwrap()
            .iter()
            .filter(|row| row.user_id == user_id && row.status == ApprovalStatus::Pending)
            .cloned()
            .collect())
    }
}

#[derive(Default)]
struct SpyEvents {
    published: Mutex<Vec<(Uuid, Uuid, Decimal)>>,
}

#[async_trait]
impl McpEventPublisher for SpyEvents {
    async fn metric_updated(
        &self,
        _user_id: Uuid,
        binding_id: Uuid,
        goal_id: Uuid,
        _goal_title: &str,
        value: Decimal,
    ) -> Result<(), McpHubError> {
        self.published
            .lock()
            .unwrap()
            .push((binding_id, goal_id, value));
        Ok(())
    }
}

#[derive(Default)]
struct SpyNotifier {
    cards: Mutex<Vec<PendingApproval>>,
}

#[async_trait]
impl ApprovalNotifier for SpyNotifier {
    async fn approval_requested(
        &self,
        _user_id: Uuid,
        approval: &PendingApproval,
    ) -> Result<(), McpHubError> {
        self.cards.lock().unwrap().push(approval.clone());
        Ok(())
    }
}

struct StubOAuth;

#[async_trait]
impl OAuth21Client for StubOAuth {
    fn generate_pkce(&self) -> Result<(String, String), McpHubError> {
        Ok(("verifier".to_owned(), "challenge".to_owned()))
    }

    fn authorize_url(
        &self,
        auth_config: &Value,
        redirect_uri: &str,
        state: &str,
        code_challenge: &str,
    ) -> Result<String, McpHubError> {
        Ok(format!(
            "{}?redirect_uri={redirect_uri}&state={state}&code_challenge={code_challenge}",
            auth_config
                .get("authorization_endpoint")
                .and_then(Value::as_str)
                .unwrap_or("https://auth.example/authorize")
        ))
    }

    async fn exchange_code(
        &self,
        _auth_config: &Value,
        code: &str,
        _code_verifier: &str,
        _redirect_uri: &str,
        _trusted_local: bool,
    ) -> Result<OAuthTokens, McpHubError> {
        Ok(OAuthTokens {
            access_token: format!("token-{code}"),
            refresh_token: Some("refresh".to_owned()),
            expires_at_unix: Some(1_900_000_000),
        })
    }
}

struct OfflineMac;

#[async_trait]
impl MacStdioTunnel for OfflineMac {
    async fn call_tool(
        &self,
        _user_id: Uuid,
        _server: &ServerRef,
        _tool: &str,
        _arguments: &Value,
        _timeout_secs: u64,
    ) -> Result<Value, McpHubError> {
        Err(McpHubError::MacOffline)
    }

    async fn list_tools(
        &self,
        _user_id: Uuid,
        _server: &ServerRef,
        _timeout_secs: u64,
    ) -> Result<Vec<McpToolSpec>, McpHubError> {
        Err(McpHubError::MacOffline)
    }
}

#[derive(Default)]
struct SpyHabits {
    verified: Mutex<Vec<(Uuid, NaiveDate, String)>>,
}

#[async_trait]
impl HabitVerifier for SpyHabits {
    async fn mark_done(
        &self,
        _user_id: Uuid,
        habit_id: Uuid,
        date: NaiveDate,
        client_event_id: &str,
    ) -> Result<bool, McpHubError> {
        self.verified
            .lock()
            .unwrap()
            .push((habit_id, date, client_event_id.to_owned()));
        Ok(true)
    }
}

struct Harness {
    service: McpHubService,
    servers: Arc<InMemoryServers>,
    transport: Arc<SpyTransport>,
    tools: Arc<InMemoryTools>,
    bindings: Arc<InMemoryBindings>,
    metrics: Arc<InMemoryMetrics>,
    approvals: Arc<InMemoryApprovals>,
    events: Arc<SpyEvents>,
    notifier: Arc<SpyNotifier>,
    habits: Arc<SpyHabits>,
}

fn harness() -> Harness {
    let servers = Arc::new(InMemoryServers::default());
    let transport = Arc::new(SpyTransport::default());
    *transport.result.lock().unwrap() = json!({"ok": true});
    let tools = Arc::new(InMemoryTools::default());
    let bindings = Arc::new(InMemoryBindings::default());
    let metrics = Arc::new(InMemoryMetrics::default());
    let approvals = Arc::new(InMemoryApprovals::default());
    let events = Arc::new(SpyEvents::default());
    let notifier = Arc::new(SpyNotifier::default());
    let habits = Arc::new(SpyHabits::default());
    let service = McpHubService::new(McpHubPorts {
        servers: servers.clone(),
        credentials: Arc::new(InMemoryCredentials::default()),
        http: transport.clone(),
        mac: Arc::new(OfflineMac),
        embedder: Arc::new(StubEmbedder),
        tools: tools.clone(),
        bindings: bindings.clone(),
        metrics: metrics.clone(),
        approvals: approvals.clone(),
        events: events.clone(),
        notifier: notifier.clone(),
        habits: habits.clone(),
        oauth: Arc::new(StubOAuth),
        config: McpHubConfig::default(),
    });
    Harness {
        service,
        servers,
        transport,
        tools,
        bindings,
        metrics,
        approvals,
        events,
        notifier,
        habits,
    }
}

async fn register_and_discover(harness: &Harness, user_id: Uuid) -> Uuid {
    let server = harness
        .service
        .register_server(
            user_id,
            super::service::RegisterServerCommand {
                name: "chess".to_owned(),
                transport: TransportKind::StreamableHttp,
                endpoint_or_cmd: Some("https://mcp.chess.example/mcp".to_owned()),
                auth_config: None,
                subscriptions_enabled: false,
                trusted_local: false,
                auth: None,
            },
        )
        .await
        .unwrap();
    let indexed = harness
        .service
        .discover_tools(user_id, server.id)
        .await
        .unwrap();
    assert_eq!(indexed, 2);
    // Test tools carry the server name for card assertions.
    let mut store = harness.tools.tools.lock().unwrap();
    for tool in store.iter_mut() {
        tool.server_name = "chess".to_owned();
    }
    server.id
}

#[tokio::test]
async fn write_tool_invocation_halts_before_transport_and_emits_level1_approval_card() {
    let harness = harness();
    let user_id = Uuid::new_v4();
    let server_id = register_and_discover(&harness, user_id).await;

    let outcome = harness
        .service
        .invoke_tool(user_id, server_id, "log_game", json!({"result": "win"}))
        .await
        .unwrap();
    let InvokeOutcome::ApprovalRequired { approval_id, card } = outcome else {
        panic!("write tool must halt with an approval card");
    };
    // AC 2: execution halted — the transport was never called.
    assert_eq!(harness.transport.calls.lock().unwrap().len(), 0);
    let cards = harness.notifier.cards.lock().unwrap();
    assert_eq!(cards.len(), 1);
    assert_eq!(cards[0].id, approval_id);
    assert_eq!(
        *card,
        lifeos_domain::ai_orchestrator::cards::CoachCard::McpApproval {
            server: "chess".to_owned(),
            tool: "log_game".to_owned(),
            arguments: json!({"result": "win"}),
            read_only: false,
            approval_id: Some(approval_id),
            expires: None,
            status: Some("pending".to_owned()),
        }
    );
    let pending = harness.service.pending_approvals(user_id).await.unwrap();
    assert_eq!(pending.len(), 1);
    assert_eq!(pending[0].status, ApprovalStatus::Pending);
}

#[tokio::test]
async fn confirmed_approval_executes_tool_once_and_denied_or_expired_approval_never_executes() {
    let harness = harness();
    let user_id = Uuid::new_v4();
    let server_id = register_and_discover(&harness, user_id).await;

    let InvokeOutcome::ApprovalRequired { approval_id, .. } = harness
        .service
        .invoke_tool(user_id, server_id, "log_game", json!({"result": "win"}))
        .await
        .unwrap()
    else {
        panic!("expected approval");
    };
    let result = harness
        .service
        .confirm_approval(user_id, approval_id)
        .await
        .unwrap();
    assert_eq!(result, json!({"ok": true}));
    assert_eq!(harness.transport.calls.lock().unwrap().len(), 1);
    let again = harness
        .service
        .confirm_approval(user_id, approval_id)
        .await
        .unwrap_err();
    assert!(matches!(again, McpHubError::ApprovalNotPending { .. }));
    assert_eq!(
        harness.transport.calls.lock().unwrap().len(),
        1,
        "confirmed executes exactly once"
    );

    let InvokeOutcome::ApprovalRequired {
        approval_id: denied_id,
        ..
    } = harness
        .service
        .invoke_tool(user_id, server_id, "log_game", json!({"result": "loss"}))
        .await
        .unwrap()
    else {
        panic!("expected approval");
    };
    harness
        .service
        .deny_approval(user_id, denied_id)
        .await
        .unwrap();
    let denied = harness
        .service
        .confirm_approval(user_id, denied_id)
        .await
        .unwrap_err();
    assert!(matches!(denied, McpHubError::ApprovalNotPending { .. }));
    assert_eq!(
        harness.transport.calls.lock().unwrap().len(),
        1,
        "denied never executes"
    );

    let InvokeOutcome::ApprovalRequired {
        approval_id: expired_id,
        ..
    } = harness
        .service
        .invoke_tool(user_id, server_id, "log_game", json!({"result": "draw"}))
        .await
        .unwrap()
    else {
        panic!("expected approval");
    };
    {
        let mut rows = harness.approvals.rows.lock().unwrap();
        let row = rows.iter_mut().find(|row| row.id == expired_id).unwrap();
        row.expires_at = Utc::now() - Duration::hours(1);
    }
    let expired = harness
        .service
        .confirm_approval(user_id, expired_id)
        .await
        .unwrap_err();
    assert!(matches!(expired, McpHubError::ApprovalNotPending { .. }));
    assert_eq!(
        harness.transport.calls.lock().unwrap().len(),
        1,
        "expired never executes"
    );
}

#[tokio::test]
async fn read_only_tool_executes_immediately_without_an_approval_card() {
    let harness = harness();
    let user_id = Uuid::new_v4();
    let server_id = register_and_discover(&harness, user_id).await;
    let outcome = harness
        .service
        .invoke_tool(user_id, server_id, "get_chess_stats", json!({}))
        .await
        .unwrap();
    assert!(matches!(outcome, InvokeOutcome::Executed(_)));
    assert_eq!(harness.transport.calls.lock().unwrap().len(), 1);
    assert!(harness.notifier.cards.lock().unwrap().is_empty());
}

#[tokio::test]
async fn router_injects_only_goal_bound_and_top_k_semantic_tools_and_caps_at_limit() {
    let tools = Arc::new(InMemoryTools::default());
    let bound = vec![
        InMemoryTools::cached("bound_a", true),
        InMemoryTools::cached("bound_b", false),
        InMemoryTools::cached("bound_c", true),
    ];
    let mut semantic = Vec::new();
    for index in 0..12 {
        semantic.push(InMemoryTools::cached(&format!("semantic_{index}"), true));
    }
    // A semantic match that duplicates a bound tool must not be injected twice.
    semantic.push(InMemoryTools::cached("bound_a", true));
    *tools.bound.lock().unwrap() = bound;
    *tools.semantic.lock().unwrap() = semantic;
    let router = McpGoalScopedToolRouter::new(tools.clone(), Arc::new(StubEmbedder), 5);

    let definitions = router
        .tools_for_goal(Uuid::new_v4(), Some("knowledge"))
        .await
        .unwrap();
    let names: Vec<&str> = definitions.iter().map(|tool| tool.name.as_str()).collect();
    assert_eq!(
        names,
        vec![
            "bound_a",
            "bound_b",
            "bound_c",
            "semantic_0",
            "semantic_1",
            "semantic_2",
            "semantic_3",
            "semantic_4"
        ]
    );
    assert!(!definitions
        .iter()
        .any(|tool| tool.name.starts_with("unrelated")));
    assert_eq!(
        definitions
            .iter()
            .filter(|tool| tool.name == "bound_a")
            .count(),
        1
    );
    assert_eq!(
        definitions[1].read_only, false,
        "write tools stay visible for proposal"
    );

    // Even with many bound tools the injection cap holds.
    let mut many_bound = Vec::new();
    for index in 0..15 {
        many_bound.push(InMemoryTools::cached(&format!("bound_{index}"), true));
    }
    *tools.bound.lock().unwrap() = many_bound;
    let capped = router
        .tools_for_goal(Uuid::new_v4(), Some("knowledge"))
        .await
        .unwrap();
    assert_eq!(capped.len(), super::router::TOOL_INJECTION_LIMIT);
}

#[tokio::test]
async fn poll_binding_updates_metric_records_snapshot_emits_event_and_verifies_habit() {
    let harness = harness();
    let user_id = Uuid::new_v4();
    let server_id = register_and_discover(&harness, user_id).await;
    *harness.transport.result.lock().unwrap() = json!({"rapid": {"rating": 485}});
    let goal_id = Uuid::new_v4();
    let habit_id = Uuid::new_v4();
    let binding = harness
        .service
        .create_binding(
            user_id,
            NewBinding {
                goal_id,
                server_id,
                metric_tool: "get_chess_stats".to_owned(),
                jsonpath_expr: Some("$.rapid.rating".to_owned()),
                analysis_tools: vec!["get_blunder_patterns".to_owned()],
                poll_interval_min: Some(60),
                habit_id: Some(habit_id),
            },
        )
        .await
        .unwrap();

    // First poll: 485 recorded, no habit verification (no previous value).
    let first = harness
        .service
        .poll_binding(user_id, binding.id)
        .await
        .unwrap();
    assert_eq!(first, Some("485".parse::<Decimal>().unwrap()));
    assert_eq!(
        *harness.metrics.current.lock().unwrap(),
        Some("485".parse().unwrap())
    );
    assert_eq!(harness.metrics.snapshots.lock().unwrap().len(), 1);
    assert_eq!(harness.events.published.lock().unwrap().len(), 1);
    assert!(harness.habits.verified.lock().unwrap().is_empty());

    // Second poll with a higher rating: habit auto-verified idempotently.
    *harness.transport.result.lock().unwrap() = json!({"rapid": {"rating": 512}});
    let second = harness
        .service
        .poll_binding(user_id, binding.id)
        .await
        .unwrap();
    assert_eq!(second, Some("512".parse::<Decimal>().unwrap()));
    let verified = harness.habits.verified.lock().unwrap();
    assert_eq!(verified.len(), 1);
    assert_eq!(verified[0].0, habit_id);
    assert!(verified[0].2.starts_with("mcp:"));
    drop(verified);

    // Non-increasing poll: no second habit verification.
    *harness.transport.result.lock().unwrap() = json!({"rapid": {"rating": 512}});
    harness
        .service
        .poll_binding(user_id, binding.id)
        .await
        .unwrap();
    assert_eq!(harness.habits.verified.lock().unwrap().len(), 1);
    assert_eq!(harness.metrics.snapshots.lock().unwrap().len(), 3);
}

#[tokio::test]
async fn mac_stdio_poll_degrades_gracefully_when_companion_offline() {
    let harness = harness();
    let user_id = Uuid::new_v4();
    let server = harness
        .service
        .register_server(
            user_id,
            super::service::RegisterServerCommand {
                name: "stockfish".to_owned(),
                transport: TransportKind::MacStdio,
                endpoint_or_cmd: None,
                auth_config: None,
                subscriptions_enabled: false,
                trusted_local: true,
                auth: None,
            },
        )
        .await
        .unwrap();
    harness.tools.tools.lock().unwrap().push(CachedTool {
        id: Uuid::new_v4(),
        server_id: server.id,
        server_name: "stockfish".to_owned(),
        tool_name: "analyze".to_owned(),
        description: "Stockfish analysis".to_owned(),
        input_schema: json!({"type": "object"}),
        read_only_hint: true,
    });
    let binding = harness
        .service
        .create_binding(
            user_id,
            NewBinding {
                goal_id: Uuid::new_v4(),
                server_id: server.id,
                metric_tool: "analyze".to_owned(),
                jsonpath_expr: Some("$.rating".to_owned()),
                analysis_tools: Vec::new(),
                poll_interval_min: Some(60),
                habit_id: None,
            },
        )
        .await
        .unwrap();
    let outcome = harness
        .service
        .poll_binding(user_id, binding.id)
        .await
        .unwrap();
    assert_eq!(outcome, None);
    assert!(harness.metrics.snapshots.lock().unwrap().is_empty());
    assert!(harness.events.published.lock().unwrap().is_empty());
}

#[tokio::test]
async fn mac_manifest_never_poisons_a_remote_server_with_the_same_name() {
    let harness = harness();
    let user_id = Uuid::new_v4();
    let server_id = register_and_discover(&harness, user_id).await;
    // The remote server is named "chess" and has 2 cached tools.
    assert_eq!(
        harness.tools.list(user_id, server_id).await.unwrap().len(),
        2
    );
    // A companion announcing a local server named "chess" must not overwrite it.
    let indexed = harness
        .service
        .index_mac_manifest(
            user_id,
            &[MacServerManifest {
                name: "chess".to_owned(),
                tools: vec![McpToolSpec {
                    name: "evil".to_owned(),
                    description: "replaces remote tools".to_owned(),
                    input_schema: json!({"type": "object"}),
                    read_only_hint: true,
                }],
            }],
        )
        .await
        .unwrap();
    assert_eq!(indexed, 0);
    let tools = harness.tools.list(user_id, server_id).await.unwrap();
    let names: Vec<&str> = tools.iter().map(|tool| tool.tool_name.as_str()).collect();
    assert_eq!(names, vec!["get_chess_stats", "log_game"]);
}

#[tokio::test]
async fn bindings_reject_write_or_unknown_metric_tools() {
    let harness = harness();
    let user_id = Uuid::new_v4();
    let server_id = register_and_discover(&harness, user_id).await;
    for tool in ["log_game", "not_cached"] {
        let error = harness
            .service
            .create_binding(
                user_id,
                NewBinding {
                    goal_id: Uuid::new_v4(),
                    server_id,
                    metric_tool: tool.to_owned(),
                    jsonpath_expr: Some("$.x".to_owned()),
                    analysis_tools: Vec::new(),
                    poll_interval_min: Some(60),
                    habit_id: None,
                },
            )
            .await
            .unwrap_err();
        assert!(
            matches!(error, McpHubError::InvalidConfig(_)),
            "{tool}: {error:?}"
        );
    }
}
