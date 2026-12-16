//! Smart Medication, Supplement & Lab Protocol Engine use cases (TASK-304A,
//! Doc 03 §3.4; Doc 07 §4.5 fixtures #33–#36).

use std::fmt::Write as _;
use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, NaiveTime, Utc};
use lifeos_domain::health_habits::{
    adapt_for_ramadan, classify_taken_status, detect_conflicts, mineral_ingredients,
    normalize_ingredients, propose_safe_stack, ripple_shift, safe_coffee_meal_at, stack_group,
    validate_regimen, FoodRule, InteractionConflict, LabResult, RamadanAdaptation, Regimen,
    RegimenLog, RegimenLogStatus, RegimenSlot, RegimenType, RippleShift, StackProposal,
    TimingAnchor, EDUCATIONAL_DISCLAIMER, INGREDIENT_LEVOTHYROXINE, MINERAL_SEPARATION_MINUTES,
};
use lifeos_domain::prayer::schedule::PrayerSchedule;
use rust_decimal::Decimal;
use uuid::Uuid;

use super::error::HealthError;
use super::ports::{HealthEvent, HealthEventPublisher};
use super::ports::{
    LabResultRepository, NewLabResult, NewRegimen, NewRegimenLog, RegimenLogRepository,
    RegimenRepository, StockDecrement, UpdateRegimen,
};

/// Page size for the daily missed-critical scan.
pub const REGIMEN_SCAN_PAGE_SIZE: i64 = 100;

/// One deterministic absorption warning surfaced to the client or event bus.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InteractionWarning {
    /// Machine code (`ABSORPTION_CONFLICT`).
    pub code: String,
    /// The fasted levothyroxine regimen.
    pub fasted_regimen_id: Uuid,
    /// Human label of the fasted regimen.
    pub fasted_regimen_name: String,
    /// The conflicting mineral-bearing regimen.
    pub conflicting_regimen_id: Uuid,
    /// Human label of the conflicting regimen.
    pub conflicting_regimen_name: String,
    /// Minerals that triggered the conflict.
    pub conflicting_ingredients: Vec<String>,
    /// Required separation in minutes (240).
    pub required_gap_minutes: i64,
    /// Earliest safe instant for the conflicting regimen.
    pub safe_from: DateTime<Utc>,
    /// Educational message including the mandatory disclaimer.
    pub message: String,
    /// The mandatory disclaimer text.
    pub disclaimer: String,
}

impl InteractionWarning {
    fn from_conflict(conflict: &InteractionConflict) -> Self {
        Self {
            code: conflict.code.to_owned(),
            fasted_regimen_id: conflict.fasted_regimen_id,
            fasted_regimen_name: conflict.fasted_regimen_name.clone(),
            conflicting_regimen_id: conflict.conflicting_regimen_id,
            conflicting_regimen_name: conflict.conflicting_regimen_name.clone(),
            conflicting_ingredients: conflict.conflicting_ingredients.clone(),
            required_gap_minutes: conflict.required_gap_minutes,
            safe_from: conflict.safe_from,
            message: format!(
                "{} ({}): keep at least {}h away from {}. {EDUCATIONAL_DISCLAIMER}",
                conflict.code,
                conflict.conflicting_ingredients.join(", "),
                conflict.required_gap_minutes / 60,
                conflict.fasted_regimen_name,
            ),
            disclaimer: EDUCATIONAL_DISCLAIMER.to_owned(),
        }
    }
}

/// Result of creating/updating a regimen: stored row + guard output.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenMutationResult {
    /// Stored regimen row.
    pub regimen: Regimen,
    /// Conflicts involving this regimen.
    pub warnings: Vec<InteractionWarning>,
    /// Deterministic safe-stack proposals.
    pub proposals: Vec<StackProposal>,
    /// Mandatory educational disclaimer.
    pub disclaimer: String,
}

