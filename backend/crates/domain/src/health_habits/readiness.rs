//! Daily Energy Readiness Engine (Doc 03 §3.2; TASK-302).
//!
//! Pure, IO-free deterministic math: the rolling 7-day Gaussian baseline, the
//! five weighted Readiness components (0–100), Days 1–6 baseline calibration,
//! the zero-wearable fallback, urgent health anomaly flags (Tier 3 per Doc 04
//! §2.2 Schema #3 and §8) and the Morning Highlight downscale rule (Doc 04 §7
//! row 1: 90m → 45m when Readiness < 55).

use chrono::{Duration, NaiveDate};
use uuid::Uuid;

/// Sleep Duration weight in full mode (Doc 03 §3.2-1).
pub const SLEEP_DURATION_WEIGHT: u8 = 35;
/// Sleep Architecture & Timing weight in full mode (Doc 03 §3.2-2).
pub const SLEEP_ARCHITECTURE_WEIGHT: u8 = 20;
/// HRV anomaly-ratio weight in full mode (Doc 03 §3.2-3).
pub const HRV_WEIGHT: u8 = 25;
/// Resting Heart Rate deviation weight in full mode (Doc 03 §3.2-4).
pub const RHR_WEIGHT: u8 = 10;
/// Subjective calibration weight in full mode (Doc 03 §3.2-5).
pub const SUBJECTIVE_WEIGHT: u8 = 10;
/// Sleep weight during Days 1–6 calibration (Doc 03 §3.2-6).
pub const CALIBRATION_SLEEP_WEIGHT: u8 = 70;
/// Subjective weight during Days 1–6 calibration (Doc 03 §3.2-6).
pub const CALIBRATION_SUBJECTIVE_WEIGHT: u8 = 30;
/// Days of HRV/RHR history required before biometric mode takes over.
pub const BASELINE_DAYS: usize = 7;
/// Gaussian decay constant for the rolling baseline (decision D3).
pub const GAUSSIAN_SIGMA: f64 = 2.0;
/// Default nocturnal sleep demand in minutes when no baseline exists.
pub const DEFAULT_SLEEP_DEMAND_MINUTES: f64 = 450.0;
/// A night below five hours is sleep-deprived (Doc 03 §3.2 flagging).
pub const SLEEP_DEPRIVATION_THRESHOLD_MIN: i32 = 300;
/// Consecutive short nights that raise the Tier 3 sleep-deprivation flag.
pub const SLEEP_DEPRIVATION_CONSECUTIVE_NIGHTS: usize = 2;
/// RHR elevation above baseline that raises the Tier 3 acute flag.
pub const RHR_SPIKE_BPM: f64 = 10.0;
/// Minimum prior RHR days required to trust a baseline (decision D8).
pub const MIN_RHR_BASELINE_DAYS: usize = 3;
/// Readiness below this value downscales the Morning Highlight.
pub const READINESS_SCALE_THRESHOLD: u8 = 55;
/// Scaled Morning Highlight duration in minutes (Doc 04 §7 row 1).
pub const DOWNSCALED_HIGHLIGHT_MINUTES: u16 = 45;
/// Regularity spread (minutes) that earns full anchor credit.
const ANCHOR_GOOD_SPREAD_MIN: f64 = 45.0;
/// Regularity spread (minutes) that earns zero anchor credit.
const ANCHOR_BAD_SPREAD_MIN: f64 = 90.0;

/// One night of sleep aggregated from wearable samples or manual entry.
#[derive(Debug, Clone, PartialEq)]
pub struct SleepNight {
    /// Calendar date the night is attributed to.
    pub date: NaiveDate,
    /// Total restorative sleep (core + deep + REM) in minutes.
    pub restorative_minutes: i32,
    /// Deep + REM minutes inside `restorative_minutes`.
    pub deep_rem_minutes: i32,
    /// Local minute-of-day of sleep onset (`0..1440`), when known.
    pub onset_minute: Option<i16>,
    /// Local minute-of-day of wake (`0..1440`), when known.
    pub wake_minute: Option<i16>,
}

