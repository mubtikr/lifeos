//! Infrastructure proofs for TASK-404: LiteLLM HTTP mock with zero raw PII,
//! PostgreSQL quota ledger tenancy, deferral runtime over Testcontainers and
//! the MCP-cache tool registry.

#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use async_trait::async_trait;
use axum::extract::State;
use axum::http::StatusCode;
use axum::routing::post;
use axum::{Json, Router};
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::ai_orchestrator::briefing::{
    BriefingRecord, WeeklyReviewOutcome, WeeklyReviewRecord,
};
use lifeos_application::ai_orchestrator::ports::{
    QuotaLedger, System2Gateway, System2Request, System2Response, ToolRegistry,
};
use lifeos_application::ai_orchestrator::service::{
    ChatCommand, OrchestratorPorts, OrchestratorService, WeeklyReviewScheduler,
};
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::quota::{QuotaCaps, QuotaPurpose, QuotaWindow};
use serde_json::{json, Value};
use sqlx::postgres::PgPoolOptions;
use sqlx::PgPool;
use testcontainers::core::{IntoContainerPort, WaitFor};
use testcontainers::runners::AsyncRunner;
use testcontainers::{ContainerAsync, GenericImage, ImageExt};
use uuid::Uuid;

use super::config::{System2Env, System2Settings};
use super::litellm_client::{LiteLlmClient, LiteLlmClientConfig};
use super::quota_repo::PgQuotaLedger;
use super::tool_registry::CachedMcpToolRegistry;

// ── Shared fakes ──────────────────────────────────────────────────────────

struct SpyGateway {
    calls: AtomicUsize,
    captured: Mutex<Vec<System2Request>>,
}

impl SpyGateway {
    fn new() -> Arc<Self> {
        Arc::new(Self {
            calls: AtomicUsize::new(0),
            captured: Mutex::new(Vec::new()),
        })
    }

    fn calls(&self) -> usize {
        self.calls.load(Ordering::SeqCst)
    }
}

#[async_trait]
impl System2Gateway for SpyGateway {
    async fn complete(
        &self,
        request: System2Request,
    ) -> Result<System2Response, AiOrchestratorError> {
        self.calls.fetch_add(1, Ordering::SeqCst);
        self.captured.lock().unwrap().push(request);
        Ok(System2Response {
            text: "Weekly synthesis.".to_owned(),
            cards: vec![CoachCard::WeeklyScorecard {
                headline: "Steady week".to_owned(),
                pillar_momentum: Vec::new(),
                memory_strip_days: 0,
                week_start: None,
                memory_days: Vec::new(),
                review_id: None,
            }],
            tokens_in: 100,
            tokens_out: 50,
        })
    }
}

struct EmptyRegistry;

#[async_trait]
impl ToolRegistry for EmptyRegistry {
    async fn tools_for_goal(
        &self,
        _user_id: Uuid,
        _goal_pillar: Option<&str>,
    ) -> Result<Vec<lifeos_domain::ai_orchestrator::tool::ToolDefinition>, AiOrchestratorError>
    {
        Ok(Vec::new())
    }
}

struct FixedPctLedger {
    pct: f64,
    recorded: Mutex<Vec<QuotaPurpose>>,
}

impl FixedPctLedger {
    fn new(pct: f64) -> Arc<Self> {
        Arc::new(Self {
            pct,
            recorded: Mutex::new(Vec::new()),
        })
    }
}

#[async_trait]
impl QuotaLedger for FixedPctLedger {
    async fn record_usage(
        &self,
        _user_id: Uuid,
        purpose: QuotaPurpose,
        _model: &str,
        _tokens_in: u32,
        _tokens_out: u32,
    ) -> Result<(), AiOrchestratorError> {
        self.recorded.lock().unwrap().push(purpose);
        Ok(())
    }

