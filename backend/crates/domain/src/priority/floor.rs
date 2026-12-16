//! Floor Guard pillars, their four-state status and the exponential
//! `DeficitPenalty` scale (Doc 04 §4.2-2; Doc 08 §TASK-403).

use std::fmt;
use std::str::FromStr;

use rust_decimal::Decimal;

use crate::identity::PillarKey;

/// The four non-negotiable Floor Guard pillars (Doc 08 §TASK-403):
/// `deen`, `health_energy`, `family_relations` and `career_income` — Doc 02
/// §1.2's display names of the `Deen`, `Health`, `Family` and `Career`
/// pillars (`identity/pillar.rs`).
pub const CORE_FLOOR_GUARD_PILLARS: [PillarKey; 4] = [
    PillarKey::Deen,
    PillarKey::Health,
    PillarKey::Family,
    PillarKey::Career,
];

/// DeficitPenalty while a core pillar is amber (Doc 04 §4.2-2).
pub const DEFICIT_PENALTY_AMBER: Decimal = Decimal::from_parts(5, 0, 0, false, 1);
/// DeficitPenalty while a core pillar is threatened (Doc 04 §4.2-2).
pub const DEFICIT_PENALTY_THREATENED: Decimal = Decimal::from_parts(15, 0, 0, false, 1);
/// DeficitPenalty once a core pillar is breached (Doc 04 §4.2-2).
pub const DEFICIT_PENALTY_BREACHED: Decimal = Decimal::from_parts(3, 0, 0, false, 0);

/// Four-state pillar floor status (Doc 08 §TASK-403 scale:
/// `0.0 green → 0.5 amber → 1.5 threatened → 3.0 breached`).
///
/// The stored form is `life_pillars.current_floor_status`
/// (`Option<String>` free text, reserved for the Priority Engine by TASK-403).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PillarFloorStatus {
    /// Above the weekly floor — no penalty.
    Green,
    /// Dipped below the floor — light penalty.
    Amber,
    /// Sustained deficit — strong penalty.
    Threatened,
    /// Floor breached — the exponential scale's critical tier.
    Breached,
}

impl PillarFloorStatus {
    /// Every status in severity order.
    pub const ALL: [Self; 4] = [Self::Green, Self::Amber, Self::Threatened, Self::Breached];

    /// Stable wire / database label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Green => "green",
            Self::Amber => "amber",
            Self::Threatened => "threatened",
            Self::Breached => "breached",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|status| status.as_str() == raw.trim())
    }
}

impl fmt::Display for PillarFloorStatus {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_str())
    }
}

impl FromStr for PillarFloorStatus {
    type Err = PillarFloorStatusError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Self::parse(value).ok_or_else(|| PillarFloorStatusError(value.trim().to_owned()))
    }
}

/// A value outside the four floor statuses.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("unknown pillar floor status: {0}")]
pub struct PillarFloorStatusError(pub String);

/// Interprets the stored `life_pillars.current_floor_status` value.
///
/// Missing or unrecognized values fall back to [`PillarFloorStatus::Green`]:
/// nothing writes the free-text column yet, so an unknown status must not
/// penalize the ranking (decision D3, TASK-403 plan).
#[must_use]
pub fn floor_status_from_stored(raw: Option<&str>) -> PillarFloorStatus {
    raw.and_then(PillarFloorStatus::parse)
        .unwrap_or(PillarFloorStatus::Green)
}

/// Exponential `DeficitPenalty(pillar)` (Doc 04 §4.2-2; Doc 08 §TASK-403).
///
/// Only the four core Floor Guard pillars carry a penalty; every other pillar
/// returns `0.0` so discretionary energy flows to the Active Season.
#[must_use]
pub fn deficit_penalty(pillar: PillarKey, status: PillarFloorStatus) -> Decimal {
    if !CORE_FLOOR_GUARD_PILLARS.contains(&pillar) {
        return Decimal::ZERO;
    }
    match status {
        PillarFloorStatus::Green => Decimal::ZERO,
        PillarFloorStatus::Amber => DEFICIT_PENALTY_AMBER,
        PillarFloorStatus::Threatened => DEFICIT_PENALTY_THREATENED,
        PillarFloorStatus::Breached => DEFICIT_PENALTY_BREACHED,
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn all_four_statuses_roundtrip_through_their_wire_form() {
        for status in PillarFloorStatus::ALL {
            assert_eq!(PillarFloorStatus::parse(status.as_str()), Some(status));
            assert_eq!(status.to_string(), status.as_str());
            assert_eq!(
                status.as_str().parse::<PillarFloorStatus>().unwrap(),
                status
            );
        }
    }

    #[test]
    fn unknown_status_is_a_typed_error() {
        assert!(PillarFloorStatus::parse("red").is_none());
        assert!("red".parse::<PillarFloorStatus>().is_err());
    }

    #[test]
    fn missing_or_unknown_stored_status_parses_to_green() {
        assert_eq!(floor_status_from_stored(None), PillarFloorStatus::Green);
        assert_eq!(floor_status_from_stored(Some("")), PillarFloorStatus::Green);
        assert_eq!(
            floor_status_from_stored(Some("weird")),
            PillarFloorStatus::Green
        );
        assert_eq!(
            floor_status_from_stored(Some(" breached ")),
            PillarFloorStatus::Breached
        );
    }

    #[test]
    fn deficit_penalty_matches_the_exponential_scale() {
        let expected = [
            (PillarFloorStatus::Green, Decimal::ZERO),
            (PillarFloorStatus::Amber, Decimal::new(5, 1)),
            (PillarFloorStatus::Threatened, Decimal::new(15, 1)),
            (PillarFloorStatus::Breached, Decimal::new(3, 0)),
        ];
        for pillar in CORE_FLOOR_GUARD_PILLARS {
            for (status, penalty) in expected {
                assert_eq!(deficit_penalty(pillar, status), penalty);
            }
        }
    }

    #[test]
    fn non_core_pillars_are_never_penalized() {
        for pillar in [PillarKey::Business, PillarKey::Finance, PillarKey::Growth] {
            for status in PillarFloorStatus::ALL {
                assert_eq!(deficit_penalty(pillar, status), Decimal::ZERO);
            }
        }
    }
}
