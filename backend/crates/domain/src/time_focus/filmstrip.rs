//! Life filmstrip windows (Doc 02 §2.2): the weekly strip returns 7 ordered
//! day slots, the monthly retrospective the calendar month's slots. Slots
//! without an anchor stay explicit so the strip never closes its gaps.

use chrono::{Datelike, NaiveDate};

/// The supported `GET /api/v1/memory-anchors?range=` windows.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilmstripRange {
    /// Seven ordered day slots ending on the requested day (task AC1).
    Week,
    /// The calendar month's day slots up to the requested day.
    Month,
}

impl FilmstripRange {
    /// Stable wire value.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Week => "week",
            Self::Month => "month",
        }
    }

    /// Parses `week` or `month`.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "week" => Some(Self::Week),
            "month" => Some(Self::Month),
            _ => None,
        }
    }
}

/// The ordered slot dates for `range`, ending on `ending_on` (inclusive,
/// oldest first).
#[must_use]
pub fn window(range: FilmstripRange, ending_on: NaiveDate) -> Vec<NaiveDate> {
    match range {
        FilmstripRange::Week => (0..7)
            .rev()
            .map(|days_back| ending_on - chrono::Days::new(days_back))
            .collect(),
        FilmstripRange::Month => {
            let first = NaiveDate::from_ymd_opt(ending_on.year(), ending_on.month(), 1)
                .unwrap_or(ending_on);
            let mut dates = Vec::new();
            let mut cursor = first;
            while cursor <= ending_on {
                dates.push(cursor);
                match cursor.succ_opt() {
                    Some(next) => cursor = next,
                    None => break,
                }
            }
            dates
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).expect("valid date")
    }

    #[test]
    fn ranges_parse_and_reject_unknown_values() {
        assert_eq!(FilmstripRange::parse("week"), Some(FilmstripRange::Week));
        assert_eq!(FilmstripRange::parse("month"), Some(FilmstripRange::Month));
        assert_eq!(FilmstripRange::parse("year"), None);
        assert_eq!(FilmstripRange::Week.as_str(), "week");
        assert_eq!(FilmstripRange::Month.as_str(), "month");
    }

    #[test]
    fn the_week_window_is_seven_slots_ending_today_oldest_first() {
        let slots = window(FilmstripRange::Week, date(2026, 12, 14));
        assert_eq!(slots.len(), 7, "AC1: the weekly filmstrip returns 7 slots");
        assert_eq!(slots.first(), Some(&date(2026, 12, 8)));
        assert_eq!(slots.last(), Some(&date(2026, 12, 14)));
        let mut ordered = slots.clone();
        ordered.sort_unstable();
        assert_eq!(slots, ordered, "slots must be ordered oldest to newest");
        assert!(
            slots.windows(2).all(|pair| pair[0] < pair[1]),
            "slots must be strictly consecutive days"
        );
    }

    #[test]
    fn the_week_window_crosses_a_month_boundary() {
        let slots = window(FilmstripRange::Week, date(2027, 1, 3));
        assert_eq!(slots.first(), Some(&date(2026, 12, 28)));
        assert_eq!(slots.last(), Some(&date(2027, 1, 3)));
    }

    #[test]
    fn the_month_window_starts_on_the_first_and_ends_today() {
        let slots = window(FilmstripRange::Month, date(2026, 12, 14));
        assert_eq!(slots.len(), 14);
        assert_eq!(slots.first(), Some(&date(2026, 12, 1)));
        assert_eq!(slots.last(), Some(&date(2026, 12, 14)));
    }

    #[test]
    fn the_month_window_includes_a_leap_day() {
        let slots = window(FilmstripRange::Month, date(2028, 2, 29));
        assert_eq!(slots.len(), 29);
        assert!(slots.contains(&date(2028, 2, 29)));
    }
}
