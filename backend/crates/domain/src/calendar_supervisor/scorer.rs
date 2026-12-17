//! The deterministic Optimal Slot Scorer (TASK-501; Doc 02 §2.4, Doc 04 §7).
//!
//! Scans open 15-minute intervals across the next 7 days and scores each one
//! against the Hourly Focus Curve, Energy Readiness and the PriorityScore.
//! Hard exclusions come first: any slot overlapping a busy calendar interval,
//! a buffered prayer window, or the sleep/wind-down window is dropped before
//! it is scored — so a returned slot can never double-book.

use chrono::{DateTime, Duration, NaiveDate, Utc};
use rust_decimal::Decimal;

use crate::connectors::calendar::BusyInterval;
use crate::prayer::PrayerTimes;

use super::error::SupervisorDomainError;
use super::focus_curve::HourlyFocusCurve;
use super::intervals::{local_minute_to_utc, utc_to_local_minute};
use super::prayer_windows::prayer_windows;
use super::profile::CognitiveProfile;
use super::sleep_windows::{sleep_intervals, SleepWindow};

/// Slot grid step in minutes (Doc 02 §2.4: open 15-minute slots).
pub const SLOT_MINUTES: u16 = 15;
/// Days scanned ahead from `now`.
pub const SCAN_HORIZON_DAYS: i64 = 7;
/// Longest schedulable action (one working day).
pub const MAX_ACTION_DURATION_MINUTES: u16 = 8 * 60;
/// Default number of ranked alternatives returned.
pub const DEFAULT_TOP_SLOTS: usize = 5;
/// Local-hour band (inclusive) where physical errands cluster (post-Asr
/// afternoon, Doc 02 §2.4-9 / §2.4-11).
pub const ERRAND_CLUSTER_START_HOUR: u16 = 15;
/// End of the afternoon errand band (exclusive).
pub const ERRAND_CLUSTER_END_HOUR: u16 = 18;
/// Cluster bonus for an errand in its afternoon band.
pub const ERRAND_CLUSTER_BONUS: i16 = 10;
/// Penalty for a cognitive block immediately adjacent to a busy interval
/// (context-switch tax, Doc 02 §2.4-9).
pub const CONTEXT_SWITCH_PENALTY: i16 = 5;

/// The action to schedule: its cognitive profile and duration.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ScorableAction {
    /// Cognitive profile matched against the focus curve.
    pub profile: CognitiveProfile,
    /// Action duration in minutes (a multiple of 15, 15..=480).
    pub duration_minutes: u16,
}

impl ScorableAction {
    /// Builds a validated action.
    pub fn new(
        profile: CognitiveProfile,
        duration_minutes: u16,
    ) -> Result<Self, SupervisorDomainError> {
        if !(SLOT_MINUTES..=MAX_ACTION_DURATION_MINUTES).contains(&duration_minutes)
            || !duration_minutes.is_multiple_of(SLOT_MINUTES)
        {
            return Err(SupervisorDomainError::InvalidDuration(duration_minutes));
        }
        Ok(Self {
            profile,
            duration_minutes,
        })
    }
}

/// One ranked candidate slot.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScoredSlot {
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
    /// Final ranking score = compatibility weighted by the PriorityScore.
    pub total: Decimal,
}

/// Everything the scorer needs; all inputs are explicit and IO-free.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScorerInputs {
    /// Scan origin (`now`); the grid starts at the next 15-minute boundary.
    pub now: DateTime<Utc>,
    /// Local UTC offset (seconds) used to project local windows onto UTC.
    pub utc_offset_seconds: i32,
    /// External calendar busy intervals (UTC, half-open).
    pub busy: Vec<BusyInterval>,
    /// Prayer times for every local date touched by the horizon.
    pub prayer_times_by_day: Vec<(NaiveDate, PrayerTimes)>,
    /// Configurable prayer buffer (clamped to 10–15 minutes).
    pub prayer_buffer_minutes: u16,
    /// Sleep + wind-down hard exclusion.
    pub sleep: SleepWindow,
    /// Hourly Focus Curve (preset or learned).
    pub curve: HourlyFocusCurve,
    /// Current Energy Readiness (0–100).
    pub readiness: u8,
    /// PriorityScore total from the Constrained Utility Priority Engine.
    pub priority_total: Decimal,
    /// How many ranked alternatives to return.
    pub top_n: usize,
}