/// One day's morning HRV (RMSSD, milliseconds).
#[derive(Debug, Clone, PartialEq)]
pub struct DailyHrv {
    /// Calendar date of the morning reading.
    pub date: NaiveDate,
    /// Log-transformed at scoring time; must be positive to count.
    pub rmssd_ms: f64,
}

/// One day's resting heart rate (beats per minute).
#[derive(Debug, Clone, PartialEq)]
pub struct DailyRhr {
    /// Calendar date of the resting reading.
    pub date: NaiveDate,
    /// Resting heart rate in bpm.
    pub bpm: f64,
}

/// Rolling window of biometric history the engine reads (zero IO).
#[derive(Debug, Clone, Default, PartialEq)]
pub struct ReadinessWindow {
    /// Nights keyed by date.
    pub nights: Vec<SleepNight>,
    /// Morning HRV readings.
    pub hrv: Vec<DailyHrv>,
    /// Resting heart rate readings.
    pub rhr: Vec<DailyRhr>,
}

/// Deterministic anomaly trigger (Doc 03 §3.2 "Urgent Health Anomaly Flagging").
#[derive(Debug, Clone, PartialEq)]
pub enum AnomalyTrigger {
    /// Two or more consecutive nights under five hours of sleep.
    SleepDeprivation {
        /// Length of the consecutive short-night run.
        consecutive_nights: usize,
    },
    /// Resting heart rate at least +10 bpm above the Gaussian baseline.
    RhrSpike {
        /// Elevation above baseline in bpm.
        delta_bpm: f64,
    },
    /// A `prescription_critical` regimen was missed for the date.
    MissedCriticalRegimen {
        /// The missed regimen id.
        regimen_id: Uuid,
    },
}

/// Severity carried on emit; every health anomaly is Tier 3 (Doc 04 §2.2 #3).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AnomalySeverity {
    /// Tier 3 Urgent Interrupt (bypasses Focus & Quiet Hours).
    Severe,
}

/// Per-component contributions (0–100 each; zeroed outside the active mode).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ReadinessComponents {
    /// Sleep duration component.
    pub sleep_duration: u8,
    /// Sleep architecture & timing component.
    pub sleep_architecture: u8,
    /// HRV anomaly-ratio component.
    pub hrv: u8,
    /// Resting heart rate deviation component.
    pub rhr: u8,
    /// Subjective check-in component.
    pub subjective: u8,
}

/// Complete deterministic result of one readiness evaluation.
#[derive(Debug, Clone, PartialEq)]
pub struct ReadinessOutcome {
    /// Final 0–100 Readiness score.
    pub score: u8,
    /// True while fewer than seven days of HRV/RHR history exist.
    pub is_calibrating: bool,
    /// Day X of 7 for the calibration badge, when calibrating.
    pub calibrating_day: Option<u8>,
    /// Component values used for the breakdown.
    pub components: ReadinessComponents,
    /// Anomaly triggers discovered for this date.
    pub anomalies: Vec<AnomalyTrigger>,
    /// `Some(Severe)` exactly when any anomaly trigger fired.
    pub severity: Option<AnomalySeverity>,
    /// Morning Highlight downscale recommendation (Doc 04 §7 row 1).
    pub highlight_scale_to_minutes: Option<u16>,
}

/// Normalised Gaussian weights for the given day ages, summing to one.
///
/// Older days decay smoothly (`σ = GAUSSIAN_SIGMA`), matching the "rolling
/// 7-day Gaussian baseline" of Doc 03 §3.2.
#[must_use]
pub fn gaussian_weights(ages: &[usize]) -> Vec<f64> {
    let raw: Vec<f64> = ages
        .iter()
        .map(|&age| {
            #[allow(clippy::cast_precision_loss)] // ages are ≤ 7.
            let age_days = age as f64;
            (-(age_days * age_days) / (2.0 * GAUSSIAN_SIGMA * GAUSSIAN_SIGMA)).exp()
        })
        .collect();
    let total: f64 = raw.iter().sum();
    if total <= 0.0 {
        return vec![0.0; ages.len()];
    }
    raw.into_iter().map(|weight| weight / total).collect()
}

/// Downscales the Morning Highlight to 45 minutes below readiness 55.
#[must_use]
pub const fn scaled_highlight_minutes(score: u8) -> Option<u16> {
    if score < READINESS_SCALE_THRESHOLD {
        Some(DOWNSCALED_HIGHLIGHT_MINUTES)
    } else {
        None
    }
}

