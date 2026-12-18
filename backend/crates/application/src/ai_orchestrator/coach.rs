//! Coach threads, persisted messages, context assembly and card enrichment
//! ports for T-P2-01 (Doc 04 §5, Doc 07 §6.4).

use std::fmt::Write as _;

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use uuid::Uuid;

/// Speaker role of one persisted coach message.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CoachRole {
    /// User turn.
    User,
    /// Assistant reply.
    Assistant,
}

impl CoachRole {
    /// Wire/storage string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::User => "user",
            Self::Assistant => "assistant",
        }
    }

    /// Parses a stored role string.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "user" => Some(Self::User),
            "assistant" => Some(Self::Assistant),
            _ => None,
        }
    }
}

/// One persisted coach thread (`coach_threads` row).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CoachThread {
    /// Thread id.
    pub id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Optional title (derived from the first message when omitted).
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

/// One persisted coach message (`coach_messages` row).
#[derive(Debug, Clone, PartialEq)]
pub struct CoachMessageRecord {
    /// Message id.
    pub id: Uuid,
    /// Owning thread id.
    pub thread_id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Speaker role.
    pub role: CoachRole,
    /// Message prose/content.
    pub content: String,
    /// Structured inline cards (assistant rows only).
    pub cards: Vec<CoachCard>,
    /// Client idempotency key attached to this turn.
    pub client_message_id: Option<String>,
    /// Prompt tokens reported by the gateway.
    pub tokens_in: u32,
    /// Completion tokens reported by the gateway.
    pub tokens_out: u32,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// One cursor-paginated page of thread messages.
#[derive(Debug, Clone, PartialEq)]
pub struct CoachMessagePage {
    /// Messages in chronological order.
    pub messages: Vec<CoachMessageRecord>,
    /// Opaque cursor for the next (newer) page, when more rows exist.
    pub next_cursor: Option<String>,
}

/// One idempotency lookup result for a `client_message_id`.
#[derive(Debug, Clone, PartialEq)]
pub struct CoachTurn {
    /// Owning thread.
    pub thread: CoachThread,
    /// Existing user message row.
    pub user_message: Option<CoachMessageRecord>,
    /// Existing assistant reply row (present only once completed).
    pub assistant_message: Option<CoachMessageRecord>,
}

/// Insert payload for one coach message.
#[derive(Debug, Clone, PartialEq)]
pub struct NewCoachMessage {
    /// Thread id.
    pub thread_id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Speaker role.
    pub role: CoachRole,
    /// Prose content.
    pub content: String,
    /// Structured cards.
    pub cards: Vec<CoachCard>,
    /// Client idempotency key.
    pub client_message_id: Option<String>,
    /// Prompt tokens.
    pub tokens_in: u32,
    /// Completion tokens.
    pub tokens_out: u32,
}

/// Persistence port for threads and messages, every call tenant scoped.
#[async_trait]
pub trait CoachRepository: Send + Sync {
    /// Creates one thread for `user_id`.
    async fn create_thread(
        &self,
        user_id: Uuid,
        title: Option<String>,
        context_pillar: Option<String>,
    ) -> Result<CoachThread, AiOrchestratorError>;

    /// Lists this tenant's threads, most recently updated first.
    async fn list_threads(&self, user_id: Uuid) -> Result<Vec<CoachThread>, AiOrchestratorError>;

    /// Fetches one thread owned by `user_id`.
    async fn get_thread(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
    ) -> Result<Option<CoachThread>, AiOrchestratorError>;

    /// Deletes one thread (cascading its messages); false when not owned.
    async fn delete_thread(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
    ) -> Result<bool, AiOrchestratorError>;

    /// Lists one chronological page of messages; `None` when the thread is
    /// missing or owned by another user.
    async fn list_messages(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
        cursor: Option<&str>,
        limit: usize,
    ) -> Result<Option<CoachMessagePage>, AiOrchestratorError>;

    /// Returns the most recent `limit` messages in chronological order.
    async fn recent_messages(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
        limit: usize,
    ) -> Result<Vec<CoachMessageRecord>, AiOrchestratorError>;

    /// Looks up a turn by client message idempotency key for this tenant.
    async fn find_turn_by_client_message(
        &self,
        user_id: Uuid,
        client_message_id: &str,
    ) -> Result<Option<CoachTurn>, AiOrchestratorError>;

    /// Inserts one message and touches the owning thread.
    async fn insert_message(
        &self,
        message: &NewCoachMessage,
    ) -> Result<CoachMessageRecord, AiOrchestratorError>;
}

/// One goal summary fed into the coach context.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct CoachGoalSummary {
    /// Goal title.
    pub title: String,
    /// Pillar key (deen, health, finance, …).
    pub pillar_key: String,
    /// Hierarchy level (0 = life direction … 3 = daily lever).
    pub hierarchy_level: i16,
    /// Optional metric target as decimal string.
    pub metric_target: Option<String>,
    /// Optional current metric value as decimal string.
    pub metric_current: Option<String>,
}

