//! Direction and ledger-sign rules for `transactions.direction`
//! (`debit | credit | transfer`, Doc 07 §2).

use rust_decimal::Decimal;

/// Ledger direction of one captured movement.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Direction {
    /// Money leaves the account (`debit`).
    Debit,
    /// Money enters the account (`credit`).
    Credit,
}

impl Direction {
    /// Wire form stored in `transactions.direction`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Debit => "debit",
            Self::Credit => "credit",
        }
    }

    /// Parses the stored wire form.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "debit" => Some(Self::Debit),
            "credit" => Some(Self::Credit),
            _ => None,
        }
    }

    /// The opposite direction, used to find a transfer counterpart.
    #[must_use]
    pub const fn opposite(self) -> Self {
        match self {
            Self::Debit => Self::Credit,
            Self::Credit => Self::Debit,
        }
    }

    /// Signed balance delta for this direction.
    #[must_use]
    pub fn signed_delta(self, amount: Decimal) -> Decimal {
        match self {
            Self::Debit => -amount,
            Self::Credit => amount,
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use std::str::FromStr;

    use super::*;

    #[test]
    fn wire_roundtrip() {
        assert_eq!(
            Direction::parse(Direction::Debit.as_str()),
            Some(Direction::Debit)
        );
        assert_eq!(
            Direction::parse(Direction::Credit.as_str()),
            Some(Direction::Credit)
        );
        assert_eq!(Direction::parse("transfer"), None);
    }

    #[test]
    fn signed_delta_flips_for_debits() {
        let amount = Decimal::from_str("450.00").unwrap();
        assert_eq!(
            Direction::Debit.signed_delta(amount),
            Decimal::from_str("-450.00").unwrap()
        );
        assert_eq!(
            Direction::Credit.signed_delta(amount),
            Decimal::from_str("450.00").unwrap()
        );
    }
}
