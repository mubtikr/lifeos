//! The 3-Level Trust & Permission Ladder (TASK-501; Doc 02 §2.4 "3-Level
//! Trust & Permission Ladder").
//!
//! - **Level 1 — Propose & Ask (default):** every new action becomes a
//!   `calendar_proposals` row; the external calendar is never written silently.
//! - **Level 2 — Safe Auto-Block Rules (user opt-in):** enabled
//!   `calendar_auto_rules` for pre-approved protective categories write
//!   `[LifeOS]`-tagged events.
//! - **Level 3 — Dynamic Ripple-Rescheduling:** an external collision or
//!   Energy Readiness below 50% raises a Day Rebalance Plan.

use super::intervals::MINUTES_PER_DAY;

/// Prefix tag carried by every LifeOS protective auto-block (Doc 02 §2.4-15).
pub const LIFEOS_BLOCK_TAG: &str = "[LifeOS]";

/// Readiness strictly below this percentage triggers a Level 3 rebalance
/// (Doc 02 §2.4-16).
pub const READINESS_REBALANCE_THRESHOLD: u8 = 50;

/// Protective rule categories the user may opt into (Doc 02 §2.4-15).
pub const PROTECTIVE_RULE_TYPES: [&str; 3] = ["highlight_lock", "prayer_buffer", "wind_down"];

/// The three rungs of the ladder.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TrustLevel {
    /// Level 1 — propose & ask (default for all new actions).
    ProposeAndAsk,
    /// Level 2 — opt-in `[LifeOS]` protective auto-block.
    ProtectiveAutoBlock,
    /// Level 3 — dynamic ripple-reschedule plan.
    DynamicRipple,
}

impl TrustLevel {
    /// Stable wire label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::ProposeAndAsk => "propose_and_ask",
            Self::ProtectiveAutoBlock => "protective_auto_block",
            Self::DynamicRipple => "dynamic_ripple",
        }
    }
}

/// One `calendar_auto_rules` row relevant to the ladder.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AutoRule {
    /// `calendar_auto_rules.rule_type`.
    pub rule_type: String,
    /// `calendar_auto_rules.enabled`.
    pub enabled: bool,
    /// `calendar_auto_rules.buffer_minutes` (capped in the scheduled plan).
    pub buffer_minutes: u16,
}

/// The validated Level 2 auto-block authorization for one proposal.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AutoBlockPlan {
    /// Matched protective rule type.
    pub rule_type: String,
    /// Tag prefixed to the event title (`[LifeOS]`).
    pub tag: String,
    /// Configured protective buffer in minutes (capped to one day).
    pub buffer_minutes: u16,
}

/// True for the three pre-approved protective categories (Doc 02 §2.4-15):
/// locked Highlight, prayer time buffers, and wind-down protection.
#[must_use]
pub fn is_protective_rule(rule_type: &str) -> bool {
    PROTECTIVE_RULE_TYPES.contains(&rule_type.trim())
}

/// Evaluates whether an enabled opt-in protective rule authorizes an auto-block
/// for `category`. Anything else stays Level 1 (propose & ask).
#[must_use]
pub fn evaluate_auto_block(rules: &[AutoRule], category: &str) -> Option<AutoBlockPlan> {
    let category = category.trim();
    if !is_protective_rule(category) {
        return None;
    }
    rules
        .iter()
        .find(|rule| rule.enabled && rule.rule_type.trim() == category)
        .map(|rule| AutoBlockPlan {
            rule_type: category.to_owned(),
            tag: LIFEOS_BLOCK_TAG.to_owned(),
            buffer_minutes: rule.buffer_minutes.min(MINUTES_PER_DAY),
        })
}

/// Why Level 3 fired.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RebalanceTrigger {
    /// An urgent external meeting collided with a scheduled block.
    ExternalCollision,
    /// Morning Energy Readiness dropped below 50%.
    LowReadiness(u8),
}

