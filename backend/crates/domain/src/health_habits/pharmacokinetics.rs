//! Deterministic Pharmacokinetic Timing & Interaction Guard (TASK-304A,
//! Doc 03 §3.4-8/9/10/11/12/13; Doc 07 §4.5 fixtures #33–#36).
//!
//! Pure Rust: every function is total and deterministic, with zero IO
//! (Doc 06 §2.2). All timestamps are UTC; nominal anchor minutes exist so a
//! regimen without an explicit scheduled instant still participates in the
//! deterministic conflict math.

use chrono::{DateTime, Duration, NaiveDate, Utc};
use uuid::Uuid;

use super::regimens::{
    Regimen, RegimenLogStatus, TimingAnchor, DEFAULT_REFILL_THRESHOLD_DAYS, INGREDIENT_CALCIUM,
    INGREDIENT_IRON, INGREDIENT_LEVOTHYROXINE, INGREDIENT_MAGNESIUM, INGREDIENT_OMEGA_3,
    INGREDIENT_VITAMIN_D, INGREDIENT_ZINC,
};

/// Default fasted/coffee buffer in minutes (Doc 03 §3.4-9).
pub const DEFAULT_FASTED_BUFFER_MINUTES: i64 = 45;
/// Lower bound of the configurable fasted buffer.
pub const MIN_FASTED_BUFFER_MINUTES: i64 = 30;
/// Upper bound of the configurable fasted buffer.
pub const MAX_FASTED_BUFFER_MINUTES: i64 = 60;
/// Minimum separation between levothyroxine and minerals: 4 hours
/// (Doc 03 §3.4-10; Doc 07 §4.5 #34).
pub const MINERAL_SEPARATION_MINUTES: i64 = 240;
/// A taken dose later than this window is recorded as `late`.
pub const LATE_DOSE_WINDOW_MINUTES: i64 = 60;
/// Machine code the deterministic guard returns for mineral conflicts.
pub const ABSORPTION_CONFLICT_CODE: &str = "ABSORPTION_CONFLICT";
/// Minerals that bind levothyroxine absorption.
pub const MINERAL_CONFLICT_INGREDIENTS: [&str; 4] = [
    INGREDIENT_CALCIUM,
    INGREDIENT_IRON,
    INGREDIENT_MAGNESIUM,
    INGREDIENT_ZINC,
];
/// Fat-soluble ingredients that should ride the lunch window with a meal.
pub const FAT_SOLUBLE_INGREDIENTS: [&str; 2] = [INGREDIENT_OMEGA_3, INGREDIENT_VITAMIN_D];

/// One regimen projected onto a day's schedule for the timing guard.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RegimenSlot {
    /// Owning regimen id.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Active-ingredient tags.
    pub active_ingredients: Vec<String>,
    /// Food rule when configured.
    pub food_rule: Option<super::regimens::FoodRule>,
    /// Timing anchor when configured.
    pub timing_anchor: Option<TimingAnchor>,
    /// Explicit scheduled instant; falls back to the anchor's nominal instant.
    pub scheduled_for: Option<DateTime<Utc>>,
}

impl RegimenSlot {
    /// Projects a stored regimen onto a day, resolving the nominal anchor
    /// instant in the user's IANA timezone.
    #[must_use]
    pub fn from_regimen(regimen: &Regimen, date: NaiveDate, timezone: &str) -> Self {
        Self {
            regimen_id: regimen.id,
            name: regimen.name.clone(),
            active_ingredients: regimen.active_ingredients.clone(),
            food_rule: regimen.food_rule,
            timing_anchor: regimen.timing_anchor,
            scheduled_for: scheduled_date(regimen, date, timezone),
        }
    }

    /// Resolves the scheduled instant for `date` (explicit or nominal).
    #[must_use]
    pub fn instant_for(&self, date: NaiveDate) -> Option<DateTime<Utc>> {
        self.scheduled_for.or_else(|| {
            self.timing_anchor
                .and_then(|anchor| anchor.nominal_instant(date))
        })
    }
}

fn scheduled_date(regimen: &Regimen, date: NaiveDate, timezone: &str) -> Option<DateTime<Utc>> {
    // Health regimens store no clock column; the anchor supplies the nominal
    // instant in the user's timezone. Callers may override via `scheduled_for`
    // when a day's log exists.
    regimen
        .timing_anchor
        .and_then(|anchor| anchor.nominal_instant_in_timezone(date, timezone))
}

