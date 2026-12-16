//! The deterministic Constrained Utility Priority Engine (Doc 04 §4; TASK-403).
//!
//! ```text
//! PriorityScore(action) = (W_season × GoalImpact(action))
//!                       + Σ_over_pillars(DeficitPenalty(pillar) × PillarSupport(action, pillar))
//!                       − FrictionCost(action, EnergyReadiness)
//! ```
//!
//! Every score carries a transparent [`ScoreBreakdown`] so System 2 and the UI
//! can show *why* each item was ranked #1.

use std::collections::BTreeMap;
use std::fmt::Write as _;

use rust_decimal::Decimal;

use crate::identity::PillarKey;

use super::action::PriorityAction;
use super::floor::{deficit_penalty, PillarFloorStatus};
use super::friction::friction_cost;

/// Active-Season weight (Doc 04 §4.2-1: `W_season = 1.0`).
pub const W_SEASON: Decimal = Decimal::from_parts(1, 0, 0, false, 0);

/// Floor statuses per pillar for one scoring pass.
///
/// Missing pillars are treated as [`PillarFloorStatus::Green`] (decision D3,
/// TASK-403 plan).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct PillarFloors {
    statuses: BTreeMap<PillarKey, PillarFloorStatus>,
}

impl PillarFloors {
    /// An empty set — every pillar is green.
    #[must_use]
    pub fn new() -> Self {
        Self::default()
    }

    /// Records one pillar's floor status.
    pub fn set(&mut self, pillar: PillarKey, status: PillarFloorStatus) {
        self.statuses.insert(pillar, status);
    }

    /// Builder form of [`PillarFloors::set`].
    #[must_use]
    pub fn with(mut self, pillar: PillarKey, status: PillarFloorStatus) -> Self {
        self.set(pillar, status);
        self
    }

    /// The status of one pillar; green when absent.
    #[must_use]
    pub fn status(&self, pillar: PillarKey) -> PillarFloorStatus {
        self.statuses
            .get(&pillar)
            .copied()
            .unwrap_or(PillarFloorStatus::Green)
    }
}

/// One pillar's transparent deficit contribution.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DeficitTerm {
    /// The supported pillar.
    pub pillar: PillarKey,
    /// The pillar's floor status at scoring time.
    pub status: PillarFloorStatus,
    /// `DeficitPenalty(pillar)` for that status.
    pub penalty: Decimal,
    /// `PillarSupport(action, pillar)`.
    pub support: Decimal,
    /// `penalty × support`, rounded to four decimals.
    pub contribution: Decimal,
}

/// Explainable score decomposition returned with every ranking.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScoreBreakdown {
    /// `W_season × GoalImpact(action)`.
    pub goal_impact_term: Decimal,
    /// Per-pillar deficit contributions in the action's `pillar_supports`
    /// order.
    pub deficit_terms: Vec<DeficitTerm>,
    /// `FrictionCost(action, EnergyReadiness)`.
    pub friction_cost: Decimal,
    /// The final PriorityScore.
    pub total: Decimal,
}

impl ScoreBreakdown {
    /// Human-readable decomposition, e.g.
    /// `goal impact 0.9500 - friction 0.0000 = total 0.9500` or
    /// `goal impact 0.1000 + family floor breached penalty 3.0 × support 1.0 = 3.0000 - friction 0.0000 = total 3.1000`.
    #[must_use]
    pub fn explain(&self) -> String {
        let mut expression = format!("goal impact {}", self.goal_impact_term.round_dp(4));
        for term in &self.deficit_terms {
            let _ = write!(
                expression,
                " + {} floor {} penalty {} × support {} = {}",
                term.pillar,
                term.status,
                term.penalty.round_dp(4),
                term.support.round_dp(4),
                term.contribution.round_dp(4),
            );
        }
        let _ = write!(
            expression,
            " - friction {} = total {}",
            self.friction_cost.round_dp(4),
            self.total.round_dp(4),
        );
        expression
    }
}

/// One scored action in a ranked list.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RankedAction {
    /// The scored action.
    pub action: PriorityAction,
    /// Its explainable breakdown.
    pub breakdown: ScoreBreakdown,
}

