//! Application-layer proofs for the TASK-404 System 2 pipeline.

#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use chrono::{NaiveDate, TimeZone, Utc};
use lifeos_domain::ai_orchestrator::cards::{CoachCard, PillarMomentum};
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::model::ModelTier;
use lifeos_domain::ai_orchestrator::quota::{QuotaPurpose, QuotaWindow};
use lifeos_domain::ai_orchestrator::tool::ToolDefinition;
use serde_json::json;
use uuid::Uuid;

use super::briefing::{BriefingRecord, WeeklyReviewOutcome, WeeklyReviewRecord};
use super::ports::{QuotaLedger, System2Gateway, System2Request, System2Response, ToolRegistry};
use super::service::{
    ChatCommand, OrchestratorPorts, OrchestratorService, WeeklyReviewScheduler,
    DEFAULT_DEFERRED_RETRY_SECONDS,
};

struct SpyGateway {
    response: Mutex<System2Response>,
    captured: Mutex<Vec<System2Request>>,
}

impl SpyGateway {
    fn new(response: System2Response) -> Arc<Self> {
        Arc::new(Self {
            response: Mutex::new(response),
            captured: Mutex::new(Vec::new()),
        })
    }

    fn captured(&self) -> Vec<System2Request> {
        self.captured.lock().unwrap().clone()
    }
}

#[async_trait]
impl System2Gateway for SpyGateway {
    async fn complete(
        &self,
        request: System2Request,
    ) -> Result<System2Response, AiOrchestratorError> {
        self.captured.lock().unwrap().push(request);
        Ok(self.response.lock().unwrap().clone())
    }
}

struct FakeLedger {
    five_hour_pct: Mutex<f64>,
    week_pct: Mutex<f64>,
    month_pct: Mutex<f64>,
    bucket_pcts: Mutex<std::collections::HashMap<&'static str, f64>>,
    recorded: Mutex<Vec<(QuotaPurpose, String, u32, u32)>>,
    reviews: Mutex<Vec<(Uuid, WeeklyReviewRecord)>>,
    briefings: Mutex<Vec<(Uuid, BriefingRecord)>>,
    retry_after: Mutex<Option<i64>>,
}

impl FakeLedger {
    fn with_pct(five_hour_pct: f64, week_pct: f64) -> Arc<Self> {
        Arc::new(Self {
            five_hour_pct: Mutex::new(five_hour_pct),
            week_pct: Mutex::new(week_pct),
            month_pct: Mutex::new(0.0),
            bucket_pcts: Mutex::new(std::collections::HashMap::new()),
            recorded: Mutex::new(Vec::new()),
            reviews: Mutex::new(Vec::new()),
            briefings: Mutex::new(Vec::new()),
            retry_after: Mutex::new(None),
        })
    }

    fn set_bucket(&self, purpose: QuotaPurpose, pct: f64) {
        self.bucket_pcts
            .lock()
            .unwrap()
            .insert(purpose.wire_value(), pct);
    }

    fn recorded(&self) -> Vec<(QuotaPurpose, String, u32, u32)> {
        self.recorded.lock().unwrap().clone()
    }

    fn reviews(&self) -> Vec<(Uuid, WeeklyReviewRecord)> {
        self.reviews.lock().unwrap().clone()
    }

    fn set_retry_after(&self, seconds: i64) {
        *self.retry_after.lock().unwrap() = Some(seconds);
    }
}

#[async_trait]
impl QuotaLedger for FakeLedger {
    async fn record_usage(
        &self,
        _user_id: Uuid,
        purpose: QuotaPurpose,
        model: &str,
        tokens_in: u32,
        tokens_out: u32,
    ) -> Result<(), AiOrchestratorError> {
        self.recorded
            .lock()
            .unwrap()
            .push((purpose, model.to_owned(), tokens_in, tokens_out));
        Ok(())
    }

