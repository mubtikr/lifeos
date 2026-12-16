//! 5-Day Pre-Renewal Unused Subscription Audit rule (Doc 03 §5.2-15, AC 2).

use chrono::{Days, NaiveDate};
use rust_decimal::Decimal;

/// Days before renewal that open the audit window (Doc 03 §5.2-15 "Five days
/// before renewal").
pub const RENEWAL_WINDOW_DAYS: u64 = 5;

/// Usage below this many minutes over 30 days counts as near-zero (Doc 03
/// §5.2-15 "near-zero usage over the past 30 days"; AC 2 covers 0 minutes).
pub const NEAR_ZERO_USAGE_MINUTES: i64 = 30;

/// True when `next_renewal_date` falls inside `[today, today + 5 days]` and
/// `usage_minutes_30d` is below the near-zero threshold.
#[must_use]
pub fn is_unused_warning_due(
    today: NaiveDate,
    next_renewal_date: Option<NaiveDate>,
    usage_minutes_30d: Option<Decimal>,
) -> bool {
    let Some(renewal) = next_renewal_date else {
        return false;
    };
    let Some(deadline) = today.checked_add_days(Days::new(RENEWAL_WINDOW_DAYS)) else {
        return false;
    };
    if renewal < today || renewal > deadline {
        return false;
    }
    let usage = usage_minutes_30d.unwrap_or(Decimal::ZERO);
    usage < Decimal::from(NEAR_ZERO_USAGE_MINUTES)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use super::*;

    fn day(year: i32, month: u32, day_value: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day_value).unwrap()
    }

    #[test]
    fn audit_rule_flags_renewal_in_5_days_with_zero_usage() {
        let today = day(2026, 12, 16);
        assert!(is_unused_warning_due(
            today,
            Some(day(2026, 12, 21)),
            Some(Decimal::ZERO)
        ));
        assert!(is_unused_warning_due(today, Some(day(2026, 12, 16)), None));
    }

    #[test]
    fn audit_rule_silent_when_usage_healthy_or_renewal_far() {
        let today = day(2026, 12, 16);
        assert!(!is_unused_warning_due(
            today,
            Some(day(2026, 12, 21)),
            Some(Decimal::from_str("240.0").unwrap())
        ));
        assert!(!is_unused_warning_due(
            today,
            Some(day(2026, 12, 22)),
            Some(Decimal::ZERO)
        ));
        assert!(!is_unused_warning_due(
            today,
            Some(day(2026, 12, 15)),
            Some(Decimal::ZERO)
        ));
        assert!(!is_unused_warning_due(today, None, Some(Decimal::ZERO)));
    }
}