/// Result of one dose log write.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenLogResult {
    /// Stored (or replayed) log row.
    pub log: RegimenLog,
    /// Whether this call inserted a new row.
    pub persisted: bool,
    /// Stock snapshot after the write.
    pub pills_remaining: Option<i16>,
    /// Effective refill threshold.
    pub refill_threshold_days: i16,
    /// True when remaining stock is at or below the threshold.
    pub refill_due: bool,
    /// Exact minute coffee/meal becomes safe (fasted doses only).
    pub safe_coffee_meal_at: Option<DateTime<Utc>>,
    /// Slots shifted by a late fasted dose.
    pub ripple_shifts: Vec<RippleShift>,
    /// Mandatory educational disclaimer.
    pub disclaimer: String,
}

/// One slot in the deterministic daily stack.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StackSlot {
    /// Owning regimen.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Urgency tier.
    pub regimen_type: RegimenType,
    /// Active ingredients.
    pub active_ingredients: Vec<String>,
    /// Food rule.
    pub food_rule: Option<FoodRule>,
    /// Timing anchor.
    pub timing_anchor: Option<TimingAnchor>,
    /// Group label (`morning_fasted` | `with_lunch` | `before_sleep` | …).
    pub group: &'static str,
    /// Resolved scheduled instant.
    pub scheduled_for: Option<DateTime<Utc>>,
    /// Logged status for today when present.
    pub status: Option<RegimenLogStatus>,
    /// True when a conflict shifted this slot.
    pub shifted_by_conflict: bool,
    /// Remaining pills.
    pub pills_remaining: Option<i16>,
    /// Fasted buffer minutes.
    pub fasted_buffer_min: Option<i16>,
}

/// Deterministic daily stack with conflicts and ripple shifts.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DayStack {
    /// Evaluated date.
    pub date: NaiveDate,
    /// Grouped regimen slots.
    pub slots: Vec<StackSlot>,
    /// Conflicts detected today.
    pub conflicts: Vec<InteractionWarning>,
    /// Deterministic safe-stack proposals.
    pub proposals: Vec<StackProposal>,
    /// Shifts caused by a late fasted dose today.
    pub ripple_shifts: Vec<RippleShift>,
    /// Mandatory educational disclaimer.
    pub disclaimer: String,
}

/// Result of activating/reading the Ramadan fasting template.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RamadanResult {
    /// True when the date falls in Ramadan in the tabular Hijri calendar.
    pub is_ramadan: bool,
    /// Per-regimen adaptations.
    pub adaptations: Vec<RamadanAdaptation>,
    /// Mandatory educational disclaimer.
    pub disclaimer: String,
}

/// Medication, supplement and lab protocol use case (TASK-304A).
pub struct RegimenService {
    regimens: Arc<dyn RegimenRepository>,
    logs: Arc<dyn RegimenLogRepository>,
    labs: Arc<dyn LabResultRepository>,
    events: Arc<dyn HealthEventPublisher>,
}

impl RegimenService {
    /// Builds the regimen use case from its ports.
    #[must_use]
    pub const fn new(
        regimens: Arc<dyn RegimenRepository>,
        logs: Arc<dyn RegimenLogRepository>,
        labs: Arc<dyn LabResultRepository>,
        events: Arc<dyn HealthEventPublisher>,
    ) -> Self {
        Self {
            regimens,
            logs,
            labs,
            events,
        }
    }

    /// Creates one regimen and runs the deterministic interaction guard
    /// against this user's active regimens (Doc 03 §3.4-10; fixture #34).
    pub async fn create_regimen(
        &self,
        user_id: Uuid,
        input: NewRegimen,
    ) -> Result<RegimenMutationResult, HealthError> {
        let name = validate_new(&input)?;
        if let Some(category_id) = input.primary_category_id {
            if !self.regimens.category_owned(user_id, category_id).await? {
                return Err(HealthError::Validation(
                    "primary_category_id does not belong to this user".to_owned(),
                ));
            }
        }
        let new = NewRegimen {
            name,
            active_ingredients: normalize_ingredients(
                input.active_ingredients.iter().map(String::as_str),
            ),
            ..input
        };
        let regimen = self.regimens.create(user_id, &new).await?;
        let (warnings, proposals) = self
            .evaluate_guard(user_id, Some(regimen.id), Utc::now().date_naive())
            .await?;
        Ok(RegimenMutationResult {
            regimen,
            warnings,
            proposals,
            disclaimer: EDUCATIONAL_DISCLAIMER.to_owned(),
        })
    }

