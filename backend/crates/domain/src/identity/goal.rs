//! Season-plan rules (Doc 02 §1.2 Stages 3): the Active Season's 1–3 Boss
//! Fights and the starter micro-habit Capacity Cap (Doc 01 §5-15.4).

use uuid::Uuid;

use crate::identity::pillar::PillarKey;

/// Maximum Boss Fights per Active Season (Doc 02 Level 4: 1–3 outcomes).
pub const MAX_BOSS_FIGHTS: usize = 3;

/// Maximum starter micro-habits (Doc 01 §5-15.4 "max 1–2 starter
/// micro-habits").
pub const MAX_STARTER_HABITS: usize = 2;

/// Maximum characters in a Boss Fight / Daily Lever title.
pub const MAX_TITLE_CHARS: usize = 120;

/// The five-level execution tree (Doc 02 §1.2 Stage 3).
///
/// Discriminants are the `goals.hierarchy_level SMALLINT` wire form
/// (migration `20260101000003`, Doc 07 §2).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum HierarchyLevel {
    /// Level 1 — the composite 3-Year Vision.
    Vision3yr = 0,
    /// Level 2 — mission / stakes horizon.
    Mission1yr = 1,
    /// Level 3 — Boss Fight (1-month outcome).
    BossFight1mo = 2,
    /// Level 4 — a daily lever (starter micro-habit).
    DailyLever = 3,
}

impl HierarchyLevel {
    /// The `SMALLINT` stored in `goals.hierarchy_level`.
    #[must_use]
    pub const fn as_i16(self) -> i16 {
        self as i16
    }

    /// Parses a stored smallint; `None` for values outside the enum.
    #[must_use]
    pub const fn from_i16(value: i16) -> Option<Self> {
        match value {
            0 => Some(Self::Vision3yr),
            1 => Some(Self::Mission1yr),
            2 => Some(Self::BossFight1mo),
            3 => Some(Self::DailyLever),
            _ => None,
        }
    }
}

/// One Boss Fight draft submitted by Stage 3.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BossFightDraft {
    /// Client-generated id (idempotent completion sync, AC2).
    pub id: Uuid,
    /// The pillar the outcome serves.
    pub pillar: PillarKey,
    /// The measurable 30-day outcome.
    pub title: String,
}

/// One starter micro-habit (Daily Lever) draft submitted by Stage 3.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DailyLeverDraft {
    /// Client-generated id (idempotent completion sync, AC2).
    pub id: Uuid,
    /// The Boss Fight this lever supports.
    pub parent_id: Uuid,
    /// The gradual micro-habit.
    pub title: String,
}

/// Season-plan rule violations.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum GoalError {
    /// A season needs at least one Boss Fight.
    #[error("a season needs at least one Boss Fight")]
    NoBossFights,
    /// More than three Boss Fights were submitted.
    #[error("a season allows at most {MAX_BOSS_FIGHTS} Boss Fights, got {0}")]
    TooManyBossFights(usize),
    /// More starter habits than the Capacity Cap allows.
    #[error("the Capacity Cap allows at most {MAX_STARTER_HABITS} starter habits, got {0}")]
    TooManyStarterHabits(usize),
    /// A title was blank or too long.
    #[error("a {0} needs a title of 1–{MAX_TITLE_CHARS} characters")]
    InvalidTitle(&'static str),
    /// Two drafts shared an id.
    #[error("duplicate goal id: {0}")]
    DuplicateId(Uuid),
    /// A Daily Lever pointed at a Boss Fight that is not in the submission.
    #[error("daily lever {0} has no Boss Fight in this season")]
    OrphanLever(Uuid),
}

/// Validates one season submission: 1–3 Boss Fights and at most two Daily
/// Levers, each parented to a submitted fight.
pub fn validate_season_plan(
    fights: &[BossFightDraft],
    levers: &[DailyLeverDraft],
) -> Result<(), GoalError> {
    if fights.is_empty() {
        return Err(GoalError::NoBossFights);
    }
    if fights.len() > MAX_BOSS_FIGHTS {
        return Err(GoalError::TooManyBossFights(fights.len()));
    }
    if levers.len() > MAX_STARTER_HABITS {
        return Err(GoalError::TooManyStarterHabits(levers.len()));
    }
    for fight in fights {
        validate_title(&fight.title, "Boss Fight")?;
    }
    for lever in levers {
        validate_title(&lever.title, "daily lever")?;
        if !fights.iter().any(|fight| fight.id == lever.parent_id) {
            return Err(GoalError::OrphanLever(lever.id));
        }
    }
    let mut ids: Vec<Uuid> = fights
        .iter()
        .map(|fight| fight.id)
        .chain(levers.iter().map(|lever| lever.id))
        .collect();
    let total = ids.len();
    ids.sort_unstable();
    ids.dedup();
    if ids.len() != total {
        return Err(GoalError::DuplicateId(
            ids.first().copied().unwrap_or_default(),
        ));
    }
    Ok(())
}

