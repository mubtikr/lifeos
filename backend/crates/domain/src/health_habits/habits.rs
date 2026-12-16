//! Gradual Habit Engine (TASK-303A, Doc 03 §3.3): the BJ Fogg tiny-habit
//! vocabulary, the Capacity Cap guard, 3-stage auto-progression and the
//! 21-day Exponential Momentum Score.
//!
//! Pure Rust: zero IO, zero framework imports, total functions (Doc 06 §2.2).

use std::collections::BTreeMap;

use chrono::{Duration, NaiveDate};
use rust_decimal::Decimal;

/// Strict ceiling of concurrent active "Building" habits
/// (seed / sprout / rooted) per user (Doc 03 §3.3 Capacity Cap Rule).
pub const MAX_ACTIVE_BUILDING_HABITS: usize = 2;
/// Automaticity threshold (%) named in the incubator unlock criteria.
pub const ACTIVATION_STABILITY_THRESHOLD_PCT: u32 = 80;
/// Trailing consistency window in days for phase promotion (Doc 03 §3.3).
pub const CONSISTENCY_WINDOW_DAYS: u32 = 14;
/// Promotion gate: trailing 14-day consistency must be strictly above this.
pub const CONSISTENCY_PROMOTION_THRESHOLD_PCT: u32 = 80;
/// Seed phase minimum length: weeks 1-2 (Doc 03 §3.3).
pub const SEED_PHASE_MIN_DAYS: u32 = 14;
/// Sprout phase minimum length: weeks 3-6 (Doc 03 §3.3).
pub const SPROUT_PHASE_MIN_DAYS: u32 = 28;
/// Sprout volume expansion band, +25-50% total volume (Doc 03 §3.3).
pub const SPROUT_VOLUME_INCREASE_MIN_PCT: u8 = 25;
/// Upper bound of the sprout volume expansion band.
pub const SPROUT_VOLUME_INCREASE_MAX_PCT: u8 = 50;
/// Rooted phase: continuous target-volume days before Maintenance.
pub const ROOTED_TARGET_RUN_DAYS: u32 = 14;
/// Momentum horizon characterizing the exponential response (Doc 03 §3.3).
pub const MOMENTUM_WINDOW_DAYS: u32 = 21;
/// Maximum look-back for the progression replay (Doc 03 §3.3 ladder). Older
/// history is collapsed by the SQL history floor and this clamp so replays
/// stay bounded on hot read paths.
pub const PROGRESSION_REPLAY_HORIZON_DAYS: u32 = 365;
/// Single missed day penalty in points (Doc 03 §3.3 table row 1: 88 -> 81).
pub const MISS_PENALTY_BASE_PCT: u32 = 7;
/// Exponential recovery rate as integer hundredths (`18` = 0.18).
pub const SUCCESS_RECOVERY_RATE_HUNDREDTHS: u32 = 18;
/// Momentum ceiling (0-100 scale).
pub const MOMENTUM_CEILING_PCT: u32 = 100;

fn dec(value: u32) -> Decimal {
    Decimal::from(value)
}

/// Per-success exponential recovery rate (D3: 14 straight successes lift any
/// score <= 60 above 90).
fn recovery_rate() -> Decimal {
    Decimal::new(i64::from(SUCCESS_RECOVERY_RATE_HUNDREDTHS), 2)
}

/// Lifecycle stage of one habit (matches the `habits.stage` CHECK vocabulary).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum HabitStage {
    /// Routed to the Habit Incubator Queue; waits for an unlocked slot.
    Incubator,
    /// Weeks 1-2: micro-action bound to a stable anchor.
    Seed,
    /// Weeks 3-6: expanded volume (+25-50%).
    Sprout,
    /// Weeks 7-10: full operational volume.
    Rooted,
    /// Terminal graduated tier; frees a Capacity Cap slot.
    Maintenance,
}

impl HabitStage {
    /// Every stage, matching the `habits.stage` CHECK ordering.
    pub const ALL: [Self; 5] = [
        Self::Incubator,
        Self::Seed,
        Self::Sprout,
        Self::Rooted,
        Self::Maintenance,
    ];

    /// Stable wire / database label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Incubator => "incubator",
            Self::Seed => "seed",
            Self::Sprout => "sprout",
            Self::Rooted => "rooted",
            Self::Maintenance => "maintenance",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|stage| stage.as_str() == raw.trim())
    }

    /// Building stages occupy a Capacity Cap slot (seed / sprout / rooted).
    #[must_use]
    pub const fn is_building(self) -> bool {
        matches!(self, Self::Seed | Self::Sprout | Self::Rooted)
    }

    const fn rank(self) -> u8 {
        match self {
            Self::Incubator => 0,
            Self::Seed => 1,
            Self::Sprout => 2,
            Self::Rooted => 3,
            Self::Maintenance => 4,
        }
    }
}

