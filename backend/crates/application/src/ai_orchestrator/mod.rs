//! System 2 AI orchestrator use cases (TASK-404; Doc 06 §2.2 ports & services).

pub mod briefing;
pub mod coach;
pub mod ports;
pub mod service;
#[cfg(test)]
mod tests;

pub use briefing::{BriefingRecord, DeferredWeeklyReview};
pub use coach::{
    render_coach_context, CoachCardEnricher, CoachContextReader, CoachContextSnapshot,
    CoachGoalSummary, CoachKnowledgeSummary, CoachMemoryAnchorSummary, CoachMessagePage,
    CoachMessageRecord, CoachRepository, CoachRole, CoachThread, CoachTurn,
    CoachWeeklyReviewSummary, NewCoachMessage,
};
pub use service::{
    BriefingView, ChatCommand, CoachChatCommand, CoachChatOutcome, CoachTurnStart,
    OrchestratorPorts, OrchestratorService, QuotaBucketSnapshot, QuotaSnapshot,
    QuotaWindowSnapshot, WeeklyReviewScheduler, DEFAULT_DEFERRED_RETRY_SECONDS,
};