    async fn window_pct(
        &self,
        _user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<f64, AiOrchestratorError> {
        Ok(match window {
            QuotaWindow::FiveHour => self.pct,
            QuotaWindow::Week | QuotaWindow::Month => self.pct,
        })
    }

    async fn month_purpose_pct(
        &self,
        _user_id: Uuid,
        _purpose: QuotaPurpose,
    ) -> Result<f64, AiOrchestratorError> {
        Ok(0.0)
    }

    async fn save_weekly_review(
        &self,
        _user_id: Uuid,
        _review: &WeeklyReviewRecord,
    ) -> Result<(), AiOrchestratorError> {
        Ok(())
    }

    async fn latest_weekly_review(
        &self,
        _user_id: Uuid,
    ) -> Result<Option<WeeklyReviewRecord>, AiOrchestratorError> {
        Ok(None)
    }

    async fn cached_briefing(
        &self,
        _user_id: Uuid,
        _date: NaiveDate,
    ) -> Result<Option<BriefingRecord>, AiOrchestratorError> {
        Ok(None)
    }

    async fn save_briefing(
        &self,
        _user_id: Uuid,
        _date: NaiveDate,
        _message: &str,
        _cards: &[CoachCard],
    ) -> Result<DateTime<Utc>, AiOrchestratorError> {
        Ok(Utc::now())
    }

    async fn retry_after_seconds(
        &self,
        _user_id: Uuid,
        _window: QuotaWindow,
    ) -> Result<Option<i64>, AiOrchestratorError> {
        Ok(None)
    }
}

// ── LiteLLM HTTP mock (AC1) ───────────────────────────────────────────────

const PHONE: &str = "+20 100 123 4567";
const CARD_DIGITS: &str = "4111 1111 1111 1111";
const ADDRESS: &str = "12 شارع التحرير القاهرة";

async fn mock_chat_handler(
    State(sink): State<Arc<Mutex<Vec<String>>>>,
    body: String,
) -> (StatusCode, Json<Value>) {
    sink.lock().unwrap().push(body);
    (
        StatusCode::OK,
        Json(json!({
            "choices": [{
                "message": {
                    "role": "assistant",
                    "content": "Here is your plan.\n```json\n{\"cards\":[{\"kind\":\"acquisition_roi\",\"free_option\":\"Free guide\",\"paid_option\":\"Course 500 EGP\",\"budget_check\":\"Within learning budget\"}]}\n```"
                }
            }],
            "usage": {"prompt_tokens": 128, "completion_tokens": 64}
        })),
    )
}

async fn start_litellm_mock() -> (String, Arc<Mutex<Vec<String>>>) {
    let sink: Arc<Mutex<Vec<String>>> = Arc::new(Mutex::new(Vec::new()));
    let app = Router::new()
        .route("/v1/chat/completions", post(mock_chat_handler))
        .with_state(Arc::clone(&sink));
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    (format!("http://{address}"), sink)
}

#[tokio::test]
async fn litellm_http_mock_receives_zero_raw_pii() {
    let (base_url, captured) = start_litellm_mock().await;
    let client = LiteLlmClient::new(LiteLlmClientConfig {
        base_url,
        master_key: "master-test-key".to_owned(),
        timeout: Duration::from_secs(5),
        breaker: Default::default(),
    })
    .unwrap();
    let ledger = FixedPctLedger::new(10.0);
    let service = OrchestratorService::new(OrchestratorPorts {
        gateway: Arc::new(client),
        ledger: Arc::clone(&ledger) as Arc<dyn QuotaLedger>,
        registry: Arc::new(EmptyRegistry),
    });
    let outcome = service
        .chat(
            Uuid::new_v4(),
            &ChatCommand {
                message: format!("My number is {PHONE}, card {CARD_DIGITS}, I live at {ADDRESS}."),
                model_override: None,
                goal_pillar: None,
            },
        )
        .await
        .unwrap();
    assert_eq!(outcome.text, "Here is your plan.");
    assert_eq!(outcome.cards.len(), 1);
    assert_eq!(
        ledger.recorded.lock().unwrap().as_slice(),
        &[QuotaPurpose::Interactive]
    );

    let bodies = captured.lock().unwrap().clone();
    assert_eq!(bodies.len(), 1, "exactly one outbound HTTP request");
    let body = &bodies[0];
    for raw in [
        PHONE,
        "100 123 4567",
        CARD_DIGITS,
        "4111",
        ADDRESS,
        "شارع التحرير",
    ] {
        assert!(
            !body.contains(raw),
            "raw PII leaked to LiteLLM: {raw} in {body}"
        );
    }
    assert!(body.contains("[REDACTED:phone]"));
    assert!(body.contains("[REDACTED:card]"));
    assert!(body.contains("[REDACTED:address]"));
    assert!(body.contains("\"model\":\"subq-savant-1.4-free\""));
    assert!(body.contains("\"role\":\"system\""));
}

// ── Config ────────────────────────────────────────────────────────────────

#[test]
fn settings_defaults_redact_the_master_key_and_reject_other_providers() {
    let defaults = System2Settings::from_values(&System2Env::default()).unwrap();
    assert_eq!(defaults.provider, "opencode-go");
    assert_eq!(defaults.default_model, "subq-savant-1.4-free");
    assert_eq!(defaults.litellm_base_url, "http://lifeos-litellm:4000");
    assert_eq!(defaults.weekly_review_hour_utc, 3);
    assert_eq!(defaults.caps.five_hour_tokens, 20_000);
    assert!(!defaults.has_master_key());

    let env = System2Env {
        litellm_master_key: Some("super-secret".to_owned()),
        ..System2Env::default()
    };
    let settings = System2Settings::from_values(&env).unwrap();
    assert!(settings.has_master_key());
    let debug = format!("{settings:?}");
    assert!(!debug.contains("super-secret"));
    assert!(debug.contains("***"));

    let bad = System2Env {
        provider: Some("other-provider".to_owned()),
        ..System2Env::default()
    };
    assert!(System2Settings::from_values(&bad).is_err());
    let bad_model = System2Env {
        default_model: Some("gpt-4o".to_owned()),
        ..System2Env::default()
    };
    assert!(System2Settings::from_values(&bad_model).is_err());
}

// ── PostgreSQL Testcontainers (AC2 + tenancy + registry) ─────────────────

async fn start_db() -> (ContainerAsync<GenericImage>, PgPool) {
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
    let mut pool = None;
    for _ in 0..120 {
        if let Ok(connected) = PgPoolOptions::new().max_connections(4).connect(&url).await {
            pool = Some(connected);
            break;
        }
        tokio::time::sleep(Duration::from_millis(500)).await;
    }
    let pool = pool.unwrap();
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
        if let Err(error) = sqlx::raw_sql(sqlx::AssertSqlSafe(sql)).execute(&pool).await {
            panic!("migration {} failed: {error}", path.display());
        }
    }
    (container, pool)
}

