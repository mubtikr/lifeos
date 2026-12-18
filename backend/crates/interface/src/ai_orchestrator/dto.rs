//! Wire DTOs for the System 2 coach surface (TASK-404, T-P2-01; utoipa
//! `ToSchema`).

use chrono::{DateTime, Utc};
use lifeos_application::ai_orchestrator::briefing::{BriefingRecord, WeeklyReviewRecord};
use lifeos_application::ai_orchestrator::coach::{
    CoachMessagePage, CoachMessageRecord, CoachThread,
};
use lifeos_application::ai_orchestrator::service::{
    CoachChatOutcome, QuotaBucketSnapshot, QuotaSnapshot, QuotaWindowSnapshot,
};
use lifeos_domain::ai_orchestrator::cards::{
    AcquisitionRoiStructured, CoachCard, MemoryDay, PillarMomentum,
};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// `POST /api/v1/ai/coach/messages` body (T-P2-01).
#[derive(Debug, Deserialize, ToSchema)]
pub struct CoachChatRequest {
    /// User message (PII is redacted server-side before any outbound call).
    pub message: String,
    /// Optional existing thread to continue; omitted creates a new thread.
    #[serde(default)]
    pub thread_id: Option<Uuid>,
    /// Client idempotency key; repeating it replays the completed turn.
    #[serde(default)]
    pub client_message_id: Option<String>,
    /// Request Server-Sent Events (`text/event-stream`) when true.
    #[serde(default)]
    pub stream: Option<bool>,
    /// Optional active pillar context (`deen|business|career|health|finance|family|growth`).
    #[serde(default)]
    pub context_pillar: Option<String>,
    /// Optional ZDR model override (`subq-savant-1.4-free` is the default).
    #[serde(default)]
    pub model_override: Option<String>,
    /// Active goal pillar used to scope MCP tool injection.
    #[serde(default)]
    pub goal_pillar: Option<String>,
}

/// Stable structured subset of an Acquisition ROI comparison card.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct AcquisitionRoiStructuredDto {
    /// Persisted acquisition recommendation id, when one exists.
    pub recommendation_id: Option<Uuid>,
    /// Tier that resolved the waterfall (`owned`, `subscription`, `web`, `paid`).
    pub tier_resolved: Option<String>,
    /// Free option URL.
    pub free_url: Option<String>,
    /// Best-value paid option URL.
    pub paid_url: Option<String>,
    /// Exact paid option price label.
    pub paid_price: Option<String>,
    /// Whether the learning budget allows the paid option.
    pub budget_ok: Option<bool>,
    /// Decimal string remaining budget.
    pub budget_remaining: Option<String>,
    /// ISO-4217 currency of the budget snapshot.
    pub budget_currency: Option<String>,
    /// Tiers bypassed or evaluated empty along the waterfall.
    pub skipped_tiers: Vec<String>,
}

impl AcquisitionRoiStructuredDto {
    fn from_structured(structured: &AcquisitionRoiStructured) -> Self {
        Self {
            recommendation_id: structured.recommendation_id,
            tier_resolved: structured.tier_resolved.clone(),
            free_url: structured.free_url.clone(),
            paid_url: structured.paid_url.clone(),
            paid_price: structured.paid_price.clone(),
            budget_ok: structured.budget_ok,
            budget_remaining: structured.budget_remaining.clone(),
            budget_currency: structured.budget_currency.clone(),
            skipped_tiers: structured.skipped_tiers.clone(),
        }
    }
}

/// One Memory Strip day inside a Weekly Scorecard card.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct MemoryDayDto {
    /// Calendar day (`YYYY-MM-DD`).
    pub date: Option<String>,
    /// Single distinguishing sentence for the day.
    pub sentence: Option<String>,
    /// Optional thumbnail URL.
    pub thumbnail_url: Option<String>,
    /// Object-storage key of the day's photo.
    pub thumbnail_r2_key: Option<String>,
    /// Compact thumbnail reference alias.
    pub thumbnail: Option<String>,
    /// Memory anchor id the day links to.
    pub review_id: Option<Uuid>,
}

