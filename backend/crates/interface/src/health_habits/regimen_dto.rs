//! Request/response bodies for the TASK-304A medication, supplement and lab
//! protocol endpoints (Doc 03 §3.4, Doc 07 §2).

use lifeos_application::health_habits::regimen_service::{
    DayStack, InteractionWarning, RegimenLogResult, RegimenMutationResult, StackSlot,
};
use lifeos_application::health_habits::RamadanResult;
use lifeos_domain::health_habits::{LabResult, Regimen, RegimenLog, RippleShift, StackProposal};
use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};
use utoipa::{IntoParams, ToSchema};
use uuid::Uuid;

/// `POST /api/v1/health/regimens` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateRegimenRequest {
    /// Human label, e.g. "Levothyroxine 50mcg".
    pub name: String,
    /// `prescription_critical` | `daily_supplement` | `temporary_course` | `as_needed_prn`.
    pub regimen_type: String,
    /// Active-ingredient tags (normalized server-side).
    pub active_ingredients: Option<Vec<String>>,
    /// Dose amount as a decimal string (`NUMERIC(10,3)`).
    pub dosage_amount: Option<String>,
    /// Dose unit, e.g. "mcg".
    pub dosage_unit: Option<String>,
    /// Timing anchor (see `TimingAnchor` vocabulary).
    pub timing_anchor: Option<String>,
    /// `empty_stomach` | `with_meal` | `with_fatty_meal` | `any`.
    pub food_rule: Option<String>,
    /// Fasted buffer minutes (30–60, default 45).
    pub fasted_buffer_min: Option<i16>,
    /// Brand-consistency note flag.
    pub brand_consistency_required: Option<bool>,
    /// Remaining pill inventory.
    pub pills_remaining: Option<i16>,
    /// Pack size.
    pub pack_size: Option<i16>,
    /// Refill threshold in days (default 7).
    pub refill_threshold_days: Option<i16>,
    /// Estimated pack cost in EGP as a decimal string (`NUMERIC(18,4)`).
    pub estimated_pack_cost_egp: Option<String>,
    /// Optional Module 1 category tag.
    pub primary_category_id: Option<Uuid>,
    /// Active flag (defaults to true).
    pub active: Option<bool>,
}

/// `PATCH /api/v1/health/regimens/{id}` body; omitted fields are unchanged.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateRegimenRequest {
    /// New human label.
    pub name: Option<String>,
    /// New urgency tier.
    pub regimen_type: Option<String>,
    /// Replacement ingredient tags.
    pub active_ingredients: Option<Vec<String>>,
    /// New dose amount; empty string clears it.
    pub dosage_amount: Option<String>,
    /// New dose unit; empty string clears it.
    pub dosage_unit: Option<String>,
    /// New timing anchor; empty string clears it.
    pub timing_anchor: Option<String>,
    /// New food rule; empty string clears it.
    pub food_rule: Option<String>,
    /// New fasted buffer; 0 clears it.
    pub fasted_buffer_min: Option<i16>,
    /// New brand-consistency flag.
    pub brand_consistency_required: Option<bool>,
    /// New remaining pills.
    pub pills_remaining: Option<i16>,
    /// New pack size.
    pub pack_size: Option<i16>,
    /// New refill threshold.
    pub refill_threshold_days: Option<i16>,
    /// New estimated pack cost; empty string clears it.
    pub estimated_pack_cost_egp: Option<String>,
    /// New category tag.
    pub primary_category_id: Option<Uuid>,
    /// Activate / deactivate.
    pub active: Option<bool>,
}

/// `POST /api/v1/health/regimens/{id}/logs` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct LogDoseRequest {
    /// ISO-8601 instant the dose was scheduled for.
    pub scheduled_for: String,
    /// ISO-8601 instant the dose was taken (required for `taken`).
    pub taken_at: Option<String>,
    /// `taken` | `skipped`.
    pub action: String,
    /// Producer-generated idempotency key (`client_event_id`).
    pub client_event_id: String,
    /// Free-form notes.
    pub notes: Option<String>,
}

/// `POST /api/v1/health/regimens/{id}/restock` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RestockRequest {
    /// Pills added by the pharmacy refill.
    pub pills_added: i16,
}

