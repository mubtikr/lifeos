//! Calendar Supervisor use-case service (TASK-501; Doc 02 §2.4, Doc 04 §7).
//!
//! Orchestrates the pure domain Optimal Slot Scorer and 3-Level Trust Ladder:
//! - **Level 1 Propose & Ask (default):** scores the next 7 days, persists a
//!   `pending` `calendar_proposals` row, publishes `calendar.proposal_created`
//!   and never writes the external calendar.
//! - **Level 2 Protective Auto-Block (opt-in):** enabled `calendar_auto_rules`
//!   for the three pre-approved protective categories write a `[LifeOS]`
//!   tagged event through the idempotent approval path.
//! - **Level 3 Dynamic Ripple-Rescheduling:** an external collision or Energy
//!   Readiness below 50% produces a Day Rebalance Plan of shifted pending
//!   proposals.
//! - **Approve:** transitions `pending → approved` and delegates the
//!   idempotent calendar write to the TASK-205B calendar service.

use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, Utc};
use lifeos_domain::calendar_supervisor::{
    clamp_buffer, evaluate_auto_block, is_protective_rule, local_minute_to_utc, needs_rebalance,
    tag_lifeos_title, AutoBlockPlan, AutoRule, CognitiveProfile, HourlyFocusCurve,
    OptimalSlotScorer, ScorableAction, ScoredSlot, ScorerInputs, SleepWindow, COLD_START_MIN_DAYS,
    DEFAULT_PRAYER_BUFFER_MINUTES, DEFAULT_TOP_SLOTS, PROTECTIVE_RULE_TYPES, SCAN_HORIZON_DAYS,
};
use lifeos_domain::connectors::calendar::BusyInterval;
use lifeos_domain::health_habits::SleepNight;
use lifeos_domain::identity::{ChronotypePreset, PillarKey};
use lifeos_domain::prayer::{CalculationMethod, Coordinates, PrayerTimes, UtcOffsetSeconds};
use lifeos_domain::priority::{
    floor_status_from_stored, score as priority_score, PillarFloors, PillarSupport, PriorityAction,
};
use rust_decimal::Decimal;
use uuid::Uuid;

use crate::connectors::calendar::CalendarServiceError;
use crate::connectors::ports::ConnectorClock;
use crate::health_habits::ports::{DailyReadinessRepository, ReadinessWindowPort};

use super::error::SupervisorServiceError;
use super::ports::{
    CalendarGateway, FocusCurveSource, NewSupervisorProposal, PrayerLocation, StoredProposal,
    SupervisorEventPublisher, SupervisorProfilePort, SupervisorProposalRepository,
    SupervisorRulesPort,
};

/// Proposal status: waiting for the user's decision (Level 1 default).
pub const PROPOSAL_PENDING: &str = "pending";
/// Proposal status: approved and written (or being written) to the calendar.
pub const PROPOSAL_APPROVED: &str = "approved";
/// Proposal status: replaced by a newer slot (shift or rebalance).
pub const PROPOSAL_SHIFTED: &str = "shifted";
/// Proposal status: dismissed by the user.
pub const PROPOSAL_DISMISSED: &str = "dismissed";
/// Every legal `calendar_proposals.status` value.
pub const PROPOSAL_STATUSES: [&str; 4] = [
    PROPOSAL_PENDING,
    PROPOSAL_APPROVED,
    PROPOSAL_SHIFTED,
    PROPOSAL_DISMISSED,
];

/// Default Energy Readiness when no `daily_readiness` row was computed yet
/// (neutral: no friction for heavy work, Doc 04 §4.2-3).
pub const DEFAULT_READINESS: u8 = 80;
/// Default GoalImpact when the caller does not pass one (Doc 04 §4.2-1 band
/// 0.1–1.0 midpoint used for unclassified actions).
pub const DEFAULT_GOAL_IMPACT: Decimal = Decimal::from_parts(5, 0, 0, false, 1);
/// Maximum title characters (mirrors the Priority Engine title envelope).
pub const MAX_TITLE_CHARS: usize = 120;
/// Default duration when the caller omits it.
pub const DEFAULT_DURATION_MINUTES: u16 = 60;
/// Maximum accepted protective auto-rule buffer (one day).
pub const MAX_AUTO_RULE_BUFFER_MINUTES: u16 = 1_440;
/// Fallback Cairo position used until `put_prayer_location` stores one
/// (Doc 02 §6.2: Egypt → Egyptian General Authority of Survey).
pub const FALLBACK_LATITUDE: f64 = 30.0444;
/// Fallback Cairo longitude.
pub const FALLBACK_LONGITUDE: f64 = 31.2357;
/// Fallback Cairo UTC offset (+02:00, Egypt has no DST).
pub const FALLBACK_UTC_OFFSET_SECONDS: i32 = 7_200;
/// Stable id used for the Priority Engine action built from a proposal.
const PRIORITY_ACTION_ID: &str = "calendar-supervisor-proposal";

/// One `POST /api/v1/calendar/proposals` command.
#[derive(Debug, Clone, PartialEq)]
pub struct ProposeCommand {
    /// Module that produced the action (e.g. `time_focus`).
    pub source_module: String,
    /// Action title shown on the proposal card.
    pub title: String,
    /// Cognitive profile matched against the focus curve.
    pub profile: CognitiveProfile,
    /// Action duration in minutes (15-minute multiple, 15..=480).
    pub duration_minutes: u16,
    /// Optional GoalImpact override (0.1–1.0).
    pub goal_impact: Option<Decimal>,
    /// Optional pillar support (full support weight 1.0).
    pub pillar: Option<PillarKey>,
}

/// Result of proposing (or shifting) a schedule slot.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProposalOutcome {
    /// The persisted proposal (pending, or approved for a Level 2 auto-block).
    pub proposal: StoredProposal,
    /// Ranked alternative slots from the Optimal Slot Scorer.
    pub candidates: Vec<ScoredSlot>,
    /// True when an opt-in protective rule auto-approved the proposal.
    pub auto_blocked: bool,
}

/// Result of approving a proposal.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ApprovedProposal {
    /// The proposal after the transition and idempotent write.
    pub proposal: StoredProposal,
    /// The created (or idempotently reused) provider event.
    pub event: lifeos_domain::connectors::calendar::CalendarEvent,
}

/// Result of one shift (Level 1 `[Shift Time]`) or rebalance entry (Level 3).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ShiftedProposal {
    /// Proposal whose slot was replaced.
    pub previous_id: Uuid,
    /// Status the previous proposal moved to (`shifted`).
    pub previous_status: String,
    /// The new pending proposal at the next optimal slot.
    pub proposal: StoredProposal,
    /// Ranked alternative slots for the new proposal.
    pub candidates: Vec<ScoredSlot>,
}

/// Result of a Level 3 Day Rebalance Plan request.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RebalanceOutcome {
    /// Whether a collision or Readiness < 50% triggered the plan.
    pub triggered: bool,
    /// Human-readable trigger reason when triggered.
    pub reason: Option<String>,
    /// Shifted pending proposals, in original start order.
    pub shifts: Vec<ShiftedProposal>,
}

/// All ports the calendar-supervisor service depends on (Doc 06 §2.2).
pub struct CalendarSupervisorPorts {
    /// `calendar_proposals` persistence.
    pub proposals: Arc<dyn SupervisorProposalRepository>,
    /// Two-way calendar gateway (freebusy + idempotent approved write).
    pub calendar: Arc<dyn CalendarGateway>,
    /// Chronotype preset and pillar floors.
    pub profile: Arc<dyn SupervisorProfilePort>,
    /// `daily_readiness` lookups.
    pub readiness: Arc<dyn DailyReadinessRepository>,
    /// Sleep telemetry nights for the sleep/wind-down window.
    pub sleep_windows: Arc<dyn ReadinessWindowPort>,
    /// Passive-telemetry Hourly Focus Curve source.
    pub focus_curve: Arc<dyn FocusCurveSource>,
    /// Opt-in rules and prayer location.
    pub rules: Arc<dyn SupervisorRulesPort>,
    /// `calendar.proposal_created` publisher.
    pub events: Arc<dyn SupervisorEventPublisher>,
    /// Injected clock.
    pub clock: Arc<dyn ConnectorClock>,
}

/// Everything needed to score one action in one pass.
struct SupervisorContext {
    now: DateTime<Utc>,
    utc_offset_seconds: i32,
    prayer_times_by_day: Vec<(NaiveDate, PrayerTimes)>,
    prayer_buffer_minutes: u16,
    sleep: SleepWindow,
    curve: HourlyFocusCurve,
    readiness: u8,
    floors: PillarFloors,
    busy: Vec<BusyInterval>,
}

/// A new pending proposal before persistence.
struct PendingDraft {
    source_module: String,
    title: String,
    source_title: Option<String>,
    profile: CognitiveProfile,
    start: DateTime<Utc>,
    end: DateTime<Utc>,
    rationale: String,
    candidates: Vec<ScoredSlot>,
    conflict: Option<serde_json::Value>,
}

/// Calendar Supervisor use-case service.
pub struct CalendarSupervisorService {
    ports: CalendarSupervisorPorts,
}

impl CalendarSupervisorService {
    /// Builds the service from its ports.
    #[must_use]
    pub fn new(ports: CalendarSupervisorPorts) -> Self {
        Self { ports }
    }