impl MemoryDayDto {
    fn from_memory_day(day: &MemoryDay) -> Self {
        Self {
            date: day.date.map(|date| date.to_string()),
            sentence: day.sentence.clone(),
            thumbnail_url: day.thumbnail_url.clone(),
            thumbnail_r2_key: day.thumbnail_r2_key.clone(),
            thumbnail: day.thumbnail.clone(),
            review_id: day.review_id,
        }
    }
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
/// (Doc 07 §6.4 #48–51; T-P2-01 stable IDs + action fields).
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
    /// Structured subset backing Acquisition ROI actions.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub structured: Option<AcquisitionRoiStructuredDto>,
    /// Persisted acquisition recommendation id (flattened structured subset).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub recommendation_id: Option<Uuid>,
    /// Tier that resolved the acquisition waterfall.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub tier_resolved: Option<String>,
    /// Free option URL.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub free_url: Option<String>,
    /// Best-value paid option URL.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub paid_url: Option<String>,
    /// Exact paid option price label.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub paid_price: Option<String>,
    /// Whether the learning budget allows the paid option.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub budget_ok: Option<bool>,
    /// Decimal string remaining learning budget.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub budget_remaining: Option<String>,
    /// ISO-4217 currency of the budget snapshot.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub budget_currency: Option<String>,
    /// Tiers bypassed along the acquisition waterfall.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub skipped_tiers: Option<Vec<String>>,
    /// Week headline (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub headline: Option<String>,
    /// Per-pillar momentum summary (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub pillar_momentum: Option<Vec<PillarMomentumDto>>,
    /// Memory Strip day count (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub memory_strip_days: Option<u32>,
    /// Monday of the reviewed week (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub week_start: Option<String>,
    /// Memory Strip days with thumbnails and anchor/review ids.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub memory_days: Option<Vec<MemoryDayDto>>,
    /// Persisted weekly review id (Weekly Scorecard card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub review_id: Option<Uuid>,
    /// Proposal title (Supervisor Schedule Proposal card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub title: Option<String>,
    /// Proposal summary (Supervisor Schedule Proposal card).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub summary: Option<String>,
    /// Stable `calendar_proposals.id` for approve/shift/dismiss.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub proposal_id: Option<Uuid>,
    /// Proposed slot start instant.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub start: Option<DateTime<Utc>>,
    /// Proposed slot end instant.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub end: Option<DateTime<Utc>>,
    /// Rationale for the proposed slot.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub rationale: Option<String>,
    /// Lifecycle status (`pending|approved|shifted|dismissed`).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub status: Option<String>,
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
    /// Stable `mcp_tool_approvals.id` for confirm/deny.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub approval_id: Option<Uuid>,
    /// Expiry instant of the pending approval.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub expires: Option<DateTime<Utc>>,
}

impl CoachCardDto {
    fn empty(kind: &str) -> Self {
        Self {
            kind: kind.to_owned(),
            free_option: None,
            paid_option: None,
            budget_check: None,
            structured: None,
            recommendation_id: None,
            tier_resolved: None,
            free_url: None,
            paid_url: None,
            paid_price: None,
            budget_ok: None,
            budget_remaining: None,
            budget_currency: None,
            skipped_tiers: None,
            headline: None,
            pillar_momentum: None,
            memory_strip_days: None,
            week_start: None,
            memory_days: None,
            review_id: None,
            title: None,
            summary: None,
            proposal_id: None,
            start: None,
            end: None,
            rationale: None,
            status: None,
            server: None,
            tool: None,
            arguments: None,
            read_only: None,
            approval_id: None,
            expires: None,
        }
    }

