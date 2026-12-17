//! Local-day minute intervals and UTC conversion helpers (TASK-501).
//!
//! The Slot Scorer works on local-minute windows (prayer times, sleep) and
//! UTC busy intervals from `freebusy.query` on one shared timeline. All
//! intervals are half-open `[start, end)` — touching edges never overlap.

use chrono::{DateTime, Duration, NaiveDate, NaiveTime, Utc};

/// Minutes in one civil day.
pub const MINUTES_PER_DAY: u16 = 24 * 60;

/// A half-open interval `[start, end)` in minutes from local midnight.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct LocalMinuteInterval {
    /// Inclusive start minute (`0..=1440`).
    pub start: u16,
    /// Exclusive end minute (`0..=1440`).
    pub end: u16,
}

impl LocalMinuteInterval {
    /// Builds an interval without clamping; callers keep `start <= end`.
    #[must_use]
    pub const fn new(start: u16, end: u16) -> Self {
        Self { start, end }
    }

    /// True when the two half-open intervals share at least one instant.
    #[must_use]
    pub const fn overlaps(&self, other: &Self) -> bool {
        self.start < other.end && other.start < self.end
    }
}

/// Converts a local minute-of-day on `date` at `utc_offset_seconds` into a
/// UTC instant: `date 00:00 UTC + minute − offset`.
#[must_use]
pub fn local_minute_to_utc(date: NaiveDate, utc_offset_seconds: i32, minute: u16) -> DateTime<Utc> {
    let midnight = DateTime::<Utc>::from_naive_utc_and_offset(date.and_time(NaiveTime::MIN), Utc);
    midnight + Duration::minutes(i64::from(minute))
        - Duration::seconds(i64::from(utc_offset_seconds))
}

/// The local minute-of-day (`0..1440`) of a UTC instant at one offset.
#[must_use]
pub fn utc_to_local_minute(instant: DateTime<Utc>, utc_offset_seconds: i32) -> u16 {
    let local_seconds = instant.timestamp() + i64::from(utc_offset_seconds);
    let minute = local_seconds.div_euclid(60).rem_euclid(1440);
    u16::try_from(minute).unwrap_or(0)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;

    #[test]
    fn half_open_intervals_touch_without_overlapping() {
        let first = LocalMinuteInterval::new(300, 360);
        let second = LocalMinuteInterval::new(360, 420);
        assert!(!first.overlaps(&second));
        assert!(!second.overlaps(&first));
        let inside = LocalMinuteInterval::new(330, 390);
        assert!(first.overlaps(&inside));
        assert!(inside.overlaps(&first));
    }

    #[test]
    fn local_minute_to_utc_applies_the_offset() {
        let date = NaiveDate::from_ymd_opt(2026, 12, 15).unwrap();
        // 05:09 local at UTC+02:00 is 03:09 UTC.
        let instant = local_minute_to_utc(date, 7_200, 5 * 60 + 9);
        assert_eq!(
            instant,
            Utc.with_ymd_and_hms(2026, 12, 15, 3, 9, 0).unwrap()
        );
        // 00:00 local at UTC+02:00 is 22:00 UTC the previous day.
        let midnight = local_minute_to_utc(date, 7_200, 0);
        assert_eq!(
            midnight,
            Utc.with_ymd_and_hms(2026, 12, 14, 22, 0, 0).unwrap()
        );
        assert_eq!(utc_to_local_minute(instant, 7_200), 5 * 60 + 9);
        assert_eq!(utc_to_local_minute(midnight, 7_200), 0);
        // Negative offsets wrap forward correctly.
        let new_york = Utc.with_ymd_and_hms(2026, 12, 15, 3, 0, 0).unwrap();
        assert_eq!(utc_to_local_minute(new_york, -5 * 3600), 22 * 60);
    }
}
