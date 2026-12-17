#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

use async_trait::async_trait;
use axum::extract::State;
use axum::http::StatusCode;
use axum::routing::post;
use axum::{Json, Router};
use chrono::Utc;
use lifeos_application::ai_orchestrator::ports::ToolRegistry;
use lifeos_application::mcp_hub::ports::{
    ApprovalStore, GoalBindingStore, HabitVerifier, IndexedTool, McpAuthMaterial,
    McpCredentialVault, McpServerStore, McpToolSpec, McpTransport, MetricStore, NewBinding,
    NewServer, OAuth21Client, ServerRef, ToolEmbedder, ToolIndexStore, TransportKind,
};
use lifeos_application::mcp_hub::McpGoalScopedToolRouter;
use lifeos_domain::mcp_hub::{ApprovalStatus, McpHubError};
use rust_decimal::Decimal;
use serde_json::{json, Value};
use sqlx::postgres::PgPoolOptions;
use sqlx::PgPool;
use testcontainers::{
    core::{IntoContainerPort, WaitFor},
    runners::AsyncRunner,
    ContainerAsync, GenericImage, ImageExt,
};
use uuid::Uuid;

use super::circuit_breaker::McpCircuitBreaker;
use super::config::McpHubSettings;
use super::credentials::PgMcpCredentialVault;
use super::http_transport::RmcpHttpTransport;
use super::oauth::{build_authorize_url, PkcePair};
use super::oauth_client::HttpOAuth21Client;
use super::repos::{
    PgApprovalStore, PgGoalBindingStore, PgHabitVerifier, PgMcpServerStore, PgMetricStore,
    PgToolIndexStore,
};
use super::subscriptions::ReconnectBudget;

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

async fn start_db() -> (ContainerAsync<GenericImage>, PgPool) {
    let (container, url) = start_pg().await;
    let pool = connect(&url).await;
    apply_up_migrations(&pool).await;
    (container, pool)
}

async fn seed_user(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO users (email, password_hash_argon2id, display_name) \
         VALUES ($1, 'hash', 'Test') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn seed_pillar(pool: &PgPool, user_id: Uuid, key: &str) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1, $2) RETURNING id",
    )
    .bind(user_id)
    .bind(key)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn seed_goal(pool: &PgPool, user_id: Uuid, pillar_id: Uuid, title: &str) -> Uuid {
    sqlx::query_scalar(
        "INSERT INTO goals (user_id, pillar_id, hierarchy_level, title, metric_target) \
         VALUES ($1, $2, 1, $3, 1000) RETURNING id",
    )
    .bind(user_id)
    .bind(pillar_id)
    .bind(title)
    .fetch_one(pool)
    .await
    .unwrap()
}

async fn register_remote_server(store: &PgMcpServerStore, user_id: Uuid, name: &str) -> ServerRef {
    store
        .insert(
            user_id,
            NewServer {
                name: name.to_owned(),
                transport: TransportKind::StreamableHttp,
                endpoint_or_cmd: Some("https://mcp.example/mcp".to_owned()),
                auth_config: None,
                subscriptions_enabled: false,
                trusted_local: false,
            },
        )
        .await
        .unwrap()
}

fn unit_vector(index: usize) -> Vec<f32> {
    let mut vector = vec![0.0_f32; 1024];
    vector[index] = 1.0;
    vector
}

struct UnitEmbedder {
    index: usize,
}

#[async_trait]
impl ToolEmbedder for UnitEmbedder {
    async fn embed(&self, _text: &str) -> Result<Vec<f32>, McpHubError> {
        Ok(unit_vector(self.index))
    }
}