    /// Level 1 propose: scores the next 7 days, persists a `pending` proposal
    /// and emits `calendar.proposal_created`. External writes happen only for
    /// an enabled opt-in Level 2 protective rule.
    pub async fn propose(
        &self,
        user_id: Uuid,
        command: ProposeCommand,
    ) -> Result<ProposalOutcome, SupervisorServiceError> {
        let source_module = command.source_module.trim();
        if source_module.is_empty() {
            return Err(SupervisorServiceError::Validation(
                "source_module must not be blank".to_owned(),
            ));
        }
        let raw_title = command.title.trim();
        if raw_title.is_empty() || raw_title.chars().count() > MAX_TITLE_CHARS {
            return Err(SupervisorServiceError::Validation(format!(
                "title must be 1–{MAX_TITLE_CHARS} characters"
            )));
        }
        let action = ScorableAction::new(command.profile, command.duration_minutes)?;
        let now = self.ports.clock.now();
        let context = self.load_context(user_id, now).await?;
        let rules = self.ports.rules.auto_rules(user_id).await?;
        let auto_block = evaluate_auto_block(&rules, source_module);
        let title = if auto_block.is_some() {
            tag_lifeos_title(raw_title)
        } else {
            raw_title.to_owned()
        };
        if title.chars().count() > MAX_TITLE_CHARS {
            return Err(SupervisorServiceError::Validation(format!(
                "title must be 1–{MAX_TITLE_CHARS} characters after the [LifeOS] tag"
            )));
        }
        let priority = priority_total(
            command.profile,
            &title,
            command.goal_impact,
            command.pillar,
            &context.floors,
            context.readiness,
        )?;
        let candidates = score_slots(&context, action, priority, &[]);
        let Some(top) = candidates.first().cloned() else {
            return Err(SupervisorServiceError::NoAvailableSlot);
        };
        let rationale = rationale_for(
            &top,
            command.profile,
            context.readiness,
            priority,
            auto_block.as_ref(),
        );
        let proposal = self
            .create_pending(
                user_id,
                PendingDraft {
                    source_module: source_module.to_owned(),
                    title,
                    source_title: Some(raw_title.to_owned()),
                    profile: command.profile,
                    start: top.start,
                    end: top.end,
                    rationale,
                    candidates: candidates.clone(),
                    conflict: None,
                },
            )
            .await?;
        if auto_block.is_some() {
            let approved = self.approve(user_id, proposal.id).await?;
            return Ok(ProposalOutcome {
                proposal: approved.proposal,
                candidates,
                auto_blocked: true,
            });
        }
        Ok(ProposalOutcome {
            proposal,
            candidates,
            auto_blocked: false,
        })
    }

    /// Lists the user's proposals, optionally filtered by status.
    pub async fn list(
        &self,
        user_id: Uuid,
        status: Option<&str>,
    ) -> Result<Vec<StoredProposal>, SupervisorServiceError> {
        let status = status.map(str::trim);
        if let Some(status) = status {
            if !PROPOSAL_STATUSES.contains(&status) {
                return Err(SupervisorServiceError::Validation(format!(
                    "unknown proposal status '{status}'"
                )));
            }
        }
        self.ports.proposals.list_by_status(user_id, status).await
    }

    /// Lists proposals with A16 `status`, `from`, and `to` filters.
    pub async fn list_filtered(
        &self,
        user_id: Uuid,
        status: Option<&str>,
        from: Option<DateTime<Utc>>,
        to: Option<DateTime<Utc>>,
    ) -> Result<Vec<StoredProposal>, SupervisorServiceError> {
        let status = status.map(str::trim).filter(|value| !value.is_empty());
        if let Some(status) = status {
            if !PROPOSAL_STATUSES.contains(&status) {
                return Err(SupervisorServiceError::Validation(format!(
                    "unknown proposal status '{status}'"
                )));
            }
        }
        if let (Some(from), Some(to)) = (from, to) {
            if to <= from {
                return Err(SupervisorServiceError::Validation(
                    "to must be after from".to_owned(),
                ));
            }
        }
        self.ports
            .proposals
            .list_filtered(user_id, status, from, to)
            .await
    }