/// Stateless optimal-slot scoring engine.
#[derive(Debug, Clone, Copy, Default)]
pub struct OptimalSlotScorer;

impl OptimalSlotScorer {
    /// Scores every open 15-minute slot in `[now, now + 7 days]` and returns
    /// up to `top_n` ranked alternatives (highest total first, ties broken by
    /// earliest start). Hard-excluded slots are never part of the result.
    #[must_use]
    pub fn score(action: &ScorableAction, inputs: &ScorerInputs) -> Vec<ScoredSlot> {
        let blocked = blocked_intervals(inputs);
        let horizon_end = inputs.now + Duration::days(SCAN_HORIZON_DAYS);
        let duration = Duration::minutes(i64::from(action.duration_minutes));
        let readiness_fit = readiness_fit(action.profile, inputs.readiness);
        let mut cursor = next_slot_boundary(inputs.now);
        let mut scored: Vec<ScoredSlot> = Vec::new();
        while cursor + duration <= horizon_end {
            let end = cursor + duration;
            if !overlaps_any(&blocked, cursor, end) {
                let local_minute = utc_to_local_minute(cursor, inputs.utc_offset_seconds);
                let curve_fit = inputs.curve.profile_fit(action.profile, local_minute);
                let adjustment =
                    context_adjustment(action.profile, local_minute, cursor, end, &inputs.busy);
                let compatibility = combine_fit(curve_fit, readiness_fit, adjustment);
                let total = priority_weighted_total(compatibility, inputs.priority_total);
                scored.push(ScoredSlot {
                    start: cursor,
                    end,
                    curve_fit,
                    readiness_fit,
                    compatibility,
                    total,
                });
            }
            cursor += Duration::minutes(i64::from(SLOT_MINUTES));
        }
        scored.sort_by(|left, right| {
            right
                .total
                .cmp(&left.total)
                .then_with(|| left.start.cmp(&right.start))
                .then_with(|| left.end.cmp(&right.end))
        });
        scored.truncate(inputs.top_n);
        scored
    }
}

/// All UTC intervals the scorer must never overlap: busy blocks, prayer
/// windows and sleep/wind-down windows.
fn blocked_intervals(inputs: &ScorerInputs) -> Vec<(DateTime<Utc>, DateTime<Utc>)> {
    let mut blocked: Vec<(DateTime<Utc>, DateTime<Utc>)> = inputs
        .busy
        .iter()
        .map(|interval| (interval.start, interval.end))
        .collect();
    for (date, times) in &inputs.prayer_times_by_day {
        let windows = prayer_windows(times, inputs.prayer_buffer_minutes)
            .into_iter()
            .chain(sleep_intervals(&inputs.sleep));
        for window in windows {
            let start = local_minute_to_utc(*date, inputs.utc_offset_seconds, window.start);
            let end = local_minute_to_utc(*date, inputs.utc_offset_seconds, window.end);
            blocked.push((start, end));
        }
    }
    blocked
}

/// True when `[start, end)` overlaps any half-open blocked interval.
fn overlaps_any(
    blocked: &[(DateTime<Utc>, DateTime<Utc>)],
    start: DateTime<Utc>,
    end: DateTime<Utc>,
) -> bool {
    blocked
        .iter()
        .any(|(blocked_start, blocked_end)| *blocked_start < end && start < *blocked_end)
}