#[tokio::test]
async fn mcp_oauth_and_bearer_credentials_roundtrip_via_aes_gcm_vault_per_server() {
    // Pure envelope round-trip (no database needed): decrypt rejects tampering.
    let vault_for_envelope = PgMcpCredentialVault::new(
        PgPool::connect_lazy("postgres://unused").unwrap(),
        [7u8; 32],
    );
    let material = McpAuthMaterial {
        bearer_token: Some("secret-bearer".to_owned()),
        headers: vec![("X-Api-Key".to_owned(), "secret-header".to_owned())],
        oauth: None,
    };
    assert_eq!(
        vault_for_envelope.round_trip_for_test(&material).unwrap(),
        material
    );

    let (_pg, pool) = start_db().await;
    let vault = PgMcpCredentialVault::new(pool.clone(), [7u8; 32]);
    let servers = PgMcpServerStore::new(pool.clone());
    let alice = seed_user(&pool, "alice-mcp@example.com").await;
    let bob = seed_user(&pool, "bob-mcp@example.com").await;
    let server_a = register_remote_server(&servers, alice, "chess").await;
    let server_b = register_remote_server(&servers, alice, "anki").await;

    let material_a = McpAuthMaterial {
        bearer_token: Some("token-a".to_owned()),
        headers: Vec::new(),
        oauth: Some(lifeos_application::mcp_hub::ports::OAuthTokens {
            access_token: "oauth-a".to_owned(),
            refresh_token: Some("refresh-a".to_owned()),
            expires_at_unix: Some(1_900_000_000),
        }),
    };
    let material_b = McpAuthMaterial {
        bearer_token: Some("token-b".to_owned()),
        headers: vec![("x-key".to_owned(), "value-b".to_owned())],
        oauth: None,
    };
    vault.store(alice, server_a.id, &material_a).await.unwrap();
    vault.store(alice, server_b.id, &material_b).await.unwrap();

    // Stored blob is ciphertext, never plaintext.
    let (blob,): (Vec<u8>,) =
        sqlx::query_as("SELECT auth_encrypted FROM mcp_servers WHERE id = $1")
            .bind(server_a.id)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert!(!blob
        .windows(9)
        .any(|window| window == b"oauth-a\0" || window == b"token-a\0"));
    assert!(!String::from_utf8_lossy(&blob).contains("token-a"));

    // Per-server isolation.
    assert_eq!(
        vault.load(alice, server_a.id).await.unwrap(),
        Some(material_a.clone())
    );
    assert_eq!(
        vault.load(alice, server_b.id).await.unwrap(),
        Some(material_b)
    );
    // Cross-tenant isolation: Bob cannot read or overwrite Alice's server.
    assert!(vault.load(bob, server_a.id).await.unwrap().is_none());
    assert!(matches!(
        vault.store(bob, server_a.id, &material).await,
        Err(McpHubError::ServerNotFound)
    ));
    // Delete removes the blob only for the owner.
    vault.delete(alice, server_a.id).await.unwrap();
    assert!(vault.load(alice, server_a.id).await.unwrap().is_none());
    assert_eq!(
        vault.load(alice, server_b.id).await.unwrap(),
        Some(McpAuthMaterial {
            bearer_token: Some("token-b".to_owned()),
            headers: vec![("x-key".to_owned(), "value-b".to_owned())],
            oauth: None,
        })
    );
}