    /// Lists this user's regimens.
    pub async fn list_regimens(
        &self,
        user_id: Uuid,
        active_only: bool,
    ) -> Result<Vec<Regimen>, HealthError> {
        self.regimens.list(user_id, active_only).await
    }

    /// Reads one regimen (tenancy-safe 404).
    pub async fn get_regimen(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
    ) -> Result<Regimen, HealthError> {
        self.regimens
            .find(user_id, regimen_id)
            .await?
            .ok_or(HealthError::NotFound("regimen"))
    }

    /// Applies one partial update and re-runs the interaction guard.
    pub async fn update_regimen(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        changes: &UpdateRegimen,
    ) -> Result<RegimenMutationResult, HealthError> {
        let existing = self
            .regimens
            .find(user_id, regimen_id)
            .await?
            .ok_or(HealthError::NotFound("regimen"))?;
        let mut cleaned = changes.clone();
        if let Some(name) = cleaned.name.as_deref() {
            let trimmed = name.trim();
            if trimmed.is_empty() {
                return Err(HealthError::Validation("name is required".to_owned()));
            }
            cleaned.name = Some(trimmed.to_owned());
        }
        let next_buffer = cleaned
            .fasted_buffer_min
            .unwrap_or(existing.fasted_buffer_min);
        let next_dosage = cleaned.dosage_amount.unwrap_or(existing.dosage_amount);
        let _ = validate_regimen(
            cleaned.name.as_deref().unwrap_or(&existing.name),
            next_buffer,
            next_dosage,
        )
        .map_err(HealthError::Validation)?;
        if let Some(ingredients) = cleaned.active_ingredients.take() {
            cleaned.active_ingredients = Some(normalize_ingredients(
                ingredients.iter().map(String::as_str),
            ));
        }
        if let Some(Some(category_id)) = cleaned.primary_category_id {
            if !self.regimens.category_owned(user_id, category_id).await? {
                return Err(HealthError::Validation(
                    "primary_category_id does not belong to this user".to_owned(),
                ));
            }
        }
        let regimen = self.regimens.update(user_id, regimen_id, &cleaned).await?;
        let (warnings, proposals) = self
            .evaluate_guard(user_id, Some(regimen.id), Utc::now().date_naive())
            .await?;
        Ok(RegimenMutationResult {
            regimen,
            warnings,
            proposals,
            disclaimer: EDUCATIONAL_DISCLAIMER.to_owned(),
        })
    }

    /// Soft-deletes (deactivates) one regimen.
    pub async fn delete_regimen(&self, user_id: Uuid, regimen_id: Uuid) -> Result<(), HealthError> {
        if !self.regimens.deactivate(user_id, regimen_id).await? {
            return Err(HealthError::NotFound("regimen"));
        }
        Ok(())
    }