/// One deterministic absorption conflict between a fasted levothyroxine
/// regimen and a mineral-bearing regimen scheduled inside the 4-hour window.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InteractionConflict {
    /// Machine code (`ABSORPTION_CONFLICT`).
    pub code: &'static str,
    /// The fasted levothyroxine regimen.
    pub fasted_regimen_id: Uuid,
    /// Human label of the fasted regimen.
    pub fasted_regimen_name: String,
    /// The mineral-bearing regimen scheduled too close.
    pub conflicting_regimen_id: Uuid,
    /// Human label of the conflicting regimen.
    pub conflicting_regimen_name: String,
    /// Minerals that triggered the conflict, sorted.
    pub conflicting_ingredients: Vec<String>,
    /// Required separation in minutes (240).
    pub required_gap_minutes: i64,
    /// Earliest safe instant for the conflicting regimen (fasted + 4h).
    pub safe_from: DateTime<Utc>,
}

/// Proposed safe-stack placement for one regimen (Doc 03 §3.4-10.1).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StackProposal {
    /// Regimen being proposed.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Proposed anchor.
    pub proposed_anchor: TimingAnchor,
    /// Proposed instant when the anchor is clock-bound.
    pub proposed_time: Option<DateTime<Utc>>,
    /// Human-readable rationale naming the rule.
    pub rationale: String,
}

/// One shifted slot produced by the late-dose ripple (Doc 03 §3.4-11).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RippleShift {
    /// Regimen whose slot moves.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Slot time before the ripple.
    pub original_scheduled_for: DateTime<Utc>,
    /// Safe slot time after the ripple (`max(original, taken_at + 4h)`).
    pub new_scheduled_for: DateTime<Utc>,
}

/// Outcome of one Taken decrement (Doc 03 §3.4-13; fixture #36).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct StockOutcome {
    /// Remaining pills after decrement (None when stock is not tracked).
    pub pills_remaining: Option<i16>,
    /// Effective refill threshold in days.
    pub refill_threshold_days: i16,
    /// True when remaining stock is at or below the refill threshold.
    pub refill_due: bool,
}

/// One regimen's adapted Ramadan anchor (Doc 03 §3.4-12).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RamadanAdaptation {
    /// Regimen being adapted.
    pub regimen_id: Uuid,
    /// Human label.
    pub name: String,
    /// Anchor before adaptation.
    pub original_anchor: Option<TimingAnchor>,
    /// Adapted anchor (always a fasting anchor).
    pub adapted_anchor: TimingAnchor,
    /// Guidance note.
    pub note: &'static str,
}

/// Computes the exact minute breakfast or morning coffee becomes safe after a
/// fasted dose (Doc 03 §3.4-9; fixture #33: 07:00 + 45m = 07:45).
#[must_use]
pub fn safe_coffee_meal_at(
    taken_at: DateTime<Utc>,
    fasted_buffer_min: Option<i16>,
) -> DateTime<Utc> {
    let minutes = fasted_buffer_min.map_or(DEFAULT_FASTED_BUFFER_MINUTES, |raw| {
        i64::from(raw).clamp(MIN_FASTED_BUFFER_MINUTES, MAX_FASTED_BUFFER_MINUTES)
    });
    taken_at + Duration::minutes(minutes)
}

/// True when the slot is a fasted medication (empty stomach or levothyroxine).
#[must_use]
pub fn is_fasted_slot(slot: &RegimenSlot) -> bool {
    slot.food_rule == Some(super::regimens::FoodRule::EmptyStomach)
        || slot
            .active_ingredients
            .iter()
            .any(|tag| tag == INGREDIENT_LEVOTHYROXINE)
}

/// Minerals present in an ingredient list, sorted and deduplicated.
#[must_use]
pub fn mineral_ingredients(ingredients: &[String]) -> Vec<String> {
    let mut out: Vec<String> = ingredients
        .iter()
        .filter(|tag| MINERAL_CONFLICT_INGREDIENTS.contains(&tag.as_str()))
        .cloned()
        .collect();
    out.sort();
    out.dedup();
    out
}