#[tokio::test]
async fn discovered_tools_are_upserted_with_1024d_embeddings_and_read_only_hints_into_mcp_tools_cache(
) {
    let (_pg, pool) = start_db().await;
    let servers = PgMcpServerStore::new(pool.clone());
    let tools = PgToolIndexStore::new(pool.clone());
    let alice = seed_user(&pool, "index-a@example.com").await;
    let bob = seed_user(&pool, "index-b@example.com").await;
    let server = register_remote_server(&servers, alice, "chess").await;

    let spec = |name: &str, read_only: bool| McpToolSpec {
        name: name.to_owned(),
        description: format!("{name} description"),
        input_schema: json!({"type": "object"}),
        read_only_hint: read_only,
    };
    let initial = vec![
        IndexedTool {
            spec: spec("get_chess_stats", true),
            embedding: Some(unit_vector(0)),
        },
        IndexedTool {
            spec: spec("log_game", false),
            embedding: Some(unit_vector(1)),
        },
    ];
    tools
        .replace_tools(alice, server.id, &initial)
        .await
        .unwrap();

    let listed = tools.list(alice, server.id).await.unwrap();
    assert_eq!(listed.len(), 2);
    let stats = tools
        .find(alice, server.id, "get_chess_stats")
        .await
        .unwrap()
        .unwrap();
    assert!(stats.read_only_hint);
    let log = tools
        .find(alice, server.id, "log_game")
        .await
        .unwrap()
        .unwrap();
    assert!(!log.read_only_hint);
    // Tenancy: Bob cannot see Alice's cached tools.
    assert!(tools.list(bob, server.id).await.unwrap().is_empty());
    assert!(tools
        .find(bob, server.id, "log_game")
        .await
        .unwrap()
        .is_none());
    // Embeddings were persisted for every tool.
    let embedded: i64 = sqlx::query_scalar(
        "SELECT COUNT(*) FROM mcp_tools_cache WHERE user_id = $1 AND embedding IS NOT NULL \
         AND vector_dims(embedding) = 1024",
    )
    .bind(alice)
    .fetch_one(&pool)
    .await
    .unwrap();
    assert_eq!(embedded, 2);

    // Re-discover with a renamed tool set: upsert + prune (UNIQUE(server_id, tool_name)).
    let rediscovered = vec![
        IndexedTool {
            spec: McpToolSpec {
                name: "get_chess_stats".to_owned(),
                description: "Now with bullet rating".to_owned(),
                input_schema: json!({"type": "object"}),
                read_only_hint: true,
            },
            embedding: Some(unit_vector(2)),
        },
        IndexedTool {
            spec: spec("analyze_game", true),
            embedding: Some(unit_vector(3)),
        },
    ];
    tools
        .replace_tools(alice, server.id, &rediscovered)
        .await
        .unwrap();
    let listed = tools.list(alice, server.id).await.unwrap();
    let names: Vec<&str> = listed.iter().map(|tool| tool.tool_name.as_str()).collect();
    assert_eq!(names, vec!["analyze_game", "get_chess_stats"]);
    assert_eq!(
        tools
            .find(alice, server.id, "get_chess_stats")
            .await
            .unwrap()
            .unwrap()
            .description,
        "Now with bullet rating"
    );
    assert!(tools
        .find(alice, server.id, "log_game")
        .await
        .unwrap()
        .is_none());
}