/// One `habit_logs.status` value (matches the CHECK vocabulary).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum HabitLogStatus {
    /// Executed.
    Done,
    /// Deliberately not executed (counts as a miss).
    Skipped,
    /// Grace / Sick mode: excused, preserves momentum.
    Grace,
}

impl HabitLogStatus {
    /// Every status, matching the `habit_logs.status` CHECK.
    pub const ALL: [Self; 3] = [Self::Done, Self::Skipped, Self::Grace];

    /// Stable wire / database label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Done => "done",
            Self::Skipped => "skipped",
            Self::Grace => "grace",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|status| status.as_str() == raw.trim())
    }
}

/// BJ Fogg tiny-habit definition: "Immediately after [Anchor], I will
/// [Micro-Action]" plus the full operational target (Doc 03 §3.3).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TinyHabitSpec {
    /// Stable anchor event (e.g. "after Fajr").
    pub anchor_event: String,
    /// Micro-action under 2 minutes (weeks 1-2).
    pub seed_action: String,
    /// Full operational volume (weeks 7-10 and Maintenance).
    pub target_action: String,
}

/// One active habit as seen by the Capacity Cap router.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct BuildingHabit {
    /// Current lifecycle stage.
    pub stage: HabitStage,
    /// Current momentum score (0-100).
    pub momentum_score: Decimal,
}

/// Explicit unlocking criteria log attached when a habit is incubated.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UnlockCriteria {
    /// Number of active building habits occupying the cap.
    pub active_building: usize,
    /// Automaticity threshold (%) the criteria refer to.
    pub stability_threshold_pct: u32,
    /// Human-readable explanation of what unlocks a slot.
    pub criteria: String,
}

/// Outcome of asking the Capacity Cap for a slot for a new habit.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum RoutingDecision {
    /// A building slot is free: the habit enters the Seed phase.
    ActivateSeed,
    /// The cap is full: the habit waits in the Habit Incubator Queue.
    RouteToIncubator(UnlockCriteria),
}

/// Decides whether a new habit enters Seed or the incubator (AC1).
///
/// Doc 03 §3.3 sets a strict ceiling of two concurrent active Building
/// habits; maintenance-tier habits have graduated and never occupy a slot.
#[must_use]
pub fn route_new_habit(active: &[BuildingHabit]) -> RoutingDecision {
    let building: Vec<&BuildingHabit> = active
        .iter()
        .filter(|habit| habit.stage.is_building())
        .collect();
    if building.len() < MAX_ACTIVE_BUILDING_HABITS {
        return RoutingDecision::ActivateSeed;
    }
    let threshold = dec(ACTIVATION_STABILITY_THRESHOLD_PCT);
    let below = building
        .iter()
        .filter(|habit| habit.momentum_score < threshold)
        .count();
    let criteria = if below > 0 {
        format!(
            "{below} of {} active building habits are below the {ACTIVATION_STABILITY_THRESHOLD_PCT}% \
             automaticity threshold; a slot unlocks when one advances to Maintenance \
             ({ROOTED_TARGET_RUN_DAYS} continuous days at target volume) - then activate this habit \
             from the incubator.",
            building.len()
        )
    } else {
        format!(
            "{} active building habits already meet the {ACTIVATION_STABILITY_THRESHOLD_PCT}% \
             automaticity threshold, but the Capacity Cap allows at most \
             {MAX_ACTIVE_BUILDING_HABITS} concurrent building habits; a slot unlocks when one advances \
             to Maintenance ({ROOTED_TARGET_RUN_DAYS} continuous days at target volume).",
            building.len()
        )
    };
    RoutingDecision::RouteToIncubator(UnlockCriteria {
        active_building: building.len(),
        stability_threshold_pct: ACTIVATION_STABILITY_THRESHOLD_PCT,
        criteria,
    })
}

/// Logged day outcomes for one habit, evaluated as of `as_of`.
///
/// `start` is the first day the habit was active (the later of creation and
/// first log); days before `start` are never penalised. Any calendar day in
/// `start..=as_of` that is not listed in `days` is a silent miss.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HabitWindow {
    /// First active day (never penalised before it).
    pub start: NaiveDate,
    /// Evaluation date.
    pub as_of: NaiveDate,
    /// Logged outcomes; when a date repeats, the latest entry wins.
    pub days: Vec<(NaiveDate, HabitLogStatus)>,
}

