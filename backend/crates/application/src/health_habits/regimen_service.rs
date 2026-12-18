//! Smart Medication, Supplement & Lab Protocol Engine use cases (TASK-304A,
//! Doc 03 §3.4; Doc 07 §4.5 fixtures #33–#36).

use std::collections::HashMap;
use std::fmt::Write as _;
use std::sync::Arc;

use chrono::{DateTime, Duration, NaiveDate, Utc};
use lifeos_domain::health_habits::{
    adapt_for_ramadan, classify_taken_status, detect_conflicts, local_date, local_day_bounds,
    mineral_ingredients, normalize_ingredients, propose_safe_stack, ripple_shift,
    safe_coffee_meal_at, stack_group, validate_regimen, FoodRule, InteractionConflict, LabResult,
    RamadanAdaptation, Regimen, RegimenLog, RegimenLogStatus, RegimenSlot, RegimenType,
    RippleShift, StackProposal, TimingAnchor, DEFAULT_REFILL_THRESHOLD_DAYS,
    EDUCATIONAL_DISCLAIMER, INGREDIENT_LEVOTHYROXINE, MINERAL_SEPARATION_MINUTES,
};
use lifeos_domain::prayer::schedule::PrayerSchedule;
use rust_decimal::Decimal;
use uuid::Uuid;

use super::error::HealthError;
use super::ports::{
    HealthEvent, HealthEventPublisher, LabResultRepository, NewLabResult, NewRegimen,
    NewRegimenLog, RegimenLogRepository, RegimenRepository, UpdateLabResult, UpdateRegimen,
};

/// Page size for the daily missed-critical scan.
pub const REGIMEN_SCAN_PAGE_SIZE: i64 = 100;