#[tokio::test]
async fn tool_router_reads_bindings_and_vector_top_k_from_mcp_tools_cache() {
    let (_pg, pool) = start_db().await;
    let servers = PgMcpServerStore::new(pool.clone());
    let tools = PgToolIndexStore::new(pool.clone());
    let bindings = PgGoalBindingStore::new(pool.clone());
    let alice = seed_user(&pool, "router-a@example.com").await;
    let knowledge_pillar = seed_pillar(&pool, alice, "knowledge").await;
    let finance_pillar = seed_pillar(&pool, alice, "finance").await;
    let chess_goal = seed_goal(&pool, alice, knowledge_pillar, "Reach 1000 Rapid Rating").await;
    let _finance_goal = seed_goal(&pool, alice, finance_pillar, "Save 6 months runway").await;
    let server = register_remote_server(&servers, alice, "chess").await;

    let mut near_query = vec![0.0_f32; 1024];
    near_query[3] = 0.8;
    near_query[4] = 0.6;
    let opposite_query = unit_vector(3)
        .into_iter()
        .map(|value| -value)
        .collect::<Vec<f32>>();
    let specs: Vec<IndexedTool> = [
        ("get_chess_stats", true, unit_vector(10)),
        ("get_blunder_patterns", true, unit_vector(11)),
        ("log_game", false, near_query),
        ("get_opening_accuracy", true, unit_vector(3)),
        ("random_tool", true, opposite_query),
    ]
    .into_iter()
    .map(|(name, read_only, embedding)| IndexedTool {
        spec: McpToolSpec {
            name: name.to_owned(),
            description: format!("{name} description"),
            input_schema: json!({"type": "object"}),
            read_only_hint: read_only,
        },
        embedding: Some(embedding),
    })
    .collect();
    tools.replace_tools(alice, server.id, &specs).await.unwrap();
    bindings
        .insert(
            alice,
            NewBinding {
                goal_id: chess_goal,
                server_id: server.id,
                metric_tool: "get_chess_stats".to_owned(),
                jsonpath_expr: Some("$.rapid.rating".to_owned()),
                analysis_tools: vec!["get_blunder_patterns".to_owned()],
                poll_interval_min: Some(60),
                habit_id: None,
            },
        )
        .await
        .unwrap();

    // Query vector = unit(3): bound tools first (get_chess_stats,
    // get_blunder_patterns), then top-2 semantic nearest (get_opening_accuracy
    // at distance 0, then one of the others by cosine distance).
    let router = McpGoalScopedToolRouter::new(
        Arc::new(PgToolIndexStore::new(pool.clone())),
        Arc::new(UnitEmbedder { index: 3 }),
        2,
    );
    let definitions = router
        .tools_for_goal(alice, Some("knowledge"))
        .await
        .unwrap();
    let names: Vec<&str> = definitions.iter().map(|tool| tool.name.as_str()).collect();
    assert_eq!(names[0], "get_blunder_patterns");
    assert_eq!(names[1], "get_chess_stats");
    assert_eq!(names[2], "get_opening_accuracy");
    assert_eq!(names[3], "log_game");
    assert_eq!(names.len(), 4);
    assert!(
        !names.contains(&"random_tool"),
        "least-similar tools beyond top-K are never injected"
    );
    assert!(definitions[0].read_only);
    let log_game = definitions
        .iter()
        .find(|tool| tool.name == "log_game")
        .unwrap();
    assert!(
        !log_game.read_only,
        "write tools stay visible as definitions for proposal"
    );
}