/// Decides the Morning Highlight downscale from the score and energy
/// anomalies (TASK-302 AC2; Doc 04 §7 row 1): below 55, or a Tier 3
/// sleep-deprivation / RHR-spike flag, scales the Highlight to 45 minutes.
#[must_use]
pub fn highlight_scale_for(score: u8, anomalies: &[AnomalyTrigger]) -> Option<u16> {
    let energy_anomaly = anomalies.iter().any(|trigger| {
        matches!(
            trigger,
            AnomalyTrigger::SleepDeprivation { .. } | AnomalyTrigger::RhrSpike { .. }
        )
    });
    if score < READINESS_SCALE_THRESHOLD || energy_anomaly {
        Some(DOWNSCALED_HIGHLIGHT_MINUTES)
    } else {
        None
    }
}

/// Evaluates readiness for `as_of` from the supplied window.
///
/// `subjective` is the 1–5 Morning Subjective Energy Slider; values outside
/// the range are clamped defensively (the use case rejects them first).
/// `manual_sleep_hours` is the optional zero-wearable sleep entry.
/// `missed_critical_regimens` are the `prescription_critical` misses for the
/// date, already tenancy-filtered by the application layer.
#[must_use]
pub fn compute(
    as_of: NaiveDate,
    window: &ReadinessWindow,
    missed_critical_regimens: &[Uuid],
    subjective: u8,
    manual_sleep_hours: Option<f64>,
) -> ReadinessOutcome {
    let slider = subjective.clamp(1, 5);
    let subjective_component = (slider - 1) * 25;

    let distinct_days = distinct_biometric_days(as_of, window);
    let is_calibrating = distinct_days < BASELINE_DAYS;
    let sleep_duration = sleep_duration_component(as_of, window, manual_sleep_hours);

    let (score, components) = if is_calibrating {
        let weighted = (f64::from(CALIBRATION_SLEEP_WEIGHT) / 100.0) * f64::from(sleep_duration)
            + (f64::from(CALIBRATION_SUBJECTIVE_WEIGHT) / 100.0) * f64::from(subjective_component);
        (
            round_score(weighted),
            ReadinessComponents {
                sleep_duration,
                sleep_architecture: 0,
                hrv: 0,
                rhr: 0,
                subjective: subjective_component,
            },
        )
    } else {
        let sleep_architecture = sleep_architecture_component(as_of, window);
        let hrv = hrv_component(as_of, window);
        let rhr = rhr_component(as_of, window);
        let weighted = (f64::from(SLEEP_DURATION_WEIGHT) / 100.0) * f64::from(sleep_duration)
            + (f64::from(SLEEP_ARCHITECTURE_WEIGHT) / 100.0) * f64::from(sleep_architecture)
            + (f64::from(HRV_WEIGHT) / 100.0) * f64::from(hrv)
            + (f64::from(RHR_WEIGHT) / 100.0) * f64::from(rhr)
            + (f64::from(SUBJECTIVE_WEIGHT) / 100.0) * f64::from(subjective_component);
        (
            round_score(weighted),
            ReadinessComponents {
                sleep_duration,
                sleep_architecture,
                hrv,
                rhr,
                subjective: subjective_component,
            },
        )
    };

    let anomalies = detect_anomalies(as_of, window, missed_critical_regimens);
    let severity = (!anomalies.is_empty()).then_some(AnomalySeverity::Severe);
    let calibrating_day = if is_calibrating {
        Some(u8::try_from((distinct_days + 1).min(BASELINE_DAYS)).unwrap_or(7))
    } else {
        None
    };

    let highlight_scale_to_minutes = highlight_scale_for(score, &anomalies);
    ReadinessOutcome {
        score,
        is_calibrating,
        calibrating_day,
        components,
        anomalies,
        severity,
        highlight_scale_to_minutes,
    }
}

/// Rounds and clamps a raw component total into the 0–100 score range.
fn round_score(value: f64) -> u8 {
    let clamped = value.clamp(0.0, 100.0);
    #[allow(clippy::cast_possible_truncation, clippy::cast_sign_loss)]
    let rounded = clamped.round() as u8;
    rounded
}

