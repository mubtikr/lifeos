//! Calendar Supervisor HTTP DTOs (TASK-501; Doc 07 §3.1).

use chrono::{DateTime, Utc};
use lifeos_application::calendar_supervisor::{
    ApprovedProposal, ProposalOutcome, RebalanceOutcome, ShiftedProposal, StoredProposal,
};
use lifeos_domain::calendar_supervisor::ScoredSlot;
use lifeos_domain::connectors::calendar::LifeOsEventId;
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

use crate::connectors::calendar::dto::CalendarEventDto;

/// `POST /api/v1/calendar/proposals` body: Level 1 schedule proposal request.
#[derive(Debug, Deserialize, ToSchema)]
pub struct ProposeProposalRequest {
    /// Module that produced the action (e.g. `time_focus`, `finance_assets`).
    pub source_module: String,
    /// Action title shown on the Schedule Proposal Card.
    pub title: String,
    /// One of `deep_creative`, `operational_work`, `light_admin`,
    /// `physical_errand`, `social_relational`.
    pub cognitive_profile: String,
    /// Action duration in minutes (15-minute multiple, 15..=480; default 60).
    pub duration_minutes: Option<u16>,
    /// Optional GoalImpact as an exact decimal string (0.1–1.0).
    pub goal_impact: Option<String>,
    /// Optional pillar key (`deen`, `business`, `career`, `health`,
    /// `finance`, `family`, `growth`).
    pub pillar: Option<String>,
}

/// One ranked alternative slot from the Optimal Slot Scorer.
#[derive(Debug, Serialize, ToSchema)]
pub struct ScoredSlotDto {
    /// Slot start instant (UTC), aligned to the 15-minute grid.
    pub start: DateTime<Utc>,
    /// Slot end instant (UTC).
    pub end: DateTime<Utc>,
    /// Curve compatibility for the profile (0–100).
    pub curve_fit: u8,
    /// Readiness compatibility for the profile (0–100).
    pub readiness_fit: u8,
    /// Combined compatibility after clustering/context adjustments (0–100).
    pub compatibility: u8,
    /// PriorityScore-weighted ranking total (exact decimal string).
    pub total: String,
}

impl From<ScoredSlot> for ScoredSlotDto {
    fn from(slot: ScoredSlot) -> Self {
        Self {
            start: slot.start,
            end: slot.end,
            curve_fit: slot.curve_fit,
            readiness_fit: slot.readiness_fit,
            compatibility: slot.compatibility,
            total: slot.total.round_dp(4).to_string(),
        }
    }
}

/// One `calendar_proposals` row shown as a Schedule Proposal Card.
#[derive(Debug, Clone, Serialize, ToSchema)]
pub struct ProposalDto {
    /// Proposal id (deterministic `lifeos_event_id` seed).
    pub id: Uuid,
    /// Module that produced the proposal.
    pub source_module: String,
    /// Proposed event title (prefixed `[LifeOS]` for Level 2 auto-blocks).
    pub title: String,
    /// Cognitive profile used to score the slot.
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
    /// Canonical `lifeos:<uuid>` ownership tag once written.
    pub lifeos_event_id: Option<String>,
}

impl From<StoredProposal> for ProposalDto {
    fn from(proposal: StoredProposal) -> Self {
        Self {
            id: proposal.id,
            source_module: proposal.source_module,
            title: proposal.title,
            cognitive_profile: proposal.cognitive_profile,
            proposed_start: proposal.proposed_start,
            proposed_end: proposal.proposed_end,
            rationale: proposal.rationale,
            status: proposal.status,
            external_event_id: proposal.external_event_id,
            lifeos_event_id: proposal
                .lifeos_event_id
                .map(|id| LifeOsEventId::from_uuid(id).tag()),
        }
    }
}

/// Result of proposing a slot.
#[derive(Debug, Serialize, ToSchema)]
pub struct ProposalCreatedResponse {
    /// The persisted proposal.
    pub proposal: ProposalDto,
    /// Ranked alternative slots.
    pub candidates: Vec<ScoredSlotDto>,
    /// True when an opt-in Level 2 protective rule auto-blocked the slot.
    pub auto_blocked: bool,
}

