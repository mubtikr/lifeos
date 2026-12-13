//! Exact decimal money value objects (Doc 03 §4.3 "Exact Decimal Precision Rule").
//!
//! Every operation is checked: overflow, currency mixing and invalid codes are
//! typed errors, never panics (Doc 06 §2.3).

use std::fmt;
use std::str::FromStr;

use rust_decimal::Decimal;

/// The four supported base denominations (Doc 03 §4.3).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Currency {
    /// Egyptian pound.
    Egp,
    /// United States dollar.
    Usd,
    /// Euro.
    Eur,
    /// Saudi riyal.
    Sar,
}

impl Currency {
    /// ISO-4217 `CHAR(3)` wire form stored in PostgreSQL.
    #[must_use]
    pub const fn as_char3(self) -> &'static str {
        match self {
            Self::Egp => "EGP",
            Self::Usd => "USD",
            Self::Eur => "EUR",
            Self::Sar => "SAR",
        }
    }

    /// Parses an ISO-4217 code (case-insensitive).
    pub fn parse_char3(value: &str) -> Result<Self, MoneyError> {
        match value.trim().to_ascii_uppercase().as_str() {
            "EGP" => Ok(Self::Egp),
            "USD" => Ok(Self::Usd),
            "EUR" => Ok(Self::Eur),
            "SAR" => Ok(Self::Sar),
            other => Err(MoneyError::UnsupportedCurrency(other.to_owned())),
        }
    }

    /// The default denomination for Egyptian quick-add capture (Doc 03 §4.2-8).
    #[must_use]
    pub const fn default_egp() -> Self {
        Self::Egp
    }
}

impl fmt::Display for Currency {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_char3())
    }
}

/// Typed money failures; every caller maps them to a domain error (no panics).
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum MoneyError {
    /// Two different currencies were added/compared without an explicit rate.
    #[error("cannot combine {left} with {right} without an exchange rate")]
    CurrencyMismatch {
        /// Left operand currency code.
        left: &'static str,
        /// Right operand currency code.
        right: &'static str,
    },
    /// A code outside EGP/USD/EUR/SAR.
    #[error("unsupported currency code: {0}")]
    UnsupportedCurrency(String),
    /// Decimal overflow on arithmetic.
    #[error("decimal overflow")]
    Overflow,
    /// Amount was not a valid decimal literal.
    #[error("invalid decimal amount: {0}")]
    InvalidAmount(String),
    /// Negative amounts are never accepted from external captures.
    #[error("amount must be non-negative")]
    NegativeAmount,
    /// A zero rate cannot convert money.
    #[error("exchange rate must be positive")]
    NonPositiveRate,
}

/// An exact amount in one currency. Always `rust_decimal::Decimal`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Money {
    /// Exact decimal amount.
    pub amount: Decimal,
    /// Denomination of `amount`.
    pub currency: Currency,
}

impl Money {
    /// Builds an amount; callers validate sign semantics themselves.
    #[must_use]
    pub const fn new(amount: Decimal, currency: Currency) -> Self {
        Self { amount, currency }
    }

    /// Parses `"1,240.75"` / `"450.00"` without ever touching a float.
    pub fn parse(amount: &str, currency: Currency) -> Result<Self, MoneyError> {
        let canonical = amount.trim().replace(',', "");
        let value = Decimal::from_str(&canonical)
            .map_err(|_| MoneyError::InvalidAmount(amount.trim().to_owned()))?;
        Ok(Self::new(value, currency))
    }

    /// Checked addition within one currency.
    pub fn checked_add(self, other: Self) -> Result<Self, MoneyError> {
        self.ensure_same(other)?;
        self.amount
            .checked_add(other.amount)
            .map(|amount| Self::new(amount, self.currency))
            .ok_or(MoneyError::Overflow)
    }

    /// Converts into EGP at an explicit rate (EGP per unit), exactly.
    ///
    /// Live FX feeds live in the integrations SDK (Doc 03 External
    /// Integrations), not in this pure domain call.
    pub fn to_egp(self, egp_per_unit: Decimal) -> Result<Self, MoneyError> {
        if egp_per_unit <= Decimal::ZERO {
            return Err(MoneyError::NonPositiveRate);
        }
        self.amount
            .checked_mul(egp_per_unit)
            .map(|amount| Self::new(amount, Currency::Egp))
            .ok_or(MoneyError::Overflow)
    }

    /// True when the exact amount is zero.
    #[must_use]
    pub fn is_zero(self) -> bool {
        self.amount.is_zero()
    }

    fn ensure_same(self, other: Self) -> Result<(), MoneyError> {
        if self.currency == other.currency {
            Ok(())
        } else {
            Err(MoneyError::CurrencyMismatch {
                left: self.currency.as_char3(),
                right: other.currency.as_char3(),
            })
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use rust_decimal::Decimal;

    use super::*;

    fn decimal(value: &str) -> Decimal {
        Decimal::from_str(value).unwrap()
    }

    #[test]
    fn parses_grouped_amounts_exactly() {
        let money = Money::parse("1,240.75", Currency::Egp).unwrap();
        assert_eq!(money.amount, decimal("1240.75"));
        assert_eq!(money.currency, Currency::Egp);
    }

    #[test]
    fn arithmetic_is_exact_not_float() {
        // 0.1 + 0.2 must be exactly 0.3 (a float would be 0.30000000000000004).
        let sum = Money::new(decimal("0.10"), Currency::Egp)
            .checked_add(Money::new(decimal("0.20"), Currency::Egp))
            .unwrap();
        assert_eq!(sum.amount, decimal("0.30"));
    }

    #[test]
    fn rejects_mixed_currencies_and_non_positive_rates() {
        let egp = Money::new(decimal("10.00"), Currency::Egp);
        let usd = Money::new(decimal("10.00"), Currency::Usd);
        assert!(matches!(
            egp.checked_add(usd),
            Err(MoneyError::CurrencyMismatch { .. })
        ));
        assert!(matches!(
            usd.to_egp(Decimal::ZERO),
            Err(MoneyError::NonPositiveRate)
        ));
    }

    #[test]
    fn converts_to_egp_exactly() {
        let converted = Money::new(decimal("10.00"), Currency::Usd)
            .to_egp(decimal("48.55"))
            .unwrap();
        assert_eq!(converted.amount, decimal("485.50"));
        assert_eq!(converted.currency, Currency::Egp);
    }

    #[test]
    fn rejects_unsupported_codes_and_bad_amounts() {
        assert!(matches!(
            Currency::parse_char3("GBP"),
            Err(MoneyError::UnsupportedCurrency(_))
        ));
        assert!(matches!(
            Money::parse("twelve", Currency::Egp),
            Err(MoneyError::InvalidAmount(_))
        ));
    }
}