impl HabitWindow {
    /// Date-indexed outcomes built once per evaluation (latest entry per date
    /// wins); all lookups are then O(log days) instead of a linear scan.
    fn status_index(&self) -> BTreeMap<NaiveDate, HabitLogStatus> {
        let mut index = BTreeMap::new();
        for (date, status) in &self.days {
            index.insert(*date, *status);
        }
        index
    }
}

/// Result of evaluating one habit's momentum (AC2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MomentumEvaluation {
    /// 0-100 exponential momentum score (never zeroed by a single miss).
    pub score: Decimal,
    /// Consecutive missed days at `as_of` (grace resets the run).
    pub consecutive_misses: u32,
    /// Whether any miss run reached two consecutive days.
    pub streak_reached_two: bool,
    /// Latest day a miss run reached its second consecutive day.
    pub streak_date: Option<NaiveDate>,
}

/// Applies one day's outcome to a running momentum score.
///
/// `done`: exponential recovery `(100 - score) * 0.18`;
/// miss (skipped or silent): `7 * consecutive_run` points, never below 0;
/// `grace`: unchanged score and the miss run resets to zero.
#[must_use]
pub fn apply_day(
    score: Decimal,
    status: Option<HabitLogStatus>,
    consecutive_run: u32,
) -> (Decimal, u32) {
    let ceiling = dec(MOMENTUM_CEILING_PCT);
    let floor = Decimal::ZERO;
    let clamped = score.clamp(floor, ceiling);
    match status {
        Some(HabitLogStatus::Done) => {
            let headroom = ceiling - clamped;
            let next = (clamped + headroom * recovery_rate()).round_dp(2);
            (next.clamp(floor, ceiling), 0)
        }
        Some(HabitLogStatus::Grace) => (clamped, 0),
        Some(HabitLogStatus::Skipped) | None => {
            let run = consecutive_run.saturating_add(1);
            let penalty = dec(MISS_PENALTY_BASE_PCT) * Decimal::from(run);
            let next = (clamped - penalty).round_dp(2);
            (next.clamp(floor, ceiling), run)
        }
    }
}

/// Replays the full active window day by day from zero (D2).
///
/// The replay is deterministic and drift-free: the same log history always
/// yields the same score, so persisting it is a pure cache projection.
#[must_use]
pub fn evaluate_momentum(window: &HabitWindow) -> MomentumEvaluation {
    let mut score = Decimal::ZERO;
    let mut consecutive_misses = 0_u32;
    let mut streak_reached_two = false;
    let mut streak_date = None;
    if window.as_of < window.start {
        return MomentumEvaluation {
            score,
            consecutive_misses,
            streak_reached_two,
            streak_date,
        };
    }
    let index = window.status_index();
    // The exponential response saturates within its 21-day horizon, so the
    // replay is bounded to the trailing window (D2 refinement).
    let horizon = i64::from(MOMENTUM_WINDOW_DAYS).saturating_sub(1);
    let replay_start = window.start.max(window.as_of - Duration::days(horizon));
    // Recover a miss run that began before the truncated horizon so the
    // streak's day-two date stays stable as the horizon slides forward
    // (otherwise an ongoing long run would re-emit on every daily scan).
    if replay_start > window.start {
        let mut cursor = replay_start - Duration::days(1);
        loop {
            match index.get(&cursor) {
                Some(HabitLogStatus::Done | HabitLogStatus::Grace) => break,
                Some(HabitLogStatus::Skipped) | None => {
                    consecutive_misses = consecutive_misses.saturating_add(1);
                }
            }
            if cursor <= window.start {
                break;
            }
            cursor -= Duration::days(1);
        }
        if consecutive_misses >= 2 {
            let streak_start = replay_start - Duration::days(i64::from(consecutive_misses));
            streak_reached_two = true;
            streak_date = Some(streak_start + Duration::days(1));
        }
    }
    let mut date = replay_start;
    while date <= window.as_of {
        let (next_score, next_run) =
            apply_day(score, index.get(&date).copied(), consecutive_misses);
        score = next_score;
        consecutive_misses = next_run;
        if consecutive_misses == 2 {
            streak_reached_two = true;
            streak_date = Some(date);
        }
        date += Duration::days(1);
    }
    MomentumEvaluation {
        score,
        consecutive_misses,
        streak_reached_two,
        streak_date,
    }
}