impl From<ProposalOutcome> for ProposalCreatedResponse {
    fn from(outcome: ProposalOutcome) -> Self {
        Self {
            proposal: ProposalDto::from(outcome.proposal),
            candidates: outcome
                .candidates
                .into_iter()
                .map(ScoredSlotDto::from)
                .collect(),
            auto_blocked: outcome.auto_blocked,
        }
    }
}

/// Result of listing proposals.
#[derive(Debug, Serialize, ToSchema)]
pub struct ProposalListResponse {
    /// Proposals in proposed-start order.
    pub proposals: Vec<ProposalDto>,
}

/// Result of approving a proposal.
#[derive(Debug, Serialize, ToSchema)]
pub struct ApproveProposalResponse {
    /// The proposal after the transition and idempotent write.
    pub proposal: ProposalDto,
    /// The created (or idempotently reused) provider event.
    pub event: CalendarEventDto,
}

impl From<ApprovedProposal> for ApproveProposalResponse {
    fn from(approved: ApprovedProposal) -> Self {
        Self {
            proposal: ProposalDto::from(approved.proposal),
            event: CalendarEventDto::from(approved.event),
        }
    }
}

/// Result of shifting a proposal to the next optimal slot.
#[derive(Debug, Serialize, ToSchema)]
pub struct ShiftProposalResponse {
    /// The proposal whose slot was replaced.
    pub previous_proposal_id: Uuid,
    /// Status the previous proposal moved to (`shifted`).
    pub previous_status: String,
    /// The new pending proposal.
    pub proposal: ProposalDto,
    /// Ranked alternative slots for the new proposal.
    pub candidates: Vec<ScoredSlotDto>,
}

impl From<ShiftedProposal> for ShiftProposalResponse {
    fn from(shifted: ShiftedProposal) -> Self {
        Self {
            previous_proposal_id: shifted.previous_id,
            previous_status: shifted.previous_status,
            proposal: ProposalDto::from(shifted.proposal),
            candidates: shifted
                .candidates
                .into_iter()
                .map(ScoredSlotDto::from)
                .collect(),
        }
    }
}

/// `POST /api/v1/calendar/rebalance` body.
#[derive(Debug, Deserialize, ToSchema, Default)]
pub struct RebalanceRequest {
    /// Optional `YYYY-MM-DD` local day inside the 7-day horizon (defaults to
    /// the next 24 hours from now).
    pub date: Option<String>,
}

/// One shifted entry of a Day Rebalance Plan.
#[derive(Debug, Serialize, ToSchema)]
pub struct RebalanceShiftDto {
    /// Proposal whose slot was replaced.
    pub previous_proposal_id: Uuid,
    /// The new pending proposal at the next optimal slot.
    pub proposal: ProposalDto,
}

/// Day Rebalance Plan outcome.
#[derive(Debug, Serialize, ToSchema)]
pub struct RebalanceResponse {
    /// Whether a collision or Readiness < 50% triggered the plan.
    pub triggered: bool,
    /// Human-readable trigger reason when triggered.
    pub reason: Option<String>,
    /// Shifted pending proposals.
    pub shifts: Vec<RebalanceShiftDto>,
}

impl From<RebalanceOutcome> for RebalanceResponse {
    fn from(outcome: RebalanceOutcome) -> Self {
        Self {
            triggered: outcome.triggered,
            reason: outcome.reason,
            shifts: outcome
                .shifts
                .into_iter()
                .map(|shifted| RebalanceShiftDto {
                    previous_proposal_id: shifted.previous_id,
                    proposal: ProposalDto::from(shifted.proposal),
                })
                .collect(),
        }
    }
}

/// `GET /api/v1/calendar/proposals` query parameters.
#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct ProposalListQuery {
    /// Optional status filter (`pending|approved|shifted|dismissed`).
    pub status: Option<String>,
}
