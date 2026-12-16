//! Sleep-Time Consolidation decision arms (Doc 04 §5.8, Doc 08 §TASK-406
//! item 4): ADD, UPDATE/SUPERSEDE, REINFORCE, NOOP. Pure function — the
//! infrastructure consolidator executes the returned SQL action.

use rust_decimal::Decimal;

/// Similarity at or above which a candidate supersedes the existing fact.
#[must_use]
pub fn supersede_similarity() -> Decimal {
    Decimal::new(92, 2)
}

/// Similarity at or above which a candidate reinforces the existing fact.
#[must_use]
pub fn reinforce_similarity() -> Decimal {
    Decimal::new(85, 2)
}

/// Importance nudge applied by REINFORCE.
#[must_use]
pub fn reinforce_step() -> Decimal {
    Decimal::new(5, 2)
}

/// The four consolidation outcomes named by the task.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ConsolidationDecision {
    /// No close neighbour: the candidate already stands as a new fact.
    Add,
    /// Near-duplicate winning by importance: supersede the old fact.
    Supersede,
    /// Same meaning, candidate not more important: reinforce the old fact.
    Reinforce,
    /// Same meaning, candidate weaker than the existing truth: do nothing.
    Noop,
}

/// Decides the consolidation arm from similarity and importance.
///
/// `similarity` is the cosine similarity to the closest current fact,
/// `candidate_importance` the new fact's importance, and
/// `best_existing_importance` the closest existing fact's importance.
#[must_use]
pub fn decide(
    similarity: Decimal,
    candidate_importance: Decimal,
    best_existing_importance: Decimal,
) -> ConsolidationDecision {
    if similarity >= supersede_similarity() {
        ConsolidationDecision::Supersede
    } else if similarity >= reinforce_similarity() {
        if candidate_importance >= best_existing_importance {
            ConsolidationDecision::Reinforce
        } else {
            ConsolidationDecision::Noop
        }
    } else {
        ConsolidationDecision::Add
    }
}

/// Applies one REINFORCE nudge, clamped to `1.0`.
#[must_use]
pub fn reinforced_importance(current: Decimal) -> Decimal {
    (current + reinforce_step()).min(Decimal::ONE)
}