fn has_fat_soluble(ingredients: &[String]) -> bool {
    ingredients
        .iter()
        .any(|tag| FAT_SOLUBLE_INGREDIENTS.contains(&tag.as_str()))
}

/// Detects every `ABSORPTION_CONFLICT`: a mineral-bearing regimen scheduled
/// within 4 hours of a levothyroxine regimen (Doc 03 §3.4-10; fixture #34).
#[must_use]
pub fn detect_conflicts(slots: &[RegimenSlot], date: NaiveDate) -> Vec<InteractionConflict> {
    let mut conflicts = Vec::new();
    for fasted in slots {
        if !fasted
            .active_ingredients
            .iter()
            .any(|tag| tag == INGREDIENT_LEVOTHYROXINE)
        {
            continue;
        }
        let Some(fasted_time) = fasted.instant_for(date) else {
            continue;
        };
        for other in slots {
            if other.regimen_id == fasted.regimen_id {
                continue;
            }
            let minerals = mineral_ingredients(&other.active_ingredients);
            if minerals.is_empty() {
                continue;
            }
            let Some(other_time) = other.instant_for(date) else {
                continue;
            };
            let gap = (other_time - fasted_time).num_minutes().abs();
            if gap >= MINERAL_SEPARATION_MINUTES {
                continue;
            }
            conflicts.push(InteractionConflict {
                code: ABSORPTION_CONFLICT_CODE,
                fasted_regimen_id: fasted.regimen_id,
                fasted_regimen_name: fasted.name.clone(),
                conflicting_regimen_id: other.regimen_id,
                conflicting_regimen_name: other.name.clone(),
                conflicting_ingredients: minerals,
                required_gap_minutes: MINERAL_SEPARATION_MINUTES,
                safe_from: fasted_time + Duration::minutes(MINERAL_SEPARATION_MINUTES),
            });
        }
    }
    conflicts.sort_by(|left, right| {
        left.fasted_regimen_id
            .cmp(&right.fasted_regimen_id)
            .then_with(|| {
                left.conflicting_regimen_id
                    .cmp(&right.conflicting_regimen_id)
            })
    });
    conflicts
}

fn is_standalone_magnesium(slot: &RegimenSlot) -> bool {
    let minerals = mineral_ingredients(&slot.active_ingredients);
    minerals == [INGREDIENT_MAGNESIUM.to_owned()]
}

fn push_unique(proposals: &mut Vec<StackProposal>, proposal: StackProposal) {
    if !proposals
        .iter()
        .any(|existing| existing.regimen_id == proposal.regimen_id)
    {
        proposals.push(proposal);
    }
}