/// Whole days between `date` and `as_of`; future dates return `None`.
fn age_days(as_of: NaiveDate, date: NaiveDate) -> Option<usize> {
    let days = as_of.signed_duration_since(date).num_days();
    if days < 0 {
        return None;
    }
    usize::try_from(days).ok()
}

/// Distinct calendar days with HRV or RHR data in the rolling 7-day window.
fn distinct_biometric_days(as_of: NaiveDate, window: &ReadinessWindow) -> usize {
    let mut dates: Vec<NaiveDate> = Vec::new();
    for date in window
        .hrv
        .iter()
        .map(|day| day.date)
        .chain(window.rhr.iter().map(|day| day.date))
    {
        if age_days(as_of, date).is_some_and(|age| age < BASELINE_DAYS) && !dates.contains(&date) {
            dates.push(date);
        }
    }
    dates.len()
}

/// Gaussian-weighted mean of `(age_days, value)` points.
fn weighted_mean(points: &[(usize, f64)]) -> Option<f64> {
    if points.is_empty() {
        return None;
    }
    let ages: Vec<usize> = points.iter().map(|&(age, _)| age).collect();
    let weights = gaussian_weights(&ages);
    let sum: f64 = points
        .iter()
        .zip(&weights)
        .map(|(&(_, value), weight)| value * weight)
        .sum();
    Some(sum)
}

/// Gaussian-weighted mean and population standard deviation.
fn weighted_stats(points: &[(usize, f64)]) -> Option<(f64, f64)> {
    let mean = weighted_mean(points)?;
    let ages: Vec<usize> = points.iter().map(|&(age, _)| age).collect();
    let weights = gaussian_weights(&ages);
    let variance: f64 = points
        .iter()
        .zip(&weights)
        .map(|(&(_, value), weight)| weight * (value - mean).powi(2))
        .sum();
    Some((mean, variance.sqrt()))
}

/// Population standard deviation; `None` below two points.
fn stdev_present(values: &[f64]) -> Option<f64> {
    if values.len() < 2 {
        return None;
    }
    #[allow(clippy::cast_precision_loss)] // window length ≤ 8.
    let count = values.len() as f64;
    let mean: f64 = values.iter().sum::<f64>() / count;
    let variance = values
        .iter()
        .map(|value| (value - mean).powi(2))
        .sum::<f64>()
        / count;
    Some(variance.sqrt())
}

/// Shifts a minute-of-day into `-720..720` so times across midnight sit close.
fn anchored_minutes(minute: i16) -> f64 {
    let raw = i32::from(minute);
    let shifted = if raw >= 720 { raw - 1440 } else { raw };
    f64::from(shifted)
}

/// Linear decay: full credit at or below `good_max`, zero at or above `bad_min`.
fn linear_decay(value: f64, good_max: f64, bad_min: f64) -> f64 {
    if value <= good_max {
        100.0
    } else if value >= bad_min {
        0.0
    } else {
        100.0 * (bad_min - value) / (bad_min - good_max)
    }
}

fn minutes_to_f64(minutes: i32) -> f64 {
    f64::from(minutes)
}

/// Sleep Duration component (Doc 03 §3.2-1), shared by both modes.
///
/// With no sleep evidence at all the component is a neutral full 100 — the
/// absence of a deficit is not treated as a deficit (decision D6).
fn sleep_duration_component(
    as_of: NaiveDate,
    window: &ReadinessWindow,
    manual_sleep_hours: Option<f64>,
) -> u8 {
    let wearable_minutes = window
        .nights
        .iter()
        .find(|night| night.date == as_of)
        .map(|night| night.restorative_minutes);
    let manual_minutes = manual_sleep_hours.and_then(|hours| {
        if hours.is_finite() && hours >= 0.0 {
            #[allow(clippy::cast_possible_truncation)]
            Some((hours * 60.0).round() as i32)
        } else {
            None
        }
    });
    let Some(last_minutes) = wearable_minutes.or(manual_minutes) else {
        return 100;
    };
    let baseline_points: Vec<(usize, f64)> = window
        .nights
        .iter()
        .filter_map(|night| {
            let age = age_days(as_of, night.date)?;
            ((1..=7).contains(&age) && night.restorative_minutes > 0)
                .then(|| (age, minutes_to_f64(night.restorative_minutes)))
        })
        .collect();
    let demand = weighted_mean(&baseline_points).unwrap_or(DEFAULT_SLEEP_DEMAND_MINUTES);
    if demand <= 0.0 {
        return 100;
    }
    let ratio = (minutes_to_f64(last_minutes) / demand).clamp(0.0, 1.0);
    round_score(ratio * 100.0)
}