/// `POST /api/v1/health/regimens/ramadan-mode` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct RamadanModeRequest {
    /// ISO date `YYYY-MM-DD` to evaluate/adapt for.
    pub date: String,
    /// When true the active regimens' anchors are rewritten to the template.
    pub apply: Option<bool>,
}

/// `POST /api/v1/health/labs/results` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct CreateLabResultRequest {
    /// Panel name, e.g. "Thyroid Panel".
    pub panel_name: Option<String>,
    /// Biomarker key, e.g. "tsh", "free_t4", "vitamin_d".
    pub biomarker_key: String,
    /// Value as a decimal string (`NUMERIC(12,4)`).
    pub value: Option<String>,
    /// Unit label.
    pub unit: Option<String>,
    /// Lower reference bound.
    pub ref_low: Option<String>,
    /// Upper reference bound.
    pub ref_high: Option<String>,
    /// ISO-8601 test instant.
    pub tested_at: Option<String>,
    /// ISO date `YYYY-MM-DD` for the next due test.
    pub next_due_date: Option<String>,
    /// Notes.
    pub notes: Option<String>,
}

/// `PATCH /api/v1/health/labs/results/{lab_id}` body; empty strings clear
/// nullable fields.
#[derive(Debug, Deserialize, ToSchema)]
pub struct UpdateLabResultRequest {
    /// New panel name.
    pub panel_name: Option<String>,
    /// New biomarker key.
    pub biomarker_key: Option<String>,
    /// New value as decimal string; empty clears it.
    pub value: Option<String>,
    /// New unit; empty clears it.
    pub unit: Option<String>,
    /// New lower reference bound; empty clears it.
    pub ref_low: Option<String>,
    /// New upper reference bound; empty clears it.
    pub ref_high: Option<String>,
    /// New test instant; empty clears it.
    pub tested_at: Option<String>,
    /// New next due date; empty clears it.
    pub next_due_date: Option<String>,
    /// New notes; empty clears them.
    pub notes: Option<String>,
}

/// Query for `GET /api/v1/health/regimens`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct RegimenListQuery {
    /// Restrict to active regimens when true.
    pub active: Option<bool>,
}

/// Query for `GET /api/v1/health/regimens/stack` and `/regimens/logs`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct StackDateQuery {
    /// ISO date `YYYY-MM-DD`; defaults to today (UTC).
    pub date: Option<String>,
}

/// Query for `GET /api/v1/health/labs/results`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct LabListQuery {
    /// Filter by normalized biomarker key.
    pub biomarker: Option<String>,
    /// Filter by panel name.
    pub panel: Option<String>,
}

/// Stored regimen.
#[derive(Debug, Serialize, ToSchema)]
pub struct RegimenDto {
    /// Primary key.
    pub id: Uuid,
    /// Human label.
    pub name: String,
    /// `prescription_critical` | `daily_supplement` | `temporary_course` | `as_needed_prn`.
    pub regimen_type: String,
    /// Normalized active-ingredient tags.
    pub active_ingredients: Vec<String>,
    /// Dose amount as decimal string.
    pub dosage_amount: Option<String>,
    /// Dose unit.
    pub dosage_unit: Option<String>,
    /// Timing anchor.
    pub timing_anchor: Option<String>,
    /// Food rule.
    pub food_rule: Option<String>,
    /// Fasted buffer minutes.
    pub fasted_buffer_min: Option<i16>,
    /// Brand-consistency flag.
    pub brand_consistency_required: bool,
    /// Remaining pills.
    pub pills_remaining: Option<i16>,
    /// Pack size.
    pub pack_size: Option<i16>,
    /// Refill threshold in days.
    pub refill_threshold_days: Option<i16>,
    /// Estimated pack cost in EGP as decimal string.
    pub estimated_pack_cost_egp: Option<String>,
    /// Optional category tag.
    pub primary_category_id: Option<Uuid>,
    /// Active flag.
    pub active: bool,
}

fn decimal_out(value: Option<Decimal>) -> Option<String> {
    value.map(|value| value.normalize().to_string())
}