/// Deterministic safe-stack proposal for every regimen involved in a conflict
/// (Doc 03 §3.4-10.1; fixture #34):
/// - multivitamins / fatty-meal items / fat-soluble companions → Lunch at
///   `safe_from` (>= 4h after T4),
/// - standalone magnesium → Pre-Sleep,
/// - other minerals → the lunch window at `safe_from`.
#[must_use]
pub fn propose_safe_stack(
    slots: &[RegimenSlot],
    conflicts: &[InteractionConflict],
    date: NaiveDate,
) -> Vec<StackProposal> {
    let mut proposals: Vec<StackProposal> = Vec::new();

    for conflict in conflicts {
        let Some(slot) = slots
            .iter()
            .find(|slot| slot.regimen_id == conflict.conflicting_regimen_id)
        else {
            continue;
        };
        if is_standalone_magnesium(slot) {
            push_unique(&mut proposals, StackProposal {
                regimen_id: slot.regimen_id,
                name: slot.name.clone(),
                proposed_anchor: TimingAnchor::BeforeSleep,
                proposed_time: None,
                rationale: "Move standalone magnesium to the pre-sleep wind-down so it stays >= 4h from levothyroxine.".to_owned(),
            });
            continue;
        }
        let fatty_meal = slot.food_rule == Some(super::regimens::FoodRule::WithFattyMeal)
            || has_fat_soluble(&slot.active_ingredients)
            || conflict.conflicting_ingredients.len() >= 2;
        if fatty_meal {
            push_unique(&mut proposals, StackProposal {
                regimen_id: slot.regimen_id,
                name: slot.name.clone(),
                proposed_anchor: TimingAnchor::WithMainMeal,
                proposed_time: Some(conflict.safe_from),
                rationale: "Shift to lunch (>= 4h after levothyroxine) with a fatty meal for absorption.".to_owned(),
            });
        } else {
            push_unique(&mut proposals, StackProposal {
                regimen_id: slot.regimen_id,
                name: slot.name.clone(),
                proposed_anchor: TimingAnchor::WithMainMeal,
                proposed_time: Some(conflict.safe_from),
                rationale: "Shift to the main meal (>= 4h after levothyroxine); minerals must stay separated from levothyroxine.".to_owned(),
            });
        }
    }

    // Fat-soluble companions sharing the morning window (e.g. Omega-3 with a
    // fatty breakfast) ride the same lunch shift as their mineral conflict.
    for conflict in conflicts {
        let Some(fasted_time) = slots
            .iter()
            .find(|slot| slot.regimen_id == conflict.fasted_regimen_id)
            .and_then(|slot| slot.instant_for(date))
        else {
            continue;
        };
        for slot in slots {
            if slot.regimen_id == conflict.fasted_regimen_id
                || proposals
                    .iter()
                    .any(|existing| existing.regimen_id == slot.regimen_id)
            {
                continue;
            }
            let partner = slot.food_rule == Some(super::regimens::FoodRule::WithFattyMeal)
                || has_fat_soluble(&slot.active_ingredients);
            if !partner {
                continue;
            }
            let Some(time) = slot.instant_for(date) else {
                continue;
            };
            let gap = (time - fasted_time).num_minutes().abs();
            if gap >= MINERAL_SEPARATION_MINUTES {
                continue;
            }
            push_unique(&mut proposals, StackProposal {
                regimen_id: slot.regimen_id,
                name: slot.name.clone(),
                proposed_anchor: TimingAnchor::WithMainMeal,
                proposed_time: Some(conflict.safe_from),
                rationale: "Pair with lunch (>= 4h after levothyroxine) so fat-soluble nutrients absorb with a fatty meal.".to_owned(),
            });
        }
    }

    proposals.sort_by(|left, right| {
        left.proposed_time
            .cmp(&right.proposed_time)
            .then_with(|| left.name.cmp(&right.name))
            .then_with(|| left.regimen_id.cmp(&right.regimen_id))
    });
    proposals
}

/// Dynamic late-dose ripple shift (Doc 03 §3.4-11; fixture #35): for a
/// levothyroxine dose taken late at `late_taken_at`, every upcoming
/// mineral-bearing slot on `date` inside the 4h window moves to
/// `late_taken_at + 4h`.
#[must_use]
pub fn ripple_shift(
    slots: &[RegimenSlot],
    late_taken_at: DateTime<Utc>,
    date: NaiveDate,
    fasted_regimen_id: Uuid,
) -> Vec<RippleShift> {
    let cutoff = late_taken_at + Duration::minutes(MINERAL_SEPARATION_MINUTES);
    let mut shifts = Vec::new();
    for slot in slots {
        if slot.regimen_id == fasted_regimen_id {
            continue;
        }
        if mineral_ingredients(&slot.active_ingredients).is_empty() {
            continue;
        }
        let Some(original) = slot.instant_for(date) else {
            continue;
        };
        if original >= late_taken_at && original < cutoff {
            shifts.push(RippleShift {
                regimen_id: slot.regimen_id,
                name: slot.name.clone(),
                original_scheduled_for: original,
                new_scheduled_for: cutoff,
            });
        }
    }
    shifts.sort_by(|left, right| {
        left.new_scheduled_for
            .cmp(&right.new_scheduled_for)
            .then_with(|| left.regimen_id.cmp(&right.regimen_id))
    });
    shifts
}

/// Classifies a taken dose as `late` when it lands later than the configured
/// window after `scheduled_for`.
#[must_use]
pub fn classify_taken_status(
    scheduled_for: DateTime<Utc>,
    taken_at: DateTime<Utc>,
) -> RegimenLogStatus {
    if taken_at > scheduled_for + Duration::minutes(LATE_DOSE_WINDOW_MINUTES) {
        RegimenLogStatus::Late
    } else {
        RegimenLogStatus::Taken
    }
}

