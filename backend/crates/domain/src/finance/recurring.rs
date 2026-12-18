//! Recurring income / bill scheduler math with the 72-hour pre-charge alert
//! window (task item 2, Doc 03 §4.2 Channel 3-9).

use chrono::{DateTime, Days, Duration, Months, NaiveDate, Utc};

/// Doc 03 §4.2-9: pre-charge validation alerts are dispatched 72h prior.
pub const ALERT_LEAD_HOURS: i64 = 72;

/// Schedule cadence stored in `finance_recurring_schedules.cadence`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Cadence {
    /// Every 7 days.
    Weekly,
    /// Same day-of-month each month (clamped by chrono).
    Monthly,
    /// User-driven; no automatic recurrence.
    Custom,
}

impl Cadence {
    /// Wire form stored in PostgreSQL.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Weekly => "weekly",
            Self::Monthly => "monthly",
            Self::Custom => "custom",
        }
    }

    /// Parses the stored wire form.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "weekly" => Some(Self::Weekly),
            "monthly" => Some(Self::Monthly),
            "custom" => Some(Self::Custom),
            _ => None,
        }
    }
}

/// First occurrence strictly after `after`, or `None` for custom schedules /
/// exhausted ranges.
#[must_use]
pub fn next_due(anchor: NaiveDate, cadence: Cadence, after: NaiveDate) -> Option<NaiveDate> {
    if cadence == Cadence::Custom {
        return None;
    }
    let mut due = anchor;
    for _ in 0..520 {
        if due > after {
            return Some(due);
        }
        due = match cadence {
            Cadence::Weekly => due.checked_add_days(Days::new(7))?,
            Cadence::Monthly => due.checked_add_months(Months::new(1))?,
            Cadence::Custom => return None,
        };
    }
    None
}

/// Advances one paid occurrence to the next due date (custom schedules keep
/// their current date because they are user-driven).
#[must_use]
pub fn advance_due(current: NaiveDate, cadence: Cadence) -> NaiveDate {
    next_due(current, cadence, current).unwrap_or(current)
}

/// The instant the 72h pre-charge alert window opens.
#[must_use]
pub fn alert_opens_at(next_due: NaiveDate, lead_hours: i16) -> Option<DateTime<Utc>> {
    let midnight = next_due.and_hms_opt(0, 0, 0)?.and_utc();
    Some(midnight - Duration::hours(i64::from(lead_hours)))
}

/// True when `now` falls inside the alert window for `next_due`.
#[must_use]
pub fn is_alert_due(next_due: NaiveDate, lead_hours: i16, now: DateTime<Utc>) -> bool {
    let Some(opens) = alert_opens_at(next_due, lead_hours) else {
        return false;
    };
    let Some(ends) = next_due.and_hms_opt(0, 0, 0).map(|date| date.and_utc()) else {
        return false;
    };
    now >= opens && now < ends
}

/// Whole hours from `now` until the next charge (negative when overdue).
#[must_use]
pub fn hours_until_due(next_due: NaiveDate, now: DateTime<Utc>) -> i64 {
    next_due
        .and_hms_opt(0, 0, 0)
        .map(|date| (date.and_utc() - now).num_hours())
        .unwrap_or_default()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::TimeZone;

    use super::*;

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).unwrap()
    }

    #[test]
    fn computes_weekly_and_monthly_occurrences() {
        assert_eq!(
            next_due(date(2026, 12, 1), Cadence::Weekly, date(2026, 12, 1)),
            Some(date(2026, 12, 8))
        );
        assert_eq!(
            next_due(date(2026, 12, 1), Cadence::Monthly, date(2026, 12, 15)),
            Some(date(2027, 1, 1))
        );
        assert_eq!(
            next_due(date(2026, 12, 1), Cadence::Custom, date(2026, 12, 15)),
            None
        );
    }

    #[test]
    fn advances_paid_occurrences_by_cadence() {
        assert_eq!(
            advance_due(date(2026, 12, 1), Cadence::Weekly),
            date(2026, 12, 8)
        );
        assert_eq!(
            advance_due(date(2026, 12, 1), Cadence::Monthly),
            date(2027, 1, 1)
        );
        assert_eq!(
            advance_due(date(2026, 12, 1), Cadence::Custom),
            date(2026, 12, 1)
        );
    }

    #[test]
    fn alert_window_opens_exactly_72_hours_before_the_due_date() {
        let due = date(2026, 12, 15);
        let opens = alert_opens_at(due, 72).unwrap();
        assert_eq!(opens, Utc.with_ymd_and_hms(2026, 12, 12, 0, 0, 0).unwrap());

        let before = Utc.with_ymd_and_hms(2026, 12, 11, 23, 59, 59).unwrap();
        let inside = Utc.with_ymd_and_hms(2026, 12, 13, 9, 0, 0).unwrap();
        let after_due = Utc.with_ymd_and_hms(2026, 12, 15, 0, 0, 0).unwrap();
        assert!(!is_alert_due(due, 72, before));
        assert!(is_alert_due(due, 72, inside));
        assert!(
            !is_alert_due(due, 72, after_due),
            "window closes at due date"
        );
    }

    #[test]
    fn hours_until_due_is_signed() {
        let due = date(2026, 12, 15);
        let now = Utc.with_ymd_and_hms(2026, 12, 14, 0, 0, 0).unwrap();
        assert_eq!(hours_until_due(due, now), 24);
        let late = Utc.with_ymd_and_hms(2026, 12, 16, 0, 0, 0).unwrap();
        assert_eq!(hours_until_due(due, late), -24);
    }
}