fn validate_title(title: &str, level: &'static str) -> Result<(), GoalError> {
    let trimmed = title.trim();
    if trimmed.is_empty() || trimmed.chars().count() > MAX_TITLE_CHARS {
        return Err(GoalError::InvalidTitle(level));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn fight(title: &str) -> BossFightDraft {
        BossFightDraft {
            id: Uuid::new_v4(),
            pillar: PillarKey::Health,
            title: title.to_owned(),
        }
    }

    fn lever(parent: Uuid, title: &str) -> DailyLeverDraft {
        DailyLeverDraft {
            id: Uuid::new_v4(),
            parent_id: parent,
            title: title.to_owned(),
        }
    }

    #[test]
    fn hierarchy_levels_match_the_smallint_wire_form() {
        for level in [
            HierarchyLevel::Vision3yr,
            HierarchyLevel::Mission1yr,
            HierarchyLevel::BossFight1mo,
            HierarchyLevel::DailyLever,
        ] {
            assert_eq!(HierarchyLevel::from_i16(level.as_i16()), Some(level));
        }
        assert_eq!(HierarchyLevel::Vision3yr.as_i16(), 0);
        assert_eq!(HierarchyLevel::DailyLever.as_i16(), 3);
        assert!(HierarchyLevel::from_i16(4).is_none());
    }

    #[test]
    fn one_to_three_fights_pass() {
        assert!(validate_season_plan(&[fight("Run 100 km")], &[]).is_ok());
        assert!(validate_season_plan(&[fight("A"), fight("B"), fight("C")], &[]).is_ok());
    }

    #[test]
    fn zero_or_four_fights_are_rejected() {
        assert_eq!(validate_season_plan(&[], &[]), Err(GoalError::NoBossFights));
        let too_many = [fight("A"), fight("B"), fight("C"), fight("D")];
        assert_eq!(
            validate_season_plan(&too_many, &[]),
            Err(GoalError::TooManyBossFights(4))
        );
    }

    #[test]
    fn the_capacity_cap_allows_two_starter_habits() {
        let parent = fight("Ship the MVP");
        let levers = [
            lever(parent.id, "10 min walk"),
            lever(parent.id, "Read 2 pages"),
        ];
        assert!(validate_season_plan(std::slice::from_ref(&parent), &levers).is_ok());
        let three = [
            lever(parent.id, "a"),
            lever(parent.id, "b"),
            lever(parent.id, "c"),
        ];
        assert_eq!(
            validate_season_plan(std::slice::from_ref(&parent), &three),
            Err(GoalError::TooManyStarterHabits(3))
        );
    }

    #[test]
    fn levers_must_belong_to_a_submitted_fight() {
        let parent = fight("Ship the MVP");
        let orphan = lever(Uuid::new_v4(), "10 min walk");
        assert_eq!(
            validate_season_plan(std::slice::from_ref(&parent), std::slice::from_ref(&orphan)),
            Err(GoalError::OrphanLever(orphan.id))
        );
    }

    #[test]
    fn blank_and_overlong_titles_are_rejected() {
        assert_eq!(
            validate_season_plan(&[fight("   ")], &[]),
            Err(GoalError::InvalidTitle("Boss Fight"))
        );
        let long = "x".repeat(MAX_TITLE_CHARS + 1);
        assert_eq!(
            validate_season_plan(&[fight(&long)], &[]),
            Err(GoalError::InvalidTitle("Boss Fight"))
        );
    }

    #[test]
    fn duplicate_ids_across_fights_and_levers_are_rejected() {
        let parent = fight("Ship the MVP");
        let duplicate = DailyLeverDraft {
            id: parent.id,
            parent_id: parent.id,
            title: "10 min walk".to_owned(),
        };
        assert!(matches!(
            validate_season_plan(std::slice::from_ref(&parent), &[duplicate]),
            Err(GoalError::DuplicateId(_))
        ));
    }
}