/// Trailing execution consistency (%) over the last `days` calendar days.
///
/// `done / (done + missed)`; grace days are excused and excluded from both
/// sides (D4). `None` when no day was observed.
#[must_use]
pub fn trailing_consistency(window: &HabitWindow, as_of: NaiveDate, days: u32) -> Option<Decimal> {
    let index = window.status_index();
    consistency_from_index(&index, window.start, window.as_of, as_of, days)
}

fn consistency_from_index(
    index: &BTreeMap<NaiveDate, HabitLogStatus>,
    window_start: NaiveDate,
    window_as_of: NaiveDate,
    as_of: NaiveDate,
    days: u32,
) -> Option<Decimal> {
    let end = as_of.min(window_as_of);
    if end < window_start {
        return None;
    }
    let span = i64::from(days).saturating_sub(1);
    let from = (end - Duration::days(span)).max(window_start);
    let mut done = 0_u32;
    let mut missed = 0_u32;
    let mut date = from;
    while date <= end {
        match index.get(&date) {
            Some(HabitLogStatus::Done) => done += 1,
            Some(HabitLogStatus::Grace) => {}
            Some(HabitLogStatus::Skipped) | None => missed += 1,
        }
        date += Duration::days(1);
    }
    let observed = done + missed;
    if observed == 0 {
        return None;
    }
    let pct = (dec(done) * dec(100)) / dec(observed);
    Some(pct.round_dp(2))
}

/// Progression projection returned alongside every habit snapshot.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProgressionState {
    /// Stage after replaying the auto-progression ladder.
    pub stage: HabitStage,
    /// Trailing 14-day execution consistency at `as_of` (0-100).
    pub consistency_14d_pct: Option<Decimal>,
    /// Continuous target-volume days accumulated in the Rooted phase.
    pub continuous_target_days: u32,
    /// Next lifecycle stage the ladder can reach, when any.
    pub next_stage: Option<HabitStage>,
    /// Advisory sprout expansion band, present while in Sprout (D6).
    pub sprout_volume_increase_pct: Option<(u8, u8)>,
}

/// Complete pure evaluation of one habit at a point in time.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EvaluatedHabit {
    /// Stage after progression replay.
    pub stage: HabitStage,
    /// 0-100 momentum score.
    pub momentum_score: Decimal,
    /// Consecutive missed days at the evaluation date.
    pub consecutive_misses: u32,
    /// Whether any miss run reached two consecutive days.
    pub streak_reached_two: bool,
    /// Latest second-consecutive-miss day.
    pub streak_date: Option<NaiveDate>,
    /// Progression projection.
    pub progression: ProgressionState,
}

fn consistency_above_threshold(
    index: &BTreeMap<NaiveDate, HabitLogStatus>,
    window: &HabitWindow,
    date: NaiveDate,
) -> bool {
    consistency_from_index(
        index,
        window.start,
        window.as_of,
        date,
        CONSISTENCY_WINDOW_DAYS,
    )
    .is_some_and(|pct| pct > dec(CONSISTENCY_PROMOTION_THRESHOLD_PCT))
}

fn next_stage_of(stage: HabitStage) -> Option<HabitStage> {
    match stage {
        HabitStage::Incubator => Some(HabitStage::Seed),
        HabitStage::Seed => Some(HabitStage::Sprout),
        HabitStage::Sprout => Some(HabitStage::Rooted),
        HabitStage::Rooted => Some(HabitStage::Maintenance),
        HabitStage::Maintenance => None,
    }
}