    /// Records one dose: idempotent insert, auto-decrement with
    /// `regimen.refill_due`, fasted buffer target and late-dose ripple shift
    /// (fixtures #33, #35, #36).
    #[allow(clippy::too_many_lines)] // single cohesive transaction: pre-check → insert → stock/events → ripple
    pub async fn log_dose(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        input: NewRegimenLog,
    ) -> Result<RegimenLogResult, HealthError> {
        let regimen = self
            .regimens
            .find(user_id, regimen_id)
            .await?
            .ok_or(HealthError::NotFound("regimen"))?;
        let client_event_id = input.client_event_id.trim().to_owned();
        if client_event_id.is_empty() {
            return Err(HealthError::Validation(
                "client_event_id is required".to_owned(),
            ));
        }
        if input.status == RegimenLogStatus::Missed {
            return Err(HealthError::Validation(
                "missed logs are produced by the daily scan, not the log endpoint".to_owned(),
            ));
        }
        let mut status = input.status;
        let mut taken_at = input.taken_at;
        if status == RegimenLogStatus::Skipped {
            taken_at = None;
        } else {
            let Some(instant) = taken_at else {
                return Err(HealthError::Validation(
                    "taken_at is required for a taken dose".to_owned(),
                ));
            };
            status = classify_taken_status(input.scheduled_for, instant);
        }

        let day = input.scheduled_for.date_naive();
        let (day_start, day_end) = day_bounds(day);
        let today_logs = self
            .logs
            .list_for_range(user_id, day_start, day_end)
            .await?;

        // Late-dose ripple pre-check: if a levothyroxine dose was already
        // logged late today, shift this mineral-bearing dose to taken_at + 4h
        // and persist `shifted_by_conflict = true` (fixture #35).
        let mut scheduled_for = input.scheduled_for;
        let mut shifted_by_conflict = input.shifted_by_conflict;
        if status != RegimenLogStatus::Skipped
            && !mineral_ingredients(&regimen.active_ingredients).is_empty()
        {
            let active = self.regimens.list(user_id, false).await?;
            if let Some((late_taken_at, _)) = latest_late_fasted(&today_logs, &active, day) {
                let cutoff = late_taken_at + Duration::minutes(MINERAL_SEPARATION_MINUTES);
                if scheduled_for >= late_taken_at && scheduled_for < cutoff {
                    scheduled_for = cutoff;
                    shifted_by_conflict = true;
                }
            }
        }

        let outcome = self
            .logs
            .insert(
                user_id,
                &NewRegimenLog {
                    regimen_id,
                    scheduled_for,
                    taken_at,
                    status,
                    shifted_by_conflict,
                    notes: input.notes,
                    client_event_id,
                },
            )
            .await?;
        let persisted = outcome.persisted;
        let log = outcome.log;

        let threshold = regimen.refill_threshold_days.unwrap_or(7).max(0);
        let mut pills_remaining = regimen.pills_remaining;
        let mut refill_due = is_refill_due(pills_remaining, threshold);
        let mut ripple_shifts = Vec::new();

        let is_taken = matches!(log.status, RegimenLogStatus::Taken | RegimenLogStatus::Late);
        if persisted {
            if is_taken {
                if let Some(StockDecrement {
                    pills_remaining: remaining,
                    refill_threshold_days: effective_threshold,
                    refill_due: due,
                }) = self.regimens.decrement_stock(user_id, regimen_id).await?
                {
                    pills_remaining = remaining;
                    refill_due = due;
                    let taken_instant = log.taken_at.unwrap_or(log.scheduled_for);
                    let safe_at = is_fasted_regimen(&regimen)
                        .then(|| safe_coffee_meal_at(taken_instant, regimen.fasted_buffer_min));
                    self.events
                        .publish(
                            user_id,
                            HealthEvent::RegimenTaken {
                                regimen_id,
                                regimen_name: regimen.name.clone(),
                                status: log.status,
                                taken_at: taken_instant,
                                safe_coffee_meal_at: safe_at,
                                pills_remaining,
                            },
                        )
                        .await;
                    if refill_due {
                        let remaining = pills_remaining.unwrap_or(0);
                        self.events
                            .publish(
                                user_id,
                                HealthEvent::RegimenRefillDue {
                                    regimen_id,
                                    regimen_name: regimen.name.clone(),
                                    pills_remaining: remaining,
                                    refill_threshold_days: effective_threshold,
                                    estimated_pack_cost_egp: regimen.estimated_pack_cost_egp,
                                },
                            )
                            .await;
                    }
                    let _ = effective_threshold;
                }
            }
            if log.status == RegimenLogStatus::Late && is_fasted_regimen(&regimen) {
                let taken_instant = log.taken_at.unwrap_or(log.scheduled_for);
                let active = self.regimens.list(user_id, true).await?;
                let slots =
                    slots_for_day(&active, &today_logs, day, Some((log.id, log.scheduled_for)));
                ripple_shifts = ripple_shift(&slots, taken_instant, day, regimen_id);
                for shift in &ripple_shifts {
                    for existing in &today_logs {
                        if existing.regimen_id == shift.regimen_id
                            && existing.scheduled_for != shift.new_scheduled_for
                        {
                            self.logs
                                .update_schedule(user_id, existing.id, shift.new_scheduled_for)
                                .await?;
                        }
                    }
                }
            }
        }

        let safe_coffee_meal_at = if is_taken && is_fasted_regimen(&regimen) {
            log.taken_at
                .map(|instant| safe_coffee_meal_at(instant, regimen.fasted_buffer_min))
        } else {
            None
        };

        Ok(RegimenLogResult {
            log,
            persisted,
            pills_remaining,
            refill_threshold_days: threshold,
            refill_due,
            safe_coffee_meal_at,
            ripple_shifts,
            disclaimer: EDUCATIONAL_DISCLAIMER.to_owned(),
        })
    }