    async fn window_pct(
        &self,
        _user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<f64, AiOrchestratorError> {
        Ok(match window {
            QuotaWindow::FiveHour => *self.five_hour_pct.lock().unwrap(),
            QuotaWindow::Week => *self.week_pct.lock().unwrap(),
            QuotaWindow::Month => *self.month_pct.lock().unwrap(),
        })
    }

    async fn month_purpose_pct(
        &self,
        _user_id: Uuid,
        purpose: QuotaPurpose,
    ) -> Result<f64, AiOrchestratorError> {
        Ok(self
            .bucket_pcts
            .lock()
            .unwrap()
            .get(purpose.wire_value())
            .copied()
            .unwrap_or(0.0))
    }

    async fn save_weekly_review(
        &self,
        user_id: Uuid,
        review: &WeeklyReviewRecord,
    ) -> Result<(), AiOrchestratorError> {
        self.reviews.lock().unwrap().push((user_id, review.clone()));
        Ok(())
    }

    async fn latest_weekly_review(
        &self,
        user_id: Uuid,
    ) -> Result<Option<WeeklyReviewRecord>, AiOrchestratorError> {
        Ok(self
            .reviews
            .lock()
            .unwrap()
            .iter()
            .rev()
            .find(|(owner, _)| *owner == user_id)
            .map(|(_, review)| review.clone()))
    }

    async fn cached_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<BriefingRecord>, AiOrchestratorError> {
        Ok(self
            .briefings
            .lock()
            .unwrap()
            .iter()
            .rev()
            .find(|(owner, record)| *owner == user_id && record.date == date)
            .map(|(_, record)| record.clone()))
    }

    async fn save_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        message: &str,
        cards: &[CoachCard],
    ) -> Result<chrono::DateTime<Utc>, AiOrchestratorError> {
        let mut briefings = self.briefings.lock().unwrap();
        briefings.retain(|(owner, record)| !(*owner == user_id && record.date == date));
        let updated_at = Utc::now();
        briefings.push((
            user_id,
            BriefingRecord {
                date,
                message: message.to_owned(),
                cards: cards.to_vec(),
                updated_at,
            },
        ));
        Ok(updated_at)
    }

