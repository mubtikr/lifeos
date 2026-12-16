//! SQLx repository for the three memory tiers. Every statement is tenant
//! scoped by `user_id` (Doc 06 §2.4-10; Doc 08 §4 Rust laws).

use std::collections::HashMap;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::memory::ports::{
    CoreBlock, EpisodeDraft, FactEdit, FactSearchQuery, KnowledgeChunkHit, MemoryRepository,
    NewFactRecord, RankedFactHit, SimilarFact, StoredFact,
};
use lifeos_domain::memory::fact::default_importance;
use lifeos_domain::memory::rank::{memory_rank, rrf_score};
use lifeos_domain::memory::{MemoryError, Provenance, SourceModality};
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

use super::hybrid_search::{
    chunk_lexical_ranks_sql, chunk_vector_ranks_sql, fact_lexical_ranks_sql, fact_vector_ranks_sql,
    search_facts_list_sql, vector_literal, LEXICAL_CANDIDATE_CAP, VECTOR_CANDIDATE_CAP,
};

const FACT_COLUMNS_RETURNING: &str =
    "id, user_id, pillar_key, fact_text, importance, valid_from, valid_until, superseded_by, \
     source_modality, source_device_id, participants, raw_media_purged_at, created_at, updated_at";

#[derive(sqlx::FromRow)]
struct FactRow {
    id: Uuid,
    user_id: Uuid,
    pillar_key: Option<String>,
    fact_text: String,
    importance: Option<Decimal>,
    valid_from: DateTime<Utc>,
    valid_until: Option<DateTime<Utc>>,
    superseded_by: Option<Uuid>,
    source_modality: Option<String>,
    source_device_id: Option<Uuid>,
    participants: Vec<String>,
    raw_media_purged_at: Option<DateTime<Utc>>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
}

impl FactRow {
    fn into_fact(self) -> StoredFact {
        let modality = self
            .source_modality
            .as_deref()
            .and_then(SourceModality::parse)
            .unwrap_or(SourceModality::Chat);
        StoredFact {
            id: self.id,
            user_id: self.user_id,
            pillar_key: self.pillar_key,
            fact_text: self.fact_text,
            importance: self.importance.unwrap_or_else(default_importance),
            valid_from: self.valid_from,
            valid_until: self.valid_until,
            superseded_by: self.superseded_by,
            provenance: Provenance {
                source_modality: modality,
                source_device_id: self.source_device_id,
                participants: self.participants,
                raw_media_purged_at: self.raw_media_purged_at,
            },
            created_at: self.created_at,
            updated_at: self.updated_at,
        }
    }
}

#[derive(sqlx::FromRow)]
struct RankedFactRow {
    #[sqlx(flatten)]
    fact: FactRow,
    memory_rank: Decimal,
}

#[derive(sqlx::FromRow)]
struct SimilarRow {
    #[sqlx(flatten)]
    fact: FactRow,
    similarity: Decimal,
}

#[derive(sqlx::FromRow)]
struct FactRankRow {
    id: Uuid,
    importance: f64,
    created_at: DateTime<Utc>,
    r: i64,
}

#[derive(sqlx::FromRow)]
struct ChunkRankRow {
    id: Uuid,
    knowledge_item_id: Uuid,
    content: String,
    r: i64,
}

fn rank_from_row(row: i64) -> Option<u32> {
    if row <= 0 {
        return None;
    }
    Some(u32::try_from(row).unwrap_or(u32::MAX))
}

/// PostgreSQL-backed memory repository.
pub struct PgMemoryRepository {
    pool: PgPool,
}

