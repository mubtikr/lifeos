//! The onboarding chronotype preset (Doc 02 §2 "Cold-Start Fallback Rule":
//! the pre-telemetry deep-work anchor chosen during onboarding, defaulting to
//! the Post-Fajr/Morning curve).

use std::fmt;
use std::str::FromStr;

/// Pre-telemetry deep-work anchors offered by Stage 2.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum ChronotypePreset {
    /// Deep work right after Fajr — Doc 02's default cold-start curve.
    #[default]
    PostFajr,
    /// Deep work in the late morning / midday window.
    MidMorning,
    /// Deep work in the evening, after Isha.
    Evening,
}

impl ChronotypePreset {
    /// The stable wire value stored in `identity_profiles.chronotype_preset`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::PostFajr => "post_fajr",
            Self::MidMorning => "mid_morning",
            Self::Evening => "evening",
        }
    }

    /// Parses a stored preset value.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value.trim() {
            "post_fajr" => Some(Self::PostFajr),
            "mid_morning" => Some(Self::MidMorning),
            "evening" => Some(Self::Evening),
            _ => None,
        }
    }
}

impl fmt::Display for ChronotypePreset {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_str())
    }
}

impl FromStr for ChronotypePreset {
    type Err = ChronotypeError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Self::parse(value).ok_or_else(|| ChronotypeError(value.trim().to_owned()))
    }
}

/// An unknown chronotype preset value.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("unknown chronotype preset: {0}")]
pub struct ChronotypeError(pub String);

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn presets_roundtrip_and_default_to_post_fajr() {
        for preset in [
            ChronotypePreset::PostFajr,
            ChronotypePreset::MidMorning,
            ChronotypePreset::Evening,
        ] {
            assert_eq!(ChronotypePreset::parse(preset.as_str()), Some(preset));
        }
        assert_eq!(ChronotypePreset::default(), ChronotypePreset::PostFajr);
    }

    #[test]
    fn unknown_presets_are_typed_errors() {
        assert!("lark".parse::<ChronotypePreset>().is_err());
    }
}
