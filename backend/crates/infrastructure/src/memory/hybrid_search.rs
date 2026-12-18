//! Hybrid retrieval SQL + pure rank fusion (Doc 04 §5.7-2).
//!
//! PostgreSQL returns two small, index-driven candidate sets per query — the
//! pgvector HNSW nearest neighbours (`ORDER BY embedding <=> query LIMIT n`,
//! plan D8 casts the bound text literal with `::text::vector` once in the
//! statement) and the tsvector GIN lexical matches (`tsv @@ tsquery
//! ORDER BY ts_rank DESC LIMIT n`). The repository assigns the 1-based ranks
//! in Rust, fuses them with Reciprocal Rank Fusion via the pure domain
//! `lifeos_domain::memory::rank` functions, applies importance × recency
//! decay and hydrates only the final top-K rows. Keeping the candidate sets
//! capped avoids a full vector scan and sidesteps PostgreSQL mis-estimating
//! CTE cardinalities into nested-loop re-scans.
//!
//! Lexical matching runs on `lifeos_normalize_arabic(fact_text)` so Arabic
//! alef/ya/ta-marbuta variants, diacritics and Arabic-Indic digits normalize
//! deterministically on both the indexed document and the query.

/// Maximum vector candidates pulled from the HNSW ordering.
pub const VECTOR_CANDIDATE_CAP: i64 = 100;
/// Maximum lexical candidates pulled from the GIN ordering.
pub const LEXICAL_CANDIDATE_CAP: i64 = 100;

/// Formats an embedding as a pgvector text literal `[v0,v1,…]`.
#[must_use]
pub fn vector_literal(vector: &[f32]) -> String {
    use std::fmt::Write as _;
    let mut out = String::with_capacity(vector.len() * 10 + 2);
    out.push('[');
    for (index, value) in vector.iter().enumerate() {
        if index > 0 {
            out.push(',');
        }
        // `{:?}` (f32) round-trips shortest finite decimal form.
        let _ = write!(out, "{value:?}");
    }
    out.push(']');
    out
}

/// Vector-side candidates for `memory_facts`, ranked by cosine distance.
/// Binds: `$1` user id, `$2` query vector literal, `$3` historical bool,
/// `$4` pillar filter (nullable), `$5` modality filter (nullable), `$6` cap.
#[must_use]
pub const fn fact_vector_ranks_sql() -> &'static str {
    "WITH nearest AS ( \
       SELECT f.id, f.importance, f.created_at, f.pillar_key, f.source_modality, \
              (f.embedding <=> $2::text::vector) AS dist \
       FROM memory_facts f \
       WHERE f.user_id = $1::uuid \
         AND f.deleted_at IS NULL \
         AND (($3::bool AND f.valid_until IS NOT NULL) OR (NOT $3::bool AND f.valid_until IS NULL)) \
         AND ($4::text IS NULL OR f.pillar_key = $4) \
         AND ($5::text IS NULL OR f.source_modality = $5) \
         AND f.embedding IS NOT NULL \
       ORDER BY f.embedding <=> $2::text::vector \
       LIMIT $6 \
     ) \
     SELECT id, COALESCE(importance, 0.5)::float8 AS importance, created_at, \
            pillar_key, source_modality, \
            ROW_NUMBER() OVER (ORDER BY dist ASC, id ASC) AS r \
     FROM nearest ORDER BY r"
}

/// Lexical-side candidates for `memory_facts`, ranked by `ts_rank`.
/// Binds: `$1` user id, `$2` query text, `$3` historical bool,
/// `$4` pillar filter (nullable), `$5` modality filter (nullable), `$6` cap.
#[must_use]
pub const fn fact_lexical_ranks_sql() -> &'static str {
    "WITH matches AS ( \
       SELECT f.id, f.importance, f.created_at, f.pillar_key, f.source_modality, \
              ts_rank( \
                to_tsvector('simple', lifeos_normalize_arabic(f.fact_text)), \
                websearch_to_tsquery('simple', lifeos_normalize_arabic($2::text)) \
              ) AS score \
       FROM memory_facts f \
       WHERE f.user_id = $1::uuid \
         AND f.deleted_at IS NULL \
         AND (($3::bool AND f.valid_until IS NOT NULL) OR (NOT $3::bool AND f.valid_until IS NULL)) \
         AND ($4::text IS NULL OR f.pillar_key = $4) \
         AND ($5::text IS NULL OR f.source_modality = $5) \
         AND to_tsvector('simple', lifeos_normalize_arabic(f.fact_text)) \
             @@ websearch_to_tsquery('simple', lifeos_normalize_arabic($2::text)) \
       ORDER BY score DESC \
       LIMIT $6 \
     ) \
     SELECT id, COALESCE(importance, 0.5)::float8 AS importance, created_at, \
            pillar_key, source_modality, \
            ROW_NUMBER() OVER (ORDER BY score DESC, id ASC) AS r \
     FROM matches ORDER BY r"
}