impl PgMemoryRepository {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    async fn hybrid_search_facts(
        &self,
        query: &FactSearchQuery,
        query_text: &str,
        embedding: &[f32],
        historical: bool,
        modality: Option<&'static str>,
    ) -> Result<Vec<RankedFactHit>, MemoryError> {
        let vector = vector_literal(embedding);
        let vector_rows = self
            .vector_fact_ranks(query, &vector, historical, modality)
            .await?;
        let lexical_rows: Vec<FactRankRow> = sqlx::query_as(fact_lexical_ranks_sql())
            .bind(query.user_id)
            .bind(query_text)
            .bind(historical)
            .bind(query.pillar_key.as_deref())
            .bind(modality)
            .bind(LEXICAL_CANDIDATE_CAP)
            .fetch_all(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        let mut vec_rank: HashMap<Uuid, u32> = HashMap::new();
        let mut lex_rank: HashMap<Uuid, u32> = HashMap::new();
        let mut info: HashMap<Uuid, (f64, DateTime<Utc>)> = HashMap::new();
        for row in vector_rows.iter().chain(lexical_rows.iter()) {
            info.entry(row.id)
                .or_insert((row.importance, row.created_at));
        }
        for row in &vector_rows {
            if let Some(rank) = rank_from_row(row.r) {
                vec_rank.insert(row.id, rank);
            }
        }
        for row in &lexical_rows {
            if let Some(rank) = rank_from_row(row.r) {
                lex_rank.insert(row.id, rank);
            }
        }
        let now = Utc::now();
        let mut ranked: Vec<(Decimal, Uuid)> = info
            .iter()
            .map(|(id, (importance_raw, created_at))| {
                let rrf = rrf_score(vec_rank.get(id).copied(), lex_rank.get(id).copied());
                let importance =
                    Decimal::from_f64_retain(*importance_raw).unwrap_or_else(default_importance);
                (memory_rank(rrf, importance, *created_at, now), *id)
            })
            .collect();
        ranked.sort_by(|a, b| b.0.cmp(&a.0).then_with(|| a.1.cmp(&b.1)));
        let limit = usize::try_from(query.limit).unwrap_or(0);
        ranked.truncate(limit);
        if ranked.is_empty() {
            return Ok(Vec::new());
        }
        let ids: Vec<Uuid> = ranked.iter().map(|(_, id)| *id).collect();
        let sql = format!(
            "SELECT {FACT_COLUMNS_RETURNING} FROM memory_facts \
             WHERE user_id = $1::uuid AND id = ANY($2)"
        );
        let rows: Vec<FactRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(query.user_id)
            .bind(&ids)
            .fetch_all(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        let mut fetched: HashMap<Uuid, StoredFact> = rows
            .into_iter()
            .map(|row| {
                let fact = row.into_fact();
                (fact.id, fact)
            })
            .collect();
        Ok(ranked
            .into_iter()
            .filter_map(|(rank, id)| {
                fetched.remove(&id).map(|fact| RankedFactHit {
                    fact,
                    memory_rank: rank,
                })
            })
            .collect())
    }

    /// Vector-side candidate ranks. The query runs in a short transaction
    /// with `plan_cache_mode = force_custom_plan`: PostgreSQL otherwise
    /// switches a cached statement to a generic plan after 5 executions where
    /// the bound query vector is opaque, losing the index-ordered plan
    /// (~53 ms vs ~4 ms per query, reproduced in the TASK-406 tests).
    async fn vector_fact_ranks(
        &self,
        query: &FactSearchQuery,
        vector: &str,
        historical: bool,
        modality: Option<&'static str>,
    ) -> Result<Vec<FactRankRow>, MemoryError> {
        let mut tx = self.pool.begin().await.map_err(MemoryError::store)?;
        sqlx::query("SET LOCAL plan_cache_mode = force_custom_plan")
            .execute(&mut *tx)
            .await
            .map_err(MemoryError::store)?;
        let rows: Vec<FactRankRow> = sqlx::query_as(fact_vector_ranks_sql())
            .bind(query.user_id)
            .bind(vector)
            .bind(historical)
            .bind(query.pillar_key.as_deref())
            .bind(modality)
            .bind(VECTOR_CANDIDATE_CAP)
            .fetch_all(&mut *tx)
            .await
            .map_err(MemoryError::store)?;
        tx.commit().await.map_err(MemoryError::store)?;
        Ok(rows)
    }

    /// Vector-side candidate ranks for Tier-3 knowledge chunks (same custom
    /// plan guard as [`Self::vector_fact_ranks`]).
    async fn vector_chunk_ranks(
        &self,
        query: &FactSearchQuery,
        vector: &str,
    ) -> Result<Vec<ChunkRankRow>, MemoryError> {
        let mut tx = self.pool.begin().await.map_err(MemoryError::store)?;
        sqlx::query("SET LOCAL plan_cache_mode = force_custom_plan")
            .execute(&mut *tx)
            .await
            .map_err(MemoryError::store)?;
        let rows: Vec<ChunkRankRow> = sqlx::query_as(chunk_vector_ranks_sql())
            .bind(query.user_id)
            .bind(vector)
            .bind(VECTOR_CANDIDATE_CAP)
            .fetch_all(&mut *tx)
            .await
            .map_err(MemoryError::store)?;
        tx.commit().await.map_err(MemoryError::store)?;
        Ok(rows)
    }
}

#[async_trait]
impl MemoryRepository for PgMemoryRepository {
    async fn insert_fact(&self, record: NewFactRecord) -> Result<StoredFact, MemoryError> {
        let embedding = vector_literal(&record.embedding);
        let sql = format!(
            "INSERT INTO memory_facts \
               (user_id, pillar_key, fact_text, embedding, importance, source_modality, \
                source_device_id, participants, raw_media_purged_at) \
             VALUES ($1::uuid, $2, $3, $4::vector, $5, $6, $7, $8, $9) \
             RETURNING {FACT_COLUMNS_RETURNING}"
        );
        let row: FactRow = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(record.user_id)
            .bind(record.pillar_key.as_deref())
            .bind(&record.fact_text)
            .bind(&embedding)
            .bind(record.importance)
            .bind(record.source_modality.as_str())
            .bind(record.source_device_id)
            .bind(&record.participants)
            .bind(record.raw_media_purged_at)
            .fetch_one(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        Ok(row.into_fact())
    }

    async fn get_fact(&self, user_id: Uuid, id: Uuid) -> Result<Option<StoredFact>, MemoryError> {
        let sql = format!(
            "SELECT {FACT_COLUMNS_RETURNING} FROM memory_facts \
             WHERE user_id = $1::uuid AND id = $2::uuid"
        );
        let row: Option<FactRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(id)
            .fetch_optional(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        Ok(row.map(FactRow::into_fact))
    }

    async fn search_facts(
        &self,
        query: &FactSearchQuery,
    ) -> Result<Vec<RankedFactHit>, MemoryError> {
        let historical = matches!(
            query.scope,
            lifeos_application::memory::ports::FactScope::Historical
        );
        let modality = query.source_modality.map(SourceModality::as_str);
        let (Some(query_text), Some(embedding)) = (&query.query_text, &query.query_embedding)
        else {
            let rows: Vec<RankedFactRow> = sqlx::query_as(search_facts_list_sql())
                .bind(query.user_id)
                .bind(historical)
                .bind(query.pillar_key.as_deref())
                .bind(modality)
                .bind(query.limit)
                .fetch_all(&self.pool)
                .await
                .map_err(MemoryError::store)?;
            return Ok(rows
                .into_iter()
                .map(|row| RankedFactHit {
                    fact: row.fact.into_fact(),
                    memory_rank: row.memory_rank,
                })
                .collect());
        };
        self.hybrid_search_facts(query, query_text, embedding, historical, modality)
            .await
    }

    async fn search_chunks(
        &self,
        query: &FactSearchQuery,
    ) -> Result<Vec<KnowledgeChunkHit>, MemoryError> {
        let (Some(query_text), Some(embedding)) = (&query.query_text, &query.query_embedding)
        else {
            return Ok(Vec::new());
        };
        let vector = vector_literal(embedding);
        let vector_rows = self.vector_chunk_ranks(query, &vector).await?;
        let lexical_rows: Vec<ChunkRankRow> = sqlx::query_as(chunk_lexical_ranks_sql())
            .bind(query.user_id)
            .bind(query_text)
            .bind(LEXICAL_CANDIDATE_CAP)
            .fetch_all(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        let mut vec_rank: HashMap<Uuid, u32> = HashMap::new();
        let mut lex_rank: HashMap<Uuid, u32> = HashMap::new();
        let mut content: HashMap<Uuid, (Uuid, String)> = HashMap::new();
        for row in vector_rows.iter().chain(lexical_rows.iter()) {
            content
                .entry(row.id)
                .or_insert_with(|| (row.knowledge_item_id, row.content.clone()));
        }
        for row in &vector_rows {
            if let Some(rank) = rank_from_row(row.r) {
                vec_rank.insert(row.id, rank);
            }
        }
        for row in &lexical_rows {
            if let Some(rank) = rank_from_row(row.r) {
                lex_rank.insert(row.id, rank);
            }
        }
        let mut chunks: Vec<KnowledgeChunkHit> = content
            .into_iter()
            .map(|(id, (knowledge_item_id, text))| {
                let rank =
                    rrf_score(vec_rank.get(&id).copied(), lex_rank.get(&id).copied()).round_dp(6);
                KnowledgeChunkHit {
                    id,
                    knowledge_item_id,
                    content: text,
                    memory_rank: rank,
                }
            })
            .collect();
        chunks.sort_by(|a, b| {
            b.memory_rank
                .cmp(&a.memory_rank)
                .then_with(|| a.id.cmp(&b.id))
        });
        let limit = usize::try_from(query.limit).unwrap_or(0);
        chunks.truncate(limit);
        Ok(chunks)
    }

    async fn update_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
        edit: &FactEdit,
    ) -> Result<Option<StoredFact>, MemoryError> {
        let sql = format!(
            "UPDATE memory_facts SET \
               fact_text = COALESCE($3, fact_text), \
               pillar_key = CASE WHEN $4 THEN $5 ELSE pillar_key END, \
               importance = COALESCE($6, importance), \
               updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid \
             RETURNING {FACT_COLUMNS_RETURNING}"
        );
        let row: Option<FactRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(id)
            .bind(edit.fact_text.as_deref())
            .bind(edit.set_pillar)
            .bind(edit.pillar_key.as_deref())
            .bind(edit.importance)
            .fetch_optional(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        Ok(row.map(FactRow::into_fact))
    }

    async fn delete_fact(&self, user_id: Uuid, id: Uuid) -> Result<bool, MemoryError> {
        let result =
            sqlx::query("DELETE FROM memory_facts WHERE user_id = $1::uuid AND id = $2::uuid")
                .bind(user_id)
                .bind(id)
                .execute(&self.pool)
                .await
                .map_err(MemoryError::store)?;
        Ok(result.rows_affected() > 0)
    }

    async fn latest_core_block(&self, user_id: Uuid) -> Result<Option<CoreBlock>, MemoryError> {
        let row: Option<(String, i32, DateTime<Utc>)> = sqlx::query_as(
            "SELECT content_md, token_count, updated_at FROM memory_core_blocks \
             WHERE user_id = $1::uuid ORDER BY created_at DESC, id DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        Ok(row.map(|(content_md, token_count, updated_at)| CoreBlock {
            content_md,
            token_count,
            updated_at,
        }))
    }

    async fn save_core_block(
        &self,
        user_id: Uuid,
        content_md: &str,
        token_count: i32,
    ) -> Result<CoreBlock, MemoryError> {
        let updated: Option<(String, i32, DateTime<Utc>)> = sqlx::query_as(
            "UPDATE memory_core_blocks SET content_md = $2, token_count = $3, updated_at = NOW() \
             WHERE id = (SELECT id FROM memory_core_blocks WHERE user_id = $1::uuid \
                         ORDER BY created_at DESC, id DESC LIMIT 1) \
             RETURNING content_md, token_count, updated_at",
        )
        .bind(user_id)
        .bind(content_md)
        .bind(token_count)
        .fetch_optional(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        if let Some((content_md, token_count, updated_at)) = updated {
            return Ok(CoreBlock {
                content_md,
                token_count,
                updated_at,
            });
        }
        let inserted: (String, i32, DateTime<Utc>) = sqlx::query_as(
            "INSERT INTO memory_core_blocks (user_id, content_md, token_count) \
             VALUES ($1::uuid, $2, $3) RETURNING content_md, token_count, updated_at",
        )
        .bind(user_id)
        .bind(content_md)
        .bind(token_count)
        .fetch_one(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        Ok(CoreBlock {
            content_md: inserted.0,
            token_count: inserted.1,
            updated_at: inserted.2,
        })
    }

    async fn top_similar(
        &self,
        user_id: Uuid,
        fact_id: Uuid,
        limit: i64,
    ) -> Result<Vec<SimilarFact>, MemoryError> {
        // Only facts predating the candidate (by transaction time, id as
        // tiebreak) are consolidation neighbours: a newer fact must never be
        // superseded or reinforced by an older near-duplicate processed first.
        let sql = "WITH cand AS ( \
                     SELECT embedding, created_at, id FROM memory_facts \
                     WHERE user_id = $1::uuid AND id = $2::uuid AND embedding IS NOT NULL \
                   ) \
                   SELECT f.id, f.user_id, f.pillar_key, f.fact_text, f.importance, f.valid_from, \
                          f.valid_until, f.superseded_by, f.source_modality, f.source_device_id, \
                          f.participants, f.raw_media_purged_at, f.created_at, f.updated_at, \
                          (1.0 - (f.embedding <=> c.embedding))::numeric(9,6) AS similarity \
                   FROM memory_facts f JOIN cand c ON TRUE \
                   WHERE f.user_id = $1::uuid AND f.id <> $2::uuid \
                     AND f.valid_until IS NULL AND f.embedding IS NOT NULL \
                     AND (f.created_at < c.created_at OR (f.created_at = c.created_at AND f.id < c.id)) \
                   ORDER BY f.embedding <=> c.embedding ASC, f.id ASC \
                   LIMIT $3";
        let rows: Vec<SimilarRow> = sqlx::query_as(sql)
            .bind(user_id)
            .bind(fact_id)
            .bind(limit)
            .fetch_all(&self.pool)
            .await
            .map_err(MemoryError::store)?;
        Ok(rows
            .into_iter()
            .map(|row| SimilarFact {
                fact: row.fact.into_fact(),
                similarity: row.similarity,
            })
            .collect())
    }

    async fn supersede_fact(
        &self,
        user_id: Uuid,
        old_id: Uuid,
        new_id: Uuid,
    ) -> Result<(), MemoryError> {
        let mut tx = self.pool.begin().await.map_err(MemoryError::store)?;
        sqlx::query(
            "UPDATE memory_facts SET valid_until = NOW(), superseded_by = $3::uuid, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid AND valid_until IS NULL",
        )
        .bind(user_id)
        .bind(old_id)
        .bind(new_id)
        .execute(&mut *tx)
        .await
        .map_err(MemoryError::store)?;
        sqlx::query(
            "INSERT INTO memory_edges (user_id, from_fact_id, to_fact_id, relation_type, valid_from) \
             VALUES ($1::uuid, $2::uuid, $3::uuid, 'supersedes', NOW())",
        )
        .bind(user_id)
        .bind(new_id)
        .bind(old_id)
        .execute(&mut *tx)
        .await
        .map_err(MemoryError::store)?;
        tx.commit().await.map_err(MemoryError::store)?;
        Ok(())
    }

    async fn reinforce_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
        importance: Decimal,
    ) -> Result<(), MemoryError> {
        sqlx::query(
            "UPDATE memory_facts SET importance = $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2::uuid",
        )
        .bind(user_id)
        .bind(id)
        .bind(importance)
        .execute(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        Ok(())
    }

    async fn recent_fact_ids(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, MemoryError> {
        sqlx::query_scalar(
            "SELECT id FROM memory_facts WHERE user_id = $1::uuid AND valid_until IS NULL \
             AND created_at >= $2 ORDER BY created_at ASC, id ASC",
        )
        .bind(user_id)
        .bind(since)
        .fetch_all(&self.pool)
        .await
        .map_err(MemoryError::store)
    }

    async fn users_with_recent_facts(
        &self,
        since: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, MemoryError> {
        // System-level scheduler fan-out (same shape as the connector
        // registrations `list_all`): returns only opaque user ids so the
        // off-peak runtime can enqueue one tenanted ConsolidationJob per user.
        sqlx::query_scalar(
            "SELECT DISTINCT user_id FROM memory_facts WHERE created_at >= $1 ORDER BY user_id",
        )
        .bind(since)
        .fetch_all(&self.pool)
        .await
        .map_err(MemoryError::store)
    }

    async fn transcript_days_before(
        &self,
        user_id: Uuid,
        cutoff: DateTime<Utc>,
    ) -> Result<Vec<EpisodeDraft>, MemoryError> {
        let rows: Vec<(DateTime<Utc>, String, i64)> = sqlx::query_as(
            "WITH days AS ( \
               SELECT date_trunc('day', m.created_at) AS day_start, \
                      MIN(m.created_at) AS period_start, \
                      MAX(m.created_at) + INTERVAL '1 second' AS period_end, \
                      string_agg( \
                        LEFT(COALESCE(NULLIF(m.summary_json->>'summary', ''), m.summary_json::text), 240), \
                        ' | ' ORDER BY m.created_at ASC, m.id ASC \
                      ) AS summary_text, \
                      COUNT(*) AS transcript_count \
               FROM meeting_transcripts m \
               WHERE m.user_id = $1::uuid AND m.created_at < $2 \
               GROUP BY date_trunc('day', m.created_at) \
             ) \
             SELECT d.day_start, d.summary_text, d.transcript_count \
             FROM days d \
             WHERE NOT EXISTS ( \
               SELECT 1 FROM memory_episodes e \
               WHERE e.user_id = $1::uuid AND e.period_start = d.day_start \
             ) \
             ORDER BY d.day_start ASC",
        )
        .bind(user_id)
        .bind(cutoff)
        .fetch_all(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        Ok(rows
            .into_iter()
            .map(|(day_start, summary_text, transcript_count)| EpisodeDraft {
                period_start: day_start,
                period_end: day_start + chrono::Duration::days(1),
                summary_text,
                transcript_count,
            })
            .collect())
    }

    async fn insert_episode(
        &self,
        user_id: Uuid,
        draft: &EpisodeDraft,
        embedding: Option<Vec<f32>>,
    ) -> Result<(), MemoryError> {
        let literal = embedding.as_deref().map(vector_literal);
        sqlx::query(
            "INSERT INTO memory_episodes \
               (user_id, period_start, period_end, summary_text, source_modality, embedding) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6::vector)",
        )
        .bind(user_id)
        .bind(draft.period_start)
        .bind(draft.period_end)
        .bind(&draft.summary_text)
        .bind(SourceModality::RoomMic.as_str())
        .bind(literal.as_deref())
        .execute(&self.pool)
        .await
        .map_err(MemoryError::store)?;
        Ok(())
    }
}