/// Sleep Architecture & Timing component (Doc 03 §3.2-2; full mode only).
fn sleep_architecture_component(as_of: NaiveDate, window: &ReadinessWindow) -> u8 {
    let timing: Vec<(i16, i16)> = window
        .nights
        .iter()
        .filter(|night| age_days(as_of, night.date).is_some_and(|age| age <= 7))
        .filter_map(|night| Some((night.onset_minute?, night.wake_minute?)))
        .collect();
    let regularity = if timing.len() >= 2 {
        let onsets: Vec<f64> = timing
            .iter()
            .map(|&(onset, _)| anchored_minutes(onset))
            .collect();
        let wakes: Vec<f64> = timing
            .iter()
            .map(|&(_, wake)| anchored_minutes(wake))
            .collect();
        let spread = stdev_present(&onsets)
            .unwrap_or(0.0)
            .max(stdev_present(&wakes).unwrap_or(0.0));
        linear_decay(spread, ANCHOR_GOOD_SPREAD_MIN, ANCHOR_BAD_SPREAD_MIN)
    } else {
        50.0
    };
    let architecture = deep_rem_component(as_of, window);
    round_score(0.5 * regularity + 0.5 * architecture)
}

/// Deep/REM proportion relative to the Gaussian baseline proportion.
fn deep_rem_component(as_of: NaiveDate, window: &ReadinessWindow) -> f64 {
    let Some(today) = window.nights.iter().find(|night| night.date == as_of) else {
        return 100.0;
    };
    if today.restorative_minutes <= 0 {
        return 100.0;
    }
    let today_ratio =
        minutes_to_f64(today.deep_rem_minutes) / minutes_to_f64(today.restorative_minutes);
    let baseline_points: Vec<(usize, f64)> = window
        .nights
        .iter()
        .filter_map(|night| {
            let age = age_days(as_of, night.date)?;
            ((1..=7).contains(&age) && night.restorative_minutes > 0 && night.deep_rem_minutes > 0)
                .then(|| {
                    (
                        age,
                        minutes_to_f64(night.deep_rem_minutes)
                            / minutes_to_f64(night.restorative_minutes),
                    )
                })
        })
        .collect();
    let Some(demand) = weighted_mean(&baseline_points) else {
        return 100.0;
    };
    if demand <= 0.0 {
        return 100.0;
    }
    (today_ratio / demand).clamp(0.0, 1.0) * 100.0
}

/// HRV anomaly-ratio component (Doc 03 §3.2-3): z-band over log-RMSSD.
fn hrv_component(as_of: NaiveDate, window: &ReadinessWindow) -> u8 {
    let Some(today) = window
        .hrv
        .iter()
        .find(|day| day.date == as_of && day.rmssd_ms > 0.0)
    else {
        return 50;
    };
    let prior: Vec<(usize, f64)> = window
        .hrv
        .iter()
        .filter_map(|day| {
            let age = age_days(as_of, day.date)?;
            ((1..=7).contains(&age) && day.rmssd_ms > 0.0).then_some((age, day.rmssd_ms.ln()))
        })
        .collect();
    if prior.len() < 2 {
        return 50;
    }
    let Some((mean, std)) = weighted_stats(&prior) else {
        return 50;
    };
    let today_ln = today.rmssd_ms.ln();
    let z = if std < 1e-9 {
        if (today_ln - mean).abs() < 1e-9 {
            0.0
        } else {
            3.0
        }
    } else {
        (today_ln - mean) / std
    };
    let absolute = z.abs();
    if absolute <= 0.5 {
        100
    } else if absolute >= 2.0 {
        0
    } else {
        round_score(100.0 * (2.0 - absolute) / 1.5)
    }
}