    /// Deterministic daily stack for the Today Home Card 4 and the Regimen &
    /// Labs Sub-Tab consumer (Doc 07 §6.7-59/61).
    pub async fn day_stack(&self, user_id: Uuid, date: NaiveDate) -> Result<DayStack, HealthError> {
        let active = self.regimens.list(user_id, true).await?;
        let (day_start, day_end) = day_bounds(date);
        let today_logs = self
            .logs
            .list_for_range(user_id, day_start, day_end)
            .await?;
        let slots = slots_for_day(&active, &today_logs, date, None);
        let conflicts = detect_conflicts(&slots, date);
        let proposals = propose_safe_stack(&slots, &conflicts, date);

        let mut ripple_shifts = Vec::new();
        if let Some((late_taken_at, fasted_id)) = latest_late_fasted(&today_logs, &active, date) {
            ripple_shifts = ripple_shift(&slots, late_taken_at, date, fasted_id);
        }

        let mut stack_slots: Vec<StackSlot> = active
            .iter()
            .map(|regimen| {
                let log = today_logs.iter().find(|log| log.regimen_id == regimen.id);
                let mut instant = log.map(|log| log.scheduled_for).or_else(|| {
                    regimen
                        .timing_anchor
                        .and_then(|anchor| anchor.nominal_instant(date))
                });
                let mut shifted = log.is_some_and(|log| log.shifted_by_conflict);
                if let Some(shift) = ripple_shifts
                    .iter()
                    .find(|shift| shift.regimen_id == regimen.id)
                {
                    instant = Some(shift.new_scheduled_for);
                    shifted = true;
                }
                StackSlot {
                    regimen_id: regimen.id,
                    name: regimen.name.clone(),
                    regimen_type: regimen.regimen_type,
                    active_ingredients: regimen.active_ingredients.clone(),
                    food_rule: regimen.food_rule,
                    timing_anchor: regimen.timing_anchor,
                    group: stack_group(regimen.timing_anchor),
                    scheduled_for: instant,
                    status: log.map(|log| log.status),
                    shifted_by_conflict: shifted,
                    pills_remaining: regimen.pills_remaining,
                    fasted_buffer_min: regimen.fasted_buffer_min,
                }
            })
            .collect();
        stack_slots.sort_by(|left, right| {
            group_order(left.group)
                .cmp(&group_order(right.group))
                .then_with(|| left.scheduled_for.cmp(&right.scheduled_for))
                .then_with(|| left.name.cmp(&right.name))
        });

        Ok(DayStack {
            date,
            slots: stack_slots,
            conflicts: conflicts
                .iter()
                .map(InteractionWarning::from_conflict)
                .collect(),
            proposals,
            ripple_shifts,
            disclaimer: EDUCATIONAL_DISCLAIMER.to_owned(),
        })
    }