/// Vector-side candidates for Tier-3 `knowledge_chunks`. Binds:
/// `$1` user id, `$2` query vector literal, `$3` cap.
#[must_use]
pub const fn chunk_vector_ranks_sql() -> &'static str {
    "WITH nearest AS ( \
       SELECT c.id, c.knowledge_item_id, c.content, (c.embedding <=> $2::text::vector) AS dist \
       FROM knowledge_chunks c \
       WHERE c.user_id = $1::uuid AND c.embedding IS NOT NULL \
       ORDER BY c.embedding <=> $2::text::vector \
       LIMIT $3 \
     ) \
     SELECT id, knowledge_item_id, content, \
            ROW_NUMBER() OVER (ORDER BY dist ASC, id ASC) AS r \
     FROM nearest ORDER BY r"
}

/// Lexical-side candidates for Tier-3 `knowledge_chunks`. Binds:
/// `$1` user id, `$2` query text, `$3` cap.
#[must_use]
pub const fn chunk_lexical_ranks_sql() -> &'static str {
    "WITH matches AS ( \
       SELECT c.id, c.knowledge_item_id, c.content, \
              ts_rank(c.tsv, websearch_to_tsquery('simple', $2::text)) AS score \
       FROM knowledge_chunks c \
       WHERE c.user_id = $1::uuid \
         AND c.tsv @@ websearch_to_tsquery('simple', $2::text) \
       ORDER BY score DESC \
       LIMIT $3 \
     ) \
     SELECT id, knowledge_item_id, content, \
            ROW_NUMBER() OVER (ORDER BY score DESC, id ASC) AS r \
     FROM matches ORDER BY r"
}

/// Recency listing SQL for an empty query (no fusion). Binds:
/// `$1` user id, `$2` historical bool, `$3` pillar filter, `$4` modality
/// filter, `$5` limit.
#[must_use]
pub const fn search_facts_list_sql() -> &'static str {
    "WITH params AS ( \
       SELECT $1::uuid AS uid, $2::bool AS historical, $3::text AS pillar, $4::text AS modality, $5::bigint AS lim \
     ) \
     SELECT f.id, f.user_id, f.pillar_key, f.fact_text, f.importance, f.valid_from, \
            f.valid_until, f.superseded_by, f.source_modality, f.source_device_id, f.participants, \
            f.raw_media_purged_at, f.created_at, f.updated_at, f.deleted_at, f.source_title, \
            f.source_excerpt, d.device_name AS source_device_name, \
            ((0.5 + 0.5 * COALESCE(f.importance, 0.5)) \
              * (1.0 / (1.0 + (GREATEST(EXTRACT(EPOCH FROM (NOW() - f.created_at)), 0) / 86400.0) / 14.0)))::numeric(18,6) AS memory_rank \
     FROM memory_facts f \
     LEFT JOIN devices d ON d.id = f.source_device_id AND d.user_id = f.user_id, params p \
     WHERE f.user_id = p.uid \
       AND f.deleted_at IS NULL \
       AND ((p.historical AND f.valid_until IS NOT NULL) OR (NOT p.historical AND f.valid_until IS NULL)) \
       AND (p.pillar IS NULL OR f.pillar_key = p.pillar) \
       AND (p.modality IS NULL OR f.source_modality = p.modality) \
     ORDER BY f.created_at DESC, f.id ASC \
     LIMIT (SELECT lim FROM params)"
}
