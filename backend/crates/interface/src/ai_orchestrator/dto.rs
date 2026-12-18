//! Wire DTOs for the System 2 coach surface (TASK-404; utoipa `ToSchema`).

use lifeos_application::ai_orchestrator::briefing::{BriefingRecord, WeeklyReviewRecord};
use lifeos_domain::ai_orchestrator::cards::{CoachCard, PillarMomentum};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;

/// `POST /api/v1/ai/coach/messages` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CoachChatRequest {
    /// User message (PII is redacted server-side before any outbound call).
    pub message: String,
    /// Optional ZDR model override (`deepseek-v4.1-flash` is the default).
    #[serde(default)]
    pub model_override: Option<String>,
    /// Active goal pillar used to scope MCP tool injection.
    #[serde(default)]
    pub goal_pillar: Option<String>,
}

/// One pillar's momentum inside a Weekly Scorecard card.
#[derive(Debug, Serialize, ToSchema)]
pub struct PillarMomentumDto {
    /// Pillar key (`deen`, `health`, `finance`, …).
    pub pillar: String,
    /// Momentum percentage (`0..100`).
    pub momentum: f64,
}

/// Structured inline card rendered by the Future Self Coach chat
/// (Doc 07 §6.4 #48–51; Phase 5 cards reuse the same extensible envelope).
#[derive(Debug, Serialize, ToSchema)]
pub struct CoachCardDto {
    /// Card discriminator: `acquisition_roi`, `weekly_scorecard`,
    /// `supervisor_proposal` or `mcp_approval`.
    pub kind: String,
    /// Free option label (Acquisition ROI card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub free_option: Option<String>,
    /// Best-value paid option label (Acquisition ROI card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub paid_option: Option<String>,
    /// Budget check outcome (Acquisition ROI card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub budget_check: Option<String>,
    /// Week headline (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub headline: Option<String>,
    /// Per-pillar momentum summary (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub pillar_momentum: Option<Vec<PillarMomentumDto>>,
    /// Memory Strip day thumbnails (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub memory_strip_days: Option<u32>,
    /// Proposal title (Supervisor Schedule Proposal card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub title: Option<String>,
    /// Proposal summary (Supervisor Schedule Proposal card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub summary: Option<String>,
    /// MCP server name (MCP Approval card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub server: Option<String>,
    /// MCP tool name (MCP Approval card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub tool: Option<String>,
    /// JSON arguments shown before execution (MCP Approval card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub arguments: Option<serde_json::Value>,
    /// True for read-only tools (MCP Approval card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub read_only: Option<bool>,
}

impl CoachCardDto {
    /// Maps one domain card to its wire DTO.
    #[must_use]
    pub fn from_card(card: &CoachCard) -> Self {
        let empty = |kind: &str| Self {
            kind: kind.to_owned(),
            free_option: None,
            paid_option: None,
            budget_check: None,
            headline: None,
            pillar_momentum: None,
            memory_strip_days: None,
            title: None,
            summary: None,
            server: None,
            tool: None,
            arguments: None,
            read_only: None,
        };
        match card {
            CoachCard::AcquisitionRoi {
                free_option,
                paid_option,
                budget_check,
            } => Self {
                free_option: Some(free_option.clone()),
                paid_option: Some(paid_option.clone()),
                budget_check: Some(budget_check.clone()),
                ..empty("acquisition_roi")
            },
            CoachCard::WeeklyScorecard {
                headline,
                pillar_momentum,
                memory_strip_days,
            } => Self {
                headline: Some(headline.clone()),
                pillar_momentum: Some(
                    pillar_momentum
                        .iter()
                        .map(PillarMomentumDto::from_momentum)
                        .collect(),
                ),
                memory_strip_days: Some(*memory_strip_days),
                ..empty("weekly_scorecard")
            },
            CoachCard::SupervisorProposal { title, summary } => Self {
                title: Some(title.clone()),
                summary: Some(summary.clone()),
                ..empty("supervisor_proposal")
            },
            CoachCard::McpApproval {
                server,
                tool,
                arguments,
                read_only,
            } => Self {
                server: Some(server.clone()),
                tool: Some(tool.clone()),
                arguments: Some(arguments.clone()),
                read_only: Some(*read_only),
                ..empty("mcp_approval")
            },
        }
    }
}

impl PillarMomentumDto {
    fn from_momentum(momentum: &PillarMomentum) -> Self {
        Self {
            pillar: momentum.pillar.clone(),
            momentum: momentum.momentum,
        }
    }
}

/// Coach reply payload (chat + morning briefing share this shape).
#[derive(Debug, Serialize, ToSchema)]
pub struct CoachMessageDto {
    /// Assistant prose.
    pub message: String,
    /// Structured inline cards in render order.
    pub cards: Vec<CoachCardDto>,
}

impl CoachMessageDto {
    /// Builds the DTO from assistant text and domain cards.
    #[must_use]
    pub fn new(message: String, cards: &[CoachCard]) -> Self {
        Self {
            message,
            cards: cards.iter().map(CoachCardDto::from_card).collect(),
        }
    }
}

/// One stored Weekly Life Review.
#[derive(Debug, Serialize, ToSchema)]
pub struct WeeklyReviewDto {
    /// Monday of the reviewed week (`YYYY-MM-DD`).
    pub week_start: String,
    /// Heavy-tier summary prose.
    pub message: String,
    /// Structured inline cards (for example the Weekly Scorecard).
    pub cards: Vec<CoachCardDto>,
}

impl WeeklyReviewDto {
    /// Maps a stored review record.
    #[must_use]
    pub fn from_record(record: &WeeklyReviewRecord) -> Self {
        Self {
            week_start: record.week_start.to_string(),
            message: record.message.clone(),
            cards: record.cards.iter().map(CoachCardDto::from_card).collect(),
        }
    }
}

/// Manual weekly review run result.
#[derive(Debug, Serialize, ToSchema)]
pub struct WeeklyReviewRunDto {
    /// `completed` or `deferred` (above 85% of the 5-hour window — AC2).
    pub status: String,
    /// The generated review when `status` is `completed`.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub review: Option<WeeklyReviewDto>,
    /// Why the run was deferred (present when `status` is `deferred`).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub reason: Option<String>,
    /// 5-hour rolling quota usage percentage at deferral time.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub quota_used_pct: Option<f64>,
    /// Seconds until capacity is expected to free up.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub retry_after_seconds: Option<i64>,
    /// RFC 3339 instant when the rolling window frees capacity.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub resets_at: Option<String>,
}

/// Cached daily Morning Briefing payload.
#[derive(Debug, Serialize, ToSchema)]
pub struct BriefingDto {
    /// Calendar day the briefing belongs to (`YYYY-MM-DD`).
    pub date: String,
    /// Fast-tier briefing prose.
    pub message: String,
    /// Structured inline cards.
    pub cards: Vec<CoachCardDto>,
    /// True when served from the daily cache without an LLM call.
    pub cached: bool,
    /// RFC 3339 time the cached row was last generated/refreshed.
    pub generated_at: String,
}

impl BriefingDto {
    /// Maps a stored briefing record plus its cache-hit flag.
    #[must_use]
    pub fn new(record: &BriefingRecord, cached: bool) -> Self {
        Self {
            date: record.date.to_string(),
            message: record.message.clone(),
            cards: record.cards.iter().map(CoachCardDto::from_card).collect(),
            cached,
            generated_at: record.updated_at.to_rfc3339(),
        }
    }
}
