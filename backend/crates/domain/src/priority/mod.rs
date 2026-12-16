//! The Constrained Utility Priority Engine (Doc 04 §4; TASK-403).
//!
//! Pure, zero-IO deterministic math: Active-Season GoalImpact, exponential
//! DeficitPenalty on the four Floor Guard pillars, and biological FrictionCost
//! below EnergyReadiness 55, with transparent score breakdowns.

pub mod action;
pub mod engine;
pub mod floor;
pub mod friction;

pub use action::{
    CognitiveLoad, CognitiveLoadError, PillarSupport, PriorityAction, PriorityActionError,
    MAX_ACTION_TITLE_CHARS, MAX_GOAL_IMPACT, MAX_PILLAR_SUPPORT, MIN_GOAL_IMPACT,
};
pub use engine::{rank, score, DeficitTerm, PillarFloors, RankedAction, ScoreBreakdown, W_SEASON};
pub use floor::{
    deficit_penalty, floor_status_from_stored, PillarFloorStatus, PillarFloorStatusError,
    CORE_FLOOR_GUARD_PILLARS, DEFICIT_PENALTY_AMBER, DEFICIT_PENALTY_BREACHED,
    DEFICIT_PENALTY_THREATENED,
};
pub use friction::{friction_cost, MAX_HEAVY_FRICTION};