impl From<&Regimen> for RegimenDto {
    fn from(regimen: &Regimen) -> Self {
        Self {
            id: regimen.id,
            name: regimen.name.clone(),
            regimen_type: regimen.regimen_type.as_str().to_owned(),
            active_ingredients: regimen.active_ingredients.clone(),
            dosage_amount: decimal_out(regimen.dosage_amount),
            dosage_unit: regimen.dosage_unit.clone(),
            timing_anchor: regimen
                .timing_anchor
                .map(|anchor| anchor.as_str().to_owned()),
            food_rule: regimen.food_rule.map(|rule| rule.as_str().to_owned()),
            fasted_buffer_min: regimen.fasted_buffer_min,
            brand_consistency_required: regimen.brand_consistency_required,
            pills_remaining: regimen.pills_remaining,
            pack_size: regimen.pack_size,
            refill_threshold_days: regimen.refill_threshold_days,
            estimated_pack_cost_egp: decimal_out(regimen.estimated_pack_cost_egp),
            primary_category_id: regimen.primary_category_id,
            active: regimen.active,
        }
    }
}

/// One deterministic absorption warning.
#[derive(Debug, Serialize, ToSchema)]
pub struct InteractionWarningDto {
    /// Machine code (`ABSORPTION_CONFLICT`).
    pub code: String,
    /// Fasted levothyroxine regimen.
    pub fasted_regimen_id: Uuid,
    /// Human label of the fasted regimen.
    pub fasted_regimen_name: String,
    /// Conflicting mineral-bearing regimen.
    pub conflicting_regimen_id: Uuid,
    /// Human label of the conflicting regimen.
    pub conflicting_regimen_name: String,
    /// Minerals that triggered the conflict.
    pub conflicting_ingredients: Vec<String>,
    /// Required separation in minutes (240).
    pub required_gap_minutes: i64,
    /// Earliest safe instant for the conflicting regimen.
    pub safe_from: String,
    /// Educational message including the disclaimer (English compatibility).
    pub message: String,
    /// Stable localization key for the warning class.
    pub message_code: String,
    /// Structured parameters for localized client rendering.
    pub params: serde_json::Value,
    /// Mandatory disclaimer.
    pub disclaimer: String,
}

impl From<&InteractionWarning> for InteractionWarningDto {
    fn from(warning: &InteractionWarning) -> Self {
        Self {
            code: warning.code.clone(),
            fasted_regimen_id: warning.fasted_regimen_id,
            fasted_regimen_name: warning.fasted_regimen_name.clone(),
            conflicting_regimen_id: warning.conflicting_regimen_id,
            conflicting_regimen_name: warning.conflicting_regimen_name.clone(),
            conflicting_ingredients: warning.conflicting_ingredients.clone(),
            required_gap_minutes: warning.required_gap_minutes,
            safe_from: warning.safe_from.to_rfc3339(),
            message: warning.message.clone(),
            message_code: "medication_absorption_conflict".to_owned(),
            params: serde_json::json!({
                "code": warning.code,
                "fasted_regimen_id": warning.fasted_regimen_id,
                "fasted_regimen_name": warning.fasted_regimen_name,
                "conflicting_regimen_id": warning.conflicting_regimen_id,
                "conflicting_regimen_name": warning.conflicting_regimen_name,
                "conflicting_ingredients": warning.conflicting_ingredients,
                "required_gap_minutes": warning.required_gap_minutes,
                "safe_from": warning.safe_from.to_rfc3339(),
            }),
            disclaimer: warning.disclaimer.clone(),
        }
    }
}

/// Deterministic safe-stack proposal.
#[derive(Debug, Serialize, ToSchema)]
pub struct StackProposalDto {
    /// Regimen being proposed.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Proposed anchor.
    pub proposed_anchor: String,
    /// Proposed instant when clock-bound.
    pub proposed_time: Option<String>,
    /// Rationale.
    pub rationale: String,
}

impl From<&StackProposal> for StackProposalDto {
    fn from(proposal: &StackProposal) -> Self {
        Self {
            regimen_id: proposal.regimen_id,
            name: proposal.name.clone(),
            proposed_anchor: proposal.proposed_anchor.as_str().to_owned(),
            proposed_time: proposal.proposed_time.map(|at| at.to_rfc3339()),
            rationale: proposal.rationale.clone(),
        }
    }
}