async fn insert_user(pool: &PgPool, email: &str) -> Uuid {
    sqlx::query_scalar::<_, Uuid>(
        "INSERT INTO users (email, password_hash_argon2id) VALUES ($1, 'hash') RETURNING id",
    )
    .bind(email)
    .fetch_one(pool)
    .await
    .unwrap()
}

#[tokio::test]
async fn usage_ledger_records_tokens_and_filters_by_user_id() {
    let (_pg, pool) = start_db().await;
    let ledger = PgQuotaLedger::new(pool.clone(), QuotaCaps::default());
    let alice = insert_user(&pool, "alice@example.com").await;
    let bob = insert_user(&pool, "bob@example.com").await;

    ledger
        .record_usage(
            alice,
            QuotaPurpose::Interactive,
            "deepseek-v4.1-flash",
            10_000,
            7_500,
        )
        .await
        .unwrap();
    ledger
        .record_usage(
            bob,
            QuotaPurpose::Interactive,
            "deepseek-v4.1-flash",
            500,
            500,
        )
        .await
        .unwrap();

    let alice_pct = ledger
        .window_pct(alice, QuotaWindow::FiveHour)
        .await
        .unwrap();
    let bob_pct = ledger.window_pct(bob, QuotaWindow::FiveHour).await.unwrap();
    assert!((alice_pct - 87.5).abs() < 1e-6, "alice={alice_pct}");
    assert!((bob_pct - 5.0).abs() < 1e-6, "bob={bob_pct}");

    // Purpose-scoped 30-day bucket percentages: each purpose is metered
    // against the monthly cap separately.
    ledger
        .record_usage(alice, QuotaPurpose::WeeklyReview, "kimi-k3", 3_000, 2_000)
        .await
        .unwrap();
    let interactive_bucket = ledger
        .month_purpose_pct(alice, QuotaPurpose::Interactive)
        .await
        .unwrap();
    let review_bucket = ledger
        .month_purpose_pct(alice, QuotaPurpose::WeeklyReview)
        .await
        .unwrap();
    let escalation_bucket = ledger
        .month_purpose_pct(alice, QuotaPurpose::Escalation)
        .await
        .unwrap();
    assert!(
        (interactive_bucket - 17.5).abs() < 1e-6,
        "{interactive_bucket}"
    );
    assert!((review_bucket - 5.0).abs() < 1e-6, "{review_bucket}");
    assert!(escalation_bucket.abs() < 1e-9);
    let alice_month = ledger.window_pct(alice, QuotaWindow::Month).await.unwrap();
    assert!((alice_month - 22.5).abs() < 1e-6, "{alice_month}");

    let review = WeeklyReviewRecord {
        week_start: NaiveDate::from_ymd_opt(2026, 12, 14).unwrap(),
        message: "Steady week.".to_owned(),
        cards: vec![CoachCard::SupervisorProposal {
            title: "Shift deep work".to_owned(),
            summary: "Move 9am to 10am".to_owned(),
            proposal_id: None,
            start: None,
            end: None,
            rationale: None,
            status: None,
        }],
    };
    ledger.save_weekly_review(alice, &review).await.unwrap();
    assert_eq!(
        ledger.latest_weekly_review(alice).await.unwrap(),
        Some(review)
    );
    assert_eq!(ledger.latest_weekly_review(bob).await.unwrap(), None);
}

