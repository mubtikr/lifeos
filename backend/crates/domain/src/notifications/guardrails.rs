//! Anti-nagging guardrails: daily cap and the dismissal cooldown ladder.
//!
//! Doc 04 §8 guardrail 1: at most 3 non-transactional, non-prayer Tier 2 nudges
//! per day; two consecutive dismissals of a nudge type move the cooldown along
//! the 4h → 24h → 72h ladder.

use super::tier::{NotificationCategory, Tier};

/// Maximum capped Tier 2 nudges delivered per user per local day.
pub const NUDGE_CAP_DAILY: u32 = 3;

/// Cooldown ladder in hours, indexed by cooldown stage (Doc 04 §8 verbatim).
pub const COOLDOWN_LADDER_HOURS: [i64; 3] = [4, 24, 72];

/// Whether a notification counts against the daily nudge cap.
#[must_use]
pub const fn is_capped_nudge(tier: Tier, category: NotificationCategory) -> bool {
    matches!(tier, Tier::Nudge)
        && !matches!(
            category,
            NotificationCategory::Prayer | NotificationCategory::Transactional
        )
}

/// Whether the daily cap forces the next nudge into the Evening Digest.
#[must_use]
pub const fn cap_demotes_to_digest(capped_nudges_sent_today: u32) -> bool {
    capped_nudges_sent_today >= NUDGE_CAP_DAILY
}

/// Result of recording one dismissal.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CooldownUpdate {
    /// Consecutive dismissal streak after this dismissal.
    pub consecutive_dismissals: i16,
    /// Ladder stage after this dismissal (0 → 4h, 1 → 24h, 2 → 72h).
    pub cooldown_stage: i16,
    /// Cooldown hours to apply, when a pair of dismissals was reached.
    pub cooldown_hours: Option<i64>,
}

/// Advances the cooldown after one dismissal of `nudge_type`.
///
/// Two consecutive dismissals move one rung: 4h → 24h → 72h (capped). The
/// ladder is taken verbatim from Doc 04 §8; it is not strict geometric
/// doubling, so the documented sequence wins.
#[must_use]
pub fn advance_cooldown(consecutive_dismissals: i16, current_stage: i16) -> CooldownUpdate {
    let streak = consecutive_dismissals.saturating_add(1);
    let pairs = streak / 2;
    let reached = pairs.saturating_sub(1).max(0);
    let stage = current_stage.clamp(0, 2).max(reached).min(2);
    let cooldown_hours = if streak >= 2 {
        Some(match stage {
            0 => COOLDOWN_LADDER_HOURS[0],
            1 => COOLDOWN_LADDER_HOURS[1],
            _ => COOLDOWN_LADDER_HOURS[2],
        })
    } else {
        None
    };
    CooldownUpdate {
        consecutive_dismissals: streak,
        cooldown_stage: stage,
        cooldown_hours,
    }
}

/// Streak/stage after a delivered nudge that was not dismissed.
#[must_use]
pub const fn engagement_reset() -> CooldownUpdate {
    CooldownUpdate {
        consecutive_dismissals: 0,
        cooldown_stage: 0,
        cooldown_hours: None,
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::{
        advance_cooldown, cap_demotes_to_digest, engagement_reset, is_capped_nudge,
        COOLDOWN_LADDER_HOURS, NUDGE_CAP_DAILY,
    };
    use crate::notifications::{NotificationCategory, Tier};

    #[test]
    fn only_non_transactional_non_prayer_tier_two_counts() {
        assert!(is_capped_nudge(Tier::Nudge, NotificationCategory::Habit));
        assert!(is_capped_nudge(
            Tier::Nudge,
            NotificationCategory::Relationship
        ));
        assert!(is_capped_nudge(Tier::Nudge, NotificationCategory::Health));
        assert!(!is_capped_nudge(Tier::Nudge, NotificationCategory::Prayer));
        assert!(!is_capped_nudge(
            Tier::Nudge,
            NotificationCategory::Transactional
        ));
        assert!(!is_capped_nudge(Tier::Urgent, NotificationCategory::Health));
        assert!(!is_capped_nudge(Tier::Digest, NotificationCategory::Habit));
    }

    #[test]
    fn cap_demotes_from_the_fourth_nudge_onward() {
        assert!(!cap_demotes_to_digest(0));
        assert!(!cap_demotes_to_digest(NUDGE_CAP_DAILY - 1));
        assert!(cap_demotes_to_digest(NUDGE_CAP_DAILY));
        assert!(cap_demotes_to_digest(NUDGE_CAP_DAILY + 1));
    }

    #[test]
    fn cooldown_walks_the_documented_ladder() {
        // First dismissal alone: streak 1, no cooldown yet.
        let first = advance_cooldown(0, 0);
        assert_eq!(first.consecutive_dismissals, 1);
        assert_eq!(first.cooldown_hours, None);
        // Second consecutive dismissal: 4h.
        let second = advance_cooldown(first.consecutive_dismissals, first.cooldown_stage);
        assert_eq!(second.consecutive_dismissals, 2);
        assert_eq!(second.cooldown_hours, Some(COOLDOWN_LADDER_HOURS[0]));
        // Fourth: 24h.
        let third = advance_cooldown(second.consecutive_dismissals, second.cooldown_stage);
        let fourth = advance_cooldown(third.consecutive_dismissals, third.cooldown_stage);
        assert_eq!(fourth.cooldown_hours, Some(COOLDOWN_LADDER_HOURS[1]));
        // Sixth: 72h, then capped.
        let fifth = advance_cooldown(fourth.consecutive_dismissals, fourth.cooldown_stage);
        let sixth = advance_cooldown(fifth.consecutive_dismissals, fifth.cooldown_stage);
        assert_eq!(sixth.cooldown_hours, Some(COOLDOWN_LADDER_HOURS[2]));
        let seventh = advance_cooldown(sixth.consecutive_dismissals, sixth.cooldown_stage);
        assert_eq!(seventh.cooldown_hours, Some(COOLDOWN_LADDER_HOURS[2]));
        assert_eq!(seventh.cooldown_stage, 2);
    }

    #[test]
    fn engagement_resets_the_streak() {
        let reset = engagement_reset();
        assert_eq!(reset.consecutive_dismissals, 0);
        assert_eq!(reset.cooldown_stage, 0);
        assert_eq!(reset.cooldown_hours, None);
    }
}