/// Response for regimen create / update.
#[derive(Debug, Serialize, ToSchema)]
pub struct RegimenMutationResponse {
    /// Stored regimen.
    pub regimen: RegimenDto,
    /// Conflicts involving this regimen.
    pub warnings: Vec<InteractionWarningDto>,
    /// Proposed safe stack.
    pub proposals: Vec<StackProposalDto>,
    /// Mandatory disclaimer.
    pub disclaimer: String,
}

impl From<RegimenMutationResult> for RegimenMutationResponse {
    fn from(result: RegimenMutationResult) -> Self {
        Self {
            regimen: RegimenDto::from(&result.regimen),
            warnings: result
                .warnings
                .iter()
                .map(InteractionWarningDto::from)
                .collect(),
            proposals: result
                .proposals
                .iter()
                .map(StackProposalDto::from)
                .collect(),
            disclaimer: result.disclaimer,
        }
    }
}

/// Stored regimen log.
#[derive(Debug, Serialize, ToSchema)]
pub struct RegimenLogDto {
    /// Primary key.
    pub id: Uuid,
    /// Owning regimen.
    pub regimen_id: Uuid,
    /// Scheduled instant.
    pub scheduled_for: String,
    /// Actual intake instant.
    pub taken_at: Option<String>,
    /// `taken` | `skipped` | `late` | `missed`.
    pub status: String,
    /// True when a conflict shifted this slot.
    pub shifted_by_conflict: bool,
    /// Notes.
    pub notes: Option<String>,
    /// Idempotency key.
    pub client_event_id: String,
}

impl From<&RegimenLog> for RegimenLogDto {
    fn from(log: &RegimenLog) -> Self {
        Self {
            id: log.id,
            regimen_id: log.regimen_id,
            scheduled_for: log.scheduled_for.to_rfc3339(),
            taken_at: log.taken_at.map(|at| at.to_rfc3339()),
            status: log.status.as_str().to_owned(),
            shifted_by_conflict: log.shifted_by_conflict,
            notes: log.notes.clone(),
            client_event_id: log.client_event_id.clone(),
        }
    }
}

/// One shifted slot from the late-dose ripple.
#[derive(Debug, Serialize, ToSchema)]
pub struct RippleShiftDto {
    /// Regimen whose slot moves.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Slot time before the ripple.
    pub original_scheduled_for: String,
    /// Safe slot time after the ripple.
    pub new_scheduled_for: String,
}

impl From<&RippleShift> for RippleShiftDto {
    fn from(shift: &RippleShift) -> Self {
        Self {
            regimen_id: shift.regimen_id,
            name: shift.name.clone(),
            original_scheduled_for: shift.original_scheduled_for.to_rfc3339(),
            new_scheduled_for: shift.new_scheduled_for.to_rfc3339(),
        }
    }
}

/// Response for `POST /api/v1/health/regimens/{id}/logs`.
#[derive(Debug, Serialize, ToSchema)]
pub struct LogDoseResponse {
    /// Stored or replayed log row.
    pub log: RegimenLogDto,
    /// False on an idempotent replay.
    pub persisted: bool,
    /// Remaining pills.
    pub pills_remaining: Option<i16>,
    /// Effective refill threshold.
    pub refill_threshold_days: i16,
    /// True when remaining stock is at or below the threshold.
    pub refill_due: bool,
    /// Exact minute coffee/meal becomes safe (fasted doses).
    pub safe_coffee_meal_at: Option<String>,
    /// Slots shifted by a late fasted dose.
    pub ripple_shifts: Vec<RippleShiftDto>,
    /// Mandatory disclaimer.
    pub disclaimer: String,
}

impl From<RegimenLogResult> for LogDoseResponse {
    fn from(result: RegimenLogResult) -> Self {
        Self {
            log: RegimenLogDto::from(&result.log),
            persisted: result.persisted,
            pills_remaining: result.pills_remaining,
            refill_threshold_days: result.refill_threshold_days,
            refill_due: result.refill_due,
            safe_coffee_meal_at: result.safe_coffee_meal_at.map(|at| at.to_rfc3339()),
            ripple_shifts: result
                .ripple_shifts
                .iter()
                .map(RippleShiftDto::from)
                .collect(),
            disclaimer: result.disclaimer,
        }
    }
}

