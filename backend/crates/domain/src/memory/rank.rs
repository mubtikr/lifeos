//! Hybrid retrieval rank math (Doc 04 §5.7-2):
//! `MemoryRank = RRF(pgvector_HNSW_Rank, Postgres_tsvector_GIN_Rank) *
//! ImportanceWeight * RecencyDecay(last_accessed_at)`.
//!
//! The repo schema has no `last_accessed_at` column yet, so recency anchors
//! on `memory_facts.created_at` (plan D7); the function takes an explicit
//! timestamp so the anchor can be swapped at the SQL boundary later.

use chrono::{DateTime, Utc};
use rust_decimal::Decimal;

/// Standard Reciprocal Rank Fusion constant.
pub const RRF_K: u32 = 60;

/// Recency half-life scale in days (`decay = 1 / (1 + days / tau)`).
pub const RECENCY_TAU_DAYS: i64 = 14;

/// Rank-point bonus awarded to Tier-2 facts over Tier-3 knowledge chunks at
/// equal RRF input (plan D15).
#[must_use]
pub fn fact_rank_bonus() -> Decimal {
    Decimal::ONE
}

/// One side of the RRF sum for an optional rank (1-based).
#[must_use]
pub fn rrf_component(rank: Option<u32>, k: u32) -> Decimal {
    rank.map_or(Decimal::ZERO, |rank| {
        Decimal::ONE / (Decimal::from(rank) + Decimal::from(k))
    })
}

/// Reciprocal Rank Fusion of the vector and lexical ranks.
#[must_use]
pub fn rrf_score(vec_rank: Option<u32>, lex_rank: Option<u32>) -> Decimal {
    rrf_component(vec_rank, RRF_K) + rrf_component(lex_rank, RRF_K)
}

/// `0.5 + 0.5 * importance` — keeps importance a bounded multiplier.
#[must_use]
pub fn importance_weight(importance: Decimal) -> Decimal {
    let clamped = importance.max(Decimal::ZERO).min(Decimal::ONE);
    Decimal::new(5, 1) + Decimal::new(5, 1) * clamped
}

/// `1 / (1 + days / 14)` — monotone decreasing in age, bounded in `(0, 1]`.
#[must_use]
pub fn recency_decay(created_at: DateTime<Utc>, now: DateTime<Utc>) -> Decimal {
    let seconds = (now - created_at).num_seconds().max(0);
    let days = Decimal::from(seconds) / Decimal::from(86_400);
    Decimal::ONE / (Decimal::ONE + days / Decimal::from(RECENCY_TAU_DAYS))
}

/// Full weighted memory rank, rounded to 6 decimal places.
#[must_use]
pub fn memory_rank(
    rrf: Decimal,
    importance: Decimal,
    created_at: DateTime<Utc>,
    now: DateTime<Utc>,
) -> Decimal {
    ((rrf + fact_rank_bonus()) * importance_weight(importance) * recency_decay(created_at, now))
        .round_dp(6)
}