/// Resting Heart Rate deviation component (Doc 03 §3.2-4).
fn rhr_component(as_of: NaiveDate, window: &ReadinessWindow) -> u8 {
    let Some(today) = window.rhr.iter().find(|day| day.date == as_of) else {
        return 50;
    };
    let prior: Vec<(usize, f64)> = window
        .rhr
        .iter()
        .filter_map(|day| {
            let age = age_days(as_of, day.date)?;
            (1..=7).contains(&age).then_some((age, day.bpm))
        })
        .collect();
    let Some(baseline) = weighted_mean(&prior) else {
        return 50;
    };
    let delta = today.bpm - baseline;
    if delta <= 0.0 {
        100
    } else if delta >= RHR_SPIKE_BPM {
        0
    } else {
        round_score(100.0 * (RHR_SPIKE_BPM - delta) / RHR_SPIKE_BPM)
    }
}

/// Detects every Tier 3 anomaly trigger for `as_of`.
fn detect_anomalies(
    as_of: NaiveDate,
    window: &ReadinessWindow,
    missed_critical_regimens: &[Uuid],
) -> Vec<AnomalyTrigger> {
    let mut triggers = Vec::new();

    let mut consecutive = 0usize;
    let latest_night = window
        .nights
        .iter()
        .filter(|night| age_days(as_of, night.date).is_some_and(|age| age <= 7))
        .max_by_key(|night| night.date);
    if let Some(latest) = latest_night {
        if latest.restorative_minutes < SLEEP_DEPRIVATION_THRESHOLD_MIN {
            for offset in 0..7 {
                let date = latest.date - Duration::days(offset);
                match window.nights.iter().find(|night| night.date == date) {
                    Some(night) if night.restorative_minutes < SLEEP_DEPRIVATION_THRESHOLD_MIN => {
                        consecutive += 1;
                    }
                    _ => break,
                }
            }
        }
    }
    if consecutive >= SLEEP_DEPRIVATION_CONSECUTIVE_NIGHTS {
        triggers.push(AnomalyTrigger::SleepDeprivation {
            consecutive_nights: consecutive,
        });
    }

    if let Some(today) = window.rhr.iter().find(|day| day.date == as_of) {
        let prior: Vec<(usize, f64)> = window
            .rhr
            .iter()
            .filter_map(|day| {
                let age = age_days(as_of, day.date)?;
                (1..=7).contains(&age).then_some((age, day.bpm))
            })
            .collect();
        if prior.len() >= MIN_RHR_BASELINE_DAYS {
            if let Some(baseline) = weighted_mean(&prior) {
                let delta = today.bpm - baseline;
                if delta >= RHR_SPIKE_BPM {
                    triggers.push(AnomalyTrigger::RhrSpike { delta_bpm: delta });
                }
            }
        }
    }

    for regimen_id in missed_critical_regimens {
        triggers.push(AnomalyTrigger::MissedCriticalRegimen {
            regimen_id: *regimen_id,
        });
    }

    triggers
}

#[cfg(test)]
#[allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]
mod tests {
    use super::*;

    fn day(offset: i64) -> NaiveDate {
        NaiveDate::from_ymd_opt(2026, 12, 15).unwrap() - Duration::days(offset)
    }

    fn full_window() -> ReadinessWindow {
        let mut window = ReadinessWindow::default();
        for offset in 0..=6 {
            let date = day(offset);
            window.nights.push(SleepNight {
                date,
                restorative_minutes: 450,
                deep_rem_minutes: 135,
                onset_minute: Some(1380),
                wake_minute: Some(420),
            });
            window.hrv.push(DailyHrv {
                date,
                rmssd_ms: 50.0,
            });
            window.rhr.push(DailyRhr { date, bpm: 60.0 });
        }
        window
    }

    #[test]
    fn weights_sum_to_100() {
        assert_eq!(
            SLEEP_DURATION_WEIGHT
                + SLEEP_ARCHITECTURE_WEIGHT
                + HRV_WEIGHT
                + RHR_WEIGHT
                + SUBJECTIVE_WEIGHT,
            100
        );
        assert_eq!(
            CALIBRATION_SLEEP_WEIGHT + CALIBRATION_SUBJECTIVE_WEIGHT,
            100
        );
    }

