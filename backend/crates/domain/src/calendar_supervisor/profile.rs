//! Task cognitive profiles (TASK-501; Doc 02 §2.4-8).
//!
//! Each profile states its ideal place on the Hourly Focus Curve so the Slot
//! Scorer can match a task against the user's energy shape.

use crate::priority::CognitiveLoad;

use super::error::SupervisorDomainError;

/// The five cognitive profiles named in Doc 08 §TASK-501 / Doc 02 §2.4-8.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum CognitiveProfile {
    /// Architecture design, hard writing — wants the peak of the focus curve.
    DeepCreative,
    /// Day-job execution, meetings and structured sequencing — mid-high focus.
    OperationalWork,
    /// Inbox, admin, light filing — fits low-energy gaps (Doc 04 §4.2-3).
    LightAdmin,
    /// Errands, car service, bank visits — low cognitive load, afternoon.
    PhysicalErrand,
    /// Family check-ins and relational calls — calm evening energy.
    SocialRelational,
}

impl CognitiveProfile {
    /// Every profile in Doc 02 §2.4 order.
    pub const ALL: [Self; 5] = [
        Self::DeepCreative,
        Self::OperationalWork,
        Self::LightAdmin,
        Self::PhysicalErrand,
        Self::SocialRelational,
    ];

    /// Stable wire/database label stored in `calendar_proposals.cognitive_profile`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::DeepCreative => "deep_creative",
            Self::OperationalWork => "operational_work",
            Self::LightAdmin => "light_admin",
            Self::PhysicalErrand => "physical_errand",
            Self::SocialRelational => "social_relational",
        }
    }

    /// Parses a wire label; typed error on unknown values.
    pub fn parse(raw: &str) -> Result<Self, SupervisorDomainError> {
        let trimmed = raw.trim();
        Self::ALL
            .into_iter()
            .find(|profile| profile.as_str() == trimmed)
            .ok_or_else(|| SupervisorDomainError::UnknownProfile(trimmed.to_owned()))
    }

    /// Ideal focus-curve reading (0–100) this profile performs best at.
    #[must_use]
    pub const fn ideal_focus(self) -> u8 {
        match self {
            Self::DeepCreative => 90,
            Self::OperationalWork => 65,
            Self::LightAdmin | Self::PhysicalErrand => 35,
            Self::SocialRelational => 50,
        }
    }

    /// Maps the profile to the Priority Engine's cognitive load so heavy
    /// creation pays `FrictionCost` below readiness 55 (Doc 04 §4.2-3).
    #[must_use]
    pub const fn cognitive_load(self) -> CognitiveLoad {
        match self {
            Self::DeepCreative | Self::OperationalWork => CognitiveLoad::Heavy,
            Self::LightAdmin | Self::PhysicalErrand | Self::SocialRelational => {
                CognitiveLoad::Light
            }
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn profiles_roundtrip_through_their_wire_form() {
        for profile in CognitiveProfile::ALL {
            assert_eq!(CognitiveProfile::parse(profile.as_str()).unwrap(), profile);
        }
        assert!(matches!(
            CognitiveProfile::parse("night_owl"),
            Err(SupervisorDomainError::UnknownProfile(_))
        ));
    }

    #[test]
    fn ideal_focus_and_load_match_the_profile_demand() {
        assert!(
            CognitiveProfile::DeepCreative.ideal_focus()
                > CognitiveProfile::OperationalWork.ideal_focus()
        );
        assert!(
            CognitiveProfile::OperationalWork.ideal_focus()
                > CognitiveProfile::LightAdmin.ideal_focus()
        );
        assert_eq!(
            CognitiveProfile::DeepCreative.cognitive_load(),
            CognitiveLoad::Heavy
        );
        assert_eq!(
            CognitiveProfile::OperationalWork.cognitive_load(),
            CognitiveLoad::Heavy
        );
        assert_eq!(
            CognitiveProfile::LightAdmin.cognitive_load(),
            CognitiveLoad::Light
        );
        assert_eq!(
            CognitiveProfile::PhysicalErrand.cognitive_load(),
            CognitiveLoad::Light
        );
        assert_eq!(
            CognitiveProfile::SocialRelational.cognitive_load(),
            CognitiveLoad::Light
        );
    }
}