    async fn retry_after_seconds(
        &self,
        _user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<Option<i64>, AiOrchestratorError> {
        if window == QuotaWindow::FiveHour {
            Ok(*self.retry_after.lock().unwrap())
        } else {
            Ok(None)
        }
    }
}

struct FakeRegistry {
    tools: Vec<ToolDefinition>,
}

impl FakeRegistry {
    fn new(tools: Vec<ToolDefinition>) -> Arc<Self> {
        Arc::new(Self { tools })
    }
}

#[async_trait]
impl ToolRegistry for FakeRegistry {
    async fn tools_for_goal(
        &self,
        _user_id: Uuid,
        _goal_pillar: Option<&str>,
    ) -> Result<Vec<ToolDefinition>, AiOrchestratorError> {
        Ok(self.tools.clone())
    }
}

fn reply(text: &str) -> System2Response {
    System2Response {
        text: text.to_owned(),
        cards: Vec::new(),
        tokens_in: 40,
        tokens_out: 20,
    }
}

fn build(
    gateway: Arc<SpyGateway>,
    ledger: Arc<FakeLedger>,
    tools: Vec<ToolDefinition>,
) -> OrchestratorService {
    OrchestratorService::new(OrchestratorPorts {
        gateway,
        ledger,
        registry: FakeRegistry::new(tools),
    })
}

const PHONE: &str = "+20 100 123 4567";
const CARD: &str = "4111 1111 1111 1111";
const ADDRESS: &str = "12 شارع التحرير القاهرة";

#[tokio::test]
async fn raw_pii_never_reaches_the_gateway_payload() {
    let gateway = SpyGateway::new(reply("Noted."));
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let service = build(gateway.clone(), ledger.clone(), Vec::new());
    let user = Uuid::new_v4();
    let command = ChatCommand {
        message: format!("My number is {PHONE}, card {CARD}, I live at {ADDRESS}."),
        model_override: None,
        goal_pillar: None,
    };
    let message = service.chat(user, &command).await.unwrap();
    assert_eq!(message.text, "Noted.");

    let captured = gateway.captured();
    assert_eq!(captured.len(), 1);
    let outbound = &captured[0].messages[1].content;
    for raw in [PHONE, CARD, ADDRESS, "010", "4111"] {
        assert!(
            !outbound.contains(raw),
            "raw PII leaked: {raw} in {outbound}"
        );
    }
    assert!(outbound.contains("[REDACTED:phone]"));
    assert!(outbound.contains("[REDACTED:card]"));
    assert!(outbound.contains("[REDACTED:address]"));
    assert_eq!(captured[0].model, "subq-savant-1.4-free");
    assert_eq!(captured[0].tier, ModelTier::Fast);
    assert_eq!(
        ledger.recorded(),
        vec![(
            QuotaPurpose::Interactive,
            "subq-savant-1.4-free".to_owned(),
            40,
            20
        )]
    );
}

#[tokio::test]
async fn interactive_chat_is_never_deferred_while_review_capacity_is_reserved() {
    let gateway = SpyGateway::new(reply("Let's plan your tomorrow."));
    // 90% of the 5-hour window: above the 85% deferral threshold.
    let ledger = FakeLedger::with_pct(90.0, 0.0);
    let service = build(gateway.clone(), ledger.clone(), Vec::new());
    let user = Uuid::new_v4();
    let chat = service
        .chat(
            user,
            &ChatCommand {
                message: "What should I focus on?".to_owned(),
                model_override: None,
                goal_pillar: None,
            },
        )
        .await
        .unwrap();
    assert_eq!(chat.text, "Let's plan your tomorrow.");

    // The non-urgent background job defers automatically to off-peak.
    ledger.set_retry_after(900);
    let outcome = service
        .run_weekly_review(user, Utc.with_ymd_and_hms(2026, 12, 17, 3, 0, 0).unwrap())
        .await
        .unwrap();
    let WeeklyReviewOutcome::Deferred(info) = outcome else {
        panic!("expected the weekly review to defer above 85%");
    };
    assert_eq!(info.quota_used_pct, 90.0);
    assert_eq!(info.retry_after_seconds, 900);
    assert_eq!(
        info.resets_at,
        Some(Utc.with_ymd_and_hms(2026, 12, 17, 3, 15, 0).unwrap())
    );
    assert!(info.reason.contains("85%"));
    assert_eq!(
        gateway.captured().len(),
        1,
        "deferred job must not call the gateway"
    );
    assert!(ledger.reviews().is_empty());
}

#[tokio::test]
async fn deferred_weekly_review_falls_back_to_default_retry_hint() {
    let gateway = SpyGateway::new(reply("unused"));
    let ledger = FakeLedger::with_pct(86.0, 0.0);
    let service = build(gateway, ledger, Vec::new());
    let now = Utc.with_ymd_and_hms(2026, 12, 17, 3, 0, 0).unwrap();
    let outcome = service
        .run_weekly_review(Uuid::new_v4(), now)
        .await
        .unwrap();
    let WeeklyReviewOutcome::Deferred(info) = outcome else {
        panic!("expected deferral");
    };
    assert_eq!(info.retry_after_seconds, DEFAULT_DEFERRED_RETRY_SECONDS);
    assert_eq!(
        info.resets_at,
        Some(now + chrono::Duration::seconds(DEFAULT_DEFERRED_RETRY_SECONDS))
    );
}

#[tokio::test]
async fn daily_briefing_is_cached_until_refreshed() {
    let gateway = SpyGateway::new(reply("Today's briefing."));
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let service = build(gateway.clone(), ledger.clone(), Vec::new());
    let user = Uuid::new_v4();
    let now = Utc.with_ymd_and_hms(2026, 12, 17, 6, 0, 0).unwrap();

    let first = service
        .daily_briefing(user, None, Some("Hesham"), now)
        .await
        .unwrap();
    assert!(!first.cached);
    assert_eq!(
        first.record.date,
        NaiveDate::from_ymd_opt(2026, 12, 17).unwrap()
    );
    assert_eq!(first.record.message, "Today's briefing.");
    assert_eq!(gateway.captured().len(), 1);

    let second = service
        .daily_briefing(user, None, Some("Hesham"), now)
        .await
        .unwrap();
    assert!(second.cached);
    assert_eq!(second.record, first.record);
    assert_eq!(gateway.captured().len(), 1, "cached read must not call LLM");

    let refreshed = service
        .refresh_briefing(user, None, None, now)
        .await
        .unwrap();
    assert!(!refreshed.cached);
    assert_eq!(gateway.captured().len(), 2);

    let cached = service
        .cached_briefing(user, NaiveDate::from_ymd_opt(2026, 12, 17).unwrap())
        .await
        .unwrap();
    assert!(cached.is_some());

    let future = NaiveDate::from_ymd_opt(2026, 12, 18).unwrap();
    assert!(service
        .daily_briefing(user, Some(future), None, now)
        .await
        .is_err());
}

#[tokio::test]
async fn non_zdr_model_override_is_rejected_before_any_http_call() {
    let gateway = SpyGateway::new(reply("should not run"));
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let service = build(gateway.clone(), ledger.clone(), Vec::new());
    let error = service
        .chat(
            Uuid::new_v4(),
            &ChatCommand {
                message: "hello".to_owned(),
                model_override: Some("gpt-4o".to_owned()),
                goal_pillar: None,
            },
        )
        .await
        .unwrap_err();
    assert_eq!(
        error,
        AiOrchestratorError::ModelNotAllowed("gpt-4o".to_owned())
    );
    assert!(gateway.captured().is_empty());
    assert!(ledger.recorded().is_empty());
}

#[tokio::test]
async fn morning_briefing_uses_fast_tier_and_weekly_review_uses_heavy_tier() {
    let gateway = SpyGateway::new(System2Response {
        text: "A steady week.".to_owned(),
        cards: vec![CoachCard::WeeklyScorecard {
            headline: "Steady week".to_owned(),
            pillar_momentum: vec![PillarMomentum {
                pillar: "health".to_owned(),
                momentum: 72.0,
            }],
            memory_strip_days: 0,
            week_start: None,
            memory_days: Vec::new(),
            review_id: None,
        }],
        tokens_in: 55,
        tokens_out: 35,
    });
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let service = build(gateway.clone(), ledger.clone(), Vec::new());
    let user = Uuid::new_v4();

    let briefing = service
        .morning_briefing(user, Some("Hesham"))
        .await
        .unwrap();
    assert_eq!(briefing.text, "A steady week.");

    let outcome = service
        .run_weekly_review(user, Utc.with_ymd_and_hms(2026, 12, 17, 3, 0, 0).unwrap())
        .await
        .unwrap();
    let WeeklyReviewOutcome::Completed(record) = outcome else {
        panic!("expected a completed weekly review");
    };
    assert_eq!(record.week_start.to_string(), "2026-12-14");
    assert_eq!(record.cards.len(), 1);

    let captured = gateway.captured();
    assert_eq!(captured.len(), 2);
    assert_eq!(captured[0].model, "subq-savant-1.4-free");
    assert_eq!(captured[0].tier, ModelTier::Fast);
    assert_eq!(captured[0].purpose, QuotaPurpose::Interactive);
    assert_eq!(captured[1].model, "subq-savant-1.4-free");
    assert_eq!(captured[1].tier, ModelTier::Heavy);
    assert_eq!(captured[1].purpose, QuotaPurpose::WeeklyReview);
    assert_eq!(ledger.reviews().len(), 1);

    let latest = service.latest_weekly_review(user).await.unwrap();
    assert_eq!(latest, Some(record));
}

#[tokio::test]
async fn goal_scoped_tools_are_injected_and_mcp_write_cards_are_preserved() {
    let tools = vec![
        ToolDefinition {
            server: "lifeos".to_owned(),
            name: "asset_valuator".to_owned(),
            description: "Estimate resale value".to_owned(),
            input_schema: json!({"type": "object"}),
            read_only: true,
        },
        ToolDefinition {
            server: "chess".to_owned(),
            name: "log_game".to_owned(),
            description: "Record a chess result".to_owned(),
            input_schema: json!({"type": "object"}),
            read_only: false,
        },
    ];
    let gateway = SpyGateway::new(System2Response {
        text: "Approve logging the game?".to_owned(),
        cards: vec![CoachCard::McpApproval {
            server: "chess".to_owned(),
            tool: "log_game".to_owned(),
            arguments: json!({"result": "win"}),
            read_only: false,
            approval_id: None,
            expires: None,
            status: None,
        }],
        tokens_in: 30,
        tokens_out: 15,
    });
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let service = build(gateway.clone(), ledger, tools);
    let message = service
        .chat(
            Uuid::new_v4(),
            &ChatCommand {
                message: "Log today's game".to_owned(),
                model_override: None,
                goal_pillar: Some("growth".to_owned()),
            },
        )
        .await
        .unwrap();
    let captured = gateway.captured();
    assert_eq!(captured[0].tools.len(), 2);
    assert!(captured[0].tools.iter().any(|tool| !tool.read_only));
    assert_eq!(
        message.cards,
        vec![CoachCard::McpApproval {
            server: "chess".to_owned(),
            tool: "log_game".to_owned(),
            arguments: json!({"result": "win"}),
            read_only: false,
            approval_id: None,
            expires: None,
            status: None,
        }]
    );
}

#[tokio::test]
async fn weekly_review_defers_above_85_pct_and_scheduler_runs_below_threshold() {
    let gateway = SpyGateway::new(reply("Weekly synthesis."));
    let ledger = FakeLedger::with_pct(90.0, 10.0);
    let service = Arc::new(build(gateway.clone(), ledger.clone(), Vec::new()));
    let scheduler = WeeklyReviewScheduler::new(Arc::clone(&service));
    let now = Utc.with_ymd_and_hms(2026, 12, 17, 3, 0, 0).unwrap();
    let users = vec![Uuid::new_v4(), Uuid::new_v4()];

    let deferred = scheduler.run_tick(now, &users).await.unwrap();
    assert_eq!(deferred.executed, 0);
    assert_eq!(deferred.deferred, 2);
    assert!(gateway.captured().is_empty());

    *ledger.five_hour_pct.lock().unwrap() = 40.0;
    let executed = scheduler.run_tick(now, &users).await.unwrap();
    assert_eq!(executed.executed, 2);
    assert_eq!(executed.deferred, 0);
    assert_eq!(ledger.reviews().len(), 2);
}

#[tokio::test]
async fn monthly_cap_and_reserved_60_30_10_buckets_are_enforced() {
    let gateway = SpyGateway::new(reply("ok"));
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let service = build(gateway.clone(), ledger.clone(), Vec::new());
    let user = Uuid::new_v4();
    let chat = || ChatCommand {
        message: "hello".to_owned(),
        model_override: None,
        goal_pillar: None,
    };

    // Interactive bucket: open below 60%, exhausted at 60%.
    ledger.set_bucket(QuotaPurpose::Interactive, 59.9);
    assert!(service.chat(user, &chat()).await.is_ok());
    ledger.set_bucket(QuotaPurpose::Interactive, 60.0);
    assert_eq!(
        service.chat(user, &chat()).await.unwrap_err(),
        AiOrchestratorError::QuotaExhausted("interactive")
    );
    assert_eq!(
        gateway.captured().len(),
        1,
        "blocked call must not hit the gateway"
    );

    // Weekly Review bucket: exhausted at 30% (not deferred at low 5h usage).
    ledger.set_bucket(QuotaPurpose::Interactive, 0.0);
    ledger.set_bucket(QuotaPurpose::WeeklyReview, 30.0);
    let now = Utc.with_ymd_and_hms(2026, 12, 17, 3, 0, 0).unwrap();
    assert_eq!(
        service.run_weekly_review(user, now).await.unwrap_err(),
        AiOrchestratorError::QuotaExhausted("weekly_review")
    );
    assert_eq!(gateway.captured().len(), 1);

    // Monthly 100% cap blocks every purpose even when buckets have room.
    *ledger.month_pct.lock().unwrap() = 100.0;
    assert_eq!(
        service.chat(user, &chat()).await.unwrap_err(),
        AiOrchestratorError::QuotaExhausted("interactive")
    );

    // Escalation buffer: 10% reserved share.
    *ledger.month_pct.lock().unwrap() = 0.0;
    ledger.set_bucket(QuotaPurpose::Escalation, 9.9);
    assert!(service.ensure_escalation_budget(user).await.is_ok());
    ledger.set_bucket(QuotaPurpose::Escalation, 10.0);
    assert_eq!(
        service.ensure_escalation_budget(user).await.unwrap_err(),
        AiOrchestratorError::QuotaExhausted("escalation")
    );
    assert_eq!(gateway.captured().len(), 1);
}

#[tokio::test]
async fn empty_chat_message_is_rejected_without_touching_the_gateway() {
    let gateway = SpyGateway::new(reply("never"));
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let service = build(gateway.clone(), ledger, Vec::new());
    let error = service
        .chat(
            Uuid::new_v4(),
            &ChatCommand {
                message: "   ".to_owned(),
                model_override: None,
                goal_pillar: None,
            },
        )
        .await
        .unwrap_err();
    assert!(matches!(error, AiOrchestratorError::InvalidRequest(_)));
    assert!(gateway.captured().is_empty());
}

struct FailingEmbedder;

#[async_trait]
impl crate::mcp_hub::ports::ToolEmbedder for FailingEmbedder {
    async fn embed(&self, _text: &str) -> Result<Vec<f32>, lifeos_domain::mcp_hub::McpHubError> {
        Err(lifeos_domain::mcp_hub::McpHubError::Transport(
            "embedding service unreachable".to_owned(),
        ))
    }
}

struct BoundToolsStore;

#[async_trait]
impl crate::mcp_hub::ports::ToolIndexStore for BoundToolsStore {
    async fn replace_tools(
        &self,
        _user_id: Uuid,
        _server_id: Uuid,
        _tools: &[crate::mcp_hub::ports::IndexedTool],
    ) -> Result<(), lifeos_domain::mcp_hub::McpHubError> {
        Ok(())
    }

