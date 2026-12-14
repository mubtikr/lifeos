//! Regional calculation standards (Doc 02 §6.2 mapping).
//!
//! The documented mapping is:
//! Egypt → Egyptian General Authority of Survey (default), North America →
//! ISNA, Europe/UK → Muslim World League, Gulf → Umm al-Qura University.
//!
//! Parameters below are the widely published conventions:
//! Egyptian 19.5°/17.5°, ISNA 15°/15°, MWL 18°/17°, Umm al-Qura 18.5° with Isha
//! fixed at Maghrib + 90 min (120 min during Ramadan). Asr uses the Shafi'i
//! shadow factor 1.0 for every method.

use std::fmt;
use std::str::FromStr;

/// How the Isha time is derived for a method.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum IshaRule {
    /// Twilight angle below the horizon, solved against the solar position.
    Angle(f64),
    /// Fixed minutes after Maghrib.
    MinutesAfterMaghrib(u16),
}

/// A regional prayer-time calculation standard.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum CalculationMethod {
    /// Egyptian General Authority of Survey — the default for Egypt.
    #[default]
    Egyptian,
    /// Islamic Society of North America.
    Isna,
    /// Muslim World League.
    Mwl,
    /// Umm al-Qura University, Makkah.
    UmmAlQura,
}

/// Umm al-Qura's Ramadan convention: Isha 120 minutes after Maghrib.
pub const UMM_AL_QURA_RAMADAN_ISHA_MINUTES: u16 = 120;

/// Umm al-Qura's standard Isha offset in minutes.
pub const UMM_AL_QURA_ISHA_MINUTES: u16 = 90;

impl CalculationMethod {
    /// Every supported standard, for exhaustive UI pickers and roundtrips.
    pub const ALL: [Self; 4] = [Self::Egyptian, Self::Isna, Self::Mwl, Self::UmmAlQura];

    /// The Fajr twilight angle in degrees below the horizon.
    #[must_use]
    pub const fn fajr_angle(self) -> f64 {
        match self {
            Self::Egyptian => 19.5,
            Self::Isna => 15.0,
            Self::Mwl => 18.0,
            Self::UmmAlQura => 18.5,
        }
    }

    /// How Isha is derived for this method.
    #[must_use]
    pub const fn isha_rule(self) -> IshaRule {
        match self {
            Self::Egyptian => IshaRule::Angle(17.5),
            Self::Isna => IshaRule::Angle(15.0),
            Self::Mwl => IshaRule::Angle(17.0),
            Self::UmmAlQura => IshaRule::MinutesAfterMaghrib(UMM_AL_QURA_ISHA_MINUTES),
        }
    }

    /// Asr shadow factor (Shafi'i school, factor 1.0).
    #[must_use]
    pub const fn asr_shadow_factor(self) -> f64 {
        1.0
    }

    /// Stable lowercase wire slug.
    #[must_use]
    pub const fn slug(self) -> &'static str {
        match self {
            Self::Egyptian => "egyptian",
            Self::Isna => "isna",
            Self::Mwl => "mwl",
            Self::UmmAlQura => "umm_al_qura",
        }
    }
}

impl fmt::Display for CalculationMethod {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.slug())
    }
}

impl FromStr for CalculationMethod {
    type Err = MethodError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        match value.trim().to_ascii_lowercase().as_str() {
            "egyptian" | "egypt" => Ok(Self::Egyptian),
            "isna" => Ok(Self::Isna),
            "mwl" => Ok(Self::Mwl),
            "umm_al_qura" | "umm-al-qura" | "makkah" => Ok(Self::UmmAlQura),
            other => Err(MethodError::Unknown(other.to_owned())),
        }
    }
}

/// Typed failures when reading a calculation method from a string.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum MethodError {
    /// The slug matches no supported standard.
    #[error("unknown calculation method: {0}")]
    Unknown(String),
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn parameter_table_matches_documented_conventions() {
        assert!((CalculationMethod::Egyptian.fajr_angle() - 19.5).abs() < f64::EPSILON);
        assert_eq!(
            CalculationMethod::Egyptian.isha_rule(),
            IshaRule::Angle(17.5)
        );
        assert!((CalculationMethod::Isna.fajr_angle() - 15.0).abs() < f64::EPSILON);
        assert_eq!(CalculationMethod::Isna.isha_rule(), IshaRule::Angle(15.0));
        assert!((CalculationMethod::Mwl.fajr_angle() - 18.0).abs() < f64::EPSILON);
        assert_eq!(CalculationMethod::Mwl.isha_rule(), IshaRule::Angle(17.0));
        assert!((CalculationMethod::UmmAlQura.fajr_angle() - 18.5).abs() < f64::EPSILON);
        assert_eq!(
            CalculationMethod::UmmAlQura.isha_rule(),
            IshaRule::MinutesAfterMaghrib(90)
        );
        for method in CalculationMethod::ALL {
            assert!((method.asr_shadow_factor() - 1.0).abs() < f64::EPSILON);
        }
    }

    #[test]
    fn slug_roundtrips() {
        for method in CalculationMethod::ALL {
            assert_eq!(method.slug().parse::<CalculationMethod>(), Ok(method));
        }
        assert_eq!(
            "egypt".parse::<CalculationMethod>(),
            Ok(CalculationMethod::Egyptian)
        );
        assert!("karachi".parse::<CalculationMethod>().is_err());
    }
}
