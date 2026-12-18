//! Calendar-supervisor use-case ports (Doc 06 §2.2): proposal persistence,
//! the two-way calendar gateway, the telemetry focus-curve source, the
//! opt-in rules reader, the identity context, and the domain-event publisher.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_domain::calendar_supervisor::{AutoRule, ScoredSlot};
use lifeos_domain::connectors::calendar::{BusyInterval, CalendarEvent};
use lifeos_domain::identity::PillarKey;
use uuid::Uuid;

use super::error::SupervisorServiceError;
use crate::connectors::calendar::{CalendarServiceError, ScheduledEvent};

/// One `calendar_proposals` row as read back from storage.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StoredProposal {
    /// Proposal id (also the deterministic `lifeos_event_id` UUID).
    pub id: Uuid,
    /// Owning user.
    pub user_id: Uuid,
    /// Module that produced the proposal.
    pub source_module: String,
    /// Proposed event title.
    pub title: String,
    /// Cognitive-profile wire label, when scored by the supervisor.
    pub cognitive_profile: Option<String>,
    /// Proposed start instant (UTC).
    pub proposed_start: DateTime<Utc>,
    /// Proposed end instant (UTC).
    pub proposed_end: DateTime<Utc>,
    /// Why this slot was chosen (card copy).
    pub rationale: Option<String>,
    /// Lifecycle status (`pending|approved|shifted|dismissed`).
    pub status: String,
    /// Provider event id after a calendar write.
    pub external_event_id: Option<String>,
    /// Deterministic LifeOS ownership UUID after a calendar write.
    pub lifeos_event_id: Option<Uuid>,
    /// Original title before any `[LifeOS]` auto-block tag (A16).
    pub source_title: Option<String>,
    /// Ranked candidate slots persisted with the proposal (A16).
    pub candidates: Vec<ScoredSlot>,
    /// Conflict metadata when raised by collision/rebalance (A16).
    pub conflict: Option<serde_json::Value>,
    /// Creation instant (A16).
    pub created_at: DateTime<Utc>,
}

/// A new pending `calendar_proposals` row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewSupervisorProposal {
    /// Service-generated id (deterministic `lifeos_event_id` seed).
    pub id: Uuid,
    /// Module that produced the proposal.
    pub source_module: String,
    /// Proposed event title.
    pub title: String,
    /// Cognitive-profile wire label.
    pub cognitive_profile: String,
    /// Proposed start instant (UTC).
    pub proposed_start: DateTime<Utc>,
    /// Proposed end instant (UTC).
    pub proposed_end: DateTime<Utc>,
    /// Card rationale.
    pub rationale: String,
    /// Initial lifecycle status (`pending`).
    pub status: String,
    /// Original title before any `[LifeOS]` auto-block tag (A16).
    pub source_title: Option<String>,
    /// Ranked candidate slots persisted with the proposal (A16).
    pub candidates: Vec<ScoredSlot>,
    /// Conflict metadata when raised by collision/rebalance (A16).
    pub conflict: Option<serde_json::Value>,
}

