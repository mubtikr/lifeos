//! 3-Tier Bi-Temporal Hybrid AI Memory Engine domain (TASK-406, Doc 04 §5).
//!
//! Pure, zero-IO types and deterministic algorithms: fact validation and
//! provenance, RRF + importance + recency rank math, the script-aware token
//! estimator with the 5,500-token split, the deterministic Context Assembler
//! and the Sleep-Time Consolidation decision arms.

pub mod assembler;
pub mod consolidation;
pub mod error;
pub mod fact;
pub mod rank;
pub mod tokens;

pub use assembler::{assemble, AssembledContext, AssemblerInput, RankedFact};
pub use consolidation::{decide, reinforced_importance, ConsolidationDecision};
pub use error::MemoryError;
pub use fact::{
    default_importance, normalize_participants, validate_fact_text, validate_importance,
    Provenance, SourceModality, MAX_FACT_CHARS,
};
pub use tokens::{
    clip_to_budget, estimate_tokens, CORE_BLOCK_TOKEN_BUDGET, HYBRID_FACTS_TOKEN_BUDGET,
    MODULE_SNAPSHOT_TOKEN_BUDGET, RECENT_TURNS_TOKEN_BUDGET, TOTAL_CONTEXT_TOKEN_BUDGET,
};

#[cfg(test)]
mod tests;