    /// Maps one domain card to its wire DTO.
    #[must_use]
    pub fn from_card(card: &CoachCard) -> Self {
        match card {
            CoachCard::AcquisitionRoi {
                free_option,
                paid_option,
                budget_check,
                structured,
            } => {
                let structured_dto = structured
                    .as_ref()
                    .map(AcquisitionRoiStructuredDto::from_structured);
                Self {
                    free_option: Some(free_option.clone()),
                    paid_option: Some(paid_option.clone()),
                    budget_check: Some(budget_check.clone()),
                    recommendation_id: structured.as_ref().and_then(|s| s.recommendation_id),
                    tier_resolved: structured.as_ref().and_then(|s| s.tier_resolved.clone()),
                    free_url: structured.as_ref().and_then(|s| s.free_url.clone()),
                    paid_url: structured.as_ref().and_then(|s| s.paid_url.clone()),
                    paid_price: structured.as_ref().and_then(|s| s.paid_price.clone()),
                    budget_ok: structured.as_ref().and_then(|s| s.budget_ok),
                    budget_remaining: structured.as_ref().and_then(|s| s.budget_remaining.clone()),
                    budget_currency: structured.as_ref().and_then(|s| s.budget_currency.clone()),
                    skipped_tiers: structured.as_ref().map(|s| s.skipped_tiers.clone()),
                    structured: structured_dto,
                    ..Self::empty("acquisition_roi")
                }
            }
            CoachCard::WeeklyScorecard {
                headline,
                pillar_momentum,
                memory_strip_days,
                week_start,
                memory_days,
                review_id,
            } => Self {
                headline: Some(headline.clone()),
                pillar_momentum: Some(
                    pillar_momentum
                        .iter()
                        .map(PillarMomentumDto::from_momentum)
                        .collect(),
                ),
                memory_strip_days: Some(*memory_strip_days),
                week_start: week_start.map(|date| date.to_string()),
                memory_days: Some(
                    memory_days
                        .iter()
                        .map(MemoryDayDto::from_memory_day)
                        .collect(),
                ),
                review_id: *review_id,
                ..Self::empty("weekly_scorecard")
            },
            CoachCard::SupervisorProposal {
                title,
                summary,
                proposal_id,
                start,
                end,
                rationale,
                status,
            } => Self {
                title: Some(title.clone()),
                summary: Some(summary.clone()),
                proposal_id: *proposal_id,
                start: *start,
                end: *end,
                rationale: rationale.clone(),
                status: status.clone(),
                ..Self::empty("supervisor_proposal")
            },
            CoachCard::McpApproval {
                server,
                tool,
                arguments,
                read_only,
                approval_id,
                expires,
                status,
            } => Self {
                server: Some(server.clone()),
                tool: Some(tool.clone()),
                arguments: Some(arguments.clone()),
                read_only: Some(*read_only),
                approval_id: *approval_id,
                expires: *expires,
                status: status.clone(),
                ..Self::empty("mcp_approval")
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
    /// Owning thread id (persisted chat turns only).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub thread_id: Option<Uuid>,
    /// Persisted assistant message id.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub message_id: Option<Uuid>,
    /// Alias of [`Self::message_id`] for clients that name it explicitly.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub assistant_message_id: Option<Uuid>,
    /// Persisted user message id of this turn.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub user_message_id: Option<Uuid>,
    /// Effective client idempotency key.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub client_message_id: Option<String>,
    /// Assistant message creation instant.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub created_at: Option<DateTime<Utc>>,
}

impl CoachMessageDto {
    /// Builds the DTO from assistant text and domain cards.
    #[must_use]
    pub fn new(message: String, cards: &[CoachCard]) -> Self {
        Self {
            message,
            cards: cards.iter().map(CoachCardDto::from_card).collect(),
            thread_id: None,
            message_id: None,
            assistant_message_id: None,
            user_message_id: None,
            client_message_id: None,
            created_at: None,
        }
    }

    /// Builds the persisted chat DTO from a completed turn.
    #[must_use]
    pub fn from_outcome(outcome: &CoachChatOutcome) -> Self {
        Self {
            message: outcome.message.text.clone(),
            cards: outcome
                .message
                .cards
                .iter()
                .map(CoachCardDto::from_card)
                .collect(),
            thread_id: Some(outcome.thread.id),
            message_id: Some(outcome.assistant_message.id),
            assistant_message_id: Some(outcome.assistant_message.id),
            user_message_id: Some(outcome.user_message.id),
            client_message_id: Some(outcome.client_message_id.clone()),
            created_at: Some(outcome.assistant_message.created_at),
        }
    }
}

/// One thread metadata row.
#[derive(Debug, Serialize, ToSchema)]
pub struct CoachThreadDto {
    /// Thread id.
    pub id: Uuid,
    /// Optional title.
    pub title: Option<String>,
    /// Optional pillar context bound to the thread.
    pub context_pillar: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
    /// Instant of the latest message, when any.
    pub last_message_at: Option<DateTime<Utc>>,
}

impl CoachThreadDto {
    /// Maps a domain thread.
    #[must_use]
    pub fn from_thread(thread: &CoachThread) -> Self {
        Self {
            id: thread.id,
            title: thread.title.clone(),
            context_pillar: thread.context_pillar.clone(),
            created_at: thread.created_at,
            updated_at: thread.updated_at,
            last_message_at: thread.last_message_at,
        }
    }
}

/// `GET /api/v1/ai/coach/threads` payload.
#[derive(Debug, Serialize, ToSchema)]
pub struct CoachThreadListDto {
    /// Threads ordered by most recent update.
    pub threads: Vec<CoachThreadDto>,
}

/// `POST /api/v1/ai/coach/threads` body (all fields optional).
#[derive(Debug, Default, Deserialize, ToSchema)]
pub struct CreateCoachThreadRequest {
    /// Optional thread title.
    #[serde(default)]
    pub title: Option<String>,
    /// Optional pillar context.
    #[serde(default)]
    pub context_pillar: Option<String>,
}

/// One persisted message in a thread history page.
#[derive(Debug, Serialize, ToSchema)]
pub struct CoachThreadMessageDto {
    /// Message id.
    pub id: Uuid,
    /// Owning thread id.
    pub thread_id: Uuid,
    /// Speaker role (`user` or `assistant`).
    pub role: String,
    /// Message prose/content.
    pub content: String,
    /// Alias of [`Self::content`].
    pub message: String,
    /// Structured inline cards.
    pub cards: Vec<CoachCardDto>,
    /// Client idempotency key attached to the turn.
    pub client_message_id: Option<String>,
    /// Prompt tokens.
    pub tokens_in: u32,
    /// Completion tokens.
    pub tokens_out: u32,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

impl CoachThreadMessageDto {
    /// Maps a persisted message record.
    #[must_use]
    pub fn from_record(record: &CoachMessageRecord) -> Self {
        Self {
            id: record.id,
            thread_id: record.thread_id,
            role: record.role.as_str().to_owned(),
            content: record.content.clone(),
            message: record.content.clone(),
            cards: record.cards.iter().map(CoachCardDto::from_card).collect(),
            client_message_id: record.client_message_id.clone(),
            tokens_in: record.tokens_in,
            tokens_out: record.tokens_out,
            created_at: record.created_at,
        }
    }
}

/// One cursor-paginated thread message page.
#[derive(Debug, Serialize, ToSchema)]
pub struct CoachMessagePageDto {
    /// Messages in chronological order.
    pub messages: Vec<CoachThreadMessageDto>,
    /// Opaque cursor for the next page, when more rows exist.
    pub next_cursor: Option<String>,
}

impl CoachMessagePageDto {
    /// Maps a message page.
    #[must_use]
    pub fn from_page(page: &CoachMessagePage) -> Self {
        Self {
            messages: page
                .messages
                .iter()
                .map(CoachThreadMessageDto::from_record)
                .collect(),
            next_cursor: page.next_cursor.clone(),
        }
    }
}

/// One rolling quota window in `GET /api/v1/ai/quota`.
#[derive(Debug, Serialize, ToSchema)]
pub struct QuotaWindowDto {
    /// Window label (`5h`, `week`, `month`).
    pub window: String,
    /// Usage percentage (`0..=100+`).
    pub used_pct: f64,
    /// Tokens used in the window.
    pub used_tokens: u64,
    /// Window token cap.
    pub cap_tokens: u64,
    /// Instant the oldest usage rolls out, when known.
    pub resets_at: Option<DateTime<Utc>>,
}

impl QuotaWindowDto {
    fn from_snapshot(snapshot: &QuotaWindowSnapshot) -> Self {
        Self {
            window: snapshot.window.label().to_owned(),
            used_pct: snapshot.used_pct,
            used_tokens: snapshot.used_tokens,
            cap_tokens: snapshot.cap_tokens,
            resets_at: snapshot.resets_at,
        }
    }
}

/// One reserved quota bucket in `GET /api/v1/ai/quota`.
#[derive(Debug, Serialize, ToSchema)]
pub struct QuotaBucketDto {
    /// Purpose bucket (`interactive`, `weekly_review`, `escalation`).
    pub purpose: String,
    /// Usage percentage of the monthly pool.
    pub used_pct: f64,
    /// Reserved share of the monthly pool (60/30/10).
    pub bucket_cap_pct: u8,
    /// Remaining percentage before the bucket cap.
    pub remaining_pct: f64,
    /// Instant the monthly usage rolls out, when known.
    pub resets_at: Option<DateTime<Utc>>,
}

impl QuotaBucketDto {
    fn from_snapshot(snapshot: &QuotaBucketSnapshot) -> Self {
        Self {
            purpose: snapshot.purpose.wire_value().to_owned(),
            used_pct: snapshot.used_pct,
            bucket_cap_pct: snapshot.bucket_cap_pct,
            remaining_pct: (f64::from(snapshot.bucket_cap_pct) - snapshot.used_pct).max(0.0),
            resets_at: snapshot.resets_at,
        }
    }
}

/// `GET /api/v1/ai/quota` payload.
#[derive(Debug, Serialize, ToSchema)]
pub struct QuotaDto {
    /// Rolling windows.
    pub windows: Vec<QuotaWindowDto>,
    /// Reserved purpose buckets.
    pub buckets: Vec<QuotaBucketDto>,
    /// Weekly review deferral threshold (85%).
    pub defer_threshold_pct: f64,
}

impl QuotaDto {
    /// Maps a quota snapshot.
    #[must_use]
    pub fn from_snapshot(snapshot: &QuotaSnapshot) -> Self {
        Self {
            windows: snapshot
                .windows
                .iter()
                .map(QuotaWindowDto::from_snapshot)
                .collect(),
            buckets: snapshot
                .buckets
                .iter()
                .map(QuotaBucketDto::from_snapshot)
                .collect(),
            defer_threshold_pct: snapshot.defer_threshold_pct,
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
    /// Suggested seconds before retrying a deferred review.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub retry_after_secs: Option<u64>,
    /// Deferral threshold applied to the 5-hour window.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub defer_threshold_pct: Option<f64>,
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