#[tokio::test]
async fn habit_auto_verification_marks_habit_done_idempotently_when_metric_progresses() {
    let (_pg, pool) = start_db().await;
    let servers = PgMcpServerStore::new(pool.clone());
    let bindings = PgGoalBindingStore::new(pool.clone());
    let metrics = PgMetricStore::new(pool.clone());
    let verifier = PgHabitVerifier::new(pool.clone());
    let alice = seed_user(&pool, "habit-a@example.com").await;
    let pillar = seed_pillar(&pool, alice, "knowledge").await;
    let goal = seed_goal(&pool, alice, pillar, "Reach 1000 Rapid Rating").await;
    let habit: Uuid = sqlx::query_scalar(
        "INSERT INTO habits (user_id, pillar_id, title, stage) \
         VALUES ($1, $2, 'Play 1 chess game daily', 'seed') RETURNING id",
    )
    .bind(alice)
    .bind(pillar)
    .fetch_one(&pool)
    .await
    .unwrap();
    let server = register_remote_server(&servers, alice, "chess").await;
    let binding = bindings
        .insert(
            alice,
            NewBinding {
                goal_id: goal,
                server_id: server.id,
                metric_tool: "get_chess_stats".to_owned(),
                jsonpath_expr: Some("$.rapid.rating".to_owned()),
                analysis_tools: Vec::new(),
                poll_interval_min: Some(60),
                habit_id: Some(habit),
            },
        )
        .await
        .unwrap();
    assert_eq!(binding.habit_id, Some(habit));
    assert_eq!(binding.goal_title, "Reach 1000 Rapid Rating");

    // Binding is due now (no snapshot yet).
    let due = bindings.due_bindings(Utc::now()).await.unwrap();
    assert_eq!(due.len(), 1);
    assert_eq!(due[0].id, binding.id);

    // First poll records the snapshot + goal metric and returns previous None.
    let previous = metrics
        .record_metric(alice, goal, binding.id, Utc::now(), Decimal::new(485, 0))
        .await
        .unwrap();
    assert_eq!(previous, None);
    let (current, source): (Option<Decimal>, String) =
        sqlx::query_as("SELECT metric_current, metric_source_type FROM goals WHERE id = $1")
            .bind(goal)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(current, Some(Decimal::new(485, 0)));
    assert_eq!(source, "mcp_tool");
    let snapshot: Decimal =
        sqlx::query_scalar("SELECT metric_value FROM mcp_metric_snapshots WHERE binding_id = $1")
            .bind(binding.id)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(snapshot, Decimal::new(485, 0));

    // Not due again until the poll interval elapses.
    assert!(bindings.due_bindings(Utc::now()).await.unwrap().is_empty());

    // Second poll returns the previous value (progress detection).
    let previous = metrics
        .record_metric(alice, goal, binding.id, Utc::now(), Decimal::new(512, 0))
        .await
        .unwrap();
    assert_eq!(previous, Some(Decimal::new(485, 0)));

    // Idempotent habit auto-verification: same deterministic client_event_id
    // persists exactly one done row.
    let date = chrono::NaiveDate::from_ymd_opt(2026, 12, 17).unwrap();
    let event_id = format!("mcp:{}:{date}", binding.id);
    assert!(verifier
        .mark_done(alice, habit, date, &event_id)
        .await
        .unwrap());
    assert!(!verifier
        .mark_done(alice, habit, date, &event_id)
        .await
        .unwrap());
    let logs: Vec<(String, String)> = sqlx::query_as(
        "SELECT status, client_event_id FROM habit_logs WHERE user_id = $1 AND habit_id = $2",
    )
    .bind(alice)
    .bind(habit)
    .fetch_all(&pool)
    .await
    .unwrap();
    assert_eq!(logs, vec![("done".to_owned(), event_id)]);

    // Tenancy: another tenant's habit cannot be bound or written.
    let bob = seed_user(&pool, "habit-owner-b@example.com").await;
    let bob_pillar = seed_pillar(&pool, bob, "knowledge").await;
    let bob_goal = seed_goal(&pool, bob, bob_pillar, "Bob goal").await;
    let bob_habit: Uuid = sqlx::query_scalar(
        "INSERT INTO habits (user_id, pillar_id, title, stage) \
         VALUES ($1, $2, 'Bob habit', 'seed') RETURNING id",
    )
    .bind(bob)
    .bind(bob_pillar)
    .fetch_one(&pool)
    .await
    .unwrap();
    let cross_tenant = bindings
        .insert(
            alice,
            NewBinding {
                goal_id: bob_goal,
                server_id: server.id,
                metric_tool: "get_chess_stats".to_owned(),
                jsonpath_expr: Some("$.rapid.rating".to_owned()),
                analysis_tools: Vec::new(),
                poll_interval_min: Some(60),
                habit_id: Some(bob_habit),
            },
        )
        .await;
    assert!(
        cross_tenant.is_err(),
        "cross-tenant goal/habit binding must be rejected"
    );
    let cross_habit = bindings
        .insert(
            alice,
            NewBinding {
                goal_id: goal,
                server_id: server.id,
                metric_tool: "get_chess_stats".to_owned(),
                jsonpath_expr: Some("$.rapid.rating".to_owned()),
                analysis_tools: Vec::new(),
                poll_interval_min: Some(60),
                habit_id: Some(bob_habit),
            },
        )
        .await;
    assert!(
        cross_habit.is_err(),
        "cross-tenant habit id must be rejected"
    );
    assert!(
        !verifier
            .mark_done(alice, bob_habit, date, "mcp:cross-tenant")
            .await
            .unwrap(),
        "mark_done must not write another tenant's habit"
    );
    let bob_logs: i64 =
        sqlx::query_scalar("SELECT COUNT(*) FROM habit_logs WHERE user_id = $1 AND habit_id = $2")
            .bind(bob)
            .bind(bob_habit)
            .fetch_one(&pool)
            .await
            .unwrap();
    assert_eq!(bob_logs, 0);

    // Approval store round-trip with tenancy + atomic decide.
    let approvals = PgApprovalStore::new(pool.clone());
    let expires = Utc::now() + chrono::Duration::hours(1);
    let record = approvals
        .create(
            alice,
            server.id,
            "log_game",
            &json!({"result": "win"}),
            expires,
        )
        .await
        .unwrap();
    assert_eq!(record.server_name, "chess");
    assert_eq!(record.status, ApprovalStatus::Pending);
    assert_eq!(approvals.list_pending(alice).await.unwrap().len(), 1);
    let decided = approvals
        .decide(alice, record.id, ApprovalStatus::Confirmed)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(decided.status, ApprovalStatus::Confirmed);
    assert!(approvals
        .decide(alice, record.id, ApprovalStatus::Denied)
        .await
        .unwrap()
        .is_none());
    // Tenancy: Bob sees nothing.
    assert!(approvals.get(bob, record.id).await.unwrap().is_none());
    assert!(approvals
        .decide(bob, record.id, ApprovalStatus::Denied)
        .await
        .unwrap()
        .is_none());
}