/// First 15-minute boundary at or after `now`.
fn next_slot_boundary(now: DateTime<Utc>) -> DateTime<Utc> {
    let step_seconds = i64::from(SLOT_MINUTES) * 60;
    let timestamp = now.timestamp();
    let remainder = timestamp.rem_euclid(step_seconds);
    let mut target = timestamp - remainder;
    if target < timestamp || now.timestamp_subsec_nanos() > 0 {
        target += step_seconds;
    }
    DateTime::<Utc>::from_timestamp(target, 0).unwrap_or(now)
}

/// Readiness fit: heavy creation is scaled by readiness (Doc 04 §4.2-3),
/// operational work loses half the dip, light profiles are unaffected.
fn readiness_fit(profile: CognitiveProfile, readiness: u8) -> u8 {
    let readiness = readiness.min(100);
    match profile {
        CognitiveProfile::DeepCreative => readiness,
        CognitiveProfile::OperationalWork => 100 - (100 - readiness) / 2,
        CognitiveProfile::LightAdmin
        | CognitiveProfile::PhysicalErrand
        | CognitiveProfile::SocialRelational => 100,
    }
}

/// Errand clustering bonus and context-switch penalty (Doc 02 §2.4-9).
fn context_adjustment(
    profile: CognitiveProfile,
    local_minute: u16,
    start: DateTime<Utc>,
    end: DateTime<Utc>,
    busy: &[BusyInterval],
) -> i16 {
    let hour = local_minute / 60;
    let mut adjustment = 0_i16;
    if profile == CognitiveProfile::PhysicalErrand
        && (ERRAND_CLUSTER_START_HOUR..ERRAND_CLUSTER_END_HOUR).contains(&hour)
    {
        adjustment += ERRAND_CLUSTER_BONUS;
    }
    if matches!(
        profile,
        CognitiveProfile::DeepCreative | CognitiveProfile::OperationalWork
    ) && adjacent_to_busy(start, end, busy)
    {
        adjustment -= CONTEXT_SWITCH_PENALTY;
    }
    adjustment
}

/// True when a busy interval ends or starts within one slot (15 min) of the
/// candidate window.
fn adjacent_to_busy(start: DateTime<Utc>, end: DateTime<Utc>, busy: &[BusyInterval]) -> bool {
    let gap = Duration::minutes(i64::from(SLOT_MINUTES));
    busy.iter().any(|interval| {
        let ends_before = interval.end <= start && start <= interval.end + gap;
        let starts_after = end <= interval.start && interval.start <= end + gap;
        ends_before || starts_after
    })
}

/// Combines curve fit × readiness fit (percent) with the clamped adjustment.
fn combine_fit(curve_fit: u8, readiness_fit: u8, adjustment: i16) -> u8 {
    let base = i32::from(u16::from(curve_fit) * u16::from(readiness_fit) / 100);
    let adjusted = base + i32::from(adjustment);
    u8::try_from(adjusted.clamp(0, 100)).unwrap_or(0)
}

