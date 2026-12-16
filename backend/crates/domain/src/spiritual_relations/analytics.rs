//! Non-judgmental prayer analytics: late bedtimes (> 01:00) versus missed
//! Fajr (Doc 02 §6.2-4, TASK-401).
//!
//! Pure, deterministic aggregation. The output is rates only — never guilt
//! labels, streaks of shame, or judgment copy (Doc 02 §6.2-4 "Non-Judgmental
//! Accountability"): the caller decides gentle wording.
//!
//! Sleep-stage timestamps from `biometric_samples` are attributed to the
//! morning they precede: any evening/night sample at or after 12:00 belongs to
//! the next calendar day's Fajr (`bedtime_night`).

use std::collections::BTreeMap;

use chrono::{DateTime, Duration, NaiveDate, NaiveTime, Timelike, Utc};
use rust_decimal::Decimal;

use super::prayer::PrayerLogStatus;

/// A bedtime clock time strictly after this local/UTC hour counts as late
/// (`> 01:00`, Doc 02 §6.2-4).
pub const LATE_BEDTIME_HOUR: u32 = 1;
/// Minute component of the late-bedtime cutoff.
pub const LATE_BEDTIME_MINUTE: u32 = 0;

/// Returns the cutoff clock time (01:00).
#[must_use]
pub fn late_bedtime_cutoff() -> NaiveTime {
    NaiveTime::from_hms_opt(LATE_BEDTIME_HOUR, LATE_BEDTIME_MINUTE, 0)
        .unwrap_or_else(|| NaiveTime::from_hms_opt(0, 0, 0).unwrap_or_default())
}

/// True when `bedtime` is strictly after 01:00 in the small hours (before
/// noon) — evening bedtimes like 23:59 are early, not late (Doc 02 §6.2-4).
#[must_use]
pub fn is_late_bedtime(bedtime: NaiveTime) -> bool {
    bedtime > late_bedtime_cutoff()
        && bedtime < NaiveTime::from_hms_opt(12, 0, 0).unwrap_or_default()
}

/// Attributes an evening/night sleep-sample instant to the Fajr morning it
/// precedes: samples at or after 12:00 belong to the next calendar day.
#[must_use]
pub fn bedtime_night(recorded_at: DateTime<Utc>) -> (NaiveDate, NaiveTime) {
    let naive = recorded_at.naive_utc();
    let time = naive.time();
    let mut night = naive.date();
    if time.hour() >= 12 {
        night += Duration::days(1);
    }
    (night, time)
}

/// One morning's paired bedtime + Fajr observation.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DayObservation {
    /// The Fajr morning / prayer date.
    pub date: NaiveDate,
    /// The previous night's bedtime clock time, when a sleep sample exists.
    pub bedtime: Option<NaiveTime>,
    /// The logged Fajr status for this morning, when logged.
    pub fajr_status: Option<PrayerLogStatus>,
}

/// Aggregated rates — observation only, no judgment labels.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct BedtimeFajrCorrelation {
    /// Mornings with both a bedtime and a Fajr log.
    pub paired_days: usize,
    /// Paired mornings whose bedtime was after 01:00.
    pub late_bedtime_days: usize,
    /// Fajr misses on those late-bedtime mornings.
    pub fajr_missed_on_late_days: usize,
    /// Miss rate (%) on late-bedtime mornings, 2 dp; `None` with no data.
    pub fajr_missed_rate_on_late_days: Option<Decimal>,
    /// Fajr misses on mornings whose bedtime was not late.
    pub fajr_missed_other_days: usize,
    /// Miss rate (%) on non-late-bedtime mornings, 2 dp; `None` with no data.
    pub fajr_missed_rate_other_days: Option<Decimal>,
}

fn rate_pct(missed: usize, total: usize) -> Option<Decimal> {
    if total == 0 {
        return None;
    }
    let total = i64::try_from(total).ok()?;
    let missed = i64::try_from(missed).ok()?;
    let hundred = Decimal::from(100);
    Some((Decimal::from(missed) * hundred / Decimal::from(total)).round_dp(2))
}

/// Aggregates paired bedtime/Fajr observations into rates.
#[must_use]
pub fn correlate_bedtime_with_fajr(observations: &[DayObservation]) -> BedtimeFajrCorrelation {
    let mut paired_days = 0_usize;
    let mut late_bedtime_days = 0_usize;
    let mut missed_on_late = 0_usize;
    let mut other_days = 0_usize;
    let mut missed_on_other = 0_usize;
    for observation in observations {
        let (Some(bedtime), Some(status)) = (observation.bedtime, observation.fajr_status) else {
            continue;
        };
        paired_days += 1;
        if is_late_bedtime(bedtime) {
            late_bedtime_days += 1;
            if status.is_missed() {
                missed_on_late += 1;
            }
        } else {
            other_days += 1;
            if status.is_missed() {
                missed_on_other += 1;
            }
        }
    }
    BedtimeFajrCorrelation {
        paired_days,
        late_bedtime_days,
        fajr_missed_on_late_days: missed_on_late,
        fajr_missed_rate_on_late_days: rate_pct(missed_on_late, late_bedtime_days),
        fajr_missed_other_days: missed_on_other,
        fajr_missed_rate_other_days: rate_pct(missed_on_other, other_days),
    }
}

