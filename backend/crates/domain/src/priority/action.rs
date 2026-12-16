//! The action value object scored by the Constrained Utility Priority Engine
//! (Doc 04 §4; TASK-403).

use std::fmt;
use std::str::FromStr;

use rust_decimal::Decimal;

use crate::identity::PillarKey;

/// Maximum characters in an action title (mirrors
/// `identity::goal::MAX_TITLE_CHARS`).
pub const MAX_ACTION_TITLE_CHARS: usize = 120;

/// Lowest GoalImpact for a discretionary item (Doc 04 §4.2-1: unrelated items
/// score 0.1–0.3).
pub const MIN_GOAL_IMPACT: Decimal = Decimal::from_parts(1, 0, 0, false, 1);

/// Highest GoalImpact (Doc 04 §4.2-1: season-advancing items score 0.7–1.0).
pub const MAX_GOAL_IMPACT: Decimal = Decimal::from_parts(1, 0, 0, false, 0);

/// Highest PillarSupport for one pillar.
pub const MAX_PILLAR_SUPPORT: Decimal = Decimal::from_parts(1, 0, 0, false, 0);

/// How cognitively heavy an action is; drives `FrictionCost` below readiness
/// 55 (Doc 04 §4.2-3).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum CognitiveLoad {
    /// Light admin, a walk or a family phone call — never pays friction.
    Light,
    /// Architecture design, hard writing — pays friction when readiness is low.
    Heavy,
}

impl CognitiveLoad {
    /// Every load kind in intensity order.
    pub const ALL: [Self; 2] = [Self::Light, Self::Heavy];

    /// Stable wire label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Light => "light",
            Self::Heavy => "heavy",
        }
    }

    /// Parses a wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|load| load.as_str() == raw.trim())
    }
}

impl fmt::Display for CognitiveLoad {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_str())
    }
}

impl FromStr for CognitiveLoad {
    type Err = CognitiveLoadError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Self::parse(value).ok_or_else(|| CognitiveLoadError(value.trim().to_owned()))
    }
}

/// A value outside the two cognitive load kinds.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("unknown cognitive load: {0}")]
pub struct CognitiveLoadError(pub String);

/// `PillarSupport(action, pillar) ∈ 0.0..=1.0`: how much the action supports
/// one pillar in the scoring term
/// `Σ DeficitPenalty(pillar) × PillarSupport(action, pillar)`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PillarSupport {
    /// The supported pillar.
    pub pillar: PillarKey,
    /// Support weight in `0.0..=1.0`.
    pub support: Decimal,
}

impl PillarSupport {
    /// Builds a validated support weight.
    ///
    /// # Errors
    ///
    /// Returns [`PriorityActionError::SupportOutOfRange`] when `support` is
    /// outside `0.0..=1.0`.
    pub fn new(pillar: PillarKey, support: Decimal) -> Result<Self, PriorityActionError> {
        if !(Decimal::ZERO..=MAX_PILLAR_SUPPORT).contains(&support) {
            return Err(PriorityActionError::SupportOutOfRange {
                pillar,
                value: support,
            });
        }
        Ok(Self { pillar, support })
    }
}

/// `GoalImpact(action)` and `PillarSupport` inputs for one candidate action.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PriorityAction {
    /// Stable id used as the deterministic tie-breaker (Doc 12 law in the
    /// TASK-403 plan).
    pub id: String,
    /// Human title.
    pub title: String,
    /// GoalImpact in `0.1..=1.0` (Doc 04 §4.2-1).
    pub goal_impact: Decimal,
    /// Per-pillar support weights (no duplicate pillars).
    pub pillar_supports: Vec<PillarSupport>,
    /// Cognitive load that drives `FrictionCost` (Doc 04 §4.2-3).
    pub cognitive_load: CognitiveLoad,
}

impl PriorityAction {
    /// Builds a validated action.
    ///
    /// # Errors
    ///
    /// Returns a [`PriorityActionError`] when the id or title is blank, the
    /// title is too long, `goal_impact` falls outside `0.1..=1.0`, a support
    /// weight falls outside `0.0..=1.0`, or a pillar is listed twice.
    pub fn new(
        id: impl Into<String>,
        title: impl Into<String>,
        goal_impact: Decimal,
        pillar_supports: Vec<PillarSupport>,
        cognitive_load: CognitiveLoad,
    ) -> Result<Self, PriorityActionError> {
        let id = id.into();
        if id.trim().is_empty() {
            return Err(PriorityActionError::BlankId);
        }
        let title = title.into();
        let trimmed = title.trim();
        if trimmed.is_empty() || trimmed.chars().count() > MAX_ACTION_TITLE_CHARS {
            return Err(PriorityActionError::InvalidTitle);
        }
        if !(MIN_GOAL_IMPACT..=MAX_GOAL_IMPACT).contains(&goal_impact) {
            return Err(PriorityActionError::GoalImpactOutOfRange { value: goal_impact });
        }
        let mut seen: Vec<PillarKey> = Vec::with_capacity(pillar_supports.len());
        for support in &pillar_supports {
            if !(Decimal::ZERO..=MAX_PILLAR_SUPPORT).contains(&support.support) {
                return Err(PriorityActionError::SupportOutOfRange {
                    pillar: support.pillar,
                    value: support.support,
                });
            }
            if seen.contains(&support.pillar) {
                return Err(PriorityActionError::DuplicatePillarSupport(support.pillar));
            }
            seen.push(support.pillar);
        }
        Ok(Self {
            id,
            title: trimmed.to_owned(),
            goal_impact,
            pillar_supports,
            cognitive_load,
        })
    }
}

