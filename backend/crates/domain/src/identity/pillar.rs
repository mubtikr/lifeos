//! The seven life pillars (Doc 02 §1.2 Stage 1).
//!
//! `pillar_key` is the stable wire/DB form stored in `life_pillars.pillar_key`
//! (Doc 07 §2 Module 1).

use std::fmt;
use std::str::FromStr;

/// One of the seven LifeOS pillars (Doc 02 §1.2: Deen, Business & Mission,
/// Career & Income, Health & Energy, Finance, Family & Silat al-Rahim,
/// Knowledge & Growth).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PillarKey {
    /// Deen — the spiritual anchor.
    Deen,
    /// Business & Mission.
    Business,
    /// Career & Income.
    Career,
    /// Health & Energy.
    Health,
    /// Finance.
    Finance,
    /// Family & Silat al-Rahim.
    Family,
    /// Knowledge & Growth.
    Growth,
}

/// Every pillar in Doc 02's canonical order.
pub const ALL_PILLARS: [PillarKey; 7] = [
    PillarKey::Deen,
    PillarKey::Business,
    PillarKey::Career,
    PillarKey::Health,
    PillarKey::Finance,
    PillarKey::Family,
    PillarKey::Growth,
];

impl PillarKey {
    /// The stable `pillar_key` string stored in PostgreSQL.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Deen => "deen",
            Self::Business => "business",
            Self::Career => "career",
            Self::Health => "health",
            Self::Finance => "finance",
            Self::Family => "family",
            Self::Growth => "growth",
        }
    }

    /// Parses a stored `pillar_key`.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        ALL_PILLARS
            .into_iter()
            .find(|pillar| pillar.as_str() == value.trim())
    }
}

impl fmt::Display for PillarKey {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_str())
    }
}

impl FromStr for PillarKey {
    type Err = PillarKeyError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Self::parse(value).ok_or_else(|| PillarKeyError(value.trim().to_owned()))
    }
}

/// A value outside the seven pillars.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("unknown pillar key: {0}")]
pub struct PillarKeyError(pub String);

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn all_pillars_roundtrip_through_their_wire_form() {
        for pillar in ALL_PILLARS {
            assert_eq!(PillarKey::parse(pillar.as_str()), Some(pillar));
            assert_eq!(pillar.to_string(), pillar.as_str());
        }
    }

    #[test]
    fn seven_distinct_pillar_keys() {
        let mut keys: Vec<&str> = ALL_PILLARS.iter().map(|p| p.as_str()).collect();
        keys.sort_unstable();
        keys.dedup();
        assert_eq!(keys.len(), 7);
    }

    #[test]
    fn unknown_key_is_a_typed_error() {
        assert!(PillarKey::parse("wellness").is_none());
        assert!("wellness".parse::<PillarKey>().is_err());
    }
}