/// Advances the lifecycle ladder deterministically over the habit's history.
///
/// Seed -> Sprout after at least 14 days at >80% trailing consistency;
/// Sprout -> Rooted after at least 28 days in Sprout with >80% consistency;
/// Rooted -> Maintenance after 14 continuous done days (grace days pause but
/// never break the run). Maintenance is terminal and frees a cap slot.
#[must_use]
pub fn advance_stage(stored_stage: HabitStage, window: &HabitWindow) -> ProgressionState {
    let consistency_now = trailing_consistency(window, window.as_of, CONSISTENCY_WINDOW_DAYS);
    if matches!(
        stored_stage,
        HabitStage::Incubator | HabitStage::Maintenance
    ) || window.as_of < window.start
    {
        return ProgressionState {
            stage: stored_stage,
            consistency_14d_pct: consistency_now,
            continuous_target_days: 0,
            next_stage: next_stage_of(stored_stage),
            sprout_volume_increase_pct: None,
        };
    }
    let index = window.status_index();
    let horizon = i64::from(PROGRESSION_REPLAY_HORIZON_DAYS).saturating_sub(1);
    let replay_start = window.start.max(window.as_of - Duration::days(horizon));
    let mut stage = HabitStage::Seed;
    let mut stage_since = replay_start;
    let mut rooted_run = 0_u32;
    let mut date = replay_start;
    while date <= window.as_of && stage != HabitStage::Maintenance {
        match stage {
            HabitStage::Seed => {
                let elapsed = (date - stage_since).num_days().saturating_add(1);
                if elapsed >= i64::from(SEED_PHASE_MIN_DAYS)
                    && consistency_above_threshold(&index, window, date)
                {
                    stage = HabitStage::Sprout;
                    stage_since = date;
                }
            }
            HabitStage::Sprout => {
                let elapsed = (date - stage_since).num_days();
                if elapsed >= i64::from(SPROUT_PHASE_MIN_DAYS)
                    && consistency_above_threshold(&index, window, date)
                {
                    stage = HabitStage::Rooted;
                    stage_since = date;
                    rooted_run = 0;
                }
            }
            HabitStage::Rooted => {
                match index.get(&date) {
                    Some(HabitLogStatus::Done) => rooted_run = rooted_run.saturating_add(1),
                    Some(HabitLogStatus::Grace) => {}
                    Some(HabitLogStatus::Skipped) | None => rooted_run = 0,
                }
                if rooted_run >= ROOTED_TARGET_RUN_DAYS {
                    stage = HabitStage::Maintenance;
                }
            }
            HabitStage::Incubator | HabitStage::Maintenance => {}
        }
        date += Duration::days(1);
    }
    let final_stage = if stored_stage.rank() > stage.rank() {
        stored_stage
    } else {
        stage
    };
    ProgressionState {
        stage: final_stage,
        consistency_14d_pct: consistency_now,
        continuous_target_days: if final_stage == HabitStage::Rooted {
            rooted_run
        } else {
            0
        },
        next_stage: next_stage_of(final_stage),
        sprout_volume_increase_pct: if final_stage == HabitStage::Sprout {
            Some((
                SPROUT_VOLUME_INCREASE_MIN_PCT,
                SPROUT_VOLUME_INCREASE_MAX_PCT,
            ))
        } else {
            None
        },
    }
}

/// Evaluates momentum and progression together for one habit snapshot.
#[must_use]
pub fn evaluate_habit(stored_stage: HabitStage, window: &HabitWindow) -> EvaluatedHabit {
    let momentum = evaluate_momentum(window);
    let progression = advance_stage(stored_stage, window);
    EvaluatedHabit {
        stage: progression.stage,
        momentum_score: momentum.score,
        consecutive_misses: momentum.consecutive_misses,
        streak_reached_two: momentum.streak_reached_two,
        streak_date: momentum.streak_date,
        progression,
    }
}

#[cfg(test)]
#[allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]
mod tests {
    use rust_decimal::prelude::FromPrimitive;

    use super::*;

    fn date(day_offset: i64) -> NaiveDate {
        NaiveDate::from_ymd_opt(2026, 1, 1).unwrap() + Duration::days(day_offset)
    }

    fn window(
        start: NaiveDate,
        as_of: NaiveDate,
        days: Vec<(NaiveDate, HabitLogStatus)>,
    ) -> HabitWindow {
        HabitWindow { start, as_of, days }
    }

    fn done_days(start: NaiveDate, count: u32) -> Vec<(NaiveDate, HabitLogStatus)> {
        (0..count)
            .map(|offset| {
                (
                    start + Duration::days(i64::from(offset)),
                    HabitLogStatus::Done,
                )
            })
            .collect()
    }

    fn building(stage: HabitStage, momentum: u32) -> BuildingHabit {
        BuildingHabit {
            stage,
            momentum_score: Decimal::from(momentum),
        }
    }

    #[test]
    fn stage_and_status_roundtrip_wire_names() {
        for stage in HabitStage::ALL {
            assert_eq!(HabitStage::parse(stage.as_str()), Some(stage));
        }
        assert_eq!(HabitStage::parse("unknown"), None);
        for status in HabitLogStatus::ALL {
            assert_eq!(HabitLogStatus::parse(status.as_str()), Some(status));
        }
        assert_eq!(HabitLogStatus::parse("missed"), None);
        assert!(HabitStage::Seed.is_building());
        assert!(HabitStage::Sprout.is_building());
        assert!(HabitStage::Rooted.is_building());
        assert!(!HabitStage::Incubator.is_building());
        assert!(!HabitStage::Maintenance.is_building());
    }

