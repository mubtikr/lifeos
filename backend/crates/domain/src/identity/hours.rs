//! Exact weekly-hour arithmetic (Doc 06 §2.3: no floats for exact quantities;
//! the `Money` precedent in `domain/finance/money.rs`).

use std::fmt;
use std::str::FromStr;

use rust_decimal::Decimal;

/// Hours available in one week (7 × 24) — the denominator of the
/// discretionary-budget formula (Doc 02 §1.2 Over-Constraint Protection).
pub const HOURS_PER_WEEK: Decimal = Decimal::from_parts(168, 0, 0, false, 0);

/// A non-negative number of weekly hours, held as [`Decimal`].
///
/// The type is intentionally unbounded above: the Over-Constraint rule must be
/// able to represent a *requested* total larger than a week so the exact
/// deficit can be reported (AC1).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct WeeklyHours(Decimal);

impl WeeklyHours {
    /// Validation failures for [`WeeklyHours`].
    pub fn new(value: Decimal) -> Result<Self, WeeklyHoursError> {
        if value.is_sign_negative() {
            return Err(WeeklyHoursError::Negative(value));
        }
        Ok(Self(value))
    }

    /// The zero budget.
    #[must_use]
    pub const fn zero() -> Self {
        Self(Decimal::ZERO)
    }

    /// The raw decimal value.
    #[must_use]
    pub const fn as_decimal(self) -> Decimal {
        self.0
    }

    /// Checked addition; overflow is a typed error, never a panic.
    pub fn checked_add(self, other: Self) -> Result<Self, WeeklyHoursError> {
        let sum = self
            .0
            .checked_add(other.0)
            .ok_or(WeeklyHoursError::Overflow)?;
        Self::new(sum)
    }

    /// Checked subtraction; a negative result is a typed error.
    pub fn checked_sub(self, other: Self) -> Result<Self, WeeklyHoursError> {
        let difference = self
            .0
            .checked_sub(other.0)
            .ok_or(WeeklyHoursError::Overflow)?;
        Self::new(difference)
    }
}

impl fmt::Display for WeeklyHours {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}", self.0)
    }
}

impl FromStr for WeeklyHours {
    type Err = WeeklyHoursError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        let trimmed = value.trim();
        let parsed = Decimal::from_str(trimmed)
            .or_else(|_| Decimal::from_scientific(trimmed))
            .map_err(|_| WeeklyHoursError::Invalid(trimmed.to_owned()))?;
        Self::new(parsed)
    }
}

/// Typed failures of weekly-hour arithmetic.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum WeeklyHoursError {
    /// Negative durations are never valid budgets.
    #[error("weekly hours cannot be negative: {0}")]
    Negative(Decimal),
    /// A decimal literal could not be parsed.
    #[error("invalid weekly hours: {0}")]
    Invalid(String),
    /// Arithmetic overflowed the Decimal range.
    #[error("weekly hours arithmetic overflowed")]
    Overflow,
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn hours(value: &str) -> WeeklyHours {
        value
            .parse()
            .expect("test literals are valid non-negative decimals")
    }

    #[test]
    fn rejects_negative_and_malformed_values() {
        assert!(WeeklyHours::new(Decimal::new(-1, 0)).is_err());
        assert!("abc".parse::<WeeklyHours>().is_err());
        assert!("-4".parse::<WeeklyHours>().is_err());
    }

    #[test]
    fn adds_and_subtracts_exactly() {
        let total = hours("42.5").checked_add(hours("6.25"));
        assert_eq!(total, Ok(hours("48.75")));
        let difference = hours("42.5").checked_sub(hours("36.0"));
        assert_eq!(difference, Ok(hours("6.5")));
        assert!(hours("1").checked_sub(hours("2")).is_err());
    }

    #[test]
    fn week_constant_is_one_hundred_sixty_eight() {
        assert_eq!(HOURS_PER_WEEK, Decimal::from(168));
    }

    #[test]
    fn scientific_notation_is_accepted() {
        assert_eq!(hours("1e1"), hours("10"));
    }
}
