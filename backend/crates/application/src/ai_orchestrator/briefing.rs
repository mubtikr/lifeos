//! Prompt builders and record types for Morning Briefing and the off-peak
//! Weekly Life Review (TASK-404; Doc 04 §3.1-24, §3.2).

use chrono::{DateTime, Datelike, Duration, NaiveDate, Utc};
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use serde::{Deserialize, Serialize};

/// System prompt appended to every System 2 request.
pub const COACH_SYSTEM_PROMPT: &str = "You are the LifeOS Future Self coach. Answer calmly and concisely. \
When a structured card applies, append exactly one fenced ```json``` block of the form \
{\"cards\":[{\"kind\":\"acquisition_roi\",\"free_option\":\"…\",\"paid_option\":\"…\",\"budget_check\":\"…\"}]} \
or {\"kind\":\"weekly_scorecard\",\"headline\":\"…\",\"pillar_momentum\":[{\"pillar\":\"health\",\"momentum\":72}],\"memory_strip_days\":7} \
or {\"kind\":\"supervisor_proposal\",\"title\":\"…\",\"summary\":\"…\"} \
or {\"kind\":\"mcp_approval\",\"server\":\"…\",\"tool\":\"…\",\"arguments\":{},\"read_only\":false}. \
Never repeat personal identifiers.";

/// One stored off-peak Weekly Life Review result.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct WeeklyReviewRecord {
    /// Monday of the reviewed week (UTC).
    pub week_start: NaiveDate,
    /// Heavy-tier prose summary.
    pub message: String,
    /// Structured inline cards (for example the Weekly Scorecard).
    pub cards: Vec<CoachCard>,
}

/// One cached daily Morning Briefing (`ai_briefings` row).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct BriefingRecord {
    /// Calendar day the briefing belongs to.
    pub date: NaiveDate,
    /// Fast-tier briefing prose.
    pub message: String,
    /// Structured inline cards.
    pub cards: Vec<CoachCard>,
    /// When the cached row was last generated/refreshed.
    pub updated_at: DateTime<Utc>,
}

/// Metadata attached to a deferred weekly review run (above 85% of the
/// 5-hour rolling quota window, TASK-404 AC2).
#[derive(Debug, Clone, PartialEq)]
pub struct DeferredWeeklyReview {
    /// Human-readable reason for the deferral.
    pub reason: String,
    /// 5-hour rolling window usage percentage that triggered the deferral.
    pub quota_used_pct: f64,
    /// Seconds until capacity is expected to free up (>= 0).
    pub retry_after_seconds: i64,
    /// Instant when the rolling window is expected to free capacity.
    pub resets_at: Option<DateTime<Utc>>,
}

/// Result of one off-peak weekly review run.
#[derive(Debug, Clone, PartialEq)]
pub enum WeeklyReviewOutcome {
    /// The review ran and was persisted.
    Completed(WeeklyReviewRecord),
    /// Quota is above the 85% deferral threshold; the job waits for the next
    /// off-peak slot (TASK-404 AC2).
    Deferred(DeferredWeeklyReview),
}

/// Monday (UTC) of the week containing `now`.
#[must_use]
pub fn week_start_for(now: DateTime<Utc>) -> NaiveDate {
    let date = now.date_naive();
    let days_since_monday = date.weekday().num_days_from_monday();
    date - Duration::days(i64::from(days_since_monday))
}

/// Fast-tier Morning Briefing prompt.
#[must_use]
pub fn morning_briefing_prompt(display_name: &str) -> String {
    format!(
        "Write a concise morning briefing for {display_name}: one Highlight, one prayer-aware focus block, \
         and one encouraging Evening Reflection cue. Keep it under 120 words."
    )
}

/// Heavy-tier off-peak Weekly Life Review prompt.
#[must_use]
pub fn weekly_review_prompt(week_start: NaiveDate) -> String {
    format!(
        "Produce the Weekly Life Review for the week starting {week_start}. \
         Summarise the six pillars (deen, business, career, health, finance, family, growth) \
         and return a weekly_scorecard card with per-pillar momentum in 0..100."
    )
}