#[tokio::test]
async fn weekly_review_job_defers_automatically_when_quota_exceeds_85_pct_and_runs_off_peak() {
    let (_pg, pool) = start_db().await;
    let ledger = Arc::new(PgQuotaLedger::new(pool.clone(), QuotaCaps::default()));
    let gateway = SpyGateway::new();
    let service = Arc::new(OrchestratorService::new(OrchestratorPorts {
        gateway: Arc::clone(&gateway) as Arc<dyn System2Gateway>,
        ledger: Arc::clone(&ledger) as Arc<dyn QuotaLedger>,
        registry: Arc::new(EmptyRegistry),
    }));
    let scheduler = WeeklyReviewScheduler::new(Arc::clone(&service));
    let hot = insert_user(&pool, "hot@example.com").await;
    let cool = insert_user(&pool, "cool@example.com").await;
    let now = chrono::Utc::now();

    // hot: 17,100 / 20,000 tokens in the 5-hour window = 85.5% (> 85%).
    ledger
        .record_usage(
            hot,
            QuotaPurpose::Interactive,
            "deepseek-v4.1-flash",
            10_000,
            7_100,
        )
        .await
        .unwrap();
    let first = scheduler.run_tick(now, &[hot, cool]).await.unwrap();
    assert_eq!(first.deferred, 1, "hot user defers above 85%");
    assert_eq!(first.executed, 1, "cool user runs the off-peak review");
    assert_eq!(gateway.calls(), 1);
    assert!(ledger.latest_weekly_review(hot).await.unwrap().is_none());
    let cool_review = ledger.latest_weekly_review(cool).await.unwrap().unwrap();
    assert_eq!(cool_review.cards.len(), 1);
    assert_eq!(
        gateway.captured.lock().unwrap()[0].model,
        "subq-savant-1.4-free"
    );

    // Once the hot window rolls past 5 hours, the deferred job runs.
    sqlx::query(
        "UPDATE ai_quota_usage SET created_at = NOW() - INTERVAL '6 hours' WHERE user_id = $1",
    )
    .bind(hot)
    .execute(&pool)
    .await
    .unwrap();
    let second = scheduler.run_tick(now, &[hot]).await.unwrap();
    assert_eq!(second.executed, 1);
    assert_eq!(second.deferred, 0);
    assert!(ledger.latest_weekly_review(hot).await.unwrap().is_some());
    assert_eq!(gateway.calls(), 2);
}