impl RebalanceTrigger {
    /// Human-readable reason stored on the plan.
    #[must_use]
    pub fn reason(self) -> String {
        match self {
            Self::ExternalCollision => "external calendar collision detected".to_owned(),
            Self::LowReadiness(score) => {
                format!("energy readiness {score}% is below {READINESS_REBALANCE_THRESHOLD}%")
            }
        }
    }
}

/// Level 3 trigger rule: an external collision takes precedence, then
/// Readiness < 50% (Doc 02 §2.4-16).
#[must_use]
pub fn needs_rebalance(external_collision: bool, readiness: u8) -> Option<RebalanceTrigger> {
    if external_collision {
        return Some(RebalanceTrigger::ExternalCollision);
    }
    if readiness < READINESS_REBALANCE_THRESHOLD {
        return Some(RebalanceTrigger::LowReadiness(readiness));
    }
    None
}

/// Prefixes the `[LifeOS]` tag once (idempotent).
#[must_use]
pub fn tag_lifeos_title(title: &str) -> String {
    let trimmed = title.trim();
    if trimmed.starts_with(LIFEOS_BLOCK_TAG) {
        trimmed.to_owned()
    } else {
        format!("{LIFEOS_BLOCK_TAG} {trimmed}")
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn rule(rule_type: &str, enabled: bool, buffer_minutes: u16) -> AutoRule {
        AutoRule {
            rule_type: rule_type.to_owned(),
            enabled,
            buffer_minutes,
        }
    }

    #[test]
    fn auto_block_only_fires_for_enabled_protective_rules() {
        let rules = vec![
            rule("highlight_lock", true, 10),
            rule("wind_down", false, 30),
            rule("something_else", true, 5),
        ];
        let plan = evaluate_auto_block(&rules, "highlight_lock").unwrap();
        assert_eq!(plan.rule_type, "highlight_lock");
        assert_eq!(plan.tag, LIFEOS_BLOCK_TAG);
        assert_eq!(plan.buffer_minutes, 10);
        // Disabled opt-in stays Level 1.
        assert!(evaluate_auto_block(&rules, "wind_down").is_none());
        // Non-protective categories never auto-block.
        assert!(evaluate_auto_block(&rules, "something_else").is_none());
        assert!(evaluate_auto_block(&rules, "deep_creative").is_none());
        assert!(is_protective_rule("prayer_buffer"));
        assert!(is_protective_rule(" wind_down "));
        assert!(!is_protective_rule("errands"));
    }

    #[test]
    fn buffer_minutes_are_capped_to_one_day() {
        let rules = vec![rule("prayer_buffer", true, 65_000)];
        let plan = evaluate_auto_block(&rules, "prayer_buffer").unwrap();
        assert_eq!(plan.buffer_minutes, MINUTES_PER_DAY);
    }

    #[test]
    fn rebalance_triggers_on_collision_or_low_readiness() {
        assert_eq!(
            needs_rebalance(true, 90),
            Some(RebalanceTrigger::ExternalCollision)
        );
        assert_eq!(
            needs_rebalance(false, 49),
            Some(RebalanceTrigger::LowReadiness(49))
        );
        assert_eq!(needs_rebalance(false, 50), None);
        assert_eq!(needs_rebalance(false, 100), None);
        assert_eq!(
            RebalanceTrigger::ExternalCollision.reason(),
            "external calendar collision detected"
        );
        assert!(RebalanceTrigger::LowReadiness(42)
            .reason()
            .contains("below 50%"));
    }

    #[test]
    fn lifeos_title_tagging_is_idempotent_and_level_names_are_stable() {
        assert_eq!(tag_lifeos_title("Deep work"), "[LifeOS] Deep work");
        assert_eq!(
            tag_lifeos_title("  [LifeOS] Deep work  "),
            "[LifeOS] Deep work"
        );
        assert_eq!(TrustLevel::ProposeAndAsk.as_str(), "propose_and_ask");
        assert_eq!(
            TrustLevel::ProtectiveAutoBlock.as_str(),
            "protective_auto_block"
        );
        assert_eq!(TrustLevel::DynamicRipple.as_str(), "dynamic_ripple");
    }
}