    #[test]
    fn gaussian_weights_decay_and_normalize() {
        let weights = gaussian_weights(&[1, 2, 3]);
        let total: f64 = weights.iter().sum();
        assert!((total - 1.0).abs() < 1e-12);
        assert!(weights[0] > weights[1]);
        assert!(weights[1] > weights[2]);
        assert!(weights[2] > 0.0);
    }

    #[test]
    fn full_mode_score_combines_five_components() {
        let outcome = compute(day(0), &full_window(), &[], 4, None);
        assert!(!outcome.is_calibrating);
        assert_eq!(outcome.calibrating_day, None);
        assert_eq!(
            outcome.components,
            ReadinessComponents {
                sleep_duration: 100,
                sleep_architecture: 100,
                hrv: 100,
                rhr: 100,
                subjective: 75,
            }
        );
        // 0.35*100 + 0.20*100 + 0.25*100 + 0.10*100 + 0.10*75 = 97.5 → 98.
        assert_eq!(outcome.score, 98);
        assert!(matches!(outcome.anomalies.as_slice(), []));
        assert_eq!(outcome.severity, None);
        assert_eq!(outcome.highlight_scale_to_minutes, None);
    }

    #[test]
    fn calibration_mode_uses_sleep70_subjective30_and_marks_calibrating() {
        // Six days of HRV history → still calibrating, Day 7/7.
        let mut window = ReadinessWindow::default();
        for offset in 1..=6 {
            window.hrv.push(DailyHrv {
                date: day(offset),
                rmssd_ms: 50.0,
            });
        }
        // 3.75 manual hours vs the 7.5h default demand → sleep component 50.
        let outcome = compute(day(0), &window, &[], 3, Some(3.75));
        assert!(outcome.is_calibrating);
        assert_eq!(outcome.calibrating_day, Some(7));
        assert_eq!(outcome.components.sleep_duration, 50);
        assert_eq!(outcome.components.subjective, 50);
        assert_eq!(outcome.score, 50);
        assert_eq!(outcome.components.sleep_architecture, 0);
        assert_eq!(outcome.components.hrv, 0);
        assert_eq!(outcome.components.rhr, 0);
    }

    #[test]
    fn zero_wearable_subjective_4_of_5_computes_without_error_and_is_calibrating() {
        let window = ReadinessWindow::default();
        let outcome = compute(day(0), &window, &[], 4, None);
        assert!(outcome.is_calibrating);
        assert_eq!(outcome.calibrating_day, Some(1));
        assert_eq!(outcome.components.sleep_duration, 100);
        assert_eq!(outcome.components.subjective, 75);
        // 0.70*100 + 0.30*75 = 92.5 → 93.
        assert_eq!(outcome.score, 93);
        assert!(matches!(outcome.anomalies.as_slice(), []));
    }

    #[test]
    fn two_consecutive_nights_under_5h_flags_sleep_deprivation() {
        let mut window = full_window();
        // Today and yesterday both 240 minutes (<300).
        window.nights.iter_mut().for_each(|night| {
            if night.date == day(0) || night.date == day(1) {
                night.restorative_minutes = 240;
                night.deep_rem_minutes = 60;
            }
        });
        let outcome = compute(day(0), &window, &[], 4, None);
        assert_eq!(
            outcome.anomalies,
            vec![AnomalyTrigger::SleepDeprivation {
                consecutive_nights: 2
            }]
        );
        assert_eq!(outcome.severity, Some(AnomalySeverity::Severe));
    }

    #[test]
    fn rhr_spike_10bpm_above_gaussian_baseline_flags_anomaly() {
        let mut window = full_window();
        window
            .rhr
            .iter_mut()
            .find(|d| d.date == day(0))
            .unwrap()
            .bpm = 72.0;
        let outcome = compute(day(0), &window, &[], 4, None);
        assert_eq!(outcome.anomalies.len(), 1);
        match &outcome.anomalies[0] {
            AnomalyTrigger::RhrSpike { delta_bpm } => {
                assert!((delta_bpm - 12.0).abs() < 1e-6, "delta was {delta_bpm}");
            }
            other => panic!("unexpected trigger {other:?}"),
        }
    }