/// PriorityScore weighting: `compatibility × (1 + max(priority, 0))`.
fn priority_weighted_total(compatibility: u8, priority_total: Decimal) -> Decimal {
    let weight = Decimal::ONE + priority_total.max(Decimal::ZERO);
    (Decimal::from(compatibility) * weight).round_dp(4)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;
    use crate::calendar_supervisor::focus_curve::HOURS_PER_DAY;
    use crate::calendar_supervisor::intervals::LocalMinuteInterval;
    use crate::identity::ChronotypePreset;
    use crate::prayer::{CalculationMethod, Coordinates, UtcOffsetSeconds};

    const OFFSET_SECONDS: i32 = 7_200;

    fn cairo_times(date: NaiveDate) -> PrayerTimes {
        PrayerTimes::compute(
            Coordinates::new(30.0444, 31.2357).unwrap(),
            date,
            UtcOffsetSeconds::new(i64::from(OFFSET_SECONDS)).unwrap(),
            CalculationMethod::Egyptian,
        )
        .unwrap()
    }

    /// Seven+ local days of Cairo prayer times starting 2026-12-15 (UTC+02:00).
    fn week_inputs(now: DateTime<Utc>) -> ScorerInputs {
        let mut days = Vec::new();
        let mut date = NaiveDate::from_ymd_opt(2026, 12, 15).unwrap();
        for _ in 0..=SCAN_HORIZON_DAYS {
            days.push((date, cairo_times(date)));
            date = date.succ_opt().unwrap();
        }
        ScorerInputs {
            now,
            utc_offset_seconds: OFFSET_SECONDS,
            busy: Vec::new(),
            prayer_times_by_day: days,
            prayer_buffer_minutes: 15,
            sleep: SleepWindow::default_window(),
            curve: HourlyFocusCurve::from_chronotype(ChronotypePreset::PostFajr),
            readiness: 86,
            priority_total: Decimal::new(95, 2),
            top_n: 500,
        }
    }

    fn start_time() -> DateTime<Utc> {
        // 2026-12-15 00:00 UTC = 02:00 local Cairo.
        Utc.with_ymd_and_hms(2026, 12, 15, 0, 0, 0).unwrap()
    }

    fn local_window(
        inputs: &ScorerInputs,
        date: NaiveDate,
        window: LocalMinuteInterval,
    ) -> (DateTime<Utc>, DateTime<Utc>) {
        (
            local_minute_to_utc(date, inputs.utc_offset_seconds, window.start),
            local_minute_to_utc(date, inputs.utc_offset_seconds, window.end),
        )
    }

    #[test]
    fn no_slot_overlaps_prayer_windows() {
        let inputs = week_inputs(start_time());
        for buffer in [10_u16, 15] {
            let mut with_buffer = inputs.clone();
            with_buffer.prayer_buffer_minutes = buffer;
            for profile in CognitiveProfile::ALL {
                for duration in [15_u16, 60, 120] {
                    let action = ScorableAction::new(profile, duration).unwrap();
                    let slots = OptimalSlotScorer::score(&action, &with_buffer);
                    assert_ne!(slots.len(), 0);
                    for slot in &slots {
                        for (date, times) in &with_buffer.prayer_times_by_day {
                            for window in prayer_windows(times, buffer) {
                                let (blocked_start, blocked_end) =
                                    local_window(&with_buffer, *date, window);
                                assert!(
                                    !(blocked_start < slot.end && slot.start < blocked_end),
                                    "slot {}..{} overlaps prayer window on {date}",
                                    slot.start,
                                    slot.end
                                );
                            }
                        }
                    }
                }
            }
        }
    }

    #[test]
    fn no_slot_overlaps_sleep_window() {
        let inputs = week_inputs(start_time());
        for window_kind in [
            SleepWindow::default_window(),
            SleepWindow {
                onset_minute: 24 * 60 - 10,
                wake_minute: 7 * 60 + 30,
                wind_down_minutes: 45,
            },
        ] {
            let mut with_sleep = inputs.clone();
            with_sleep.sleep = window_kind;
            for profile in CognitiveProfile::ALL {
                let action = ScorableAction::new(profile, 60).unwrap();
                let slots = OptimalSlotScorer::score(&action, &with_sleep);
                assert_ne!(slots.len(), 0);
                for slot in &slots {
                    for (date, _) in &with_sleep.prayer_times_by_day {
                        for window in sleep_intervals(&with_sleep.sleep) {
                            let (blocked_start, blocked_end) =
                                local_window(&with_sleep, *date, window);
                            assert!(
                                !(blocked_start < slot.end && slot.start < blocked_end),
                                "slot overlaps sleep window {window:?} on {date}"
                            );
                        }
                    }
                }
            }
        }
    }

    #[test]
    fn no_slot_overlaps_busy_intervals() {
        let mut inputs = week_inputs(start_time());
        let busy_start = Utc.with_ymd_and_hms(2026, 12, 15, 8, 0, 0).unwrap();
        inputs.busy = vec![
            BusyInterval {
                start: busy_start,
                end: busy_start + Duration::minutes(90),
                calendar_id: Some("primary".to_owned()),
            },
            BusyInterval {
                start: busy_start + Duration::hours(5),
                end: busy_start + Duration::hours(6),
                calendar_id: None,
            },
        ];
        let action = ScorableAction::new(CognitiveProfile::DeepCreative, 60).unwrap();
        let slots = OptimalSlotScorer::score(&action, &inputs);
        assert_ne!(slots.len(), 0);
        for slot in &slots {
            for busy in &inputs.busy {
                assert!(
                    !(busy.start < slot.end && slot.start < busy.end),
                    "slot overlaps busy interval {busy:?}"
                );
            }
        }
    }

    #[test]
    fn slot_touching_a_busy_interval_is_allowed() {
        let mut inputs = week_inputs(start_time());
        // 06:00–06:30 UTC = 08:00–08:30 local Cairo, clear of every prayer window.
        let busy_start = Utc.with_ymd_and_hms(2026, 12, 15, 6, 0, 0).unwrap();
        let busy_end = busy_start + Duration::minutes(30);
        inputs.busy = vec![BusyInterval {
            start: busy_start,
            end: busy_end,
            calendar_id: None,
        }];
        let action = ScorableAction::new(CognitiveProfile::DeepCreative, 15).unwrap();
        let slots = OptimalSlotScorer::score(&action, &inputs);
        assert!(slots
            .iter()
            .all(|slot| !(busy_start < slot.end && slot.start < busy_end)));
        // The very next 15-minute slot after the block is a legal candidate.
        assert!(slots
            .iter()
            .any(|slot| slot.start == busy_end || slot.start == busy_end + Duration::minutes(15)));
    }

    #[test]
    fn profile_matches_curve_window() {
        let inputs = week_inputs(start_time());
        let deep = ScorableAction::new(CognitiveProfile::DeepCreative, 60).unwrap();
        let top = OptimalSlotScorer::score(&deep, &inputs)[0].clone();
        let local_hour = utc_to_local_minute(top.start, OFFSET_SECONDS) / 60;
        assert!(
            (7..=10).contains(&local_hour),
            "deep_creative peak should sit in the post-Fajr morning, got {local_hour}h"
        );

        let admin = ScorableAction::new(CognitiveProfile::LightAdmin, 60).unwrap();
        let admin_top = OptimalSlotScorer::score(&admin, &inputs)[0].clone();
        assert!(admin_top.total < top.total || admin_top.curve_fit >= 55);
        assert_eq!(
            admin_top.curve_fit,
            inputs.curve.profile_fit(
                CognitiveProfile::LightAdmin,
                utc_to_local_minute(admin_top.start, OFFSET_SECONDS)
            )
        );
    }

    #[test]
    fn errand_clustering_prefers_the_post_asr_afternoon() {
        let mut inputs = week_inputs(start_time());
        inputs.curve = HourlyFocusCurve::new([50; HOURS_PER_DAY]);
        let errand = ScorableAction::new(CognitiveProfile::PhysicalErrand, 60).unwrap();
        let top = OptimalSlotScorer::score(&errand, &inputs)[0].clone();
        let local_hour = utc_to_local_minute(top.start, OFFSET_SECONDS) / 60;
        assert!((ERRAND_CLUSTER_START_HOUR..ERRAND_CLUSTER_END_HOUR).contains(&local_hour));
        assert_eq!(
            top.compatibility,
            combine_fit(top.curve_fit, top.readiness_fit, ERRAND_CLUSTER_BONUS)
        );
    }

    #[test]
    fn context_switch_penalty_applies_next_to_busy_blocks() {
        let mut inputs = week_inputs(start_time());
        inputs.curve = HourlyFocusCurve::new([90; HOURS_PER_DAY]);
        let deep = ScorableAction::new(CognitiveProfile::DeepCreative, 15).unwrap();
        let busy_start = Utc.with_ymd_and_hms(2026, 12, 15, 6, 0, 0).unwrap();
        inputs.busy = vec![BusyInterval {
            start: busy_start,
            end: busy_start + Duration::minutes(30),
            calendar_id: None,
        }];
        let slots = OptimalSlotScorer::score(&deep, &inputs);
        let before = slots
            .iter()
            .find(|slot| slot.start + Duration::minutes(15) == busy_start)
            .unwrap();
        assert_eq!(before.curve_fit, 100);
        assert_eq!(
            before.compatibility,
            combine_fit(100, 86, -CONTEXT_SWITCH_PENALTY)
        );
    }

    #[test]
    fn readiness_scales_heavy_profiles_only() {
        assert_eq!(readiness_fit(CognitiveProfile::DeepCreative, 40), 40);
        assert_eq!(readiness_fit(CognitiveProfile::OperationalWork, 40), 70);
        assert_eq!(readiness_fit(CognitiveProfile::OperationalWork, 140), 100);
        assert_eq!(readiness_fit(CognitiveProfile::LightAdmin, 10), 100);
        assert_eq!(readiness_fit(CognitiveProfile::PhysicalErrand, 10), 100);
        assert_eq!(readiness_fit(CognitiveProfile::SocialRelational, 10), 100);
    }

    #[test]
    fn low_readiness_penalises_deep_work_ranking() {
        let mut fresh = week_inputs(start_time());
        fresh.curve = HourlyFocusCurve::new([90; HOURS_PER_DAY]);
        let mut tired = fresh.clone();
        tired.readiness = 30;
        let deep = ScorableAction::new(CognitiveProfile::DeepCreative, 60).unwrap();
        let fresh_top = OptimalSlotScorer::score(&deep, &fresh)[0].clone();
        let tired_top = OptimalSlotScorer::score(&deep, &tired)[0].clone();
        assert!(tired_top.total < fresh_top.total);
        assert_eq!(tired_top.readiness_fit, 30);
    }

    #[test]
    fn scoring_is_deterministic_and_ties_break_by_earliest_start() {
        let mut inputs = week_inputs(start_time());
        inputs.curve = HourlyFocusCurve::new([80; HOURS_PER_DAY]);
        inputs.priority_total = Decimal::ZERO;
        let action = ScorableAction::new(CognitiveProfile::SocialRelational, 60).unwrap();
        let first = OptimalSlotScorer::score(&action, &inputs);
        let second = OptimalSlotScorer::score(&action, &inputs);
        assert_eq!(first, second);
        for pair in first.windows(2) {
            if pair[0].total == pair[1].total {
                assert!(pair[0].start < pair[1].start);
            } else {
                assert!(pair[0].total > pair[1].total);
            }
        }
    }

    #[test]
    fn priority_score_weights_the_ranking_total() {
        let mut low = week_inputs(start_time());
        low.curve = HourlyFocusCurve::new([80; HOURS_PER_DAY]);
        low.priority_total = Decimal::new(50, 2);
        let mut high = low.clone();
        high.priority_total = Decimal::new(175, 2);
        let action = ScorableAction::new(CognitiveProfile::DeepCreative, 60).unwrap();
        let low_top = OptimalSlotScorer::score(&action, &low)[0].clone();
        let high_top = OptimalSlotScorer::score(&action, &high)[0].clone();
        assert!(high_top.total > low_top.total);
        assert_eq!(
            low_top.total,
            (Decimal::from(u32::from(low_top.compatibility)) * Decimal::new(150, 2)).round_dp(4)
        );
    }

    #[test]
    fn grid_is_aligned_and_starts_after_now() {
        let inputs = week_inputs(Utc.with_ymd_and_hms(2026, 12, 15, 7, 7, 0).unwrap());
        let action = ScorableAction::new(CognitiveProfile::OperationalWork, 30).unwrap();
        let slots = OptimalSlotScorer::score(&action, &inputs);
        assert_ne!(slots.len(), 0);
        for slot in &slots {
            assert_eq!(slot.start.timestamp() % (i64::from(SLOT_MINUTES) * 60), 0);
            assert!(slot.start >= inputs.now);
            assert_eq!(slot.end - slot.start, Duration::minutes(30));
            assert!(slot.end <= inputs.now + Duration::days(SCAN_HORIZON_DAYS));
        }
        assert_eq!(
            next_slot_boundary(inputs.now),
            Utc.with_ymd_and_hms(2026, 12, 15, 7, 15, 0).unwrap()
        );
        let exact = Utc.with_ymd_and_hms(2026, 12, 15, 7, 15, 0).unwrap();
        assert_eq!(next_slot_boundary(exact), exact);
        let subsecond = exact + Duration::milliseconds(250);
        assert_eq!(
            next_slot_boundary(subsecond),
            Utc.with_ymd_and_hms(2026, 12, 15, 7, 30, 0).unwrap()
        );
    }

    #[test]
    fn returns_no_slot_when_the_horizon_is_fully_blocked() {
        let mut inputs = week_inputs(start_time());
        inputs.busy = vec![BusyInterval {
            start: inputs.now,
            end: inputs.now + Duration::days(SCAN_HORIZON_DAYS + 1),
            calendar_id: None,
        }];
        let action = ScorableAction::new(CognitiveProfile::DeepCreative, 60).unwrap();
        assert!(OptimalSlotScorer::score(&action, &inputs).is_empty());
    }

    #[test]
    fn top_n_caps_and_degenerate_ranges_are_handled() {
        let mut inputs = week_inputs(start_time());
        inputs.top_n = 3;
        let action = ScorableAction::new(CognitiveProfile::DeepCreative, 60).unwrap();
        assert_eq!(OptimalSlotScorer::score(&action, &inputs).len(), 3);
        inputs.top_n = 0;
        assert!(OptimalSlotScorer::score(&action, &inputs).is_empty());
        // A zero-length busy interval overlaps nothing.
        assert!(!overlaps_any(
            &[(inputs.now, inputs.now)],
            inputs.now,
            inputs.now + Duration::minutes(15)
        ));
    }

    #[test]
    fn combine_fit_clamps_the_adjusted_range() {
        assert_eq!(combine_fit(100, 100, 0), 100);
        assert_eq!(combine_fit(100, 100, 10), 100);
        assert_eq!(combine_fit(0, 0, -5), 0);
        assert_eq!(combine_fit(90, 100, -5), 85);
    }

    #[test]
    fn durations_must_be_15_minute_multiples_within_one_day() {
        for invalid in [0_u16, 10, 16, 485, 600] {
            assert!(matches!(
                ScorableAction::new(CognitiveProfile::DeepCreative, invalid),
                Err(SupervisorDomainError::InvalidDuration(_))
            ));
        }
        for valid in [15_u16, 30, 60, 480] {
            assert!(ScorableAction::new(CognitiveProfile::DeepCreative, valid).is_ok());
        }
    }

    #[test]
    fn skipped_empty_windows_and_days_are_tolerated() {
        let mut inputs = week_inputs(start_time());
        inputs.sleep = SleepWindow {
            onset_minute: 600,
            wake_minute: 600,
            wind_down_minutes: 30,
        };
        let action = ScorableAction::new(CognitiveProfile::DeepCreative, 15).unwrap();
        assert_ne!(OptimalSlotScorer::score(&action, &inputs).len(), 0);
        let blocked = blocked_intervals(&inputs);
        assert!(blocked.iter().all(|(start, end)| start <= end));
    }
}