    /// Lists the user's opt-in protective auto rules (A17).
    pub async fn list_auto_rules(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<AutoRule>, SupervisorServiceError> {
        let rules = self.ports.rules.auto_rules(user_id).await?;
        Ok(rules
            .into_iter()
            .filter(|rule| is_protective_rule(&rule.rule_type))
            .collect())
    }

    /// Upserts one opt-in protective auto rule (A17). Only the three
    /// whitelisted protective categories are accepted.
    pub async fn upsert_auto_rule(
        &self,
        user_id: Uuid,
        rule_type: &str,
        enabled: bool,
        buffer_minutes: Option<u16>,
    ) -> Result<AutoRule, SupervisorServiceError> {
        let rule_type = rule_type.trim();
        if !is_protective_rule(rule_type) {
            return Err(SupervisorServiceError::Validation(format!(
                "rule_type must be one of {} (got '{rule_type}')",
                PROTECTIVE_RULE_TYPES.join(", ")
            )));
        }
        let buffer_minutes = buffer_minutes.unwrap_or(0);
        if buffer_minutes > MAX_AUTO_RULE_BUFFER_MINUTES {
            return Err(SupervisorServiceError::Validation(format!(
                "buffer_minutes must be at most {MAX_AUTO_RULE_BUFFER_MINUTES}"
            )));
        }
        let rule = AutoRule {
            rule_type: rule_type.to_owned(),
            enabled,
            buffer_minutes,
        };
        self.ports.rules.upsert_rule(user_id, &rule).await
    }

    /// Deletes one opt-in protective auto rule (A17).
    pub async fn delete_auto_rule(
        &self,
        user_id: Uuid,
        rule_type: &str,
    ) -> Result<bool, SupervisorServiceError> {
        let rule_type = rule_type.trim();
        if !is_protective_rule(rule_type) {
            return Err(SupervisorServiceError::Validation(format!(
                "rule_type must be one of {} (got '{rule_type}')",
                PROTECTIVE_RULE_TYPES.join(", ")
            )));
        }
        self.ports.rules.delete_rule(user_id, rule_type).await
    }

    /// Approves a proposal: `pending → approved`, then the idempotent
    /// `[LifeOS]` calendar write with `lifeos_event_id`. Replays of an
    /// already-approved proposal return the same event without a second
    /// provider insert (deterministic `lifeos:<proposal_id>`, Doc 06 §2.3-5).
    pub async fn approve(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<ApprovedProposal, SupervisorServiceError> {
        let proposal = self.load_proposal(user_id, proposal_id).await?;
        let mut transitioned_here = false;
        match proposal.status.as_str() {
            PROPOSAL_PENDING => {
                let transitioned = self
                    .ports
                    .proposals
                    .transition_status(user_id, proposal_id, PROPOSAL_PENDING, PROPOSAL_APPROVED)
                    .await?;
                if transitioned {
                    transitioned_here = true;
                } else {
                    let current = self.load_proposal(user_id, proposal_id).await?;
                    if current.status != PROPOSAL_APPROVED {
                        return Err(not_pending(&current.status, "approved"));
                    }
                }
            }
            PROPOSAL_APPROVED => {}
            other => return Err(not_pending(other, "approved")),
        }
        let scheduled = match self
            .ports
            .calendar
            .write_approved(user_id, proposal_id)
            .await
        {
            Ok(scheduled) => scheduled,
            Err(write_error) => {
                // A failed provider write must not leave the proposal approved:
                // roll back only when this call made the pending -> approved
                // transition (an already-stamped replay is left untouched).
                if transitioned_here {
                    if let Err(revert_error) = self
                        .ports
                        .proposals
                        .transition_status(
                            user_id,
                            proposal_id,
                            PROPOSAL_APPROVED,
                            PROPOSAL_PENDING,
                        )
                        .await
                    {
                        tracing::warn!(
                            %revert_error,
                            "failed to revert approval after a calendar write failure"
                        );
                    }
                }
                return Err(write_error.into());
            }
        };
        let proposal = self.load_proposal(user_id, proposal_id).await?;
        Ok(ApprovedProposal {
            proposal,
            event: scheduled.event,
        })
    }

    /// Dismisses a pending proposal (`pending → dismissed`). Dismissing an
    /// already-dismissed proposal is an idempotent no-op.
    pub async fn dismiss(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<StoredProposal, SupervisorServiceError> {
        let proposal = self.load_proposal(user_id, proposal_id).await?;
        match proposal.status.as_str() {
            PROPOSAL_PENDING => {
                let transitioned = self
                    .ports
                    .proposals
                    .transition_status(user_id, proposal_id, PROPOSAL_PENDING, PROPOSAL_DISMISSED)
                    .await?;
                if !transitioned {
                    let current = self.load_proposal(user_id, proposal_id).await?;
                    if current.status != PROPOSAL_DISMISSED {
                        return Err(not_pending(&current.status, "dismissed"));
                    }
                    return Ok(current);
                }
            }
            PROPOSAL_DISMISSED => {}
            other => return Err(not_pending(other, "dismissed")),
        }
        self.load_proposal(user_id, proposal_id).await
    }

    /// Level 1 `[Shift Time]`: re-scores the proposal excluding its current
    /// window, marks it `shifted`, and creates a new pending proposal at the
    /// next optimal slot.
    pub async fn shift(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<ShiftedProposal, SupervisorServiceError> {
        let proposal = self.load_proposal(user_id, proposal_id).await?;
        if proposal.status != PROPOSAL_PENDING {
            return Err(not_pending(&proposal.status, "shifted"));
        }
        let action = action_from_proposal(&proposal)?;
        let now = self.ports.clock.now();
        let context = self.load_context(user_id, now).await?;
        let priority = priority_total(
            action.profile,
            &proposal.title,
            None,
            None,
            &context.floors,
            context.readiness,
        )?;
        let exclude_current = [BusyInterval {
            start: proposal.proposed_start,
            end: proposal.proposed_end,
            calendar_id: None,
        }];
        let candidates = score_slots(&context, action, priority, &exclude_current);
        let Some(top) = candidates.first().cloned() else {
            return Err(SupervisorServiceError::NoAvailableSlot);
        };
        let transitioned = self
            .ports
            .proposals
            .transition_status(user_id, proposal_id, PROPOSAL_PENDING, PROPOSAL_SHIFTED)
            .await?;
        if !transitioned {
            let current = self.load_proposal(user_id, proposal_id).await?;
            return Err(not_pending(&current.status, "shifted"));
        }
        let rationale = format!(
            "Shifted from {}: {}",
            proposal.proposed_start.to_rfc3339(),
            rationale_for(&top, action.profile, context.readiness, priority, None)
        );
        let new_proposal = self
            .create_pending(
                user_id,
                PendingDraft {
                    source_module: proposal.source_module,
                    source_title: proposal.source_title,
                    title: proposal.title,
                    profile: action.profile,
                    start: top.start,
                    end: top.end,
                    rationale,
                    candidates: candidates.clone(),
                    conflict: None,
                },
            )
            .await?;
        Ok(ShiftedProposal {
            previous_id: proposal.id,
            previous_status: PROPOSAL_SHIFTED.to_owned(),
            proposal: new_proposal,
            candidates,
        })
    }

    /// Level 3 Day Rebalance Plan: triggers on an external calendar collision
    /// or Energy Readiness below 50%, shifting every affected active proposal
    /// to the next optimal slot (each as a new pending proposal).
    #[allow(clippy::too_many_lines)] // one linear orchestration: range → collision → trigger → shifts
    pub async fn rebalance(
        &self,
        user_id: Uuid,
        date: Option<NaiveDate>,
    ) -> Result<RebalanceOutcome, SupervisorServiceError> {
        let now = self.ports.clock.now();
        let context = self.load_context(user_id, now).await?;
        let today_local = local_date_of(now, context.utc_offset_seconds);
        let (range_start, range_end) = match date {
            Some(day) => {
                let last_local = local_date_of(
                    now + Duration::days(SCAN_HORIZON_DAYS - 1),
                    context.utc_offset_seconds,
                );
                if day < today_local || day > last_local {
                    return Err(SupervisorServiceError::Validation(
                        "date must fall inside the 7-day scan horizon".to_owned(),
                    ));
                }
                let next = day.succ_opt().ok_or_else(|| {
                    SupervisorServiceError::Validation("date is out of range".to_owned())
                })?;
                (
                    local_minute_to_utc(day, context.utc_offset_seconds, 0),
                    local_minute_to_utc(next, context.utc_offset_seconds, 0),
                )
            }
            None => (now, now + Duration::days(1)),
        };
        let mut active: Vec<StoredProposal> = Vec::new();
        for status in [PROPOSAL_PENDING, PROPOSAL_APPROVED] {
            for proposal in self
                .ports
                .proposals
                .list_by_status(user_id, Some(status))
                .await?
            {
                let in_range =
                    proposal.proposed_end > range_start && proposal.proposed_start < range_end;
                if in_range {
                    active.push(proposal);
                }
            }
        }
        active.sort_by(|left, right| {
            left.proposed_start
                .cmp(&right.proposed_start)
                .then_with(|| left.id.cmp(&right.id))
        });
        // Provider freebusy also reports LifeOS's own written blocks as busy;
        // separate the owned windows so a scheduled [LifeOS] block is never
        // mistaken for an external collision, while external events that
        // overlap it still count (Doc 02 §2.4-16).
        let events = self
            .ports
            .calendar
            .events(user_id, now, now + Duration::days(SCAN_HORIZON_DAYS))
            .await?;
        let owned_intervals: Vec<(DateTime<Utc>, DateTime<Utc>)> = events
            .iter()
            .filter(|event| event.lifeos_event_id.is_some())
            .map(|event| (event.start, event.end))
            .collect();
        let external_events: Vec<(DateTime<Utc>, DateTime<Utc>)> = events
            .iter()
            .filter(|event| event.lifeos_event_id.is_none())
            .map(|event| (event.start, event.end))
            .collect();
        let external_busy = subtract_owned_busy(&context.busy, &owned_intervals);
        let collides = |proposal: &StoredProposal| {
            let overlaps = |start: DateTime<Utc>, end: DateTime<Utc>| {
                start < proposal.proposed_end && proposal.proposed_start < end
            };
            external_events
                .iter()
                .any(|(start, end)| overlaps(*start, *end))
                || external_busy
                    .iter()
                    .any(|busy| overlaps(busy.start, busy.end))
        };
        let collision = active.iter().any(collides);
        let Some(trigger) = needs_rebalance(collision, context.readiness) else {
            return Ok(RebalanceOutcome {
                triggered: false,
                reason: None,
                shifts: Vec::new(),
            });
        };
        let affected: Vec<StoredProposal> = if collision {
            active.into_iter().filter(collides).collect()
        } else {
            active
        };
        let mut extra_busy: Vec<BusyInterval> = affected
            .iter()
            .map(|proposal| BusyInterval {
                start: proposal.proposed_start,
                end: proposal.proposed_end,
                calendar_id: None,
            })
            .collect();
        let reason = trigger.reason();
        let mut shifts = Vec::new();
        for proposal in affected {
            // Legacy rows without a cognitive profile cannot be re-scored.
            let Ok(action) = action_from_proposal(&proposal) else {
                continue;
            };
            let priority = priority_total(
                action.profile,
                &proposal.title,
                None,
                None,
                &context.floors,
                context.readiness,
            )?;
            let candidates = score_slots(&context, action, priority, &extra_busy);
            let Some(top) = candidates.first().cloned() else {
                continue;
            };
            let transitioned = self
                .ports
                .proposals
                .transition_status(user_id, proposal.id, &proposal.status, PROPOSAL_SHIFTED)
                .await?;
            if !transitioned {
                continue;
            }
            let rationale = format!(
                "Rebalance ({reason}): moved from {} — {}",
                proposal.proposed_start.to_rfc3339(),
                rationale_for(&top, action.profile, context.readiness, priority, None)
            );
            let new_proposal = self
                .create_pending(
                    user_id,
                    PendingDraft {
                        source_module: proposal.source_module,
                        source_title: proposal.source_title,
                        title: proposal.title,
                        profile: action.profile,
                        start: top.start,
                        end: top.end,
                        rationale,
                        candidates: candidates.clone(),
                        conflict: collision
                            .then(|| serde_json::json!({ "reason": reason.clone() })),
                    },
                )
                .await?;
            extra_busy.push(BusyInterval {
                start: new_proposal.proposed_start,
                end: new_proposal.proposed_end,
                calendar_id: None,
            });
            // A written approved block is LifeOS-owned (Ownership Guardrail
            // cleared): remove its old provider event so the slot is free once
            // the new pending proposal is approved.
            if let Some(external_event_id) = proposal.external_event_id.as_deref() {
                match self
                    .ports
                    .calendar
                    .delete_owned_event(user_id, external_event_id)
                    .await
                {
                    Ok(()) | Err(CalendarServiceError::NotFound(_)) => {}
                    Err(error) => return Err(error.into()),
                }
            }
            shifts.push(ShiftedProposal {
                previous_id: proposal.id,
                previous_status: PROPOSAL_SHIFTED.to_owned(),
                proposal: new_proposal,
                candidates,
            });
        }
        Ok(RebalanceOutcome {
            triggered: true,
            reason: Some(reason),
            shifts,
        })
    }

    async fn load_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<StoredProposal, SupervisorServiceError> {
        self.ports
            .proposals
            .find(user_id, proposal_id)
            .await?
            .ok_or_else(|| {
                SupervisorServiceError::NotFound("calendar proposal not found".to_owned())
            })
    }

    async fn create_pending(
        &self,
        user_id: Uuid,
        draft: PendingDraft,
    ) -> Result<StoredProposal, SupervisorServiceError> {
        let record = NewSupervisorProposal {
            id: Uuid::new_v4(),
            source_module: draft.source_module,
            title: draft.title,
            cognitive_profile: draft.profile.as_str().to_owned(),
            proposed_start: draft.start,
            proposed_end: draft.end,
            rationale: draft.rationale,
            status: PROPOSAL_PENDING.to_owned(),
            source_title: draft.source_title,
            candidates: draft.candidates,
            conflict: draft.conflict,
        };
        let proposal = self.ports.proposals.create(user_id, &record).await?;
        self.ports
            .events
            .proposal_created(user_id, proposal.id, &proposal.title)
            .await?;
        Ok(proposal)
    }

    async fn load_context(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<SupervisorContext, SupervisorServiceError> {
        let location = self
            .ports
            .rules
            .prayer_location(user_id)
            .await?
            .unwrap_or(PrayerLocation {
                latitude: FALLBACK_LATITUDE,
                longitude: FALLBACK_LONGITUDE,
                utc_offset_seconds: FALLBACK_UTC_OFFSET_SECONDS,
                buffer_minutes: DEFAULT_PRAYER_BUFFER_MINUTES,
            });
        let utc_offset_seconds = location.utc_offset_seconds;
        let today_local = local_date_of(now, utc_offset_seconds);
        let last_local = local_date_of(now + Duration::days(SCAN_HORIZON_DAYS), utc_offset_seconds);
        let coordinates = Coordinates::new(location.latitude, location.longitude)
            .map_err(|error| SupervisorServiceError::Validation(error.to_string()))?;
        let offset = UtcOffsetSeconds::new(i64::from(utc_offset_seconds))
            .map_err(|error| SupervisorServiceError::Validation(error.to_string()))?;
        let mut prayer_times_by_day = Vec::new();
        let mut date = today_local;
        while date <= last_local {
            let times =
                PrayerTimes::compute(coordinates, date, offset, CalculationMethod::Egyptian)
                    .map_err(|error| {
                        SupervisorServiceError::Validation(format!(
                            "prayer times unavailable for {date}: {error}"
                        ))
                    })?;
            prayer_times_by_day.push((date, times));
            date = date.succ_opt().ok_or_else(|| {
                SupervisorServiceError::Validation("date is out of range".to_owned())
            })?;
        }
        let window = self
            .ports
            .sleep_windows
            .load_window(user_id, today_local)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        let sleep = latest_sleep_window(&window.nights);
        let readiness = match self
            .ports
            .readiness
            .find(user_id, today_local)
            .await
            .map_err(|error| SupervisorServiceError::Store(error.to_string()))?
        {
            Some(stored) => stored.score.map_or(DEFAULT_READINESS, |score| {
                u8::try_from(score.clamp(0, 100)).unwrap_or(DEFAULT_READINESS)
            }),
            None => DEFAULT_READINESS,
        };
        let profile = self.ports.profile.load(user_id).await?;
        let chronotype = profile
            .chronotype_preset
            .as_deref()
            .and_then(ChronotypePreset::parse)
            .unwrap_or_default();
        let histogram = self
            .ports
            .focus_curve
            .load(user_id, today_local, utc_offset_seconds)
            .await?;
        let curve = if histogram.days_observed >= COLD_START_MIN_DAYS {
            HourlyFocusCurve::from_histogram(&histogram.weighted_minutes_by_hour)
                .unwrap_or_else(|| HourlyFocusCurve::from_chronotype(chronotype))
        } else {
            HourlyFocusCurve::from_chronotype(chronotype)
        };
        let mut floors = PillarFloors::new();
        for (pillar, status) in &profile.pillar_floors {
            floors.set(*pillar, floor_status_from_stored(status.as_deref()));
        }
        let busy = self
            .ports
            .calendar
            .busy(user_id, now, now + Duration::days(SCAN_HORIZON_DAYS))
            .await?;
        Ok(SupervisorContext {
            now,
            utc_offset_seconds,
            prayer_times_by_day,
            prayer_buffer_minutes: clamp_buffer(location.buffer_minutes),
            sleep,
            curve,
            readiness,
            floors,
            busy,
        })
    }
}

fn not_pending(status: &str, action: &str) -> SupervisorServiceError {
    SupervisorServiceError::Conflict {
        code: "proposal_not_pending",
        detail: format!("proposal is {status} and cannot be {action}"),
    }
}

fn local_date_of(instant: DateTime<Utc>, utc_offset_seconds: i32) -> NaiveDate {
    let local_seconds = instant.timestamp() + i64::from(utc_offset_seconds);
    DateTime::<Utc>::from_timestamp(local_seconds, 0)
        .map_or_else(|| instant.date_naive(), |shifted| shifted.date_naive())
}

/// Picks the most recent night that carries both onset and wake minutes,
/// independent of the query's row order (`ReadinessWindow::nights` has no
/// ordering contract); falls back to the default sleep window.
fn latest_sleep_window(nights: &[SleepNight]) -> SleepWindow {
    nights
        .iter()
        .filter_map(|night| {
            SleepWindow::from_night_onset_wake(night.onset_minute, night.wake_minute)
                .map(|window| (night.date, window))
        })
        .max_by_key(|(date, _)| *date)
        .map_or_else(SleepWindow::default_window, |(_, window)| window)
}

/// Removes LifeOS-owned event windows from provider busy intervals so only
/// external busy coverage remains. Overlapping owned blocks are subtracted
/// piecewise, preserving any external remainder.
fn subtract_owned_busy(
    busy: &[BusyInterval],
    owned: &[(DateTime<Utc>, DateTime<Utc>)],
) -> Vec<BusyInterval> {
    let mut external = Vec::new();
    for interval in busy {
        let mut segments = vec![(interval.start, interval.end)];
        for (owned_start, owned_end) in owned {
            let mut remaining = Vec::new();
            for (start, end) in segments {
                if *owned_end <= start || *owned_start >= end {
                    remaining.push((start, end));
                    continue;
                }
                if *owned_start > start {
                    remaining.push((start, *owned_start));
                }
                if *owned_end < end {
                    remaining.push((*owned_end, end));
                }
            }
            segments = remaining;
        }
        for (start, end) in segments {
            if start < end {
                external.push(BusyInterval {
                    start,
                    end,
                    calendar_id: interval.calendar_id.clone(),
                });
            }
        }
    }
    external
}

fn action_from_proposal(
    proposal: &StoredProposal,
) -> Result<ScorableAction, SupervisorServiceError> {
    let raw_profile = proposal.cognitive_profile.as_deref().ok_or_else(|| {
        SupervisorServiceError::Validation(
            "proposal has no cognitive_profile to re-score".to_owned(),
        )
    })?;
    let profile = CognitiveProfile::parse(raw_profile)?;
    let minutes = (proposal.proposed_end - proposal.proposed_start).num_minutes();
    let duration = u16::try_from(minutes).map_err(|_| {
        SupervisorServiceError::Validation("proposal duration is out of range".to_owned())
    })?;
    Ok(ScorableAction::new(profile, duration)?)
}

fn priority_total(
    profile: CognitiveProfile,
    title: &str,
    goal_impact: Option<Decimal>,
    pillar: Option<PillarKey>,
    floors: &PillarFloors,
    readiness: u8,
) -> Result<Decimal, SupervisorServiceError> {
    let goal_impact = goal_impact.unwrap_or(DEFAULT_GOAL_IMPACT);
    let mut supports = Vec::new();
    if let Some(pillar) = pillar {
        supports.push(
            PillarSupport::new(pillar, Decimal::ONE)
                .map_err(|error| SupervisorServiceError::Validation(error.to_string()))?,
        );
    }
    let action = PriorityAction::new(
        PRIORITY_ACTION_ID,
        title,
        goal_impact,
        supports,
        profile.cognitive_load(),
    )
    .map_err(|error| SupervisorServiceError::Validation(error.to_string()))?;
    Ok(priority_score(&action, floors, readiness).total)
}

fn score_slots(
    context: &SupervisorContext,
    action: ScorableAction,
    priority: Decimal,
    extra_busy: &[BusyInterval],
) -> Vec<ScoredSlot> {
    let mut busy = context.busy.clone();
    busy.extend_from_slice(extra_busy);
    let inputs = ScorerInputs {
        now: context.now,
        utc_offset_seconds: context.utc_offset_seconds,
        busy,
        prayer_times_by_day: context.prayer_times_by_day.clone(),
        prayer_buffer_minutes: context.prayer_buffer_minutes,
        sleep: context.sleep,
        curve: context.curve,
        readiness: context.readiness,
        priority_total: priority,
        top_n: DEFAULT_TOP_SLOTS,
    };
    OptimalSlotScorer::score(&action, &inputs)
}

fn rationale_for(
    slot: &ScoredSlot,
    profile: CognitiveProfile,
    readiness: u8,
    priority_total: Decimal,
    auto_block: Option<&AutoBlockPlan>,
) -> String {
    let base = format!(
        "{} slot chosen by the Optimal Slot Scorer: curve fit {}/100, readiness {} (fit {}/100), priority {}; free of prayer windows, sleep hours and busy calendar events",
        profile.as_str(),
        slot.curve_fit,
        readiness,
        slot.readiness_fit,
        priority_total.round_dp(4)
    );
    match auto_block {
        Some(plan) => format!(
            "{base}; auto-blocked by opt-in rule '{}' (buffer {} min)",
            plan.rule_type, plan.buffer_minutes
        ),
        None => base,
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::sync::atomic::{AtomicBool, Ordering};
    use std::sync::Mutex;

    use async_trait::async_trait;
    use chrono::TimeZone;
    use lifeos_domain::calendar_supervisor::AutoRule;
    use lifeos_domain::connectors::calendar::{CalendarEvent, LifeOsEventId};
    use lifeos_domain::health_habits::{ReadinessWindow, SleepNight};

    use super::*;
    use crate::calendar_supervisor::ports::{FocusHistogramData, SupervisorProfile};
    use crate::connectors::calendar::{CalendarServiceError, ScheduledEvent};
    use crate::health_habits::ports::StoredDailyReadiness;
    use crate::health_habits::HealthError;

    const USER: Uuid = Uuid::from_u128(7);

    #[derive(Default)]
    struct FakeRepo {
        proposals: Mutex<Vec<StoredProposal>>,
    }

    impl FakeRepo {
        fn statuses(&self) -> Vec<String> {
            self.proposals
                .lock()
                .unwrap()
                .iter()
                .map(|proposal| proposal.status.clone())
                .collect()
        }

        fn all(&self) -> Vec<StoredProposal> {
            self.proposals.lock().unwrap().clone()
        }
    }

    #[async_trait]
    impl SupervisorProposalRepository for FakeRepo {
        async fn create(
            &self,
            user_id: Uuid,
            record: &NewSupervisorProposal,
        ) -> Result<StoredProposal, SupervisorServiceError> {
            let proposal = StoredProposal {
                id: record.id,
                user_id,
                source_module: record.source_module.clone(),
                title: record.title.clone(),
                cognitive_profile: Some(record.cognitive_profile.clone()),
                proposed_start: record.proposed_start,
                proposed_end: record.proposed_end,
                rationale: Some(record.rationale.clone()),
                status: record.status.clone(),
                external_event_id: None,
                lifeos_event_id: None,
                source_title: record.source_title.clone(),
                candidates: record.candidates.clone(),
                conflict: record.conflict.clone(),
                created_at: Utc::now(),
            };
            self.proposals.lock().unwrap().push(proposal.clone());
            Ok(proposal)
        }

        async fn find(
            &self,
            user_id: Uuid,
            proposal_id: Uuid,
        ) -> Result<Option<StoredProposal>, SupervisorServiceError> {
            Ok(self
                .proposals
                .lock()
                .unwrap()
                .iter()
                .find(|proposal| proposal.id == proposal_id && proposal.user_id == user_id)
                .cloned())
        }

        async fn list_by_status(
            &self,
            user_id: Uuid,
            status: Option<&str>,
        ) -> Result<Vec<StoredProposal>, SupervisorServiceError> {
            Ok(self
                .proposals
                .lock()
                .unwrap()
                .iter()
                .filter(|proposal| proposal.user_id == user_id)
                .filter(|proposal| status.is_none_or(|status| proposal.status == status))
                .cloned()
                .collect())
        }

        async fn transition_status(
            &self,
            user_id: Uuid,
            proposal_id: Uuid,
            from: &str,
            to: &str,
        ) -> Result<bool, SupervisorServiceError> {
            let mut proposals = self.proposals.lock().unwrap();
            let Some(proposal) = proposals
                .iter_mut()
                .find(|proposal| proposal.id == proposal_id && proposal.user_id == user_id)
            else {
                return Ok(false);
            };
            if proposal.status != from {
                return Ok(false);
            }
            proposal.status = to.to_owned();
            Ok(true)
        }
    }

    #[derive(Default)]
    struct FakeGateway {
        repo: Option<Arc<FakeRepo>>,
        busy: Mutex<Vec<BusyInterval>>,
        busy_calls: Mutex<u32>,
        writes: Mutex<u32>,
        inserts: Mutex<u32>,
        events: Mutex<Vec<CalendarEvent>>,
        deleted: Mutex<Vec<String>>,
        fail_writes: AtomicBool,
    }

    impl FakeGateway {
        fn with_repo(repo: &Arc<FakeRepo>) -> Self {
            Self {
                repo: Some(Arc::clone(repo)),
                ..Self::default()
            }
        }
    }

    #[async_trait]
    impl CalendarGateway for FakeGateway {
        async fn busy(
            &self,
            _user_id: Uuid,
            _start: DateTime<Utc>,
            _end: DateTime<Utc>,
        ) -> Result<Vec<BusyInterval>, CalendarServiceError> {
            *self.busy_calls.lock().unwrap() += 1;
            Ok(self.busy.lock().unwrap().clone())
        }

        async fn events(
            &self,
            _user_id: Uuid,
            _start: DateTime<Utc>,
            _end: DateTime<Utc>,
        ) -> Result<Vec<CalendarEvent>, CalendarServiceError> {
            Ok(self.events.lock().unwrap().clone())
        }

        async fn delete_owned_event(
            &self,
            _user_id: Uuid,
            provider_event_id: &str,
        ) -> Result<(), CalendarServiceError> {
            self.deleted
                .lock()
                .unwrap()
                .push(provider_event_id.to_owned());
            self.events
                .lock()
                .unwrap()
                .retain(|event| event.provider_event_id.as_deref() != Some(provider_event_id));
            Ok(())
        }

        async fn write_approved(
            &self,
            user_id: Uuid,
            proposal_id: Uuid,
        ) -> Result<ScheduledEvent, CalendarServiceError> {
            *self.writes.lock().unwrap() += 1;
            if self.fail_writes.load(Ordering::SeqCst) {
                return Err(CalendarServiceError::NotConnected);
            }
            let repo = self.repo.as_ref().unwrap();
            let existing = repo.find(user_id, proposal_id).await.unwrap().unwrap();
            if let Some(previous_id) = existing.external_event_id.as_deref() {
                if let Some(event) = self
                    .events
                    .lock()
                    .unwrap()
                    .iter()
                    .find(|event| event.provider_event_id.as_deref() == Some(previous_id))
                    .cloned()
                {
                    return Ok(ScheduledEvent { event, proposal_id });
                }
            }
            let lifeos_event_id = LifeOsEventId::from_proposal(proposal_id);
            let next_insert = *self.inserts.lock().unwrap() + 1;
            *self.inserts.lock().unwrap() = next_insert;
            let event = CalendarEvent {
                provider_event_id: Some(format!("google-evt-{next_insert}")),
                calendar_id: Some("primary".to_owned()),
                lifeos_event_id: Some(lifeos_event_id),
                title: existing.title.clone(),
                start: existing.proposed_start,
                end: existing.proposed_end,
                notes: existing.rationale.clone(),
                location: None,
                all_day: false,
            };
            self.events.lock().unwrap().push(event.clone());
            for proposal in repo.proposals.lock().unwrap().iter_mut() {
                if proposal.id == proposal_id {
                    proposal.external_event_id = event.provider_event_id.clone();
                    proposal.lifeos_event_id = Some(lifeos_event_id.as_uuid());
                }
            }
            Ok(ScheduledEvent { event, proposal_id })
        }
    }

    #[derive(Default)]
    struct FakeProfile {
        profile: Mutex<SupervisorProfile>,
    }

    #[async_trait]
    impl SupervisorProfilePort for FakeProfile {
        async fn load(&self, _user_id: Uuid) -> Result<SupervisorProfile, SupervisorServiceError> {
            Ok(self.profile.lock().unwrap().clone())
        }
    }

    struct FakeReadiness {
        score: Option<i16>,
    }

    #[async_trait]
    impl DailyReadinessRepository for FakeReadiness {
        async fn save(
            &self,
            _user_id: Uuid,
            _record: &crate::health_habits::ports::NewDailyReadiness,
        ) -> Result<(), HealthError> {
            Ok(())
        }

        async fn find(
            &self,
            _user_id: Uuid,
            date: NaiveDate,
        ) -> Result<Option<StoredDailyReadiness>, HealthError> {
            Ok(self.score.map(|score| StoredDailyReadiness {
                date,
                score: Some(score),
                is_calibrating: false,
                subjective_score: None,
                breakdown: None,
                sleep_hours: None,
                computed_at: Utc::now(),
            }))
        }
    }

    struct FakeSleep {
        window: ReadinessWindow,
    }

    #[async_trait]
    impl ReadinessWindowPort for FakeSleep {
        async fn load_window(
            &self,
            _user_id: Uuid,
            _as_of: NaiveDate,
        ) -> Result<ReadinessWindow, HealthError> {
            Ok(self.window.clone())
        }
    }

    #[derive(Default)]
    struct FakeFocusCurve {
        data: Mutex<FocusHistogramData>,
    }

    #[async_trait]
    impl FocusCurveSource for FakeFocusCurve {
        async fn load(
            &self,
            _user_id: Uuid,
            _as_of: NaiveDate,
            _utc_offset_seconds: i32,
        ) -> Result<FocusHistogramData, SupervisorServiceError> {
            Ok(self.data.lock().unwrap().clone())
        }
    }

    #[derive(Default)]
    struct FakeRules {
        location: Mutex<Option<PrayerLocation>>,
        rules: Mutex<Vec<AutoRule>>,
    }

    #[async_trait]
    impl SupervisorRulesPort for FakeRules {
        async fn prayer_location(
            &self,
            _user_id: Uuid,
        ) -> Result<Option<PrayerLocation>, SupervisorServiceError> {
            Ok(*self.location.lock().unwrap())
        }

        async fn auto_rules(
            &self,
            _user_id: Uuid,
        ) -> Result<Vec<AutoRule>, SupervisorServiceError> {
            Ok(self.rules.lock().unwrap().clone())
        }
    }

    #[derive(Default)]
    struct FakeEvents {
        emitted: Mutex<Vec<(Uuid, String)>>,
    }

    #[async_trait]
    impl SupervisorEventPublisher for FakeEvents {
        async fn proposal_created(
            &self,
            _user_id: Uuid,
            proposal_id: Uuid,
            title: &str,
        ) -> Result<(), SupervisorServiceError> {
            self.emitted
                .lock()
                .unwrap()
                .push((proposal_id, title.to_owned()));
            Ok(())
        }
    }

    struct FixedClock(DateTime<Utc>);

    impl ConnectorClock for FixedClock {
        fn now(&self) -> DateTime<Utc> {
            self.0
        }
    }

    fn empty_window() -> ReadinessWindow {
        ReadinessWindow {
            nights: Vec::new(),
            hrv: Vec::new(),
            rhr: Vec::new(),
        }
    }

    struct Fixture {
        repo: Arc<FakeRepo>,
        gateway: Arc<FakeGateway>,
        rules: Arc<FakeRules>,
        focus: Arc<FakeFocusCurve>,
        events: Arc<FakeEvents>,
        service: CalendarSupervisorService,
    }

    fn build(readiness: Option<i16>, sleep: ReadinessWindow) -> Fixture {
        let repo = Arc::new(FakeRepo::default());
        let gateway = Arc::new(FakeGateway::with_repo(&repo));
        let rules = Arc::new(FakeRules::default());
        let focus = Arc::new(FakeFocusCurve::default());
        let events = Arc::new(FakeEvents::default());
        let profile = Arc::new(FakeProfile::default());
        let service = CalendarSupervisorService::new(CalendarSupervisorPorts {
            proposals: Arc::clone(&repo) as Arc<dyn SupervisorProposalRepository>,
            calendar: Arc::clone(&gateway) as Arc<dyn CalendarGateway>,
            profile: Arc::clone(&profile) as Arc<dyn SupervisorProfilePort>,
            readiness: Arc::new(FakeReadiness { score: readiness }),
            sleep_windows: Arc::new(FakeSleep { window: sleep }),
            focus_curve: Arc::clone(&focus) as Arc<dyn FocusCurveSource>,
            rules: Arc::clone(&rules) as Arc<dyn SupervisorRulesPort>,
            events: Arc::clone(&events) as Arc<dyn SupervisorEventPublisher>,
            clock: Arc::new(FixedClock(
                Utc.with_ymd_and_hms(2026, 12, 15, 0, 0, 0).unwrap(),
            )),
        });
        Fixture {
            repo,
            gateway,
            rules,
            focus,
            events,
            service,
        }
    }

    fn default_fixture() -> Fixture {
        build(Some(86), empty_window())
    }

    fn command(profile: CognitiveProfile) -> ProposeCommand {
        ProposeCommand {
            source_module: "time_focus".to_owned(),
            title: "Build MVP checkout flow".to_owned(),
            profile,
            duration_minutes: 60,
            goal_impact: None,
            pillar: None,
        }
    }

    // ------------------------------------------------------------------
    // Level 1: Propose & Ask
    // ------------------------------------------------------------------

    #[tokio::test]
    async fn propose_persists_pending_proposal_and_emits_event_without_calendar_write() {
        let fixture = default_fixture();
        let outcome = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        assert!(!outcome.auto_blocked);
        assert_eq!(outcome.proposal.status, PROPOSAL_PENDING);
        assert_eq!(
            outcome.proposal.cognitive_profile.as_deref(),
            Some("deep_creative")
        );
        assert!(outcome
            .proposal
            .rationale
            .as_deref()
            .unwrap()
            .contains("curve fit"));
        assert!(!outcome.candidates.is_empty());
        assert_eq!(outcome.proposal.proposed_start, outcome.candidates[0].start);
        assert_eq!(
            outcome.proposal.proposed_end - outcome.proposal.proposed_start,
            Duration::minutes(60)
        );
        assert_eq!(fixture.events.emitted.lock().unwrap().len(), 1);
        assert_eq!(
            fixture.events.emitted.lock().unwrap()[0].0,
            outcome.proposal.id
        );
        // Level 1 never writes the external calendar.
        assert_eq!(*fixture.gateway.writes.lock().unwrap(), 0);
        assert_eq!(*fixture.gateway.inserts.lock().unwrap(), 0);
        assert_eq!(*fixture.gateway.busy_calls.lock().unwrap(), 1);
        assert_eq!(fixture.repo.statuses(), vec!["pending".to_owned()]);
    }

    #[tokio::test]
    async fn propose_validates_title_source_module_duration_and_goal_impact() {
        let fixture = default_fixture();
        let mut blank_source = command(CognitiveProfile::DeepCreative);
        blank_source.source_module = "  ".to_owned();
        assert!(matches!(
            fixture.service.propose(USER, blank_source).await,
            Err(SupervisorServiceError::Validation(_))
        ));
        let mut blank_title = command(CognitiveProfile::DeepCreative);
        blank_title.title = " ".to_owned();
        assert!(matches!(
            fixture.service.propose(USER, blank_title).await,
            Err(SupervisorServiceError::Validation(_))
        ));
        let mut bad_duration = command(CognitiveProfile::DeepCreative);
        bad_duration.duration_minutes = 20;
        assert!(matches!(
            fixture.service.propose(USER, bad_duration).await,
            Err(SupervisorServiceError::Domain(_))
        ));
        let mut bad_impact = command(CognitiveProfile::DeepCreative);
        bad_impact.goal_impact = Some(Decimal::new(5, 0));
        assert!(matches!(
            fixture.service.propose(USER, bad_impact).await,
            Err(SupervisorServiceError::Validation(_))
        ));
        let mut long_title = command(CognitiveProfile::DeepCreative);
        long_title.title = "x".repeat(MAX_TITLE_CHARS + 1);
        assert!(matches!(
            fixture.service.propose(USER, long_title).await,
            Err(SupervisorServiceError::Validation(_))
        ));
    }

    #[tokio::test]
    async fn propose_returns_no_available_slot_when_horizon_is_blocked() {
        let fixture = default_fixture();
        fixture.gateway.busy.lock().unwrap().push(BusyInterval {
            start: Utc.with_ymd_and_hms(2026, 12, 15, 0, 0, 0).unwrap(),
            end: Utc.with_ymd_and_hms(2026, 12, 25, 0, 0, 0).unwrap(),
            calendar_id: None,
        });
        let error = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap_err();
        assert!(matches!(error, SupervisorServiceError::NoAvailableSlot));
        assert!(fixture.repo.all().is_empty());
    }

    #[tokio::test]
    async fn propose_uses_priority_inputs_and_pillar_support() {
        let fixture = default_fixture();
        let mut cmd = command(CognitiveProfile::OperationalWork);
        cmd.goal_impact = Some(Decimal::new(90, 2));
        cmd.pillar = Some(PillarKey::Career);
        let outcome = fixture.service.propose(USER, cmd).await.unwrap();
        assert!(outcome
            .proposal
            .rationale
            .as_deref()
            .unwrap()
            .contains("priority"));
    }

    #[tokio::test]
    async fn propose_cold_start_uses_chronotype_then_day_15_uses_learned_curve() {
        let fixture = default_fixture();
        let cold = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        let local_hour = |instant: DateTime<Utc>| {
            (instant.timestamp() + 7_200)
                .div_euclid(3600)
                .rem_euclid(24)
        };
        assert!((7..=10).contains(&local_hour(cold.proposal.proposed_start)));

        // Learned curve peaking at 20:00 local with 14+ days of telemetry.
        let mut histogram = [0_u32; 24];
        histogram[20] = 240;
        *fixture.focus.data.lock().unwrap() = FocusHistogramData {
            weighted_minutes_by_hour: histogram,
            days_observed: 14,
        };
        let learned = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        assert_eq!(local_hour(learned.proposal.proposed_start), 20);

        // Below 14 days the histogram is ignored.
        *fixture.focus.data.lock().unwrap() = FocusHistogramData {
            weighted_minutes_by_hour: histogram,
            days_observed: 13,
        };
        let still_cold = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        assert!((7..=10).contains(&local_hour(still_cold.proposal.proposed_start)));
    }

    #[tokio::test]
    async fn propose_uses_configured_prayer_location_and_sleep_telemetry() {
        let fixture = default_fixture();
        *fixture.rules.location.lock().unwrap() = Some(PrayerLocation {
            latitude: 31.4175,
            longitude: 31.8144,
            utc_offset_seconds: 7_200,
            buffer_minutes: 10,
        });
        let mut sleep_window = empty_window();
        sleep_window.nights.push(SleepNight {
            date: NaiveDate::from_ymd_opt(2026, 12, 15).unwrap(),
            restorative_minutes: 420,
            deep_rem_minutes: 120,
            onset_minute: Some(22 * 60),
            wake_minute: Some(5 * 60),
        });
        let outcome = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        assert_eq!(outcome.proposal.status, PROPOSAL_PENDING);
        let local_hour = (outcome.proposal.proposed_start.timestamp() + 7_200)
            .div_euclid(3600)
            .rem_euclid(24);
        assert!(
            (5..22).contains(&local_hour),
            "proposed slot must sit outside telemetry sleep window, got {local_hour}h"
        );
    }

    // ------------------------------------------------------------------
    // Level 2: opt-in protective auto-blocks
    // ------------------------------------------------------------------

    #[tokio::test]
    async fn level_2_auto_block_only_fires_for_enabled_protective_rules() {
        let fixture = default_fixture();
        let mut cmd = command(CognitiveProfile::DeepCreative);
        cmd.source_module = "highlight_lock".to_owned();
        cmd.title = "Deep work".to_owned();

        // Rule absent → stays Level 1 pending.
        let level_one = fixture.service.propose(USER, cmd.clone()).await.unwrap();
        assert!(!level_one.auto_blocked);
        assert_eq!(level_one.proposal.status, PROPOSAL_PENDING);
        assert_eq!(level_one.proposal.title, "Deep work");
        assert_eq!(*fixture.gateway.writes.lock().unwrap(), 0);

        // Disabled rule → still Level 1.
        fixture.rules.rules.lock().unwrap().push(AutoRule {
            rule_type: "highlight_lock".to_owned(),
            enabled: false,
            buffer_minutes: 10,
        });
        let disabled = fixture.service.propose(USER, cmd.clone()).await.unwrap();
        assert!(!disabled.auto_blocked);
        assert_eq!(*fixture.gateway.writes.lock().unwrap(), 0);

        // Enabled protective rule → Level 2 [LifeOS] auto-block.
        *fixture.rules.rules.lock().unwrap() = vec![AutoRule {
            rule_type: "highlight_lock".to_owned(),
            enabled: true,
            buffer_minutes: 10,
        }];
        let auto = fixture.service.propose(USER, cmd).await.unwrap();
        assert!(auto.auto_blocked);
        assert_eq!(auto.proposal.status, PROPOSAL_APPROVED);
        assert!(auto.proposal.title.starts_with("[LifeOS] "));
        assert!(auto
            .proposal
            .rationale
            .as_deref()
            .unwrap()
            .contains("auto-blocked by opt-in rule 'highlight_lock'"));
        assert_eq!(*fixture.gateway.writes.lock().unwrap(), 1);
        assert_eq!(*fixture.gateway.inserts.lock().unwrap(), 1);
        assert_eq!(
            auto.proposal.lifeos_event_id,
            Some(auto.proposal.id),
            "lifeos_event_id is the deterministic proposal UUID"
        );
    }

    #[tokio::test]
    async fn non_protective_source_module_never_auto_blocks() {
        let fixture = default_fixture();
        fixture.rules.rules.lock().unwrap().push(AutoRule {
            rule_type: "deep_creative".to_owned(),
            enabled: true,
            buffer_minutes: 10,
        });
        let mut cmd = command(CognitiveProfile::DeepCreative);
        cmd.source_module = "deep_creative".to_owned();
        let outcome = fixture.service.propose(USER, cmd).await.unwrap();
        assert!(!outcome.auto_blocked);
        assert_eq!(outcome.proposal.status, PROPOSAL_PENDING);
        assert_eq!(*fixture.gateway.writes.lock().unwrap(), 0);
    }

    // ------------------------------------------------------------------
    // Approve (AC2) + dismiss
    // ------------------------------------------------------------------

    #[tokio::test]
    async fn approve_transitions_to_approved_and_writes_once_idempotently() {
        let fixture = default_fixture();
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        let approved = fixture
            .service
            .approve(USER, proposed.proposal.id)
            .await
            .unwrap();
        assert_eq!(approved.proposal.status, PROPOSAL_APPROVED);
        assert_eq!(
            approved.event.lifeos_event_id,
            Some(LifeOsEventId::from_proposal(proposed.proposal.id))
        );
        assert_eq!(
            approved.proposal.lifeos_event_id,
            Some(proposed.proposal.id)
        );
        assert!(approved.proposal.external_event_id.is_some());
        assert_eq!(*fixture.gateway.inserts.lock().unwrap(), 1);

        // Replay returns the same event without a second provider insert.
        let replay = fixture
            .service
            .approve(USER, proposed.proposal.id)
            .await
            .unwrap();
        assert_eq!(
            replay.event.provider_event_id,
            approved.event.provider_event_id
        );
        assert_eq!(*fixture.gateway.inserts.lock().unwrap(), 1);
        assert_eq!(fixture.repo.all().len(), 1);
    }

    #[tokio::test]
    async fn approve_rejects_non_pending_and_missing_proposals() {
        let fixture = default_fixture();
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        fixture
            .service
            .dismiss(USER, proposed.proposal.id)
            .await
            .unwrap();
        let error = fixture
            .service
            .approve(USER, proposed.proposal.id)
            .await
            .unwrap_err();
        assert!(matches!(
            error,
            SupervisorServiceError::Conflict {
                code: "proposal_not_pending",
                ..
            }
        ));
        let missing = fixture
            .service
            .approve(USER, Uuid::from_u128(999))
            .await
            .unwrap_err();
        assert!(matches!(missing, SupervisorServiceError::NotFound(_)));
        assert_eq!(*fixture.gateway.writes.lock().unwrap(), 0);
    }

    #[tokio::test]
    async fn dismiss_is_idempotent_and_rejects_approved_proposals() {
        let fixture = default_fixture();
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        let dismissed = fixture
            .service
            .dismiss(USER, proposed.proposal.id)
            .await
            .unwrap();
        assert_eq!(dismissed.status, PROPOSAL_DISMISSED);
        let again = fixture
            .service
            .dismiss(USER, proposed.proposal.id)
            .await
            .unwrap();
        assert_eq!(again.status, PROPOSAL_DISMISSED);

        let second = fixture
            .service
            .propose(USER, command(CognitiveProfile::OperationalWork))
            .await
            .unwrap();
        fixture
            .service
            .approve(USER, second.proposal.id)
            .await
            .unwrap();
        let error = fixture
            .service
            .dismiss(USER, second.proposal.id)
            .await
            .unwrap_err();
        assert!(matches!(
            error,
            SupervisorServiceError::Conflict {
                code: "proposal_not_pending",
                ..
            }
        ));
    }

    #[tokio::test]
    async fn list_filters_by_status_and_rejects_unknown_status() {
        let fixture = default_fixture();
        let first = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        fixture
            .service
            .propose(USER, command(CognitiveProfile::LightAdmin))
            .await
            .unwrap();
        fixture
            .service
            .dismiss(USER, first.proposal.id)
            .await
            .unwrap();
        assert_eq!(fixture.service.list(USER, None).await.unwrap().len(), 2);
        assert_eq!(
            fixture
                .service
                .list(USER, Some("dismissed"))
                .await
                .unwrap()
                .len(),
            1
        );
        assert_eq!(
            fixture
                .service
                .list(USER, Some("pending"))
                .await
                .unwrap()
                .len(),
            1
        );
        assert!(matches!(
            fixture.service.list(USER, Some("bogus")).await,
            Err(SupervisorServiceError::Validation(_))
        ));
    }

    // ------------------------------------------------------------------
    // Shift (Level 1 [Shift Time]) + Rebalance (Level 3)
    // ------------------------------------------------------------------

    #[tokio::test]
    async fn shift_marks_old_shifted_and_creates_pending_with_new_slot() {
        let fixture = default_fixture();
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        let shifted = fixture
            .service
            .shift(USER, proposed.proposal.id)
            .await
            .unwrap();
        assert_eq!(shifted.previous_id, proposed.proposal.id);
        assert_ne!(shifted.proposal.id, proposed.proposal.id);
        assert_eq!(shifted.proposal.status, PROPOSAL_PENDING);
        assert_ne!(
            shifted.proposal.proposed_start,
            proposed.proposal.proposed_start
        );
        assert!(shifted
            .proposal
            .rationale
            .as_deref()
            .unwrap()
            .starts_with("Shifted from "));
        let statuses: Vec<String> = fixture.repo.statuses();
        assert_eq!(statuses, vec!["shifted".to_owned(), "pending".to_owned()]);
        assert_eq!(fixture.events.emitted.lock().unwrap().len(), 2);
        // Shifting again on a shifted row is a conflict.
        let error = fixture
            .service
            .shift(USER, proposed.proposal.id)
            .await
            .unwrap_err();
        assert!(matches!(error, SupervisorServiceError::Conflict { .. }));
    }

    #[tokio::test]
    async fn shift_requires_cognitive_profile() {
        let fixture = default_fixture();
        let id = Uuid::from_u128(55);
        fixture.repo.proposals.lock().unwrap().push(StoredProposal {
            id,
            user_id: USER,
            source_module: "time_focus".to_owned(),
            title: "Legacy".to_owned(),
            cognitive_profile: None,
            proposed_start: Utc.with_ymd_and_hms(2026, 12, 15, 8, 0, 0).unwrap(),
            proposed_end: Utc.with_ymd_and_hms(2026, 12, 15, 9, 0, 0).unwrap(),
            rationale: None,
            status: PROPOSAL_PENDING.to_owned(),
            external_event_id: None,
            lifeos_event_id: None,
            source_title: None,
            candidates: Vec::new(),
            conflict: None,
            created_at: Utc::now(),
        });
        let error = fixture.service.shift(USER, id).await.unwrap_err();
        assert!(matches!(error, SupervisorServiceError::Validation(_)));
    }

    #[tokio::test]
    async fn rebalance_does_not_trigger_when_collision_absent_and_readiness_healthy() {
        let fixture = default_fixture();
        fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        let outcome = fixture.service.rebalance(USER, None).await.unwrap();
        assert!(!outcome.triggered);
        assert!(outcome.reason.is_none());
        assert!(outcome.shifts.is_empty());
    }

    #[tokio::test]
    async fn rebalance_triggers_below_50_readiness_and_shifts_pending_proposals() {
        let fixture = build(Some(40), empty_window());
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        let outcome = fixture.service.rebalance(USER, None).await.unwrap();
        assert!(outcome.triggered);
        assert!(outcome.reason.as_deref().unwrap().contains("below 50%"));
        assert_eq!(outcome.shifts.len(), 1);
        assert_eq!(outcome.shifts[0].previous_id, proposed.proposal.id);
        assert_eq!(outcome.shifts[0].proposal.status, PROPOSAL_PENDING);
        assert!(outcome.shifts[0]
            .proposal
            .rationale
            .as_deref()
            .unwrap()
            .starts_with("Rebalance (energy readiness 40%"));
        let statuses: Vec<String> = fixture.repo.statuses();
        assert!(statuses.contains(&"shifted".to_owned()));
    }

    #[tokio::test]
    async fn rebalance_shifts_affected_slots_on_external_collision() {
        let fixture = default_fixture();
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        // External meeting lands exactly on the proposed block.
        fixture.gateway.busy.lock().unwrap().push(BusyInterval {
            start: proposed.proposal.proposed_start,
            end: proposed.proposal.proposed_end,
            calendar_id: Some("primary".to_owned()),
        });
        let outcome = fixture.service.rebalance(USER, None).await.unwrap();
        assert!(outcome.triggered);
        assert_eq!(
            outcome.reason.as_deref(),
            Some("external calendar collision detected")
        );
        assert_eq!(outcome.shifts.len(), 1);
        let moved = &outcome.shifts[0].proposal;
        assert!(
            !(proposed.proposal.proposed_start < moved.proposed_end
                && moved.proposed_start < proposed.proposal.proposed_end),
            "shifted proposal must leave the collided window"
        );
        assert!(
            !fixture
                .gateway
                .busy
                .lock()
                .unwrap()
                .iter()
                .any(|busy| { busy.start < moved.proposed_end && moved.proposed_start < busy.end }),
            "shifted proposal must not collide with busy intervals"
        );
    }

    #[tokio::test]
    async fn rebalance_with_date_scopes_the_window_and_rejects_out_of_horizon_dates() {
        let fixture = build(Some(40), empty_window());
        fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        // Next day has no active proposal → triggered by low readiness but zero shifts.
        let next_day = NaiveDate::from_ymd_opt(2026, 12, 16).unwrap();
        let outcome = fixture
            .service
            .rebalance(USER, Some(next_day))
            .await
            .unwrap();
        assert!(outcome.triggered);
        assert!(outcome.shifts.is_empty());
        let far = NaiveDate::from_ymd_opt(2027, 1, 1).unwrap();
        assert!(matches!(
            fixture.service.rebalance(USER, Some(far)).await,
            Err(SupervisorServiceError::Validation(_))
        ));
    }

    #[tokio::test]
    async fn rebalance_skips_legacy_rows_without_profile() {
        let fixture = build(Some(30), empty_window());
        fixture.repo.proposals.lock().unwrap().push(StoredProposal {
            id: Uuid::from_u128(77),
            user_id: USER,
            source_module: "time_focus".to_owned(),
            title: "Legacy approved".to_owned(),
            cognitive_profile: None,
            proposed_start: Utc.with_ymd_and_hms(2026, 12, 15, 8, 0, 0).unwrap(),
            proposed_end: Utc.with_ymd_and_hms(2026, 12, 15, 9, 0, 0).unwrap(),
            rationale: None,
            status: PROPOSAL_APPROVED.to_owned(),
            external_event_id: None,
            lifeos_event_id: None,
            source_title: None,
            candidates: Vec::new(),
            conflict: None,
            created_at: Utc::now(),
        });
        let outcome = fixture.service.rebalance(USER, None).await.unwrap();
        assert!(outcome.triggered);
        assert!(outcome.shifts.is_empty());
    }

    // ------------------------------------------------------------------
    // Bot-review regression tests: sleep ordering, write rollback, written
    // approved blocks in Level 3 rebalance.
    // ------------------------------------------------------------------

    fn night(date: (i32, u32, u32), onset: Option<i16>, wake: Option<i16>) -> SleepNight {
        SleepNight {
            date: NaiveDate::from_ymd_opt(date.0, date.1, date.2).unwrap(),
            restorative_minutes: 420,
            deep_rem_minutes: 120,
            onset_minute: onset,
            wake_minute: wake,
        }
    }

    #[test]
    fn latest_sleep_window_picks_the_newest_valid_night_independently_of_order() {
        let newest = night((2026, 12, 15), Some(22 * 60), Some(5 * 60));
        let older = night((2026, 12, 14), Some(2 * 60), Some(3 * 60));
        let window = latest_sleep_window(&[newest.clone(), older.clone()]);
        assert_eq!(window.onset_minute, 22 * 60);
        assert_eq!(window.wake_minute, 5 * 60);
        let window = latest_sleep_window(&[older.clone(), newest.clone()]);
        assert_eq!(window.onset_minute, 22 * 60);
        // Newest night without onset/wake falls back to the newest valid one.
        let mut incomplete = newest;
        incomplete.onset_minute = None;
        let window = latest_sleep_window(&[incomplete, older]);
        assert_eq!(window.onset_minute, 2 * 60);
        assert_eq!(latest_sleep_window(&[]), SleepWindow::default_window());
    }

    #[test]
    fn subtract_owned_busy_keeps_only_external_portions() {
        let h = |hour: u32| Utc.with_ymd_and_hms(2026, 12, 15, hour, 0, 0).unwrap();
        let busy = vec![BusyInterval {
            start: h(8),
            end: h(10),
            calendar_id: Some("primary".to_owned()),
        }];
        // Owned 8–9 leaves external 9–10.
        let external = subtract_owned_busy(&busy, &[(h(8), h(9))]);
        assert_eq!(external.len(), 1);
        assert_eq!((external[0].start, external[0].end), (h(9), h(10)));
        // Owned middle 8:30–9:30 splits external into two pieces.
        let middle_start = h(8) + Duration::minutes(30);
        let middle_end = h(9) + Duration::minutes(30);
        let external = subtract_owned_busy(&busy, &[(middle_start, middle_end)]);
        assert_eq!(external.len(), 2);
        assert_eq!(external[0].start, h(8));
        assert_eq!(external[0].end, middle_start);
        assert_eq!(external[1].start, middle_end);
        assert_eq!(external[1].end, h(10));
        // Fully owned coverage leaves nothing external.
        assert!(subtract_owned_busy(&busy, &[(h(7), h(11))]).is_empty());
        // No owned windows leaves busy unchanged.
        assert_eq!(subtract_owned_busy(&busy, &[]), busy);
    }

    #[tokio::test]
    async fn approve_write_failure_reverts_proposal_to_pending() {
        let fixture = default_fixture();
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        fixture.gateway.fail_writes.store(true, Ordering::SeqCst);
        let error = fixture
            .service
            .approve(USER, proposed.proposal.id)
            .await
            .unwrap_err();
        assert!(matches!(
            error,
            SupervisorServiceError::Calendar(CalendarServiceError::NotConnected)
        ));
        assert_eq!(
            fixture.repo.all()[0].status,
            PROPOSAL_PENDING,
            "a failed provider write must roll the approval back"
        );
        fixture.gateway.fail_writes.store(false, Ordering::SeqCst);
        let approved = fixture
            .service
            .approve(USER, proposed.proposal.id)
            .await
            .unwrap();
        assert_eq!(approved.proposal.status, PROPOSAL_APPROVED);
        assert_eq!(*fixture.gateway.inserts.lock().unwrap(), 1);
    }

    #[tokio::test]
    async fn rebalance_ignores_lifeos_owned_busy_and_detects_external_collisions_on_written_blocks()
    {
        let fixture = default_fixture();
        let proposed = fixture
            .service
            .propose(USER, command(CognitiveProfile::DeepCreative))
            .await
            .unwrap();
        let approved = fixture
            .service
            .approve(USER, proposed.proposal.id)
            .await
            .unwrap();
        let provider_event_id = approved.event.provider_event_id.clone().unwrap();
        // Provider freebusy reports our written LifeOS block as busy.
        fixture.gateway.busy.lock().unwrap().push(BusyInterval {
            start: proposed.proposal.proposed_start,
            end: proposed.proposal.proposed_end,
            calendar_id: Some("primary".to_owned()),
        });

        // Own busy only → the scheduled [LifeOS] block is not a collision.
        let quiet = fixture.service.rebalance(USER, None).await.unwrap();
        assert!(!quiet.triggered);
        assert!(quiet.shifts.is_empty());

        // An external meeting overlapping the written block is a collision.
        fixture.gateway.events.lock().unwrap().push(CalendarEvent {
            provider_event_id: Some("external-meeting".to_owned()),
            calendar_id: Some("primary".to_owned()),
            lifeos_event_id: None,
            title: "Urgent external meeting".to_owned(),
            start: proposed.proposal.proposed_start + Duration::minutes(15),
            end: proposed.proposal.proposed_start + Duration::minutes(45),
            notes: None,
            location: None,
            all_day: false,
        });
        let outcome = fixture.service.rebalance(USER, None).await.unwrap();
        assert!(outcome.triggered);
        assert_eq!(
            outcome.reason.as_deref(),
            Some("external calendar collision detected")
        );
        assert_eq!(outcome.shifts.len(), 1);
        assert_eq!(outcome.shifts[0].previous_id, proposed.proposal.id);
        assert_eq!(
            outcome.shifts[0].proposal.status, PROPOSAL_PENDING,
            "the rebalanced slot must be a fresh pending proposal"
        );
        assert_ne!(
            outcome.shifts[0].proposal.proposed_start,
            proposed.proposal.proposed_start
        );
        assert_eq!(
            fixture.gateway.deleted.lock().unwrap().as_slice(),
            [provider_event_id.as_str()],
            "the old LifeOS-owned block is removed when shifted"
        );
        assert!(!fixture
            .gateway
            .events
            .lock()
            .unwrap()
            .iter()
            .any(|event| event.provider_event_id.as_deref() == Some(provider_event_id.as_str())));
    }
}