    #[test]
    fn rhr_check_skips_without_3_day_history() {
        let mut window = ReadinessWindow::default();
        window.rhr.push(DailyRhr {
            date: day(0),
            bpm: 80.0,
        });
        window.rhr.push(DailyRhr {
            date: day(1),
            bpm: 60.0,
        });
        window.rhr.push(DailyRhr {
            date: day(2),
            bpm: 60.0,
        });
        let outcome = compute(day(0), &window, &[], 4, None);
        assert!(matches!(outcome.anomalies.as_slice(), []));
    }

    #[test]
    fn ac2_two_short_nights_and_rhr_spike_downscale_highlight_automatically() {
        // AC2 fixture exactly as written: only the two short nights and the
        // RHR elevation differ from the healthy baseline.
        let mut window = full_window();
        window.nights.iter_mut().for_each(|night| {
            if night.date == day(0) || night.date == day(1) {
                night.restorative_minutes = 240;
                night.deep_rem_minutes = 60;
            }
        });
        window
            .rhr
            .iter_mut()
            .find(|d| d.date == day(0))
            .unwrap()
            .bpm = 72.0;
        let outcome = compute(day(0), &window, &[], 4, None);
        assert_eq!(outcome.anomalies.len(), 2);
        assert_eq!(outcome.severity, Some(AnomalySeverity::Severe));
        assert!(outcome.score >= READINESS_SCALE_THRESHOLD);
        assert_eq!(outcome.highlight_scale_to_minutes, Some(45));
    }

    #[test]
    fn sleep_deprivation_still_flags_when_today_night_is_missing() {
        let mut window = full_window();
        window.nights.retain(|night| night.date != day(0));
        window.nights.iter_mut().for_each(|night| {
            if night.date == day(1) || night.date == day(2) {
                night.restorative_minutes = 240;
            }
        });
        let outcome = compute(day(0), &window, &[], 4, None);
        assert_eq!(
            outcome.anomalies,
            vec![AnomalyTrigger::SleepDeprivation {
                consecutive_nights: 2
            }]
        );
    }

    #[test]
    fn missed_regimen_alone_does_not_downscale_highlight() {
        let outcome = compute(day(0), &full_window(), &[Uuid::from_u128(5)], 4, None);
        assert_eq!(outcome.severity, Some(AnomalySeverity::Severe));
        assert_eq!(outcome.highlight_scale_to_minutes, None);
    }

    #[test]
    fn missed_critical_regimen_flags_anomaly() {
        let regimen = Uuid::from_u128(42);
        let outcome = compute(day(0), &ReadinessWindow::default(), &[regimen], 4, None);
        assert_eq!(
            outcome.anomalies,
            vec![AnomalyTrigger::MissedCriticalRegimen {
                regimen_id: regimen
            }]
        );
        assert_eq!(outcome.severity, Some(AnomalySeverity::Severe));
    }

    #[test]
    fn anomaly_triggers_aggregate_to_severe() {
        let mut window = full_window();
        window.nights.iter_mut().for_each(|night| {
            if night.date == day(0) || night.date == day(1) {
                night.restorative_minutes = 200;
            }
        });
        window
            .rhr
            .iter_mut()
            .find(|d| d.date == day(0))
            .unwrap()
            .bpm = 75.0;
        let outcome = compute(day(0), &window, &[Uuid::from_u128(9)], 4, None);
        assert_eq!(outcome.anomalies.len(), 3);
        assert_eq!(outcome.severity, Some(AnomalySeverity::Severe));
    }

    #[test]
    fn readiness_below_55_scales_highlight_to_45_and_above_55_does_not() {
        assert_eq!(scaled_highlight_minutes(54), Some(45));
        assert_eq!(scaled_highlight_minutes(30), Some(45));
        assert_eq!(scaled_highlight_minutes(55), None);
        assert_eq!(scaled_highlight_minutes(90), None);
    }

    #[test]
    fn score_clamps_to_0_and_100() {
        assert_eq!(round_score(-25.0), 0);
        assert_eq!(round_score(150.0), 100);
        assert_eq!(round_score(54.4), 54);
    }
}