/// Maximum pills accepted by one restock call (keeps `SMALLINT` safe).
pub const MAX_RESTOCK_PILLS: i16 = 1000;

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

    /// Returns the user's IANA timezone (falls back to `UTC`).
    pub async fn user_timezone(&self, user_id: Uuid) -> Result<String, HealthError> {
        self.regimens.user_timezone(user_id).await
    }

    /// Number of active regimens whose remaining stock is at or below their
    /// refill threshold (defaults to 7 days).
    pub async fn stock_due_count(&self, user_id: Uuid) -> Result<usize, HealthError> {
        let active = self.regimens.list(user_id, true).await?;
        let default_threshold = DEFAULT_REFILL_THRESHOLD_DAYS;
        Ok(active
            .iter()
            .filter(|regimen| {
                regimen.pills_remaining.is_some_and(|pills| {
                    pills <= regimen.refill_threshold_days.unwrap_or(default_threshold)
                })
            })
            .count())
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
        let timezone = self.regimens.user_timezone(user_id).await?;
        let date = local_date(Utc::now(), &timezone);
        let (warnings, proposals) = self
            .evaluate_guard(user_id, Some(regimen.id), date, &timezone)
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
        let next_name = cleaned.name.as_deref().unwrap_or(&existing.name);
        let next_buffer = cleaned
            .fasted_buffer_min
            .unwrap_or(existing.fasted_buffer_min);
        let next_dosage = cleaned.dosage_amount.unwrap_or(existing.dosage_amount);
        validate_regimen(next_name, next_buffer, next_dosage).map_err(HealthError::Validation)?;
        validate_inventory(
            cleaned.pills_remaining.unwrap_or(existing.pills_remaining),
            cleaned.pack_size.unwrap_or(existing.pack_size),
            cleaned
                .refill_threshold_days
                .unwrap_or(existing.refill_threshold_days),
            cleaned
                .estimated_pack_cost_egp
                .unwrap_or(existing.estimated_pack_cost_egp),
        )
        .map_err(HealthError::Validation)?;
        let regimen = self.regimens.update(user_id, regimen_id, &cleaned).await?;
        let timezone = self.regimens.user_timezone(user_id).await?;
        let date = local_date(Utc::now(), &timezone);
        let (warnings, proposals) = self
            .evaluate_guard(user_id, Some(regimen.id), date, &timezone)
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

    /// Records one dose: atomic idempotent log + stock decrement + ripple
    /// schedule updates, then emits `regimen.taken` and `regimen.refill_due`
    /// only on a new row and only on the threshold crossing (fixtures #33,
    /// #35, #36).
    #[allow(clippy::too_many_lines)] // single dose use case: pre-check → atomic write → events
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
        let timezone = self.regimens.user_timezone(user_id).await?;
        let mut taken_instant: Option<DateTime<Utc>> = None;
        if input.status == RegimenLogStatus::Skipped {
            if input.taken_at.is_some() {
                return Err(HealthError::Validation(
                    "skipped doses cannot carry taken_at".to_owned(),
                ));
            }
        } else {
            let Some(instant) = input.taken_at else {
                return Err(HealthError::Validation(
                    "taken_at is required for a taken dose".to_owned(),
                ));
            };
            taken_instant = Some(instant);
        }

        let day = local_date(input.scheduled_for, &timezone);
        let (day_start, day_end) = local_day_bounds(day, &timezone);
        let today_logs = self
            .logs
            .list_for_range(user_id, day_start, day_end)
            .await?;

        // Late-dose ripple pre-check: if a levothyroxine dose was already
        // logged late today, shift this mineral-bearing dose to taken_at + 4h
        // and persist `shifted_by_conflict = true` (fixture #35).
        let mut scheduled_for = input.scheduled_for;
        let mut shifted_by_conflict = input.shifted_by_conflict;
        if input.status != RegimenLogStatus::Skipped
            && !mineral_ingredients(&regimen.active_ingredients).is_empty()
        {
            let all_regimens = self.regimens.list(user_id, false).await?;
            if let Some((late_taken_at, _)) = latest_late_fasted(&today_logs, &all_regimens) {
                let cutoff = late_taken_at + Duration::minutes(MINERAL_SEPARATION_MINUTES);
                if scheduled_for >= late_taken_at && scheduled_for < cutoff {
                    scheduled_for = cutoff;
                    shifted_by_conflict = true;
                }
            }
        }
        let status = match (input.status, taken_instant) {
            (RegimenLogStatus::Skipped, _) => RegimenLogStatus::Skipped,
            (_, Some(instant)) => classify_taken_status(scheduled_for, instant),
            (_, None) => input.status,
        };

        // Prospective ripple shifts for a late fasted dose (persisted inside
        // the atomic write alongside the log and stock decrement).
        let mut ripple_shifts = Vec::new();
        let mut ripple_updates: Vec<(Uuid, DateTime<Utc>)> = Vec::new();
        if status == RegimenLogStatus::Late && is_fasted_regimen(&regimen) {
            if let Some(instant) = taken_instant {
                let active = self.regimens.list(user_id, true).await?;
                let slots = slots_for_day(&active, &today_logs, day, &timezone, None);
                ripple_shifts = ripple_shift(&slots, instant, day, regimen_id);
                for shift in &ripple_shifts {
                    for existing in &today_logs {
                        if existing.regimen_id == shift.regimen_id
                            && existing.scheduled_for != shift.new_scheduled_for
                        {
                            ripple_updates.push((existing.id, shift.new_scheduled_for));
                        }
                    }
                }
                ripple_updates.sort_by_key(|(id, _)| *id);
                ripple_updates.dedup_by_key(|(id, _)| *id);
            }
        }

        let decrement_stock = input.status != RegimenLogStatus::Skipped;
        let outcome = self
            .logs
            .insert_with_stock(
                user_id,
                &NewRegimenLog {
                    regimen_id,
                    scheduled_for,
                    taken_at: taken_instant,
                    status,
                    shifted_by_conflict,
                    notes: input.notes,
                    client_event_id,
                },
                decrement_stock,
                &ripple_updates,
            )
            .await?;
        let persisted = outcome.persisted;
        let log = outcome.log;
        let is_taken = matches!(log.status, RegimenLogStatus::Taken | RegimenLogStatus::Late);
        let fallback_threshold = regimen
            .refill_threshold_days
            .unwrap_or(DEFAULT_REFILL_THRESHOLD_DAYS)
            .max(0);
        let (pills_remaining, refill_threshold_days, refill_due) =
            if let Some(stock) = outcome.stock {
                (
                    stock.pills_remaining,
                    stock.refill_threshold_days,
                    stock.refill_due,
                )
            } else {
                let remaining = regimen.pills_remaining;
                (
                    remaining,
                    fallback_threshold,
                    remaining.is_some_and(|value| value <= fallback_threshold),
                )
            };

        if persisted && is_taken {
            if let Some(stock) = outcome.stock {
                let taken_at = log.taken_at.unwrap_or(log.scheduled_for);
                let safe_at = is_fasted_regimen(&regimen)
                    .then(|| safe_coffee_meal_at(taken_at, regimen.fasted_buffer_min));
                self.events
                    .publish(
                        user_id,
                        HealthEvent::RegimenTaken {
                            regimen_id,
                            regimen_name: regimen.name.clone(),
                            status: log.status,
                            taken_at,
                            safe_coffee_meal_at: safe_at,
                            pills_remaining: stock.pills_remaining,
                        },
                    )
                    .await;
                let crossed_threshold = outcome
                    .previous_pills_remaining
                    .is_none_or(|previous| previous > stock.refill_threshold_days);
                if stock.refill_due && crossed_threshold {
                    self.events
                        .publish(
                            user_id,
                            HealthEvent::RegimenRefillDue {
                                regimen_id,
                                regimen_name: regimen.name.clone(),
                                pills_remaining: stock.pills_remaining.unwrap_or(0),
                                refill_threshold_days: stock.refill_threshold_days,
                                estimated_pack_cost_egp: regimen.estimated_pack_cost_egp,
                            },
                        )
                        .await;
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
            refill_threshold_days,
            refill_due,
            safe_coffee_meal_at,
            ripple_shifts: if persisted { ripple_shifts } else { Vec::new() },
            disclaimer: EDUCATIONAL_DISCLAIMER.to_owned(),
        })
    }

    /// Deterministic daily stack for the Today Home Card 4 and the Regimen &
    /// Labs Sub-Tab consumer (Doc 07 §6.7-59/61).
    pub async fn day_stack(&self, user_id: Uuid, date: NaiveDate) -> Result<DayStack, HealthError> {
        let timezone = self.regimens.user_timezone(user_id).await?;
        let active = self.regimens.list(user_id, true).await?;
        let (day_start, day_end) = local_day_bounds(date, &timezone);
        let today_logs = self
            .logs
            .list_for_range(user_id, day_start, day_end)
            .await?;
        let slots = slots_for_day(&active, &today_logs, date, &timezone, None);
        let conflicts = detect_conflicts(&slots, date);
        let proposals = propose_safe_stack(&slots, &conflicts, date);

        let mut ripple_shifts = Vec::new();
        if let Some((late_taken_at, fasted_id)) = latest_late_fasted(&today_logs, &active) {
            ripple_shifts = ripple_shift(&slots, late_taken_at, date, fasted_id);
        }

        let mut stack_slots: Vec<StackSlot> = active
            .iter()
            .map(|regimen| {
                let log = today_logs.iter().find(|log| log.regimen_id == regimen.id);
                let mut instant = log.map(|log| log.scheduled_for).or_else(|| {
                    regimen
                        .timing_anchor
                        .and_then(|anchor| anchor.nominal_instant_in_timezone(date, &timezone))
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

    /// Lists this user's dose logs scheduled on `date` in their timezone.
    pub async fn list_logs(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<RegimenLog>, HealthError> {
        let timezone = self.regimens.user_timezone(user_id).await?;
        let (start, end) = local_day_bounds(date, &timezone);
        self.logs.list_for_range(user_id, start, end).await
    }

    /// Deletes one regimen log (adherence correction); `false`/404 when it
    /// does not exist for this user and regimen.
    pub async fn delete_log(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        log_id: Uuid,
    ) -> Result<(), HealthError> {
        self.regimens
            .find(user_id, regimen_id)
            .await?
            .ok_or(HealthError::NotFound("regimen"))?;
        if !self.logs.delete(user_id, regimen_id, log_id).await? {
            return Err(HealthError::NotFound("regimen log"));
        }
        Ok(())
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
        if pills_added > MAX_RESTOCK_PILLS {
            return Err(HealthError::Validation(format!(
                "pills_added cannot exceed {MAX_RESTOCK_PILLS}"
            )));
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
        let biomarker_key = normalize_biomarker(&input.biomarker_key)?;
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

    /// Reads one lab result (tenancy-safe 404).
    pub async fn get_lab_result(
        &self,
        user_id: Uuid,
        lab_id: Uuid,
    ) -> Result<LabResult, HealthError> {
        self.labs
            .find(user_id, lab_id)
            .await?
            .ok_or(HealthError::NotFound("lab result"))
    }

    /// Applies a partial lab-result update with the same validation as create.
    pub async fn update_lab_result(
        &self,
        user_id: Uuid,
        lab_id: Uuid,
        changes: &UpdateLabResult,
    ) -> Result<LabResult, HealthError> {
        let existing = self
            .labs
            .find(user_id, lab_id)
            .await?
            .ok_or(HealthError::NotFound("lab result"))?;
        let mut cleaned = changes.clone();
        if let Some(raw) = cleaned.biomarker_key.as_deref() {
            cleaned.biomarker_key = Some(normalize_biomarker(raw)?);
        }
        if let Some(panel) = cleaned.panel_name.as_ref() {
            cleaned.panel_name = Some(clean_optional(panel.as_deref()));
        }
        if let Some(unit) = cleaned.unit.as_ref() {
            cleaned.unit = Some(clean_optional(unit.as_deref()));
        }
        if let Some(notes) = cleaned.notes.as_ref() {
            cleaned.notes = Some(clean_optional(notes.as_deref()));
        }
        let next_low = cleaned.ref_low.unwrap_or(existing.ref_low);
        let next_high = cleaned.ref_high.unwrap_or(existing.ref_high);
        if let (Some(low), Some(high)) = (next_low, next_high) {
            if low > high {
                return Err(HealthError::Validation(
                    "ref_low cannot exceed ref_high".to_owned(),
                ));
            }
        }
        self.labs.update(user_id, lab_id, &cleaned).await
    }

    /// Deletes one lab result.
    pub async fn delete_lab_result(&self, user_id: Uuid, lab_id: Uuid) -> Result<(), HealthError> {
        if !self.labs.delete(user_id, lab_id).await? {
            return Err(HealthError::NotFound("lab result"));
        }
        Ok(())
    }

    /// Lists lab results optionally filtered by biomarker key / panel name.
    pub async fn list_lab_results(
        &self,
        user_id: Uuid,
        biomarker_key: Option<&str>,
        panel_name: Option<&str>,
    ) -> Result<Vec<LabResult>, HealthError> {
        let key = biomarker_key.and_then(lifeos_domain::health_habits::normalize_ingredient);
        let panel = panel_name.map(str::trim).filter(|value| !value.is_empty());
        self.labs.list(user_id, key.as_deref(), panel).await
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
                    md_cell(&result.biomarker_key),
                    md_cell(result.panel_name.as_deref().unwrap_or("—")),
                    value,
                    md_cell(result.unit.as_deref().unwrap_or("—")),
                    reference,
                    tested,
                    due,
                );
            }
            out.push('\n');
            for result in results.iter().filter(|result| result.notes.is_some()) {
                let note = result
                    .notes
                    .as_deref()
                    .unwrap_or_default()
                    .replace(['\n', '\r'], " ");
                let _ = writeln!(out, "- **{}**: {note}", md_cell(&result.biomarker_key));
            }
            out.push('\n');
        }
        let _ = writeln!(out, "> {EDUCATIONAL_DISCLAIMER}");
        Ok(out)
    }

    /// Daily missed-critical scan: pages active `prescription_critical`
    /// regimens and records a `missed` log for the last completed day when no
    /// log exists, emitting `regimen.missed_critical` once per regimen/day
    /// (durable via the unique `client_event_id`). The evaluated day window
    /// and synthetic dose slot are resolved in each user's IANA timezone, and
    /// regimens created after the evaluated day are skipped.
    pub async fn run_daily_regimen_scan(&self, today: NaiveDate) -> Result<usize, HealthError> {
        let Some(yesterday) = today.pred_opt() else {
            return Ok(0);
        };
        let mut after: Option<Uuid> = None;
        let mut published = 0_usize;
        let mut timezones: HashMap<Uuid, String> = HashMap::new();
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
                let timezone = if let Some(cached) = timezones.get(&user_id) {
                    cached.clone()
                } else {
                    let fetched = self.regimens.user_timezone(user_id).await?;
                    timezones.insert(user_id, fetched.clone());
                    fetched
                };
                match self
                    .scan_critical_regimen(user_id, &regimen, yesterday, &timezone)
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
        timezone: &str,
    ) -> Result<bool, HealthError> {
        let (start, end) = local_day_bounds(yesterday, timezone);
        if regimen.created_at >= end {
            return Ok(false);
        }
        if self
            .logs
            .has_log_in_range(user_id, regimen.id, start, end)
            .await?
        {
            return Ok(false);
        }
        let missed_slot = regimen
            .timing_anchor
            .and_then(|anchor| anchor.nominal_instant_in_timezone(yesterday, timezone))
            .unwrap_or_else(|| start + Duration::hours(10));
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

    /// Runs the deterministic guard against all active regimens (including
    /// today's logs and a late levothyroxine taken instant) and returns
    /// conflicts/proposals involving `target_id`, publishing
    /// `regimen.interaction_warning` for that target.
    async fn evaluate_guard(
        &self,
        user_id: Uuid,
        target_id: Option<Uuid>,
        date: NaiveDate,
        timezone: &str,
    ) -> Result<(Vec<InteractionWarning>, Vec<StackProposal>), HealthError> {
        let active = self.regimens.list(user_id, true).await?;
        let (day_start, day_end) = local_day_bounds(date, timezone);
        let today_logs = self
            .logs
            .list_for_range(user_id, day_start, day_end)
            .await?;
        let slots = slots_for_day(&active, &today_logs, date, timezone, None);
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
    validate_inventory(
        input.pills_remaining,
        input.pack_size,
        input.refill_threshold_days,
        input.estimated_pack_cost_egp,
    )
    .map_err(HealthError::Validation)?;
    Ok(name)
}

fn validate_inventory(
    pills_remaining: Option<i16>,
    pack_size: Option<i16>,
    refill_threshold_days: Option<i16>,
    estimated_pack_cost_egp: Option<Decimal>,
) -> Result<(), String> {
    if pills_remaining.is_some_and(|value| value < 0) {
        return Err("pills_remaining cannot be negative".to_owned());
    }
    if pack_size.is_some_and(|value| value < 0) {
        return Err("pack_size cannot be negative".to_owned());
    }
    if refill_threshold_days.is_some_and(|value| value < 0) {
        return Err("refill_threshold_days cannot be negative".to_owned());
    }
    if estimated_pack_cost_egp.is_some_and(|value| value < Decimal::ZERO) {
        return Err("estimated_pack_cost_egp cannot be negative".to_owned());
    }
    Ok(())
}

fn normalize_biomarker(raw: &str) -> Result<String, HealthError> {
    lifeos_domain::health_habits::normalize_ingredient(raw)
        .ok_or_else(|| HealthError::Validation("biomarker_key is required".to_owned()))
}

fn clean_optional(value: Option<&str>) -> Option<String> {
    value
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_owned)
}

fn md_cell(raw: &str) -> String {
    raw.replace(['|', '\n', '\r'], " ")
}

fn is_fasted_regimen(regimen: &Regimen) -> bool {
    regimen.food_rule == Some(FoodRule::EmptyStomach)
        || regimen
            .active_ingredients
            .iter()
            .any(|tag| tag == INGREDIENT_LEVOTHYROXINE)
}

/// Builds the day's slots for the interaction guard, using today's logs when
/// present and the actual intake instant of a late levothyroxine dose so the
/// four-hour separation is checked against real timing (Doc 03 §3.4-11).
fn slots_for_day(
    active: &[Regimen],
    today_logs: &[RegimenLog],
    date: NaiveDate,
    timezone: &str,
    override_this: Option<(Uuid, DateTime<Utc>)>,
) -> Vec<RegimenSlot> {
    let mut slots: Vec<RegimenSlot> = active
        .iter()
        .map(|regimen| {
            let mut slot = RegimenSlot::from_regimen(regimen, date, timezone);
            if let Some((regimen_id, scheduled)) = override_this {
                if regimen.id == regimen_id {
                    slot.scheduled_for = Some(scheduled);
                    return slot;
                }
            }
            if let Some(log) = today_logs.iter().find(|log| log.regimen_id == regimen.id) {
                slot.scheduled_for = Some(log.scheduled_for);
            }
            slot
        })
        .collect();
    if let Some((late_taken_at, fasted_id)) = latest_late_fasted(today_logs, active) {
        for slot in &mut slots {
            if slot.regimen_id == fasted_id {
                slot.scheduled_for = Some(late_taken_at);
            }
        }
    }
    slots
}

/// Latest taken/late levothyroxine log in the day's log slice, if any.
fn latest_late_fasted(logs: &[RegimenLog], regimens: &[Regimen]) -> Option<(DateTime<Utc>, Uuid)> {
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
        if latest.is_none_or(|(current, _)| taken_at > current) {
            latest = Some((taken_at, regimen.id));
        }
    }
    latest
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