/// Pure stock decrement (Doc 03 §3.4-13; fixture #36: 8 → 7 with threshold 7
/// flags `refill_due`).
#[must_use]
pub fn take_stock(
    pills_remaining: Option<i16>,
    refill_threshold_days: Option<i16>,
) -> StockOutcome {
    let threshold = refill_threshold_days
        .unwrap_or(DEFAULT_REFILL_THRESHOLD_DAYS)
        .max(0);
    match pills_remaining {
        None => StockOutcome {
            pills_remaining: None,
            refill_threshold_days: threshold,
            refill_due: false,
        },
        Some(current) => {
            let remaining = if current > 0 { current - 1 } else { 0 };
            StockOutcome {
                pills_remaining: Some(remaining),
                refill_threshold_days: threshold,
                refill_due: remaining <= threshold,
            }
        }
    }
}

/// Saturating restock addition for the 1-tap pharmacy restock (fixture #36).
#[must_use]
pub fn restock_pills(current: Option<i16>, pills_added: i16) -> Option<i16> {
    let added = pills_added.max(0);
    Some(current.unwrap_or(0).saturating_add(added))
}

/// Adapts one regimen to the Ramadan fasting template (Doc 03 §3.4-12):
/// fasted morning medications move to pre-Suhoor, everything else moves to
/// the 3–4h post-Iftar bedtime window. Never returns a daytime anchor.
#[must_use]
pub fn adapt_for_ramadan(
    regimen_id: Uuid,
    name: &str,
    anchor: Option<TimingAnchor>,
    fasted: bool,
) -> RamadanAdaptation {
    let fasted_morning = fasted
        || matches!(
            anchor,
            Some(TimingAnchor::UponWakingFasted | TimingAnchor::AfterFajr)
        );
    if fasted_morning {
        RamadanAdaptation {
            regimen_id,
            name: name.to_owned(),
            original_anchor: anchor,
            adapted_anchor: TimingAnchor::PreSuhoorFasted,
            note: "Take fasted in the pre-Suhoor window (Ramadan fasting template).",
        }
    } else {
        RamadanAdaptation {
            regimen_id,
            name: name.to_owned(),
            original_anchor: anchor,
            adapted_anchor: TimingAnchor::PostIftarBedtime,
            note: "Take 3–4h after Iftar in the bedtime window (Ramadan fasting template).",
        }
    }
}