    #[test]
    fn third_habit_routes_to_incubator_when_two_building_active() {
        let active = [
            building(HabitStage::Seed, 65),
            building(HabitStage::Seed, 65),
        ];
        let decision = route_new_habit(&active);
        match decision {
            RoutingDecision::RouteToIncubator(criteria) => {
                assert_eq!(criteria.active_building, 2);
                assert_eq!(criteria.stability_threshold_pct, 80);
                assert!(criteria.criteria.contains("80%"));
                assert!(criteria.criteria.contains("incubator"));
                assert!(criteria.criteria.contains("Maintenance"));
            }
            RoutingDecision::ActivateSeed => panic!("two 65% seed habits must fill the cap"),
        }
    }

    #[test]
    fn third_habit_routes_to_incubator_even_when_existing_stability_is_high() {
        let active = [
            building(HabitStage::Sprout, 90),
            building(HabitStage::Rooted, 95),
        ];
        match route_new_habit(&active) {
            RoutingDecision::RouteToIncubator(criteria) => {
                assert!(criteria.criteria.contains("concurrent building habits"));
            }
            RoutingDecision::ActivateSeed => panic!("strict ceiling caps building habits at 2"),
        }
    }

    #[test]
    fn new_habit_activates_to_seed_when_capacity_available() {
        assert_eq!(route_new_habit(&[]), RoutingDecision::ActivateSeed);
        assert_eq!(
            route_new_habit(&[building(HabitStage::Seed, 65)]),
            RoutingDecision::ActivateSeed
        );
        assert_eq!(
            route_new_habit(&[
                building(HabitStage::Incubator, 0),
                building(HabitStage::Seed, 65)
            ]),
            RoutingDecision::ActivateSeed
        );
    }

    #[test]
    fn maintenance_stage_frees_capacity_slot() {
        let active = [
            building(HabitStage::Seed, 65),
            building(HabitStage::Maintenance, 100),
            building(HabitStage::Maintenance, 95),
        ];
        assert_eq!(route_new_habit(&active), RoutingDecision::ActivateSeed);

        let still_full = [
            building(HabitStage::Seed, 65),
            building(HabitStage::Rooted, 70),
            building(HabitStage::Maintenance, 100),
        ];
        assert!(matches!(
            route_new_habit(&still_full),
            RoutingDecision::RouteToIncubator(_)
        ));
    }

    #[test]
    fn single_miss_drops_exactly_seven_points_and_never_zeroes() {
        // Literal Doc 03 table row 1: 88 -> 81.
        let (after_miss, run) = apply_day(Decimal::from(88), Some(HabitLogStatus::Skipped), 0);
        assert_eq!(after_miss, Decimal::from(81));
        assert_eq!(run, 1);

        // Window replay: 11 done days, then one silent miss.
        let start = date(0);
        let before = evaluate_momentum(&window(start, date(10), done_days(start, 11)));
        let mut days = done_days(start, 11);
        let after = evaluate_momentum(&window(start, date(11), days.clone()));
        assert!(before.score > Decimal::from(87) && before.score < Decimal::from(89));
        assert!(after.score > Decimal::from(80) && after.score < Decimal::from(82));
        assert_eq!(before.score - after.score, Decimal::from(7));
        assert!(
            after.score > Decimal::ZERO,
            "a single miss never resets to 0"
        );
        // Logging the miss explicitly yields the same score as a silent miss.
        days.push((date(11), HabitLogStatus::Skipped));
        let explicit = evaluate_momentum(&window(start, date(11), days));
        assert_eq!(explicit.score, after.score);
    }

    #[test]
    fn second_consecutive_miss_drops_fourteen_points() {
        // Literal Doc 03 table row 2: 81 -> 67 on the second consecutive miss.
        let (after_second, run) = apply_day(Decimal::from(81), Some(HabitLogStatus::Skipped), 1);
        assert_eq!(after_second, Decimal::from(67));
        assert_eq!(run, 2);

        let start = date(0);
        let day_one = evaluate_momentum(&window(start, date(11), done_days(start, 11)));
        let day_two = evaluate_momentum(&window(start, date(12), done_days(start, 11)));
        assert_eq!(day_one.score - day_two.score, Decimal::from(14));
        assert_eq!(day_two.consecutive_misses, 2);
        assert!(day_two.streak_reached_two);
        assert_eq!(day_two.streak_date, Some(date(12)));
        let day_three = evaluate_momentum(&window(start, date(13), done_days(start, 11)));
        assert_eq!(day_two.score - day_three.score, Decimal::from(21));
        assert_eq!(day_three.consecutive_misses, 3);
    }