/// Computes the explainable PriorityScore of one action.
#[must_use]
pub fn score(action: &PriorityAction, floors: &PillarFloors, readiness: u8) -> ScoreBreakdown {
    let goal_impact_term = (W_SEASON * action.goal_impact).round_dp(4);
    let mut deficit_terms = Vec::with_capacity(action.pillar_supports.len());
    let mut deficit_total = Decimal::ZERO;
    for support in &action.pillar_supports {
        let status = floors.status(support.pillar);
        let penalty = deficit_penalty(support.pillar, status);
        let contribution = (penalty * support.support).round_dp(4);
        deficit_total += contribution;
        deficit_terms.push(DeficitTerm {
            pillar: support.pillar,
            status,
            penalty,
            support: support.support,
            contribution,
        });
    }
    let friction_cost = friction_cost(action.cognitive_load, readiness);
    let total = (goal_impact_term + deficit_total - friction_cost).round_dp(4);
    ScoreBreakdown {
        goal_impact_term,
        deficit_terms,
        friction_cost,
        total,
    }
}

/// Ranks `actions` deterministically: highest total first, ties broken by
/// ascending action id (decision D12, TASK-403 plan).
#[must_use]
pub fn rank(actions: &[PriorityAction], floors: &PillarFloors, readiness: u8) -> Vec<RankedAction> {
    let mut ranked: Vec<RankedAction> = actions
        .iter()
        .map(|action| RankedAction {
            action: action.clone(),
            breakdown: score(action, floors, readiness),
        })
        .collect();
    ranked.sort_by(|left, right| {
        right
            .breakdown
            .total
            .cmp(&left.breakdown.total)
            .then_with(|| left.action.id.cmp(&right.action.id))
    });
    ranked
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;
    use crate::priority::action::{CognitiveLoad, PillarSupport};

    fn action(
        id: &str,
        title: &str,
        goal_impact: Decimal,
        supports: Vec<(PillarKey, Decimal)>,
        load: CognitiveLoad,
    ) -> PriorityAction {
        let supports = supports
            .into_iter()
            .map(|(pillar, support)| PillarSupport::new(pillar, support).unwrap())
            .collect();
        PriorityAction::new(id, title, goal_impact, supports, load).unwrap()
    }

    fn green_floors() -> PillarFloors {
        PillarFloors::new()
    }

    #[test]
    fn case_a_green_floors_business_mvp_wins() {
        let floors = green_floors();
        let mvp = action(
            "mvp",
            "Build MVP checkout flow",
            Decimal::new(95, 2),
            Vec::new(),
            CognitiveLoad::Light,
        );
        let history = action(
            "history",
            "Read General History Vol. 1",
            Decimal::new(20, 2),
            Vec::new(),
            CognitiveLoad::Light,
        );
        assert_eq!(
            score(&mvp, &floors, 86).total,
            Decimal::new(9500, 4),
            "Case A MVP total"
        );
        assert_eq!(
            score(&history, &floors, 86).total,
            Decimal::new(2000, 4),
            "Case A History total"
        );
        let ranked = rank(&[history, mvp], &floors, 86);
        assert_eq!(ranked[0].action.id, "mvp");
        assert_eq!(ranked[1].action.id, "history");
    }

    #[test]
    fn case_b_relational_breach_family_call_overrides_business_admin() {
        let floors = green_floors().with(PillarKey::Family, PillarFloorStatus::Breached);
        let call = action(
            "family-call",
            "10-min Family Call",
            Decimal::new(10, 2),
            vec![(PillarKey::Family, Decimal::ONE)],
            CognitiveLoad::Light,
        );
        let admin = action(
            "business-admin",
            "Business Admin inbox",
            Decimal::new(50, 2),
            Vec::new(),
            CognitiveLoad::Light,
        );
        assert_eq!(
            score(&call, &floors, 86).total,
            Decimal::new(31000, 4),
            "Case B call total = 0.1000 + 3.0 × 1.0"
        );
        assert_eq!(
            score(&admin, &floors, 86).total,
            Decimal::new(5000, 4),
            "Case B admin total"
        );
        let ranked = rank(&[admin, call], &floors, 86);
        assert_eq!(ranked[0].action.id, "family-call");
        assert_eq!(ranked[1].action.id, "business-admin");
    }

    #[test]
    fn case_c_low_readiness_42_defers_heavy_rewrite_below_walk_and_admin() {
        let floors = green_floors();
        let rewrite = action(
            "rewrite",
            "Architecture Rewrite",
            Decimal::new(90, 2),
            Vec::new(),
            CognitiveLoad::Heavy,
        );
        let admin = action(
            "admin",
            "Light Admin",
            Decimal::new(30, 2),
            Vec::new(),
            CognitiveLoad::Light,
        );
        let walk = action(
            "walk",
            "Recovery Walk",
            Decimal::new(10, 2),
            vec![(PillarKey::Health, Decimal::ONE)],
            CognitiveLoad::Light,
        );
        assert_eq!(
            score(&rewrite, &floors, 42).total,
            Decimal::new(-2818, 4),
            "Case C rewrite total = 0.9000 - 1.1818"
        );
        assert_eq!(score(&admin, &floors, 42).total, Decimal::new(3000, 4));
        assert_eq!(score(&walk, &floors, 42).total, Decimal::new(1000, 4));
        let ranked = rank(&[rewrite, walk, admin], &floors, 42);
        let order: Vec<&str> = ranked.iter().map(|r| r.action.id.as_str()).collect();
        assert_eq!(order, vec!["admin", "walk", "rewrite"]);
    }

    #[test]
    fn breakdown_terms_always_sum_to_the_total() {
        let floors = green_floors()
            .with(PillarKey::Deen, PillarFloorStatus::Amber)
            .with(PillarKey::Family, PillarFloorStatus::Threatened)
            .with(PillarKey::Career, PillarFloorStatus::Breached)
            .with(PillarKey::Business, PillarFloorStatus::Breached);
        let actions = [
            action(
                "a",
                "Mixed load",
                Decimal::new(73, 2),
                vec![
                    (PillarKey::Deen, Decimal::new(5, 1)),
                    (PillarKey::Business, Decimal::ONE),
                    (PillarKey::Family, Decimal::new(2, 1)),
                ],
                CognitiveLoad::Heavy,
            ),
            action(
                "b",
                "Light call",
                Decimal::new(11, 2),
                vec![(PillarKey::Family, Decimal::ONE)],
                CognitiveLoad::Light,
            ),
            action(
                "c",
                "Deep work",
                Decimal::ONE,
                Vec::new(),
                CognitiveLoad::Heavy,
            ),
        ];
        for readiness in [0_u8, 17, 42, 55, 86] {
            for item in &actions {
                let breakdown = score(item, &floors, readiness);
                let deficit_sum: Decimal = breakdown
                    .deficit_terms
                    .iter()
                    .map(|term| term.contribution)
                    .sum();
                assert_eq!(
                    breakdown.total,
                    (breakdown.goal_impact_term + deficit_sum - breakdown.friction_cost)
                        .round_dp(4),
                    "breakdown must sum to total for {} at readiness {readiness}",
                    item.id
                );
                assert!(breakdown.explain().contains("= total"));
            }
        }
        // The non-core Business breach contributes nothing (D1).
        let breakdown = score(&actions[0], &floors, 86);
        let business = breakdown
            .deficit_terms
            .iter()
            .find(|term| term.pillar == PillarKey::Business)
            .unwrap();
        assert_eq!(business.contribution, Decimal::ZERO);
    }

    #[test]
    fn ranking_is_deterministic_and_ties_break_by_id() {
        let floors = green_floors();
        let first = action(
            "tie-b",
            "Second by id",
            Decimal::new(5, 1),
            Vec::new(),
            CognitiveLoad::Light,
        );
        let second = action(
            "tie-a",
            "First by id",
            Decimal::new(5, 1),
            Vec::new(),
            CognitiveLoad::Light,
        );
        let top = action(
            "top",
            "Clearly best",
            Decimal::new(9, 1),
            Vec::new(),
            CognitiveLoad::Light,
        );
        let run_one = rank(&[first.clone(), second.clone(), top.clone()], &floors, 86);
        let run_two = rank(&[top, first, second], &floors, 86);
        assert_eq!(run_one, run_two);
        let ids: Vec<&str> = run_one.iter().map(|r| r.action.id.as_str()).collect();
        assert_eq!(ids, vec!["top", "tie-a", "tie-b"]);
    }

    #[test]
    fn friction_sensitivity_defers_but_never_vetoes() {
        let floors = green_floors();
        let rewrite = action(
            "rewrite",
            "Architecture Rewrite",
            Decimal::new(90, 2),
            Vec::new(),
            CognitiveLoad::Heavy,
        );
        let admin = action(
            "admin",
            "Light Admin",
            Decimal::new(30, 2),
            Vec::new(),
            CognitiveLoad::Light,
        );
        let fresh = rank(&[rewrite.clone(), admin.clone()], &floors, 86);
        assert_eq!(fresh[0].action.id, "rewrite");
        assert_eq!(fresh[0].breakdown.friction_cost, Decimal::ZERO);
        assert_eq!(fresh[0].breakdown.total, Decimal::new(9000, 4));
        let tired = rank(&[rewrite, admin], &floors, 42);
        assert_eq!(tired[0].action.id, "admin");
        assert_eq!(tired[1].action.id, "rewrite");
        assert_eq!(tired[1].breakdown.total, Decimal::new(-2818, 4));
    }
}