#[test]
fn per_server_circuit_breaker_opens_after_failures_and_half_open_recovers() {
    let breaker = McpCircuitBreaker::new(3, Duration::from_millis(80));
    assert!(breaker.allow().is_ok());
    breaker.record(false);
    breaker.record(false);
    assert!(breaker.allow().is_ok(), "still closed below threshold");
    breaker.record(false);
    let retry_after = breaker.allow().unwrap_err();
    assert!(retry_after >= 1);
    std::thread::sleep(Duration::from_millis(120));
    assert!(
        breaker.allow().is_ok(),
        "half-open probe allowed after open window"
    );
    breaker.record(true);
    breaker.record(false);
    breaker.record(false);
    assert!(breaker.allow().is_ok(), "success reset the failure streak");
}

#[test]
fn destructive_hint_marks_a_tool_as_write_even_when_read_only_hint_is_true() {
    use super::http_transport::tool_is_read_only;
    use rmcp::model::ToolAnnotations;

    assert!(
        !tool_is_read_only(None),
        "missing annotation is a write tool"
    );
    assert!(tool_is_read_only(Some(
        &ToolAnnotations::new().read_only(true)
    )));
    assert!(!tool_is_read_only(Some(
        &ToolAnnotations::new().read_only(false)
    )));
    assert!(
        !tool_is_read_only(Some(
            &ToolAnnotations::new().read_only(true).destructive(true)
        )),
        "destructiveHint: true must never be treated as read-only (Doc 03 §4.3-3)"
    );
    assert!(tool_is_read_only(Some(
        &ToolAnnotations::new().read_only(true).destructive(false)
    )));
}

#[test]
fn subscriptions_reconnect_budget_is_bounded_and_backs_off() {
    let mut budget = ReconnectBudget::new(3);
    assert_eq!(budget.remaining(), 3);
    let first = budget.next_delay().unwrap();
    let second = budget.next_delay().unwrap();
    let third = budget.next_delay().unwrap();
    assert!(second > first);
    assert!(third >= second);
    assert!(
        budget.next_delay().is_none(),
        "bounded reconnects stop the listener"
    );
    assert_eq!(budget.remaining(), 0);
    budget.reset();
    assert_eq!(budget.remaining(), 3);
}