/// Stack group label for a timing anchor (Today Home Card 4 pills,
/// Doc 07 §6.7-59).
#[must_use]
pub const fn stack_group(anchor: Option<TimingAnchor>) -> &'static str {
    match anchor {
        Some(
            TimingAnchor::UponWakingFasted
            | TimingAnchor::AfterFajr
            | TimingAnchor::WithBreakfast
            | TimingAnchor::PreSuhoorFasted,
        ) => "morning_fasted",
        Some(TimingAnchor::WithMainMeal | TimingAnchor::AfterMaghrib) => "with_lunch",
        Some(TimingAnchor::BeforeSleep | TimingAnchor::PostIftarBedtime) => "before_sleep",
        Some(TimingAnchor::FixedTime) => "fixed_time",
        None => "unscheduled",
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::{DateTime, NaiveDate, TimeZone, Utc};
    use uuid::Uuid;

    use super::{
        adapt_for_ramadan, classify_taken_status, detect_conflicts, propose_safe_stack,
        restock_pills, ripple_shift, safe_coffee_meal_at, stack_group, take_stock, RegimenSlot,
        ABSORPTION_CONFLICT_CODE, DEFAULT_FASTED_BUFFER_MINUTES, MINERAL_SEPARATION_MINUTES,
    };
    use crate::health_habits::regimens::{
        normalize_ingredients, FoodRule, RegimenLogStatus, TimingAnchor,
    };

    fn day() -> NaiveDate {
        NaiveDate::from_ymd_opt(2026, 12, 16).unwrap()
    }

    fn at(hour: u32, minute: u32) -> DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 16, hour, minute, 0)
            .single()
            .unwrap()
    }

    fn slot(
        id: u128,
        name: &str,
        ingredients: &[&str],
        food_rule: Option<FoodRule>,
        anchor: TimingAnchor,
    ) -> RegimenSlot {
        RegimenSlot {
            regimen_id: Uuid::from_u128(id),
            name: name.to_owned(),
            active_ingredients: normalize_ingredients(ingredients.iter().copied()),
            food_rule,
            timing_anchor: Some(anchor),
            scheduled_for: anchor.nominal_instant(day()),
        }
    }

    /// Doc 07 §4.5 fixture #33.
    #[test]
    fn fixture_33_fasted_buffer_log_at_0700_returns_safe_coffee_meal_at_0745() {
        let safe = safe_coffee_meal_at(at(7, 0), Some(45));
        assert_eq!(safe, at(7, 45));
        assert_eq!(safe_coffee_meal_at(at(7, 0), None), at(7, 45));
        assert_eq!(DEFAULT_FASTED_BUFFER_MINUTES, 45);
        // Out-of-range buffers clamp to the 30–60m window.
        assert_eq!(safe_coffee_meal_at(at(7, 0), Some(5)), at(7, 30));
        assert_eq!(safe_coffee_meal_at(at(7, 0), Some(120)), at(8, 0));
    }

    /// Doc 07 §4.5 fixture #34.
    #[test]
    fn fixture_34_conflicting_multivitamin_flags_absorption_conflict_and_proposes_lunch_and_pre_sleep(
    ) {
        let t4 = slot(
            1,
            "Levothyroxine 50mcg",
            &["levothyroxine"],
            Some(FoodRule::EmptyStomach),
            TimingAnchor::UponWakingFasted, // 07:00
        );
        let limit = slot(
            2,
            "Limitless Man",
            &["calcium", "iron", "magnesium", "zinc", "vitamin_d"],
            Some(FoodRule::WithFattyMeal),
            TimingAnchor::WithBreakfast, // 08:00
        );
        let omega = slot(
            3,
            "Omega-3",
            &["omega_3"],
            Some(FoodRule::WithFattyMeal),
            TimingAnchor::WithBreakfast, // 08:00
        );
        let mag = slot(
            4,
            "Magnesium",
            &["magnesium"],
            Some(FoodRule::Any),
            TimingAnchor::WithBreakfast, // 08:00
        );
        let slots = vec![t4, limit, omega, mag];

        let conflicts = detect_conflicts(&slots, day());
        assert_eq!(
            conflicts.len(),
            2,
            "T4 vs multivitamin and vs standalone magnesium (Omega-3 is a fatty-meal pairing, not a mineral): {conflicts:?}"
        );
        assert!(conflicts.iter().all(|c| c.code == ABSORPTION_CONFLICT_CODE));
        assert!(conflicts
            .iter()
            .all(|c| c.required_gap_minutes == MINERAL_SEPARATION_MINUTES));
        let limit_conflict = conflicts
            .iter()
            .find(|c| c.conflicting_regimen_id == Uuid::from_u128(2))
            .expect("multivitamin conflict");
        assert_eq!(
            limit_conflict.conflicting_ingredients,
            vec!["calcium", "iron", "magnesium", "zinc"]
        );
        assert_eq!(limit_conflict.safe_from, at(11, 0), "07:00 + 4h");

        let proposals = propose_safe_stack(&slots, &conflicts, day());
        let limit = proposals
            .iter()
            .find(|p| p.regimen_id == Uuid::from_u128(2))
            .expect("multivitamin proposal");
        assert_eq!(limit.proposed_anchor, TimingAnchor::WithMainMeal);
        assert_eq!(limit.proposed_time, Some(at(11, 0)));
        let omega = proposals
            .iter()
            .find(|p| p.regimen_id == Uuid::from_u128(3))
            .expect("omega-3 lunch proposal");
        assert_eq!(omega.proposed_anchor, TimingAnchor::WithMainMeal);
        assert_eq!(omega.proposed_time, Some(at(11, 0)));
        let mag = proposals
            .iter()
            .find(|p| p.regimen_id == Uuid::from_u128(4))
            .expect("magnesium proposal");
        assert_eq!(mag.proposed_anchor, TimingAnchor::BeforeSleep);
        assert_eq!(mag.proposed_time, None);
    }

    /// Doc 07 §4.5 fixture #35.
    #[test]
    fn fixture_35_late_t4_taken_at_1030_shifts_conflicting_slot_to_1430() {
        let mut limit = slot(
            2,
            "Limitless Man",
            &["calcium", "iron", "magnesium", "zinc", "vitamin_d"],
            Some(FoodRule::WithFattyMeal),
            TimingAnchor::WithMainMeal,
        );
        limit.scheduled_for = Some(at(13, 0));
        let magnesium = slot(
            4,
            "Magnesium",
            &["magnesium"],
            Some(FoodRule::Any),
            TimingAnchor::BeforeSleep, // 22:00, outside the window
        );
        let shifts = ripple_shift(&[limit, magnesium], at(10, 30), day(), Uuid::from_u128(1));
        assert_eq!(shifts.len(), 1);
        assert_eq!(shifts[0].regimen_id, Uuid::from_u128(2));
        assert_eq!(shifts[0].original_scheduled_for, at(13, 0));
        assert_eq!(shifts[0].new_scheduled_for, at(14, 30));
    }

    #[test]
    fn four_hour_rule_enforced_between_levothyroxine_and_each_mineral() {
        let t4 = slot(
            1,
            "T4",
            &["levothyroxine"],
            Some(FoodRule::EmptyStomach),
            TimingAnchor::UponWakingFasted,
        );
        for (id, mineral) in ["calcium", "iron", "magnesium", "zinc"]
            .into_iter()
            .enumerate()
        {
            let mineral_slot = slot(
                10 + id as u128,
                mineral,
                &[mineral],
                Some(FoodRule::Any),
                TimingAnchor::WithBreakfast,
            );
            let conflicts = detect_conflicts(&[t4.clone(), mineral_slot], day());
            assert_eq!(conflicts.len(), 1, "expected conflict for {mineral}");
            assert_eq!(conflicts[0].conflicting_ingredients, vec![mineral]);
        }
        // A mineral four hours later is safe.
        let mut late = slot(
            20,
            "Calcium",
            &["calcium"],
            Some(FoodRule::Any),
            TimingAnchor::WithMainMeal,
        );
        late.scheduled_for = Some(at(11, 0));
        assert!(detect_conflicts(&[t4, late], day()).is_empty());
    }

    #[test]
    fn ramadan_mode_maps_anchors_to_pre_suhoor_or_post_iftar_and_never_daytime() {
        let id = Uuid::from_u128(7);
        let fasted = adapt_for_ramadan(
            id,
            "Levothyroxine",
            Some(TimingAnchor::UponWakingFasted),
            true,
        );
        assert_eq!(fasted.adapted_anchor, TimingAnchor::PreSuhoorFasted);
        assert!(!fasted.adapted_anchor.is_daytime());

        for anchor in TimingAnchor::ALL {
            let adapted = adapt_for_ramadan(id, "Dose", Some(anchor), false);
            assert!(
                !adapted.adapted_anchor.is_daytime(),
                "Ramadan template must never keep a daytime anchor for {anchor:?}"
            );
        }
    }

    #[test]
    fn take_stock_decrements_and_flags_refill_due_at_or_below_threshold() {
        let outcome = take_stock(Some(8), Some(7));
        assert_eq!(outcome.pills_remaining, Some(7));
        assert!(outcome.refill_due, "7 <= threshold 7");
        assert_eq!(outcome.refill_threshold_days, 7);

        let plenty = take_stock(Some(30), Some(7));
        assert_eq!(plenty.pills_remaining, Some(29));
        assert!(!plenty.refill_due);

        let default_threshold = take_stock(Some(8), None);
        assert_eq!(default_threshold.refill_threshold_days, 7);
        assert!(default_threshold.refill_due);

        let untracked = take_stock(None, Some(7));
        assert_eq!(untracked.pills_remaining, None);
        assert!(!untracked.refill_due);

        assert_eq!(restock_pills(Some(7), 30), Some(37));
    }

    #[test]
    fn taken_window_classifies_late_beyond_sixty_minutes() {
        assert_eq!(
            classify_taken_status(at(7, 0), at(7, 45)),
            RegimenLogStatus::Taken
        );
        assert_eq!(
            classify_taken_status(at(7, 0), at(8, 1)),
            RegimenLogStatus::Late
        );
    }

    #[test]
    fn stack_groups_map_doc_slots() {
        assert_eq!(
            stack_group(Some(TimingAnchor::UponWakingFasted)),
            "morning_fasted"
        );
        assert_eq!(stack_group(Some(TimingAnchor::WithMainMeal)), "with_lunch");
        assert_eq!(stack_group(Some(TimingAnchor::BeforeSleep)), "before_sleep");
        assert_eq!(stack_group(None), "unscheduled");
    }
}