/// Latest weekly review summary fed into the coach context.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CoachWeeklyReviewSummary {
    /// Monday of the reviewed week.
    pub week_start: NaiveDate,
    /// Summary prose.
    pub message: String,
}

/// One memory anchor fed into the coach context.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CoachMemoryAnchorSummary {
    /// Calendar day.
    pub date: NaiveDate,
    /// Single distinguishing sentence.
    pub sentence: String,
    /// Optional energy rating (1–5).
    pub energy_rating: Option<i16>,
    /// Optional focus rating (1–5).
    pub focus_rating: Option<i16>,
}

/// One knowledge item snapshot fed into the coach context.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CoachKnowledgeSummary {
    /// Title.
    pub title: String,
    /// Item type (`book`, `course`, …).
    pub item_type: String,
    /// Progress percentage as decimal string.
    pub progress_pct: Option<String>,
    /// Topic tags.
    pub topics: Vec<String>,
}

/// Raw context snapshot assembled from the user's memory and modules.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct CoachContextSnapshot {
    /// Tier-1 core memory block markdown.
    pub core_block: Option<String>,
    /// Active season name from the identity profile.
    pub active_season: Option<String>,
    /// Anti-vision narrative from the identity profile.
    pub anti_vision: Option<String>,
    /// Identity statements from the identity profile.
    pub identity_statements: Vec<String>,
    /// Goals (already ordered by hierarchy level).
    pub goals: Vec<CoachGoalSummary>,
    /// Latest stored weekly review, if any.
    pub latest_weekly_review: Option<CoachWeeklyReviewSummary>,
    /// Recent Evening Memory Anchors.
    pub memory_anchors: Vec<CoachMemoryAnchorSummary>,
    /// Knowledge snapshot items.
    pub knowledge_items: Vec<CoachKnowledgeSummary>,
}