/// Tenanted persistence of `calendar_proposals` for the supervisor.
#[async_trait]
pub trait SupervisorProposalRepository: Send + Sync {
    /// Inserts one pending proposal row.
    async fn create(
        &self,
        user_id: Uuid,
        record: &NewSupervisorProposal,
    ) -> Result<StoredProposal, SupervisorServiceError>;
    /// Loads one proposal owned by `user_id`.
    async fn find(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<Option<StoredProposal>, SupervisorServiceError>;
    /// Lists proposals owned by `user_id`, optionally filtered by status.
    async fn list_by_status(
        &self,
        user_id: Uuid,
        status: Option<&str>,
    ) -> Result<Vec<StoredProposal>, SupervisorServiceError>;
    /// Lists proposals optionally filtered by status and proposed-start time
    /// window (`from` inclusive, `to` exclusive). Default delegates to
    /// `list_by_status` for lightweight test doubles.
    async fn list_filtered(
        &self,
        user_id: Uuid,
        status: Option<&str>,
        from: Option<DateTime<Utc>>,
        to: Option<DateTime<Utc>>,
    ) -> Result<Vec<StoredProposal>, SupervisorServiceError> {
        let rows = self.list_by_status(user_id, status).await?;
        Ok(rows
            .into_iter()
            .filter(|proposal| {
                from.is_none_or(|start| proposal.proposed_start >= start)
                    && to.is_none_or(|end| proposal.proposed_start < end)
            })
            .collect())
    }
    /// Moves a row from `from` to `to`; false when the row was not in `from`.
    async fn transition_status(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        from: &str,
        to: &str,
    ) -> Result<bool, SupervisorServiceError>;
}

/// Narrow gateway over the two-way calendar (TASK-205B) service: freebusy
/// reads for hard exclusions, listed events to identify LifeOS-owned blocks,
/// the idempotent approved-proposal write, and owned-event deletion for
/// Level 3 ripple-reschedules.
#[async_trait]
pub trait CalendarGateway: Send + Sync {
    /// Busy blocks in `[start, end)` from the provider's `freebusy.query`.
    async fn busy(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<BusyInterval>, CalendarServiceError>;
    /// Listed provider events in `[start, end)` (carries `lifeos_event_id`
    /// ownership tags so LifeOS's own blocks can be told apart from external
    /// busy intervals).
    async fn events(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<CalendarEvent>, CalendarServiceError>;
    /// Writes one approved proposal idempotently with its `lifeos_event_id`.
    async fn write_approved(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<ScheduledEvent, CalendarServiceError>;
    /// Deletes one LifeOS-owned event (ownership guardrail enforced).
    async fn delete_owned_event(
        &self,
        user_id: Uuid,
        provider_event_id: &str,
    ) -> Result<(), CalendarServiceError>;
}

/// Weighted focus minutes per local hour plus observed telemetry days.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct FocusHistogramData {
    /// Weighted focus minutes for each local hour (`[u32; 24]`).
    pub weighted_minutes_by_hour: [u32; 24],
    /// Distinct local days with any passive telemetry in the window.
    pub days_observed: u32,
}

/// Loads the learned Hourly Focus Curve inputs from passive telemetry.
#[async_trait]
pub trait FocusCurveSource: Send + Sync {
    /// Aggregates the 14 local days ending at `as_of`.
    async fn load(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
        utc_offset_seconds: i32,
    ) -> Result<FocusHistogramData, SupervisorServiceError>;
}

/// Stored prayer location and configurable prayer buffer
/// (`calendar_auto_rules.rule_type = 'prayer_auto_pause'`).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct PrayerLocation {
    /// Latitude in decimal degrees.
    pub latitude: f64,
    /// Longitude in decimal degrees.
    pub longitude: f64,
    /// Local UTC offset in whole seconds.
    pub utc_offset_seconds: i32,
    /// Configurable prayer buffer in minutes (clamped to 10–15 by the scorer).
    pub buffer_minutes: u16,
}

/// Reads the supervisor's opt-in rules and prayer location.
#[async_trait]
pub trait SupervisorRulesPort: Send + Sync {
    /// The user's stored prayer location, when configured.
    async fn prayer_location(
        &self,
        user_id: Uuid,
    ) -> Result<Option<PrayerLocation>, SupervisorServiceError>;
    /// Every `calendar_auto_rules` row for the user.
    async fn auto_rules(&self, user_id: Uuid) -> Result<Vec<AutoRule>, SupervisorServiceError>;
    /// Upserts one opt-in protective auto rule for this user (A17).
    async fn upsert_rule(
        &self,
        _user_id: Uuid,
        _rule: &AutoRule,
    ) -> Result<AutoRule, SupervisorServiceError> {
        Ok(_rule.clone())
    }
    /// Deletes one auto rule by type; false when absent (A17).
    async fn delete_rule(
        &self,
        _user_id: Uuid,
        _rule_type: &str,
    ) -> Result<bool, SupervisorServiceError> {
        Ok(false)
    }
}

/// Identity context the supervisor needs for one scoring pass: the onboarding
/// chronotype preset and the stored pillar floor statuses.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct SupervisorProfile {
    /// `identity_profiles.chronotype_preset` wire value, when set.
    pub chronotype_preset: Option<String>,
    /// `(pillar, current_floor_status)` pairs from `life_pillars`.
    pub pillar_floors: Vec<(PillarKey, Option<String>)>,
}

/// Reads the supervisor's identity context.
#[async_trait]
pub trait SupervisorProfilePort: Send + Sync {
    /// Loads the chronotype preset and pillar floors for `user_id`.
    async fn load(&self, user_id: Uuid) -> Result<SupervisorProfile, SupervisorServiceError>;
}

/// Publishes `calendar.proposal_created` domain events.
#[async_trait]
pub trait SupervisorEventPublisher: Send + Sync {
    /// Emits one proposal-created event for `proposal_id`.
    async fn proposal_created(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        title: &str,
    ) -> Result<(), SupervisorServiceError>;
}
