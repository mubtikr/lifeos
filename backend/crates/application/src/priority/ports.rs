//! Input records for the priority use case.
//!
//! No new persistence port trait is defined here: the use case reads the
//! tenant's context through the existing tenanted `IdentityStore` and
//! `DailyReadinessRepository` ports (decision D7, TASK-403 plan).

use lifeos_domain::priority::{CognitiveLoad, PillarSupport};
use rust_decimal::Decimal;

/// One candidate action offered to the Priority Engine before scoring.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ActionCandidate {
    /// Stable id used as the deterministic tie-breaker.
    pub id: String,
    /// Human title (passed to the Goal Relevance Score when `goal_impact` is
    /// omitted).
    pub title: String,
    /// Topic tags matched against the Active Season / Boss Fight titles when
    /// `goal_impact` is omitted.
    pub topics: Vec<String>,
    /// Explicit `GoalImpact` in `0.1..=1.0`; `None` derives the value from the
    /// Active Season via `knowledge::relevance::score` (decision D4).
    pub goal_impact: Option<Decimal>,
    /// Per-pillar support weights (`PillarSupport(action, pillar)`).
    pub pillar_supports: Vec<PillarSupport>,
    /// Cognitive load that drives `FrictionCost` below readiness 55.
    pub cognitive_load: CognitiveLoad,
}