/// Read-only port that loads the coach context snapshot for one user.
#[async_trait]
pub trait CoachContextReader: Send + Sync {
    /// Loads all context sources for `user_id`.
    async fn load_coach_context(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<CoachContextSnapshot, AiOrchestratorError>;
}

/// Renders the deterministic context block injected before the LLM call.
///
/// An empty snapshot (or a snapshot whose only section is filtered out by
/// `context_pillar`) renders to an empty string so no empty section headers
/// are sent outbound.
#[must_use]
#[allow(clippy::too_many_lines)] // linear deterministic section assembly
pub fn render_coach_context(
    snapshot: &CoachContextSnapshot,
    context_pillar: Option<&str>,
) -> String {
    let mut sections: Vec<String> = Vec::new();
    let core = snapshot
        .core_block
        .as_deref()
        .map(str::trim)
        .filter(|text| !text.is_empty());
    if let Some(core) = core {
        sections.push(format!("## Tier-1 Memory\n{core}"));
    }
    let mut profile: Vec<String> = Vec::new();
    if let Some(season) = snapshot
        .active_season
        .as_deref()
        .map(str::trim)
        .filter(|text| !text.is_empty())
    {
        profile.push(format!("Active season: {season}"));
    }
    if let Some(anti_vision) = snapshot
        .anti_vision
        .as_deref()
        .map(str::trim)
        .filter(|text| !text.is_empty())
    {
        profile.push(format!("Anti-vision: {anti_vision}"));
    }
    let statements = snapshot
        .identity_statements
        .iter()
        .map(|statement| statement.trim())
        .filter(|statement| !statement.is_empty())
        .collect::<Vec<_>>()
        .join("; ");
    if !statements.is_empty() {
        profile.push(format!("Identity: {statements}"));
    }
    if !profile.is_empty() {
        sections.push(format!(
            "## Active Season & Profile\n{}",
            profile.join("\n")
        ));
    }
    let pillar_filter = context_pillar
        .map(str::trim)
        .filter(|pillar| !pillar.is_empty())
        .map(str::to_ascii_lowercase);
    let goals: Vec<&CoachGoalSummary> = snapshot
        .goals
        .iter()
        .filter(|goal| {
            pillar_filter
                .as_deref()
                .is_none_or(|pillar| goal.pillar_key.eq_ignore_ascii_case(pillar))
        })
        .collect();
    if !goals.is_empty() {
        let lines = goals
            .iter()
            .map(|goal| {
                let mut line = format!(
                    "- [{} L{}] {}",
                    goal.pillar_key, goal.hierarchy_level, goal.title
                );
                match (&goal.metric_current, &goal.metric_target) {
                    (Some(current), Some(target)) => {
                        let _ = write!(line, " (current {current} / target {target})");
                    }
                    (None, Some(target)) => {
                        let _ = write!(line, " (target {target})");
                    }
                    _ => {}
                }
                line
            })
            .collect::<Vec<_>>()
            .join("\n");
        sections.push(format!("## Goals\n{lines}"));
    }
    if let Some(review) = &snapshot.latest_weekly_review {
        let message = review.message.trim();
        let body = if message.is_empty() {
            format!("Week of {}", review.week_start)
        } else {
            format!("Week of {}: {message}", review.week_start)
        };
        sections.push(format!("## Latest Weekly Review\n{body}"));
    }
    if !snapshot.memory_anchors.is_empty() {
        let lines = snapshot
            .memory_anchors
            .iter()
            .map(|anchor| {
                let mut line = format!("- {}: {}", anchor.date, anchor.sentence.trim());
                if anchor.energy_rating.is_some() || anchor.focus_rating.is_some() {
                    let energy = anchor
                        .energy_rating
                        .map_or_else(|| "-".to_owned(), |rating| rating.to_string());
                    let focus = anchor
                        .focus_rating
                        .map_or_else(|| "-".to_owned(), |rating| rating.to_string());
                    let _ = write!(line, " (energy {energy}, focus {focus})");
                }
                line
            })
            .collect::<Vec<_>>()
            .join("\n");
        sections.push(format!("## Memory Anchors\n{lines}"));
    }
    if !snapshot.knowledge_items.is_empty() {
        let lines = snapshot
            .knowledge_items
            .iter()
            .map(|item| {
                let mut line = format!("- {} ({})", item.title, item.item_type);
                if let Some(progress) = &item.progress_pct {
                    let _ = write!(line, " {progress}%");
                }
                if !item.topics.is_empty() {
                    let _ = write!(line, " [{}]", item.topics.join(", "));
                }
                line
            })
            .collect::<Vec<_>>()
            .join("\n");
        sections.push(format!("## Knowledge Snapshot\n{lines}"));
    }
    sections.join("\n\n")
}

/// Port that binds stable action IDs and live statuses onto coach cards.
#[async_trait]
pub trait CoachCardEnricher: Send + Sync {
    /// Enriches `cards` in place for `user_id`.
    async fn enrich_cards(
        &self,
        user_id: Uuid,
        cards: &mut [CoachCard],
    ) -> Result<(), AiOrchestratorError>;
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn renders_all_context_sections_deterministically_and_filters_goals_by_pillar() {
        let snapshot = CoachContextSnapshot {
            core_block: Some("Core identity facts".to_owned()),
            active_season: Some("Build season".to_owned()),
            anti_vision: Some("Drifting".to_owned()),
            identity_statements: vec!["I ship calmly".to_owned()],
            goals: vec![
                CoachGoalSummary {
                    title: "Launch LifeOS".to_owned(),
                    pillar_key: "career".to_owned(),
                    hierarchy_level: 1,
                    metric_target: Some("1.0".to_owned()),
                    metric_current: Some("0.4".to_owned()),
                },
                CoachGoalSummary {
                    title: "Run 10k".to_owned(),
                    pillar_key: "health".to_owned(),
                    hierarchy_level: 2,
                    metric_target: None,
                    metric_current: None,
                },
            ],
            latest_weekly_review: Some(CoachWeeklyReviewSummary {
                week_start: NaiveDate::from_ymd_opt(2026, 12, 14).unwrap(),
                message: "Steady momentum".to_owned(),
            }),
            memory_anchors: vec![CoachMemoryAnchorSummary {
                date: NaiveDate::from_ymd_opt(2026, 12, 16).unwrap(),
                sentence: "Finished the draft".to_owned(),
                energy_rating: Some(4),
                focus_rating: Some(5),
            }],
            knowledge_items: vec![CoachKnowledgeSummary {
                title: "Deep Work".to_owned(),
                item_type: "book".to_owned(),
                progress_pct: Some("42.00".to_owned()),
                topics: vec!["focus".to_owned()],
            }],
        };
        let rendered = render_coach_context(&snapshot, None);
        for expected in [
            "## Tier-1 Memory\nCore identity facts",
            "## Active Season & Profile\nActive season: Build season\nAnti-vision: Drifting\nIdentity: I ship calmly",
            "## Goals",
            "- [career L1] Launch LifeOS (current 0.4 / target 1.0)",
            "- [health L2] Run 10k",
            "## Latest Weekly Review\nWeek of 2026-12-14: Steady momentum",
            "## Memory Anchors\n- 2026-12-16: Finished the draft (energy 4, focus 5)",
            "## Knowledge Snapshot\n- Deep Work (book) 42.00% [focus]",
        ] {
            assert!(rendered.contains(expected), "missing {expected} in {rendered}");
        }
        let career_only = render_coach_context(&snapshot, Some("career"));
        assert!(career_only.contains("Launch LifeOS"));
        assert!(!career_only.contains("Run 10k"));
        assert_eq!(
            render_coach_context(&CoachContextSnapshot::default(), None),
            ""
        );
    }
}
