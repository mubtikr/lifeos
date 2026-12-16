//! Biological realism: `FrictionCost(action, EnergyReadiness)` (Doc 04
//! §4.2-3; Doc 08 §TASK-403).
//!
//! High-cognitive tasks pay friction only while EnergyReadiness is below the
//! shared [`READINESS_SCALE_THRESHOLD`] (55): the engine reschedules heavy
//! creation to high-energy windows and fills low-energy slots with light work,
//! a walk or a family phone call.

use rust_decimal::Decimal;

use crate::health_habits::readiness::READINESS_SCALE_THRESHOLD;

use super::action::CognitiveLoad;

/// Friction ceiling paid by a heavy action at zero readiness (decision D5,
/// TASK-403 plan — chosen from the Doc 07 §4.3 Case C fixture math).
pub const MAX_HEAVY_FRICTION: Decimal = Decimal::from_parts(5, 0, 0, false, 0);

/// `FrictionCost(action, EnergyReadiness)` rounded to four decimals.
///
/// * `Light` actions never pay friction.
/// * `Heavy` actions pay `0.0` at or above readiness 55, otherwise
///   `MAX_HEAVY_FRICTION × (55 − readiness) / 55`.
#[must_use]
pub fn friction_cost(load: CognitiveLoad, readiness: u8) -> Decimal {
    match load {
        CognitiveLoad::Light => Decimal::ZERO,
        CognitiveLoad::Heavy => {
            if readiness >= READINESS_SCALE_THRESHOLD {
                return Decimal::ZERO;
            }
            let shortfall = Decimal::from(u32::from(READINESS_SCALE_THRESHOLD - readiness));
            let span = Decimal::from(u32::from(READINESS_SCALE_THRESHOLD));
            (MAX_HEAVY_FRICTION * shortfall / span).round_dp(4)
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn light_actions_never_pay_friction() {
        for readiness in [0_u8, 27, 42, 54, 55, 86, 100] {
            assert_eq!(
                friction_cost(CognitiveLoad::Light, readiness),
                Decimal::ZERO
            );
        }
    }

    #[test]
    fn heavy_friction_is_zero_at_and_above_the_55_threshold() {
        for readiness in [READINESS_SCALE_THRESHOLD, 56, 86, 100] {
            assert_eq!(
                friction_cost(CognitiveLoad::Heavy, readiness),
                Decimal::ZERO
            );
        }
    }

    #[test]
    fn heavy_friction_ramps_linearly_below_55() {
        assert_eq!(
            friction_cost(CognitiveLoad::Heavy, 42),
            Decimal::new(11818, 4)
        );
        assert_eq!(friction_cost(CognitiveLoad::Heavy, 0), Decimal::new(5, 0));
        assert_eq!(
            friction_cost(CognitiveLoad::Heavy, 54),
            Decimal::new(909, 4)
        );
    }
}