/// One slot in the deterministic daily stack.
#[derive(Debug, Serialize, ToSchema)]
pub struct StackSlotDto {
    /// Owning regimen.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Urgency tier.
    pub regimen_type: String,
    /// Active ingredients.
    pub active_ingredients: Vec<String>,
    /// Timing anchor.
    pub timing_anchor: Option<String>,
    /// Food rule.
    pub food_rule: Option<String>,
    /// Group label.
    pub group: String,
    /// Resolved scheduled instant.
    pub scheduled_for: Option<String>,
    /// Logged status today when present.
    pub status: Option<String>,
    /// True when a conflict shifted this slot.
    pub shifted_by_conflict: bool,
    /// Remaining pills.
    pub pills_remaining: Option<i16>,
    /// Fasted buffer minutes.
    pub fasted_buffer_min: Option<i16>,
}

impl From<&StackSlot> for StackSlotDto {
    fn from(slot: &StackSlot) -> Self {
        Self {
            regimen_id: slot.regimen_id,
            name: slot.name.clone(),
            regimen_type: slot.regimen_type.as_str().to_owned(),
            active_ingredients: slot.active_ingredients.clone(),
            timing_anchor: slot.timing_anchor.map(|anchor| anchor.as_str().to_owned()),
            food_rule: slot.food_rule.map(|rule| rule.as_str().to_owned()),
            group: slot.group.to_owned(),
            scheduled_for: slot.scheduled_for.map(|at| at.to_rfc3339()),
            status: slot.status.map(|status| status.as_str().to_owned()),
            shifted_by_conflict: slot.shifted_by_conflict,
            pills_remaining: slot.pills_remaining,
            fasted_buffer_min: slot.fasted_buffer_min,
        }
    }
}

/// Response for `GET /api/v1/health/regimens/stack`.
#[derive(Debug, Serialize, ToSchema)]
pub struct DayStackResponse {
    /// Evaluated date.
    pub date: String,
    /// Grouped slots.
    pub slots: Vec<StackSlotDto>,
    /// Conflicts today.
    pub conflicts: Vec<InteractionWarningDto>,
    /// Proposed safe stack.
    pub proposals: Vec<StackProposalDto>,
    /// Shifts caused by a late fasted dose today.
    pub ripple_shifts: Vec<RippleShiftDto>,
    /// Mandatory disclaimer.
    pub disclaimer: String,
}

impl From<DayStack> for DayStackResponse {
    fn from(stack: DayStack) -> Self {
        Self {
            date: stack.date.to_string(),
            slots: stack.slots.iter().map(StackSlotDto::from).collect(),
            conflicts: stack
                .conflicts
                .iter()
                .map(InteractionWarningDto::from)
                .collect(),
            proposals: stack.proposals.iter().map(StackProposalDto::from).collect(),
            ripple_shifts: stack
                .ripple_shifts
                .iter()
                .map(RippleShiftDto::from)
                .collect(),
            disclaimer: stack.disclaimer,
        }
    }
}

/// One regimen's Ramadan adaptation.
#[derive(Debug, Serialize, ToSchema)]
pub struct RamadanAdaptationDto {
    /// Regimen being adapted.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Anchor before adaptation.
    pub original_anchor: Option<String>,
    /// Adapted anchor.
    pub adapted_anchor: String,
    /// Guidance note.
    pub note: String,
}

/// Response for `POST /api/v1/health/regimens/ramadan-mode`.
#[derive(Debug, Serialize, ToSchema)]
pub struct RamadanModeResponse {
    /// True when the date falls in Ramadan.
    pub is_ramadan: bool,
    /// Per-regimen adaptations.
    pub adaptations: Vec<RamadanAdaptationDto>,
    /// Mandatory disclaimer.
    pub disclaimer: String,
}

