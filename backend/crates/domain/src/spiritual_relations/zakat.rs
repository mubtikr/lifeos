//! Zakat Lunar Hawl Calculator (Doc 03 §4.3-10, Doc 06 §2.3-4, TASK-401).
//!
//! Pure exact-decimal maths: `rust_decimal::Decimal` only — floating point is
//! forbidden across financial subsystems (Doc 03 line 197, Doc 06 §2.3-4).
//! Zakatable net assets are liquid cash (`accounts.balance` sums) plus the
//! mark-to-market median of `liquid_cash` / `semi_liquid` assets (Doc 03
//! §4.5-12 liquidity tiers).
//!
//! The Hawl completes after a lunar year from the anchor date. A lunar year
//! is approximated as the conservative 354 days so completion is the earliest
//! possible date; the nisab threshold is supplied by the caller — no gold or
//! silver price is invented here (Doc 07 §5.6 zero-slop law).

use chrono::{Duration, NaiveDate};
use rust_decimal::Decimal;

/// Conservative length of one lunar (Hawl) year in days.
pub const LUNAR_YEAR_DAYS: i64 = 354;

/// `assets.liquidity_tier` values treated as zakatable (Doc 03 §4.5-12).
pub const ZAKATABLE_LIQUIDITY_TIERS: [&str; 2] = ["liquid_cash", "semi_liquid"];

/// The fixed 2.5% Zakat rate as an exact decimal (`25 / 1000 = 0.025`).
#[must_use]
pub fn zakat_rate() -> Decimal {
    Decimal::new(25, 3)
}

/// Exact zakatable asset breakdown read from Module 4 Finance.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct ZakatableAssets {
    /// Sum of liquid account balances (`accounts.balance`).
    pub liquid_cash: Decimal,
    /// Sum of `market_value_median` for `liquid_cash` / `semi_liquid` assets.
    pub semi_liquid: Decimal,
}

impl ZakatableAssets {
    /// Creates an asset breakdown.
    #[must_use]
    pub const fn new(liquid_cash: Decimal, semi_liquid: Decimal) -> Self {
        Self {
            liquid_cash,
            semi_liquid,
        }
    }

    /// Net zakatable total (exact decimal addition).
    #[must_use]
    pub fn net_total(&self) -> Decimal {
        self.liquid_cash + self.semi_liquid
    }
}

/// Progress of the lunar year since the anchor date.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct HawlState {
    /// The date the lunar year completes (`anchor + 354 days`).
    pub completion_date: NaiveDate,
    /// True when `today >= completion_date`.
    pub complete: bool,
    /// Days remaining until completion (`0` once complete).
    pub days_remaining: i64,
}

/// Computes the date the lunar year completes for `anchor`.
#[must_use]
pub fn hawl_completion_date(anchor: NaiveDate) -> NaiveDate {
    anchor + Duration::days(LUNAR_YEAR_DAYS)
}

/// Evaluates how far `today` is through the Hawl from `anchor`.
#[must_use]
pub fn hawl_state(anchor: NaiveDate, today: NaiveDate) -> HawlState {
    let completion_date = hawl_completion_date(anchor);
    let days_remaining = (completion_date - today).num_days().max(0);
    let complete = today >= completion_date;
    HawlState {
        completion_date,
        complete,
        days_remaining,
    }
}

/// Exact Zakat due: `net * 0.025` rounded to 4 decimals (`NUMERIC(18,4)`),
/// only when the Hawl is complete and net assets meet the nisab threshold.
#[must_use]
pub fn zakat_due(net_total: Decimal, nisab: Decimal, hawl_complete: bool) -> Option<Decimal> {
    if !hawl_complete || nisab <= Decimal::ZERO || net_total < nisab {
        return None;
    }
    Some((net_total * zakat_rate()).round_dp(4))
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::NaiveDate;
    use rust_decimal::Decimal;
    use std::str::FromStr;

    use super::{
        hawl_completion_date, hawl_state, zakat_due, zakat_rate, ZakatableAssets, LUNAR_YEAR_DAYS,
        ZAKATABLE_LIQUIDITY_TIERS,
    };

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).unwrap()
    }

    fn dec(raw: &str) -> Decimal {
        Decimal::from_str(raw).unwrap()
    }

    #[test]
    fn zakat_net_sums_liquid_cash_and_semi_liquid_median_values_exactly() {
        let assets = ZakatableAssets::new(dec("350000.0000"), dec("120000.5000"));
        assert_eq!(assets.net_total(), dec("470000.5000"));
        assert_eq!(ZAKATABLE_LIQUIDITY_TIERS, ["liquid_cash", "semi_liquid"]);
        assert_eq!(zakat_rate(), dec("0.025"));
    }

    #[test]
    fn hawl_completes_354_days_after_anchor_and_counts_days_remaining() {
        let anchor = date(2026, 1, 1);
        assert_eq!(LUNAR_YEAR_DAYS, 354);
        assert_eq!(hawl_completion_date(anchor), date(2026, 12, 21));
        let mid = hawl_state(anchor, date(2026, 6, 1));
        assert!(!mid.complete);
        assert!(mid.days_remaining > 0);
        let done = hawl_state(anchor, date(2026, 12, 21));
        assert!(done.complete);
        assert_eq!(done.days_remaining, 0);
        let after = hawl_state(anchor, date(2027, 1, 5));
        assert!(after.complete);
        assert_eq!(after.days_remaining, 0);
    }

    #[test]
    fn zakat_due_is_exact_2_5_percent_when_hawl_elapsed_and_net_meets_nisab() {
        let net = dec("350000.0000") + dec("120000.5000");
        let nisab = dec("100000.0000");
        assert_eq!(zakat_due(net, nisab, true), Some(dec("11750.0125")));
        // Before the hawl completes nothing is due.
        assert_eq!(zakat_due(net, nisab, false), None);
        // Below nisab nothing is due.
        assert_eq!(zakat_due(dec("50000.0000"), nisab, true), None);
        // A non-positive nisab is invalid input, never a zero-liability signal.
        assert_eq!(zakat_due(net, Decimal::ZERO, true), None);
    }

    #[test]
    fn zakat_math_has_no_float_drift_on_four_decimal_amounts() {
        let net = dec("1234.5678");
        assert_eq!(
            zakat_due(net, dec("1.0000"), true),
            Some(dec("30.864195").round_dp(4))
        );
    }
}