#[tokio::test]
async fn interactive_chat_is_never_deferred_while_review_defers_on_the_same_ledger() {
    let (_pg, pool) = start_db().await;
    let ledger = Arc::new(PgQuotaLedger::new(pool.clone(), QuotaCaps::default()));
    let gateway = SpyGateway::new();
    let service = OrchestratorService::new(OrchestratorPorts {
        gateway: Arc::clone(&gateway) as Arc<dyn System2Gateway>,
        ledger: Arc::clone(&ledger) as Arc<dyn QuotaLedger>,
        registry: Arc::new(EmptyRegistry),
    });
    let user = insert_user(&pool, "ritual@example.com").await;
    ledger
        .record_usage(
            user,
            QuotaPurpose::Interactive,
            "deepseek-v4.1-flash",
            9_000,
            9_000,
        )
        .await
        .unwrap();

    let reply = service
        .chat(
            user,
            &ChatCommand {
                message: "What should I focus on today?".to_owned(),
                model_override: None,
                goal_pillar: None,
            },
        )
        .await
        .unwrap();
    assert_eq!(reply.text, "Weekly synthesis.");
    assert_eq!(gateway.calls(), 1);

    let outcome = service
        .run_weekly_review(user, chrono::Utc::now())
        .await
        .unwrap();
    let WeeklyReviewOutcome::Deferred(info) = outcome else {
        panic!("expected the weekly review to defer above 85%");
    };
    assert!(info.quota_used_pct >= 85.0);
    assert!(info.retry_after_seconds > 0);
    assert!(info.resets_at.is_some());
    assert_eq!(gateway.calls(), 1);
}