/// Per-day prayer consistency input for the weekly heat-strip.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DayPrayerCounts {
    /// The calendar date.
    pub date: NaiveDate,
    /// Logged prayers that were performed (non-missed states).
    pub performed: usize,
    /// Logged prayers that were missed.
    pub missed: usize,
}

/// Pairs prayer logs with bedtimes for the same morning dates.
#[must_use]
pub fn pair_observations(
    fajr_by_date: &BTreeMap<NaiveDate, PrayerLogStatus>,
    bedtime_by_night: &BTreeMap<NaiveDate, NaiveTime>,
    dates: &[NaiveDate],
) -> Vec<DayObservation> {
    dates
        .iter()
        .map(|date| DayObservation {
            date: *date,
            bedtime: bedtime_by_night.get(date).copied(),
            fajr_status: fajr_by_date.get(date).copied(),
        })
        .collect()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::{NaiveDate, NaiveTime, TimeZone, Utc};
    use rust_decimal::Decimal;
    use std::collections::BTreeMap;
    use std::str::FromStr;

    use super::{
        bedtime_night, correlate_bedtime_with_fajr, is_late_bedtime, pair_observations,
        DayObservation,
    };
    use crate::spiritual_relations::prayer::PrayerLogStatus;

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).unwrap()
    }

    fn time(hour: u32, minute: u32) -> NaiveTime {
        NaiveTime::from_hms_opt(hour, minute, 0).unwrap()
    }

    fn dec(raw: &str) -> Decimal {
        Decimal::from_str(raw).unwrap()
    }

    #[test]
    fn bedtime_correlation_flags_only_bedtimes_after_0100() {
        assert!(!is_late_bedtime(time(23, 59)));
        assert!(!is_late_bedtime(time(0, 30)));
        assert!(!is_late_bedtime(time(1, 0)));
        assert!(is_late_bedtime(time(1, 1)));
        assert!(is_late_bedtime(time(2, 30)));
    }

    #[test]
    fn bedtime_night_attributes_evening_and_after_midnight_samples_to_same_morning() {
        let evening = Utc.with_ymd_and_hms(2026, 12, 15, 23, 30, 0).unwrap();
        assert_eq!(bedtime_night(evening), (date(2026, 12, 16), time(23, 30)));
        let after_midnight = Utc.with_ymd_and_hms(2026, 12, 16, 1, 20, 0).unwrap();
        assert_eq!(
            bedtime_night(after_midnight),
            (date(2026, 12, 16), time(1, 20))
        );
    }

    #[test]
    fn correlation_reports_rates_only_for_paired_mornings() {
        let observations = [
            DayObservation {
                date: date(2026, 12, 14),
                bedtime: Some(time(1, 30)),
                fajr_status: Some(PrayerLogStatus::Missed),
            },
            DayObservation {
                date: date(2026, 12, 15),
                bedtime: Some(time(1, 45)),
                fajr_status: Some(PrayerLogStatus::Ontime),
            },
            DayObservation {
                date: date(2026, 12, 16),
                bedtime: Some(time(0, 30)),
                fajr_status: Some(PrayerLogStatus::Congregation),
            },
            // Unpaired morning: bedtime only — excluded.
            DayObservation {
                date: date(2026, 12, 17),
                bedtime: Some(time(2, 0)),
                fajr_status: None,
            },
        ];
        let correlation = correlate_bedtime_with_fajr(&observations);
        assert_eq!(correlation.paired_days, 3);
        assert_eq!(correlation.late_bedtime_days, 2);
        assert_eq!(correlation.fajr_missed_on_late_days, 1);
        assert_eq!(
            correlation.fajr_missed_rate_on_late_days,
            Some(dec("50.00"))
        );
        assert_eq!(correlation.fajr_missed_other_days, 0);
        assert_eq!(correlation.fajr_missed_rate_other_days, Some(dec("0.00")));
    }

    #[test]
    fn no_paired_days_yields_no_rates() {
        let correlation = correlate_bedtime_with_fajr(&[]);
        assert_eq!(correlation.paired_days, 0);
        assert_eq!(correlation.fajr_missed_rate_on_late_days, None);
        assert_eq!(correlation.fajr_missed_rate_other_days, None);
    }

    #[test]
    fn pairing_joins_logs_and_bedtimes_by_morning_date() {
        let mut fajr = BTreeMap::new();
        fajr.insert(date(2026, 12, 16), PrayerLogStatus::Late);
        let mut bedtimes = BTreeMap::new();
        bedtimes.insert(date(2026, 12, 16), time(1, 30));
        let observations = pair_observations(&fajr, &bedtimes, &[date(2026, 12, 16)]);
        assert_eq!(observations.len(), 1);
        assert_eq!(observations[0].fajr_status, Some(PrayerLogStatus::Late));
        assert_eq!(observations[0].bedtime, Some(time(1, 30)));
    }
}