#[test]
fn settings_defaults_and_env_values_resolve_cleanly() {
    let defaults = McpHubSettings::from_values(None, None, None, None, None, None, None);
    assert_eq!(defaults.tool_timeout_secs, 15);
    assert_eq!(defaults.tasks_timeout_secs, 60);
    assert_eq!(defaults.embed_top_k, 5);
    assert_eq!(defaults.subscription_max_reconnects, 5);
    let custom = McpHubSettings::from_values(
        Some(20),
        Some(90),
        Some(5),
        Some(2),
        Some(3),
        Some(1),
        Some(4),
    );
    assert_eq!(custom.tool_timeout_secs, 20);
    assert_eq!(custom.embed_top_k, 3);
    assert_eq!(custom.hub_config().tool_timeout_secs, 20);
    let invalid =
        McpHubSettings::from_values(Some(0), Some(0), Some(0), None, Some(-1), Some(0), Some(0));
    assert_eq!(invalid.tool_timeout_secs, 15);
    assert_eq!(invalid.embed_top_k, 5);
}

#[test]
fn oauth_pkce_pair_and_authorize_url_follow_rfc7636() {
    let pair = PkcePair::generate().unwrap();
    assert!(!pair.verifier.is_empty());
    assert!(!pair.challenge.is_empty());
    assert_ne!(pair.verifier, pair.challenge);
    let other = PkcePair::generate().unwrap();
    assert_ne!(pair.verifier, other.verifier);

    let config = json!({
        "mode": "oauth2_1",
        "authorization_endpoint": "https://auth.example/authorize",
        "token_endpoint": "https://auth.example/token",
        "client_id": "lifeos-mac",
        "scopes": ["mcp:read", "mcp:tools"]
    });
    let url = build_authorize_url(
        &config,
        "lifeos://oauth/callback",
        "state-1",
        &pair.challenge,
    )
    .unwrap();
    for part in [
        "response_type=code",
        "client_id=lifeos-mac",
        "code_challenge_method=S256",
        "state=state-1",
        "scope=mcp%3Aread+mcp%3Atools",
    ] {
        assert!(url.contains(part), "missing {part} in {url}");
    }
    assert!(url.contains(&pair.challenge));
    assert!(build_authorize_url(&json!({"mode": "oauth2_1"}), "x", "y", "z").is_err());
}

#[tokio::test]
async fn oauth_exchange_posts_pkce_form_to_token_endpoint_and_returns_tokens() {
    #[derive(Clone)]
    struct TokenState;

    async fn token_handler(
        State(_state): State<TokenState>,
        body: String,
    ) -> (StatusCode, Json<Value>) {
        if body.contains("grant_type=authorization_code")
            && body.contains("code=code-123")
            && body.contains("code_verifier=verifier-abc")
            && body.contains("client_id=lifeos-mac")
        {
            (
                StatusCode::OK,
                Json(json!({
                    "access_token": "access-1",
                    "refresh_token": "refresh-1",
                    "expires_in": 3600
                })),
            )
        } else {
            (
                StatusCode::BAD_REQUEST,
                Json(json!({"error": "invalid_grant"})),
            )
        }
    }

    async fn redirect_handler() -> (StatusCode, axum::http::HeaderMap, &'static str) {
        let mut headers = axum::http::HeaderMap::new();
        headers.insert(
            axum::http::header::LOCATION,
            axum::http::HeaderValue::from_static("/token"),
        );
        (StatusCode::FOUND, headers, "")
    }

    let app = Router::new()
        .route("/token", post(token_handler))
        .route("/redirect-token", post(redirect_handler))
        .with_state(TokenState);
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    let config = json!({
        "mode": "oauth2_1",
        "authorization_endpoint": format!("http://{address}/authorize"),
        "token_endpoint": format!("http://{address}/token"),
        "client_id": "lifeos-mac"
    });
    let client = HttpOAuth21Client;
    let tokens = client
        .exchange_code(
            &config,
            "code-123",
            "verifier-abc",
            "lifeos://oauth/callback",
            true,
        )
        .await
        .unwrap();
    assert_eq!(tokens.access_token, "access-1");
    assert_eq!(tokens.refresh_token.as_deref(), Some("refresh-1"));
    assert!(tokens.expires_at_unix.is_some());

    let error = client
        .exchange_code(
            &config,
            "wrong",
            "verifier-abc",
            "lifeos://oauth/callback",
            true,
        )
        .await
        .unwrap_err();
    assert!(matches!(error, McpHubError::OAuth(_)));

    // Redirects from the token endpoint are never followed (SSRF guard).
    let redirect_config = json!({
        "mode": "oauth2_1",
        "authorization_endpoint": format!("http://{address}/authorize"),
        "token_endpoint": format!("http://{address}/redirect-token"),
        "client_id": "lifeos-mac"
    });
    let redirected = client
        .exchange_code(
            &redirect_config,
            "code-123",
            "verifier-abc",
            "lifeos://oauth/callback",
            true,
        )
        .await
        .unwrap_err();
    assert!(
        matches!(redirected, McpHubError::OAuth(_)),
        "redirect must not be followed"
    );

    let pair = client.generate_pkce().unwrap();
    assert!(!pair.0.is_empty());
    let url = client
        .authorize_url(&config, "lifeos://oauth/callback", "state", &pair.1)
        .unwrap();
    assert!(url.starts_with(&format!("http://{address}/authorize")));
}