    async fn list(
        &self,
        _user_id: Uuid,
        _server_id: Uuid,
    ) -> Result<Vec<crate::mcp_hub::ports::CachedTool>, lifeos_domain::mcp_hub::McpHubError> {
        Ok(Vec::new())
    }

    async fn find(
        &self,
        _user_id: Uuid,
        _server_id: Uuid,
        _tool_name: &str,
    ) -> Result<Option<crate::mcp_hub::ports::CachedTool>, lifeos_domain::mcp_hub::McpHubError>
    {
        Ok(None)
    }

    async fn bound_tools(
        &self,
        _user_id: Uuid,
        _goal_pillar: Option<&str>,
    ) -> Result<Vec<crate::mcp_hub::ports::CachedTool>, lifeos_domain::mcp_hub::McpHubError> {
        Ok(vec![crate::mcp_hub::ports::CachedTool {
            id: Uuid::new_v4(),
            server_id: Uuid::new_v4(),
            server_name: "apple-calendar".to_owned(),
            tool_name: "list_events".to_owned(),
            description: "List calendar events".to_owned(),
            input_schema: json!({"type": "object"}),
            read_only_hint: true,
        }])
    }

    async fn top_k_semantic(
        &self,
        _user_id: Uuid,
        _query_embedding: &[f32],
        _limit: i64,
    ) -> Result<Vec<crate::mcp_hub::ports::CachedTool>, lifeos_domain::mcp_hub::McpHubError> {
        Err(lifeos_domain::mcp_hub::McpHubError::Transport(
            "semantic search must not run when embedding failed".to_owned(),
        ))
    }
}

#[tokio::test]
async fn chat_survives_embedder_outage_with_bound_tools_and_model_reply() {
    let gateway = SpyGateway::new(reply("Still answering from the base prompt."));
    let ledger = FakeLedger::with_pct(0.0, 0.0);
    let registry = Arc::new(crate::mcp_hub::McpGoalScopedToolRouter::new(
        Arc::new(BoundToolsStore),
        Arc::new(FailingEmbedder),
        5,
    ));
    let service = OrchestratorService::new(OrchestratorPorts {
        gateway: gateway.clone(),
        ledger,
        registry,
    });

    let answer = service
        .chat(
            Uuid::new_v4(),
            &ChatCommand {
                message: "what is on my calendar today?".to_owned(),
                model_override: None,
                goal_pillar: Some("career".to_owned()),
            },
        )
        .await
        .expect("chat must degrade gracefully when the embedder is down");

    assert_eq!(answer.text, "Still answering from the base prompt.");
    let requests = gateway.captured();
    assert_eq!(requests.len(), 1);
    let names: Vec<&str> = requests[0]
        .tools
        .iter()
        .map(|tool| tool.name.as_str())
        .collect();
    assert_eq!(names, vec!["list_events"]);
}