impl From<RamadanResult> for RamadanModeResponse {
    fn from(result: RamadanResult) -> Self {
        Self {
            is_ramadan: result.is_ramadan,
            adaptations: result
                .adaptations
                .iter()
                .map(|item| RamadanAdaptationDto {
                    regimen_id: item.regimen_id,
                    name: item.name.clone(),
                    original_anchor: item
                        .original_anchor
                        .map(|anchor| anchor.as_str().to_owned()),
                    adapted_anchor: item.adapted_anchor.as_str().to_owned(),
                    note: item.note.to_owned(),
                })
                .collect(),
            disclaimer: result.disclaimer,
        }
    }
}

/// Stored lab result.
#[derive(Debug, Serialize, ToSchema)]
pub struct LabResultDto {
    /// Primary key.
    pub id: Uuid,
    /// Panel name.
    pub panel_name: Option<String>,
    /// Normalized biomarker key.
    pub biomarker_key: String,
    /// Value as decimal string.
    pub value: Option<String>,
    /// Unit label.
    pub unit: Option<String>,
    /// Lower reference bound.
    pub ref_low: Option<String>,
    /// Upper reference bound.
    pub ref_high: Option<String>,
    /// Test instant.
    pub tested_at: Option<String>,
    /// Next due date.
    pub next_due_date: Option<String>,
    /// Notes.
    pub notes: Option<String>,
}

impl From<&LabResult> for LabResultDto {
    fn from(result: &LabResult) -> Self {
        Self {
            id: result.id,
            panel_name: result.panel_name.clone(),
            biomarker_key: result.biomarker_key.clone(),
            value: decimal_out(result.value),
            unit: result.unit.clone(),
            ref_low: decimal_out(result.ref_low),
            ref_high: decimal_out(result.ref_high),
            tested_at: result.tested_at.map(|at| at.to_rfc3339()),
            next_due_date: result.next_due_date.map(|date| date.to_string()),
            notes: result.notes.clone(),
        }
    }
}

/// Response for `GET /api/v1/health/labs/results`.
#[derive(Debug, Serialize, ToSchema)]
pub struct ListLabResultsResponse {
    /// Stored lab results.
    pub results: Vec<LabResultDto>,
}

/// Query for `GET /api/v1/health/labs/summary`.
#[derive(Debug, Deserialize, Default, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct LabSummaryQuery {
    /// Output format: `markdown` (default) or `json`.
    pub format: Option<String>,
    /// Response language: `ar` or `en` (falls back to Accept-Language).
    pub lang: Option<String>,
}

/// `GET /api/v1/health/labs/summary` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct LabSummaryResponse {
    /// Requested output format (`markdown` | `json`).
    pub format: String,
    /// Response language (`en` | `ar`).
    pub lang: String,
    /// Doctor-ready Markdown summary (localized).
    pub markdown: String,
    /// Mandatory disclaimer (localized, appears once in Markdown).
    pub disclaimer: String,
    /// Structured patient descriptor.
    pub patient: LabSummaryPatientDto,
    /// Structured biomarker rows for client-side rendering.
    pub biomarkers: Vec<LabSummaryBiomarkerDto>,
}

/// Patient descriptor embedded in the structured lab summary.
#[derive(Debug, Serialize, ToSchema)]
pub struct LabSummaryPatientDto {
    /// Owner user id.
    pub user_id: Uuid,
    /// Optional patient display name (not stored by this endpoint).
    pub name: Option<String>,
}

/// One structured biomarker row in the lab summary.
#[derive(Debug, Serialize, ToSchema)]
pub struct LabSummaryBiomarkerDto {
    /// Normalized biomarker key.
    pub biomarker_key: String,
    /// Panel name.
    pub panel_name: Option<String>,
    /// Measured value.
    pub value: Option<String>,
    /// Unit label.
    pub unit: Option<String>,
    /// Lower reference bound.
    pub ref_low: Option<String>,
    /// Upper reference bound.
    pub ref_high: Option<String>,
    /// Test instant (RFC3339).
    pub tested_at: Option<String>,
    /// Next due date (`YYYY-MM-DD`).
    pub next_due_date: Option<String>,
    /// Optional notes.
    pub notes: Option<String>,
}
