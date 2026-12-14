//! Sleep quiet hours and digest timing, in the user's own timezone.
//!
//! Doc 04 §8: Tier 2 is muted during Sleep Hours; Tier 1 batches into the
//! Morning Ritual or Evening Shutdown. The concrete window and digest hour are
//! TASK-202 constants because the schema stores no sleep schedule yet
//! (`users.timezone` is the only temporal setting).

use std::str::FromStr;

use chrono::{DateTime, Duration, NaiveTime, TimeZone, Timelike, Utc};
use chrono_tz::Tz;

/// Local hour at which Sleep Hours begin.
pub const QUIET_START_HOUR: u32 = 23;
/// Local hour at which Sleep Hours end.
pub const QUIET_END_HOUR: u32 = 7;
/// Local hour at which the Evening Digest is delivered.
pub const EVENING_DIGEST_HOUR: u32 = 20;
/// Pre-prayer heads-up lead time (Doc 04 §8).
pub const PRE_PRAYER_LEAD_MINUTES: u32 = 12;

/// Errors raised while resolving local wall-clock times.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum TimeWindowError {
    /// The stored timezone is not in the IANA database.
    #[error("unknown timezone: {0}")]
    UnknownTimeZone(String),
    /// A local wall-clock time does not exist (DST gap).
    #[error("unresolvable local time in {0}")]
    UnresolvableLocalTime(String),
}

fn zone(timezone: &str) -> Result<Tz, TimeWindowError> {
    Tz::from_str(timezone).map_err(|_| TimeWindowError::UnknownTimeZone(timezone.to_owned()))
}

/// The user's current local wall-clock time.
pub fn local_now(
    now: DateTime<Utc>,
    timezone: &str,
) -> Result<chrono::NaiveDateTime, TimeWindowError> {
    Ok(now.with_timezone(&zone(timezone)?).naive_local())
}

/// Whether a local wall-clock time falls inside Sleep Hours.
#[must_use]
pub fn is_quiet(local: NaiveTime) -> bool {
    let hour = local.hour();
    !(QUIET_END_HOUR..QUIET_START_HOUR).contains(&hour)
}

/// The next local `QUIET_END_HOUR` instant, as UTC.
pub fn next_quiet_end(
    now: DateTime<Utc>,
    timezone: &str,
) -> Result<DateTime<Utc>, TimeWindowError> {
    let tz = zone(timezone)?;
    let local = now.with_timezone(&tz);
    let date = if local.hour() < QUIET_END_HOUR {
        local.date_naive()
    } else {
        local.date_naive() + Duration::days(1)
    };
    resolve_local(tz, date.and_hms_opt(QUIET_END_HOUR, 0, 0), timezone)
}

/// The next local `EVENING_DIGEST_HOUR` instant, as UTC.
pub fn next_evening_digest(
    now: DateTime<Utc>,
    timezone: &str,
) -> Result<DateTime<Utc>, TimeWindowError> {
    let tz = zone(timezone)?;
    let local = now.with_timezone(&tz);
    let date = if local.hour() < EVENING_DIGEST_HOUR {
        local.date_naive()
    } else {
        local.date_naive() + Duration::days(1)
    };
    resolve_local(tz, date.and_hms_opt(EVENING_DIGEST_HOUR, 0, 0), timezone)
}

fn resolve_local(
    tz: Tz,
    naive: Option<chrono::NaiveDateTime>,
    timezone: &str,
) -> Result<DateTime<Utc>, TimeWindowError> {
    let naive = naive.ok_or_else(|| TimeWindowError::UnresolvableLocalTime(timezone.to_owned()))?;
    tz.from_local_datetime(&naive)
        .earliest()
        .map(|local| local.with_timezone(&Utc))
        .ok_or_else(|| TimeWindowError::UnresolvableLocalTime(timezone.to_owned()))
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::{NaiveTime, TimeZone, Utc};

    use super::{is_quiet, local_now, next_evening_digest, next_quiet_end};

    fn at(hour: u32, minute: u32) -> NaiveTime {
        NaiveTime::from_hms_opt(hour, minute, 0).unwrap()
    }

    #[test]
    fn quiet_window_is_2300_to_0700() {
        assert!(is_quiet(at(23, 0)));
        assert!(!is_quiet(at(22, 59)));
        assert!(is_quiet(at(0, 30)));
        assert!(is_quiet(at(6, 59)));
        assert!(!is_quiet(at(7, 0)));
        assert!(!is_quiet(at(12, 0)));
    }

    #[test]
    fn quiet_end_rolls_over_midnight_in_user_timezone() {
        // 23:30 Cairo (UTC+2) -> 07:00 next local day.
        let now = Utc.with_ymd_and_hms(2026, 12, 14, 21, 30, 0).unwrap();
        let wake = next_quiet_end(now, "Africa/Cairo").unwrap();
        assert_eq!(
            wake,
            Utc.with_ymd_and_hms(2026, 12, 15, 5, 0, 0).unwrap(),
            "07:00 Cairo == 05:00 UTC"
        );
        // 03:00 Cairo -> same-day 07:00 Cairo.
        let now = Utc.with_ymd_and_hms(2026, 12, 14, 1, 0, 0).unwrap();
        let wake = next_quiet_end(now, "Africa/Cairo").unwrap();
        assert_eq!(wake, Utc.with_ymd_and_hms(2026, 12, 14, 5, 0, 0).unwrap());
    }

    #[test]
    fn evening_digest_is_the_next_2000_local() {
        let now = Utc.with_ymd_and_hms(2026, 12, 14, 10, 0, 0).unwrap(); // 12:00 Cairo
        let digest = next_evening_digest(now, "Africa/Cairo").unwrap();
        assert_eq!(
            digest,
            Utc.with_ymd_and_hms(2026, 12, 14, 18, 0, 0).unwrap()
        );
        let after = Utc.with_ymd_and_hms(2026, 12, 14, 19, 0, 0).unwrap(); // 21:00 Cairo
        let digest = next_evening_digest(after, "Africa/Cairo").unwrap();
        assert_eq!(
            digest,
            Utc.with_ymd_and_hms(2026, 12, 15, 18, 0, 0).unwrap()
        );
    }

    #[test]
    fn unknown_timezone_is_a_typed_error() {
        let now = Utc.with_ymd_and_hms(2026, 12, 14, 10, 0, 0).unwrap();
        assert!(local_now(now, "Mars/Olympus").is_err());
        assert!(next_quiet_end(now, "Mars/Olympus").is_err());
        assert!(next_evening_digest(now, "Mars/Olympus").is_err());
    }
}