#[tokio::test]
async fn monthly_bucket_caps_are_enforced_over_real_postgres() {
    let (_pg, pool) = start_db().await;
    let ledger = Arc::new(PgQuotaLedger::new(pool.clone(), QuotaCaps::default()));
    let gateway = SpyGateway::new();
    let service = OrchestratorService::new(OrchestratorPorts {
        gateway: Arc::clone(&gateway) as Arc<dyn System2Gateway>,
        ledger: Arc::clone(&ledger) as Arc<dyn QuotaLedger>,
        registry: Arc::new(EmptyRegistry),
    });
    let user = insert_user(&pool, "buckets@example.com").await;
    let now = chrono::Utc::now();

    // 60,000 interactive tokens = 60% of the 100k monthly cap (the whole
    // interactive bucket), aged outside the 5-hour and inside the 30-day window.
    for _ in 0..2 {
        ledger
            .record_usage(
                user,
                QuotaPurpose::Interactive,
                "deepseek-v4.1-flash",
                15_000,
                15_000,
            )
            .await
            .unwrap();
    }
    sqlx::query(
        "UPDATE ai_quota_usage SET created_at = NOW() - INTERVAL '6 hours' WHERE user_id = $1",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();

    let error = service
        .chat(
            user,
            &ChatCommand {
                message: "one more chat".to_owned(),
                model_override: None,
                goal_pillar: None,
            },
        )
        .await
        .unwrap_err();
    assert_eq!(error, AiOrchestratorError::QuotaExhausted("interactive"));
    assert_eq!(gateway.calls(), 0);

    // 30,000 weekly-review tokens = the whole 30% bucket (90% month total).
    ledger
        .record_usage(user, QuotaPurpose::WeeklyReview, "kimi-k3", 15_000, 15_000)
        .await
        .unwrap();
    sqlx::query(
        "UPDATE ai_quota_usage SET created_at = NOW() - INTERVAL '6 hours' \
         WHERE user_id = $1 AND purpose = 'weekly_review'",
    )
    .bind(user)
    .execute(&pool)
    .await
    .unwrap();
    let error = service.run_weekly_review(user, now).await.unwrap_err();
    assert_eq!(error, AiOrchestratorError::QuotaExhausted("weekly_review"));
    assert_eq!(gateway.calls(), 0);

    // Escalation buffer: a fresh user hits the 10% cap exactly.
    let escalation_user = insert_user(&pool, "escalation@example.com").await;
    ledger
        .record_usage(
            escalation_user,
            QuotaPurpose::Escalation,
            "deepseek-v4.1-flash",
            5_000,
            5_000,
        )
        .await
        .unwrap();
    assert_eq!(
        service
            .ensure_escalation_budget(escalation_user)
            .await
            .unwrap_err(),
        AiOrchestratorError::QuotaExhausted("escalation")
    );
    // 999 bps equivalent: a second user at 9% has room.
    let escalation_room = insert_user(&pool, "escalation-room@example.com").await;
    ledger
        .record_usage(
            escalation_room,
            QuotaPurpose::Escalation,
            "deepseek-v4.1-flash",
            4_500,
            4_500,
        )
        .await
        .unwrap();
    assert!(service
        .ensure_escalation_budget(escalation_room)
        .await
        .is_ok());
}

#[tokio::test]
async fn tool_registry_serves_goal_bound_mcp_tools_per_tenant() {
    let (_pg, pool) = start_db().await;
    let alice = insert_user(&pool, "tools-a@example.com").await;
    let bob = insert_user(&pool, "tools-b@example.com").await;
    let pillar_id: Uuid = sqlx::query_scalar(
        "INSERT INTO life_pillars (user_id, pillar_key) VALUES ($1, 'growth') RETURNING id",
    )
    .bind(alice)
    .fetch_one(&pool)
    .await
    .unwrap();
    let goal_id: Uuid = sqlx::query_scalar(
        "INSERT INTO goals (user_id, pillar_id, hierarchy_level, title) \
         VALUES ($1, $2, 1, 'Chess mastery') RETURNING id",
    )
    .bind(alice)
    .bind(pillar_id)
    .fetch_one(&pool)
    .await
    .unwrap();
    let server_id: Uuid = sqlx::query_scalar(
        "INSERT INTO mcp_servers (user_id, name, transport) \
         VALUES ($1, 'chess', 'streamable_http') RETURNING id",
    )
    .bind(alice)
    .fetch_one(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO mcp_tools_cache (user_id, server_id, tool_name, description, input_schema, read_only_hint) \
         VALUES ($1, $2, 'log_game', 'Record a game result', '{\"type\":\"object\"}'::jsonb, FALSE), \
                ($1, $2, 'rating', 'Read current rating', '{\"type\":\"object\"}'::jsonb, TRUE)",
    )
    .bind(alice)
    .bind(server_id)
    .execute(&pool)
    .await
    .unwrap();
    sqlx::query(
        "INSERT INTO mcp_goal_bindings (user_id, goal_id, server_id, metric_tool) \
         VALUES ($1, $2, $3, 'rating')",
    )
    .bind(alice)
    .bind(goal_id)
    .bind(server_id)
    .execute(&pool)
    .await
    .unwrap();

    let registry = CachedMcpToolRegistry::new(pool.clone());
    let all = registry.tools_for_goal(alice, None).await.unwrap();
    assert_eq!(all.len(), 2);
    assert!(all
        .iter()
        .any(|tool| tool.name == "log_game" && !tool.read_only));

    let growth = registry
        .tools_for_goal(alice, Some("growth"))
        .await
        .unwrap();
    assert_eq!(growth.len(), 2);
    let health = registry
        .tools_for_goal(alice, Some("health"))
        .await
        .unwrap();
    assert!(health.is_empty());

    // Tenancy: another account sees none of Alice's tools.
    let bob_tools = registry.tools_for_goal(bob, None).await.unwrap();
    assert!(bob_tools.is_empty());
}