    /// Lists this user's dose logs scheduled on `date`.
    pub async fn list_logs(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<RegimenLog>, HealthError> {
        let (start, end) = day_bounds(date);
        self.logs.list_for_range(user_id, start, end).await
    }

    /// Adds pills to a regimen's remaining stock (fixture #36 restock half).
    pub async fn restock(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        pills_added: i16,
    ) -> Result<Regimen, HealthError> {
        if pills_added <= 0 {
            return Err(HealthError::Validation(
                "pills_added must be greater than zero".to_owned(),
            ));
        }
        self.regimens
            .restock(user_id, regimen_id, pills_added)
            .await?
            .ok_or(HealthError::NotFound("regimen"))
    }

    /// Applies (or previews) the Ramadan fasting template (Doc 03 §3.4-12).
    pub async fn ramadan_mode(
        &self,
        user_id: Uuid,
        date: NaiveDate,
        apply: bool,
    ) -> Result<RamadanResult, HealthError> {
        let schedule = PrayerSchedule::for_date(date);
        if !schedule.is_ramadan {
            return Err(HealthError::Validation(
                "date is not within Ramadan in the tabular Hijri calendar".to_owned(),
            ));
        }
        let active = self.regimens.list(user_id, true).await?;
        let mut adaptations = Vec::with_capacity(active.len());
        for regimen in &active {
            let adapted = adapt_for_ramadan(
                regimen.id,
                &regimen.name,
                regimen.timing_anchor,
                is_fasted_regimen(regimen),
            );
            if apply && regimen.timing_anchor != Some(adapted.adapted_anchor) {
                self.regimens
                    .update(
                        user_id,
                        regimen.id,
                        &UpdateRegimen {
                            timing_anchor: Some(Some(adapted.adapted_anchor)),
                            ..UpdateRegimen::default()
                        },
                    )
                    .await?;
            }
            adaptations.push(adapted);
        }
        Ok(RamadanResult {
            is_ramadan: true,
            adaptations,
            disclaimer: EDUCATIONAL_DISCLAIMER.to_owned(),
        })
    }

    /// Creates one lab result row (Doc 03 §3.4-15).
    pub async fn create_lab_result(
        &self,
        user_id: Uuid,
        input: NewLabResult,
    ) -> Result<LabResult, HealthError> {
        let biomarker_key =
            lifeos_domain::health_habits::normalize_ingredient(&input.biomarker_key)
                .ok_or_else(|| HealthError::Validation("biomarker_key is required".to_owned()))?;
        if let (Some(low), Some(high)) = (input.ref_low, input.ref_high) {
            if low > high {
                return Err(HealthError::Validation(
                    "ref_low cannot exceed ref_high".to_owned(),
                ));
            }
        }
        let cleaned = NewLabResult {
            panel_name: clean_optional(input.panel_name.as_deref()),
            biomarker_key,
            unit: clean_optional(input.unit.as_deref()),
            notes: clean_optional(input.notes.as_deref()),
            ..input
        };
        self.labs.create(user_id, &cleaned).await
    }

    /// Lists lab results optionally filtered by biomarker key / panel name.
    pub async fn list_lab_results(
        &self,
        user_id: Uuid,
        biomarker_key: Option<&str>,
        panel_name: Option<&str>,
    ) -> Result<Vec<LabResult>, HealthError> {
        let key = biomarker_key.and_then(lifeos_domain::health_habits::normalize_ingredient);
        self.labs
            .list(user_id, key.as_deref(), panel_name.map(str::trim))
            .await
    }

    /// Doctor-ready Markdown summary (Doc 03 §3.4-15) with the mandatory
    /// disclaimer footer.
    pub async fn lab_summary_markdown(&self, user_id: Uuid) -> Result<String, HealthError> {
        let results = self.labs.list(user_id, None, None).await?;
        let mut out = String::from("# Lab Results — Doctor Summary\n\n");
        if results.is_empty() {
            out.push_str("No lab results recorded yet.\n\n");
        } else {
            out.push_str("| Biomarker | Panel | Value | Unit | Reference | Tested | Next due |\n");
            out.push_str("| --- | --- | --- | --- | --- | --- | --- |\n");
            for result in &results {
                let value = result
                    .value
                    .map_or_else(|| "—".to_owned(), |value| value.normalize().to_string());
                let reference = match (result.ref_low, result.ref_high) {
                    (Some(low), Some(high)) => {
                        format!("{} – {}", low.normalize(), high.normalize())
                    }
                    (Some(low), None) => format!(">= {}", low.normalize()),
                    (None, Some(high)) => format!("<= {}", high.normalize()),
                    (None, None) => "—".to_owned(),
                };
                let tested = result.tested_at.map_or_else(
                    || "—".to_owned(),
                    |instant| instant.date_naive().to_string(),
                );
                let due = result
                    .next_due_date
                    .map_or_else(|| "—".to_owned(), |date| date.to_string());
                let _ = writeln!(
                    out,
                    "| {} | {} | {} | {} | {} | {} | {} |",
                    result.biomarker_key,
                    result.panel_name.as_deref().unwrap_or("—"),
                    value,
                    result.unit.as_deref().unwrap_or("—"),
                    reference,
                    tested,
                    due,
                );
            }
            out.push('\n');
            for result in results.iter().filter(|result| result.notes.is_some()) {
                let _ = writeln!(
                    out,
                    "- **{}**: {}",
                    result.biomarker_key,
                    result.notes.as_deref().unwrap_or_default()
                );
            }
            out.push('\n');
        }
        let _ = writeln!(out, "> {EDUCATIONAL_DISCLAIMER}");
        Ok(out)
    }

    /// Daily missed-critical scan: pages active `prescription_critical`
    /// regimens and records a `missed` log for yesterday when no log exists,
    /// emitting `regimen.missed_critical` once per regimen/day (durable via
    /// the `(user_id, client_event_id)` unique constraint).
    pub async fn run_daily_regimen_scan(&self, today: NaiveDate) -> Result<usize, HealthError> {
        let Some(yesterday) = today.pred_opt() else {
            return Ok(0);
        };
        let (start, end) = day_bounds(yesterday);
        let mut after: Option<Uuid> = None;
        let mut published = 0_usize;
        loop {
            let page = self
                .regimens
                .list_active_critical_page(after, REGIMEN_SCAN_PAGE_SIZE)
                .await?;
            let Some(last) = page.last().map(|(_, regimen)| regimen.id) else {
                break;
            };
            let page_len = page.len();
            for (user_id, regimen) in page {
                match self
                    .scan_critical_regimen(user_id, &regimen, yesterday, start, end)
                    .await
                {
                    Ok(true) => published += 1,
                    Ok(false) => {}
                    Err(error) => {
                        tracing::warn!(
                            %error,
                            regimen_id = %regimen.id,
                            "regimen missed-critical scan skipped one regimen"
                        );
                    }
                }
            }
            if page_len == 0 || i64::try_from(page_len).unwrap_or(i64::MAX) < REGIMEN_SCAN_PAGE_SIZE
            {
                break;
            }
            after = Some(last);
        }
        Ok(published)
    }

    async fn scan_critical_regimen(
        &self,
        user_id: Uuid,
        regimen: &Regimen,
        yesterday: NaiveDate,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<bool, HealthError> {
        if self
            .logs
            .has_log_in_range(user_id, regimen.id, start, end)
            .await?
        {
            return Ok(false);
        }
        let missed_slot = start + Duration::hours(10);
        let outcome = self
            .logs
            .insert(
                user_id,
                &NewRegimenLog {
                    regimen_id: regimen.id,
                    scheduled_for: missed_slot,
                    taken_at: None,
                    status: RegimenLogStatus::Missed,
                    shifted_by_conflict: false,
                    notes: None,
                    client_event_id: format!("missed:{}:{}", regimen.id, yesterday),
                },
            )
            .await?;
        if !outcome.persisted {
            return Ok(false);
        }
        self.events
            .publish(
                user_id,
                HealthEvent::RegimenMissedCritical {
                    regimen_id: regimen.id,
                    regimen_name: regimen.name.clone(),
                    date: yesterday,
                },
            )
            .await;
        Ok(true)
    }

    /// Runs the deterministic guard against all active regimens and returns
    /// conflicts/proposals involving `target_id`, publishing
    /// `regimen.interaction_warning` for that target.
    async fn evaluate_guard(
        &self,
        user_id: Uuid,
        target_id: Option<Uuid>,
        date: NaiveDate,
    ) -> Result<(Vec<InteractionWarning>, Vec<StackProposal>), HealthError> {
        let active = self.regimens.list(user_id, true).await?;
        let slots: Vec<RegimenSlot> = active
            .iter()
            .map(|regimen| RegimenSlot::from_regimen(regimen, date))
            .collect();
        let all_conflicts = detect_conflicts(&slots, date);
        let relevant: Vec<InteractionConflict> = all_conflicts
            .into_iter()
            .filter(|conflict| {
                target_id.is_none_or(|target| {
                    conflict.fasted_regimen_id == target
                        || conflict.conflicting_regimen_id == target
                })
            })
            .collect();
        if let Some(target) = target_id {
            for conflict in &relevant {
                let other = if conflict.fasted_regimen_id == target {
                    conflict.conflicting_regimen_id
                } else {
                    conflict.fasted_regimen_id
                };
                let warning = InteractionWarning::from_conflict(conflict);
                self.events
                    .publish(
                        user_id,
                        HealthEvent::RegimenInteractionWarning {
                            regimen_id: target,
                            conflicting_regimen_id: other,
                            code: warning.code.clone(),
                            message: warning.message.clone(),
                        },
                    )
                    .await;
            }
        }
        let proposals = propose_safe_stack(&slots, &relevant, date);
        let warnings = relevant
            .iter()
            .map(InteractionWarning::from_conflict)
            .collect();
        Ok((warnings, proposals))
    }
}

fn validate_new(input: &NewRegimen) -> Result<String, HealthError> {
    let name = validate_regimen(&input.name, input.fasted_buffer_min, input.dosage_amount)
        .map_err(HealthError::Validation)?;
    if input.pills_remaining.is_some_and(|value| value < 0) {
        return Err(HealthError::Validation(
            "pills_remaining cannot be negative".to_owned(),
        ));
    }
    if input.pack_size.is_some_and(|value| value < 0) {
        return Err(HealthError::Validation(
            "pack_size cannot be negative".to_owned(),
        ));
    }
    if input.refill_threshold_days.is_some_and(|value| value < 0) {
        return Err(HealthError::Validation(
            "refill_threshold_days cannot be negative".to_owned(),
        ));
    }
    if input
        .estimated_pack_cost_egp
        .is_some_and(|value| value < Decimal::ZERO)
    {
        return Err(HealthError::Validation(
            "estimated_pack_cost_egp cannot be negative".to_owned(),
        ));
    }
    Ok(name)
}

fn clean_optional(value: Option<&str>) -> Option<String> {
    value
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_owned)
}

fn day_bounds(date: NaiveDate) -> (DateTime<Utc>, DateTime<Utc>) {
    let start = date.and_time(NaiveTime::MIN).and_utc();
    (start, start + Duration::days(1))
}

fn is_fasted_regimen(regimen: &Regimen) -> bool {
    regimen.food_rule == Some(FoodRule::EmptyStomach)
        || regimen
            .active_ingredients
            .iter()
            .any(|tag| tag == INGREDIENT_LEVOTHYROXINE)
}

fn slots_for_day(
    active: &[Regimen],
    today_logs: &[RegimenLog],
    date: NaiveDate,
    override_this: Option<(Uuid, DateTime<Utc>)>,
) -> Vec<RegimenSlot> {
    active
        .iter()
        .map(|regimen| {
            let mut slot = RegimenSlot::from_regimen(regimen, date);
            if let Some((log_id, scheduled)) = override_this {
                if regimen.id == log_id {
                    slot.scheduled_for = Some(scheduled);
                    return slot;
                }
            }
            if let Some(log) = today_logs.iter().find(|log| log.regimen_id == regimen.id) {
                slot.scheduled_for = Some(log.scheduled_for);
            }
            slot
        })
        .collect()
}

/// Latest taken/late levothyroxine log on `date`, if any.
fn latest_late_fasted(
    logs: &[RegimenLog],
    regimens: &[Regimen],
    date: NaiveDate,
) -> Option<(DateTime<Utc>, Uuid)> {
    let mut latest: Option<(DateTime<Utc>, Uuid)> = None;
    for log in logs {
        let Some(regimen) = regimens.iter().find(|regimen| regimen.id == log.regimen_id) else {
            continue;
        };
        if log.status != RegimenLogStatus::Late || !is_fasted_regimen(regimen) {
            continue;
        }
        let Some(taken_at) = log.taken_at else {
            continue;
        };
        if taken_at.date_naive() != date {
            continue;
        }
        if latest.is_none_or(|(current, _)| taken_at > current) {
            latest = Some((taken_at, regimen.id));
        }
    }
    latest
}

fn is_refill_due(pills_remaining: Option<i16>, threshold: i16) -> bool {
    pills_remaining.is_some_and(|remaining| remaining <= threshold)
}

fn group_order(group: &str) -> u8 {
    match group {
        "morning_fasted" => 0,
        "with_lunch" => 1,
        "before_sleep" => 2,
        "fixed_time" => 3,
        _ => 4,
    }
}