#[tokio::test]
async fn oauth_token_endpoint_is_ssrf_guarded_without_trusted_local() {
    let config = json!({
        "mode": "oauth2_1",
        "authorization_endpoint": "http://127.0.0.1:9/authorize",
        "token_endpoint": "http://127.0.0.1:9/token",
        "client_id": "lifeos-mac"
    });
    let client = HttpOAuth21Client;
    let blocked = client
        .exchange_code(
            &config,
            "code",
            "verifier",
            "lifeos://oauth/callback",
            false,
        )
        .await
        .unwrap_err();
    assert!(
        matches!(blocked, McpHubError::SsrfBlocked { .. }),
        "{blocked:?}"
    );
}

#[tokio::test]
async fn http_transport_times_out_hanging_server_and_opens_the_per_server_breaker() {
    #[derive(Clone)]
    struct HangState;
    async fn hang(State(_state): State<HangState>, _body: String) -> (StatusCode, Json<Value>) {
        tokio::time::sleep(Duration::from_secs(5)).await;
        (StatusCode::OK, Json(json!({})))
    }
    let app = Router::new()
        .route("/mcp", post(hang))
        .with_state(HangState);
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });

    let (_pg, pool) = start_db().await;
    let vault: Arc<dyn McpCredentialVault> =
        Arc::new(PgMcpCredentialVault::new(pool.clone(), [9u8; 32]));
    let settings = McpHubSettings::from_values(
        Some(1),
        Some(1),
        Some(5),
        Some(2),
        Some(5),
        Some(24),
        Some(1),
    );
    let transport = RmcpHttpTransport::new(settings, vault);
    let server = ServerRef {
        id: Uuid::new_v4(),
        user_id: Uuid::new_v4(),
        name: "hanging".to_owned(),
        transport: TransportKind::StreamableHttp,
        endpoint_or_cmd: Some(format!("http://{address}/mcp")),
        subscriptions_enabled: false,
        trusted_local: true,
        auth_config: None,
    };
    for _ in 0..3 {
        let result = transport
            .call_tool(&server, None, "get_chess_stats", &json!({}))
            .await;
        assert!(
            matches!(
                result,
                Err(McpHubError::Transport(_)) | Err(McpHubError::CircuitOpen { .. })
            ),
            "hanging server must time out: {result:?}"
        );
    }
    let breaker = transport.breaker_for_test(server.id);
    let closed = breaker.allow().unwrap_err();
    assert!(
        closed >= 1,
        "breaker is open after three consecutive failures"
    );

    // SSRF guard rejects a loopback endpoint unless the server is trusted_local.
    let untrusted = ServerRef {
        id: Uuid::new_v4(),
        trusted_local: false,
        endpoint_or_cmd: Some(format!("http://{address}/mcp")),
        ..server.clone()
    };
    let blocked = transport.call_tool(&untrusted, None, "x", &json!({})).await;
    assert!(matches!(blocked, Err(McpHubError::SsrfBlocked { .. })));
}
