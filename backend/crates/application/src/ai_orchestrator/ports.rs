//! Ports (traits + records) for the System 2 orchestrator (TASK-404,
//! Doc 06 §2.2 hexagonal boundaries).

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::model::ModelTier;
use lifeos_domain::ai_orchestrator::quota::{QuotaCaps, QuotaPurpose, QuotaWindow};
use lifeos_domain::ai_orchestrator::tool::ToolDefinition;
use uuid::Uuid;

use super::briefing::{BriefingRecord, WeeklyReviewRecord};

/// Role of one chat message sent to the gateway.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum System2Role {
    /// System instruction.
    System,
    /// User turn.
    User,
    /// Assistant turn.
    Assistant,
}

impl System2Role {
    /// OpenAI-compatible role string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::System => "system",
            Self::User => "user",
            Self::Assistant => "assistant",
        }
    }
}

/// One message in a System 2 request (already redacted when outbound).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct System2Message {
    /// Message role.
    pub role: System2Role,
    /// Message content.
    pub content: String,
}

impl System2Message {
    /// Builds a system message.
    #[must_use]
    pub fn system(content: impl Into<String>) -> Self {
        Self {
            role: System2Role::System,
            content: content.into(),
        }
    }

    /// Builds a user message.
    #[must_use]
    pub fn user(content: impl Into<String>) -> Self {
        Self {
            role: System2Role::User,
            content: content.into(),
        }
    }

    /// Builds an assistant message (conversation history).
    #[must_use]
    pub fn assistant(content: impl Into<String>) -> Self {
        Self {
            role: System2Role::Assistant,
            content: content.into(),
        }
    }
}

/// A fully prepared outbound System 2 request.
#[derive(Debug, Clone, PartialEq)]
pub struct System2Request {
    /// ZDR model name from the allowlist.
    pub model: String,
    /// Fast or heavy tier.
    pub tier: ModelTier,
    /// Quota bucket that pays for the call.
    pub purpose: QuotaPurpose,
    /// Redacted messages.
    pub messages: Vec<System2Message>,
    /// Goal-scoped tools injected from the registry.
    pub tools: Vec<ToolDefinition>,
}

/// A parsed System 2 reply.
#[derive(Debug, Clone, PartialEq)]
pub struct System2Response {
    /// Assistant prose (card block stripped).
    pub text: String,
    /// Structured inline cards.
    pub cards: Vec<CoachCard>,
    /// Prompt tokens reported by the gateway.
    pub tokens_in: u32,
    /// Completion tokens reported by the gateway.
    pub tokens_out: u32,
}

/// Outbound System 2 gateway (the self-hosted LiteLLM proxy).
#[async_trait]
pub trait System2Gateway: Send + Sync {
    /// Sends one prepared request and parses the reply.
    async fn complete(
        &self,
        request: System2Request,
    ) -> Result<System2Response, AiOrchestratorError>;
}

/// Durable quota ledger over `ai_quota_usage` + `ai_weekly_reviews`.
#[async_trait]
pub trait QuotaLedger: Send + Sync {
    /// Records one completed System 2 call for `user_id`.
    async fn record_usage(
        &self,
        user_id: Uuid,
        purpose: QuotaPurpose,
        model: &str,
        tokens_in: u32,
        tokens_out: u32,
    ) -> Result<(), AiOrchestratorError>;

    /// Returns usage of `window` as a percentage of its cap (`0..=100+`).
    async fn window_pct(
        &self,
        user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<f64, AiOrchestratorError>;

    /// Returns this purpose's 30-day usage as a percentage of the monthly cap,
    /// compared against the reserved 60/30/10 bucket share (Doc 04 §3.1-24).
    async fn month_purpose_pct(
        &self,
        user_id: Uuid,
        purpose: QuotaPurpose,
    ) -> Result<f64, AiOrchestratorError>;

    /// Upserts this week's review for `user_id`.
    async fn save_weekly_review(
        &self,
        user_id: Uuid,
        review: &WeeklyReviewRecord,
    ) -> Result<(), AiOrchestratorError>;

    /// Latest stored review for `user_id`, if any.
    async fn latest_weekly_review(
        &self,
        user_id: Uuid,
    ) -> Result<Option<WeeklyReviewRecord>, AiOrchestratorError>;

    /// Cached Morning Briefing for `date`, when one was generated.
    async fn cached_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<BriefingRecord>, AiOrchestratorError>;

    /// Upserts the daily Morning Briefing for `date`; returns `updated_at`.
    async fn save_briefing(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        message: &str,
        cards: &[CoachCard],
    ) -> Result<DateTime<Utc>, AiOrchestratorError>;

    /// Estimated seconds until `window` frees capacity for `user_id`, when
    /// the ledger can estimate it (used by the deferred weekly-review
    /// contract).
    async fn retry_after_seconds(
        &self,
        user_id: Uuid,
        window: QuotaWindow,
    ) -> Result<Option<i64>, AiOrchestratorError>;

    /// Rolling token caps configured for this ledger.
    fn caps(&self) -> QuotaCaps {
        QuotaCaps::default()
    }

    /// When the oldest usage inside `window` rolls out of the window.
    ///
    /// `None` means there is no usage in the window (or the ledger cannot
    /// report reset instants).
    async fn window_reset_at(
        &self,
        _user_id: Uuid,
        _window: QuotaWindow,
    ) -> Result<Option<DateTime<Utc>>, AiOrchestratorError> {
        Ok(None)
    }
}

/// Goal-scoped tool registry: Phase 5 tools plug in by implementing
/// [`lifeos_domain::ai_orchestrator::tool::System2Tool`] behind this port.
#[async_trait]
pub trait ToolRegistry: Send + Sync {
    /// Returns the tenant's tools bound to the active goal/pillar
    /// (top-K applicable). Every lookup is scoped by `user_id` (Doc 06 §2.4-10).
    async fn tools_for_goal(
        &self,
        user_id: Uuid,
        goal_pillar: Option<&str>,
    ) -> Result<Vec<ToolDefinition>, AiOrchestratorError>;
}