    #[test]
    fn grace_day_preserves_momentum_and_resets_miss_streak() {
        let start = date(0);
        let mut days = done_days(start, 3);
        // Seed 0 -> 18.00 -> 32.76 -> 44.86.
        let three = evaluate_momentum(&window(start, date(2), days.clone()));
        assert_eq!(three.score, Decimal::from_f64(44.86).unwrap());

        // One skipped day, then a grace day: momentum preserved, run reset.
        days.push((date(3), HabitLogStatus::Skipped));
        days.push((date(4), HabitLogStatus::Grace));
        let missed = evaluate_momentum(&window(start, date(3), days.clone()));
        let grace = evaluate_momentum(&window(start, date(4), days.clone()));
        assert_eq!(grace.score, missed.score);
        assert_eq!(missed.consecutive_misses, 1);
        assert_eq!(grace.consecutive_misses, 0);

        // The next miss costs 7 again, not 14.
        days.push((date(5), HabitLogStatus::Skipped));
        let next = evaluate_momentum(&window(start, date(5), days));
        assert_eq!(missed.score - next.score, Decimal::from(7));
    }

    #[test]
    fn fourteen_day_consistency_over_80_promotes_seed_to_sprout() {
        let start = date(0);
        let done = evaluate_habit(
            HabitStage::Seed,
            &window(start, date(13), done_days(start, 14)),
        );
        assert_eq!(done.stage, HabitStage::Sprout);
        assert_eq!(done.progression.next_stage, Some(HabitStage::Rooted));
        assert_eq!(done.progression.sprout_volume_increase_pct, Some((25, 50)));

        // 12 done + 2 skipped = 85.71% > 80% still promotes at day 14.
        let mut mixed = done_days(start, 12);
        mixed.push((date(12), HabitLogStatus::Skipped));
        mixed.push((date(13), HabitLogStatus::Skipped));
        let evaluated = evaluate_habit(HabitStage::Seed, &window(start, date(13), mixed));
        assert_eq!(evaluated.stage, HabitStage::Sprout);

        // Day 13 (13 calendar days) is too early even at 100%.
        let early = evaluate_habit(
            HabitStage::Seed,
            &window(start, date(12), done_days(start, 13)),
        );
        assert_eq!(early.stage, HabitStage::Seed);
    }

    #[test]
    fn consistency_of_exactly_80_does_not_promote() {
        let start = date(0);
        // 14 calendar days, 4 grace days excluded: 8 done / (8 + 2 missed) = 80%.
        let mut days = done_days(start, 8);
        days.push((date(8), HabitLogStatus::Skipped));
        days.push((date(9), HabitLogStatus::Skipped));
        for offset in 10..=13 {
            days.push((date(offset), HabitLogStatus::Grace));
        }
        let exact = evaluate_habit(HabitStage::Seed, &window(start, date(13), days));
        assert_eq!(
            exact.progression.consistency_14d_pct,
            Some(Decimal::from(80))
        );
        assert_eq!(exact.stage, HabitStage::Seed);

        let mut better = done_days(start, 9);
        better.push((date(9), HabitLogStatus::Skipped));
        for offset in 10..=13 {
            better.push((date(offset), HabitLogStatus::Grace));
        }
        let promoted = evaluate_habit(HabitStage::Seed, &window(start, date(13), better));
        assert_eq!(
            promoted.progression.consistency_14d_pct,
            Some(Decimal::from(90))
        );
        assert_eq!(promoted.stage, HabitStage::Sprout);
    }

    #[test]
    fn sprout_consistency_over_80_promotes_to_rooted() {
        let start = date(0);
        // Seed -> Sprout on day 14 (offset 13); 28 days in Sprout -> day 42.
        let before = evaluate_habit(
            HabitStage::Seed,
            &window(start, date(40), done_days(start, 41)),
        );
        assert_eq!(before.stage, HabitStage::Sprout);
        assert!(before.progression.sprout_volume_increase_pct.is_some());
        let reached = evaluate_habit(
            HabitStage::Seed,
            &window(start, date(41), done_days(start, 42)),
        );
        assert_eq!(reached.stage, HabitStage::Rooted);
        assert_eq!(
            reached.progression.next_stage,
            Some(HabitStage::Maintenance)
        );
        assert!(reached.progression.sprout_volume_increase_pct.is_none());
    }

