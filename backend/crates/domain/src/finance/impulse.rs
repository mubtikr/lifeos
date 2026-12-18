//! Doc 03 §4.4-9 impulse guard: a discretionary Lifestyle/Want purchase made
//! outside typical operating hours is flagged for retrospective weekly review.

use chrono::{DateTime, Timelike, Utc};
use chrono_tz::Africa::Cairo;

use super::intent::IntentBucket;
use super::ledger::Direction;

/// Typical operating hours end at 23:00 Africa/Cairo local time.
pub const LATE_NIGHT_START_HOUR: u32 = 23;
/// Typical operating hours resume at 05:00 Africa/Cairo local time.
pub const LATE_NIGHT_END_HOUR: u32 = 5;

/// True when the purchase matches the impulse-guard policy: a debit in the
/// discretionary `lifestyle_want` bucket between 23:00 and 05:00 Cairo time.
#[must_use]
pub fn is_impulse(
    bucket: Option<IntentBucket>,
    direction: Direction,
    occurred_at: DateTime<Utc>,
) -> bool {
    if bucket != Some(IntentBucket::LifestyleWant) || direction != Direction::Debit {
        return false;
    }
    let hour = occurred_at.with_timezone(&Cairo).hour();
    !(LATE_NIGHT_END_HOUR..LATE_NIGHT_START_HOUR).contains(&hour)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;

    fn utc(hour: u32, minute: u32) -> DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 12, hour, minute, 0).unwrap()
    }

    #[test]
    fn flags_late_night_discretionary_debits_in_cairo_time() {
        // 21:30 UTC == 23:30 Cairo (UTC+2 in December).
        assert!(is_impulse(
            Some(IntentBucket::LifestyleWant),
            Direction::Debit,
            utc(21, 30)
        ));
        // 02:30 UTC == 04:30 Cairo.
        assert!(is_impulse(
            Some(IntentBucket::LifestyleWant),
            Direction::Debit,
            utc(2, 30)
        ));
    }

    #[test]
    fn ignores_daytime_essential_credits_and_unclassified_rows() {
        assert!(!is_impulse(
            Some(IntentBucket::LifestyleWant),
            Direction::Debit,
            utc(12, 0)
        ));
        assert!(!is_impulse(
            Some(IntentBucket::EssentialNeed),
            Direction::Debit,
            utc(21, 30)
        ));
        assert!(!is_impulse(
            Some(IntentBucket::LifestyleWant),
            Direction::Credit,
            utc(21, 30)
        ));
        assert!(!is_impulse(None, Direction::Debit, utc(21, 30)));
    }
}