/// Validation failures for [`PriorityAction`].
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum PriorityActionError {
    /// The id was blank.
    #[error("action id must not be blank")]
    BlankId,
    /// The title was blank or longer than [`MAX_ACTION_TITLE_CHARS`].
    #[error("an action needs a title of 1–{MAX_ACTION_TITLE_CHARS} characters")]
    InvalidTitle,
    /// GoalImpact fell outside the Doc 04 §4.2-1 bands.
    #[error("goal impact {value} is outside the 0.1–1.0 band (Doc 04 §4.2-1)")]
    GoalImpactOutOfRange {
        /// The rejected value.
        value: Decimal,
    },
    /// A pillar support weight fell outside `0.0..=1.0`.
    #[error("pillar support {value} for {pillar} is outside 0.0–1.0")]
    SupportOutOfRange {
        /// The pillar the weight belongs to.
        pillar: PillarKey,
        /// The rejected value.
        value: Decimal,
    },
    /// The same pillar was listed twice.
    #[error("duplicate pillar support for {0}")]
    DuplicatePillarSupport(PillarKey),
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn action(
        title: &str,
        goal_impact: Decimal,
        supports: Vec<PillarSupport>,
    ) -> Result<PriorityAction, PriorityActionError> {
        PriorityAction::new(
            "action-1",
            title,
            goal_impact,
            supports,
            CognitiveLoad::Light,
        )
    }

    #[test]
    fn cognitive_load_roundtrips_through_its_wire_form() {
        for load in CognitiveLoad::ALL {
            assert_eq!(CognitiveLoad::parse(load.as_str()), Some(load));
            assert_eq!(load.to_string(), load.as_str());
            assert_eq!(load.as_str().parse::<CognitiveLoad>().unwrap(), load);
        }
        assert!(CognitiveLoad::parse("medium").is_none());
        assert!("medium".parse::<CognitiveLoad>().is_err());
    }

    #[test]
    fn valid_action_trims_its_title_and_keeps_inputs() {
        let parsed = action(
            "  Build MVP checkout flow  ",
            Decimal::new(95, 2),
            vec![PillarSupport::new(PillarKey::Career, Decimal::ONE).unwrap()],
        )
        .unwrap();
        assert_eq!(parsed.title, "Build MVP checkout flow");
        assert_eq!(parsed.goal_impact, Decimal::new(95, 2));
        assert_eq!(parsed.pillar_supports.len(), 1);
    }

    #[test]
    fn rejects_goal_impact_outside_the_doc_bands() {
        for low in [Decimal::new(5, 2), Decimal::new(0, 0), Decimal::new(-1, 0)] {
            assert!(matches!(
                action("Title", low, Vec::new()),
                Err(PriorityActionError::GoalImpactOutOfRange { .. })
            ));
        }
        assert!(matches!(
            action("Title", Decimal::new(15, 1), Vec::new()),
            Err(PriorityActionError::GoalImpactOutOfRange { .. })
        ));
    }

    #[test]
    fn rejects_support_outside_the_unit_interval() {
        assert!(matches!(
            PillarSupport::new(PillarKey::Family, Decimal::new(-1, 1)),
            Err(PriorityActionError::SupportOutOfRange { .. })
        ));
        assert!(matches!(
            PillarSupport::new(PillarKey::Family, Decimal::new(11, 1)),
            Err(PriorityActionError::SupportOutOfRange { .. })
        ));
        // Even a direct construction bypassing `PillarSupport::new` is caught.
        let raw = vec![PillarSupport {
            pillar: PillarKey::Family,
            support: Decimal::new(2, 0),
        }];
        assert!(matches!(
            action("Title", Decimal::new(5, 1), raw),
            Err(PriorityActionError::SupportOutOfRange { .. })
        ));
    }

    #[test]
    fn rejects_duplicate_pillar_supports_and_blank_titles() {
        let duplicated = vec![
            PillarSupport::new(PillarKey::Health, Decimal::ONE).unwrap(),
            PillarSupport::new(PillarKey::Health, Decimal::new(5, 1)).unwrap(),
        ];
        assert_eq!(
            action("Recovery walk", Decimal::new(1, 1), duplicated).unwrap_err(),
            PriorityActionError::DuplicatePillarSupport(PillarKey::Health)
        );
        assert_eq!(
            action("   ", Decimal::new(5, 1), Vec::new()).unwrap_err(),
            PriorityActionError::InvalidTitle
        );
        let long = "x".repeat(MAX_ACTION_TITLE_CHARS + 1);
        assert_eq!(
            action(&long, Decimal::new(5, 1), Vec::new()).unwrap_err(),
            PriorityActionError::InvalidTitle
        );
        assert_eq!(
            PriorityAction::new(
                "  ",
                "Title",
                Decimal::new(5, 1),
                Vec::new(),
                CognitiveLoad::Light,
            )
            .unwrap_err(),
            PriorityActionError::BlankId
        );
    }
}