    #[test]
    fn rooted_with_14_continuous_done_days_transfers_to_maintenance() {
        let start = date(0);
        // Rooted on offset 41. Days 42..=54 are 13 target days -> still Rooted.
        let thirteen = evaluate_habit(
            HabitStage::Seed,
            &window(start, date(54), done_days(start, 55)),
        );
        assert_eq!(thirteen.stage, HabitStage::Rooted);
        assert_eq!(thirteen.progression.continuous_target_days, 13);
        // Day 56 gives the 14th continuous target day -> Maintenance.
        let graduated = evaluate_habit(
            HabitStage::Seed,
            &window(start, date(55), done_days(start, 56)),
        );
        assert_eq!(graduated.stage, HabitStage::Maintenance);
        assert_eq!(graduated.progression.next_stage, None);

        // A grace day pauses but never breaks the continuous run:
        // days 42..=54 (13 done), grace on day 55, done on day 56 is the 14th.
        let mut days = done_days(start, 55);
        days.push((date(55), HabitLogStatus::Grace));
        let paused = evaluate_habit(HabitStage::Seed, &window(start, date(55), days.clone()));
        assert_eq!(paused.stage, HabitStage::Rooted);
        assert_eq!(paused.progression.continuous_target_days, 13);
        days.push((date(56), HabitLogStatus::Done));
        let finished = evaluate_habit(HabitStage::Seed, &window(start, date(56), days));
        assert_eq!(finished.stage, HabitStage::Maintenance);
    }

    #[test]
    fn days_before_habit_creation_are_never_misses() {
        let start = date(10);
        let days = vec![(start, HabitLogStatus::Done)];
        let evaluated = evaluate_momentum(&window(start, start, days));
        assert_eq!(evaluated.score, Decimal::from(18));
        assert_eq!(evaluated.consecutive_misses, 0);
    }

    #[test]
    fn silent_gap_days_count_as_misses() {
        let start = date(0);
        let mut days = done_days(start, 5);
        let before = evaluate_momentum(&window(start, date(4), days.clone()));
        let gap = evaluate_momentum(&window(start, date(6), days.clone()));
        assert_eq!(gap.consecutive_misses, 2);
        assert!(gap.streak_reached_two);
        assert_eq!(gap.streak_date, Some(date(6)));
        assert_eq!(before.score - gap.score, Decimal::from(21));
        // An explicit skip on day 5 is indistinguishable from the silent miss,
        // so the silent day still counts toward the run (D9).
        days.push((date(5), HabitLogStatus::Skipped));
        let logged = evaluate_momentum(&window(start, date(6), days));
        assert_eq!(logged.score, gap.score);
        assert_eq!(logged.consecutive_misses, 2);
    }

    #[test]
    fn ongoing_miss_run_before_horizon_keeps_a_stable_day_two_date() {
        let start = date(0);
        let days = done_days(start, 11); // done days 0..=10, then silence
                                         // Run begins on day 11; its day-two date is day 12.
        let at_40 = evaluate_momentum(&window(start, date(40), days.clone()));
        let at_41 = evaluate_momentum(&window(start, date(41), days));
        assert!(at_40.streak_reached_two);
        assert!(at_41.streak_reached_two);
        assert_eq!(at_40.streak_date, Some(date(12)));
        assert_eq!(
            at_41.streak_date, at_40.streak_date,
            "the day-two date must not slide with the replay horizon"
        );
        assert_eq!(at_40.consecutive_misses, 30);
        assert_eq!(at_41.consecutive_misses, 31);
    }

    #[test]
    fn momentum_replay_is_bounded_to_the_trailing_horizon() {
        let start = date(0);
        let as_of = date(40);
        let full = window(start, as_of, done_days(start, 41));
        let horizon_start = as_of - Duration::days(i64::from(MOMENTUM_WINDOW_DAYS) - 1);
        let truncated_days: Vec<(NaiveDate, HabitLogStatus)> = done_days(start, 41)
            .into_iter()
            .filter(|(day, _)| *day >= horizon_start)
            .collect();
        let truncated = window(horizon_start, as_of, truncated_days);
        assert_eq!(evaluate_momentum(&full), evaluate_momentum(&truncated));
    }

    #[test]
    fn momentum_clamps_to_0_and_100() {
        let (floor, _) = apply_day(Decimal::from(5), Some(HabitLogStatus::Skipped), 0);
        assert_eq!(floor, Decimal::ZERO);
        let (ceiling, _) = apply_day(Decimal::from(100), Some(HabitLogStatus::Done), 0);
        assert_eq!(ceiling, Decimal::from(100));
        let (near, _) = apply_day(Decimal::from(99), Some(HabitLogStatus::Done), 0);
        assert!(near <= Decimal::from(100));
    }
}
