//! 3-Tier Bi-Temporal Hybrid AI Memory use cases (TASK-406, Doc 04 §5).
//!
//! Coordinates the pure domain algorithms (rank math, token budget,
//! deterministic assembler, consolidation decision) over the tenanted ports.

use std::sync::Arc;

use chrono::{DateTime, Duration, Utc};
use lifeos_domain::memory::assembler::{assemble, AssembledContext, AssemblerInput, RankedFact};
use lifeos_domain::memory::consolidation::{decide, reinforced_importance, ConsolidationDecision};
use lifeos_domain::memory::fact::{
    default_importance, normalize_participants, validate_fact_text, validate_importance,
    SourceModality,
};
use lifeos_domain::memory::tokens::{
    estimate_tokens, CORE_BLOCK_TOKEN_BUDGET, TOTAL_CONTEXT_TOKEN_BUDGET,
};
use lifeos_domain::memory::MemoryError;
use rust_decimal::Decimal;
use uuid::Uuid;

use super::ports::{
    CoreBlock, Embedder, EpisodeDraft, FactEdit, FactScope, FactSearchQuery, MemoryRepository,
    ModuleSnapshotReader, NewFactRecord, RankedFactHit, RecentTurnsReader, StoredFact,
    DEFAULT_SEARCH_LIMIT, EMBEDDING_DIM, MAX_SEARCH_LIMIT, RECENT_TURNS_LIMIT, SIMILAR_LIMIT,
};

/// Days of fresh facts considered on each nightly consolidation pass.
const CONSOLIDATION_LOOKBACK_DAYS: i64 = 7;
/// Raw transcripts older than this are compressed into episodes (Doc 04 §5.8).
const TRANSCRIPT_COMPRESSION_DAYS: i64 = 14;
/// Tier-3 chunk hits merged into the hybrid fact budget.
const CHUNK_HIT_LIMIT: i64 = 20;

/// All ports the memory service depends on.
pub struct MemoryPorts {
    /// Three-tier persistence.
    pub repo: Arc<dyn MemoryRepository>,
    /// Local ONNX embedding worker.
    pub embedder: Arc<dyn Embedder>,
    /// Module snapshot source for the Context Assembler.
    pub snapshots: Arc<dyn ModuleSnapshotReader>,
    /// Recent turns source for the Context Assembler.
    pub turns: Arc<dyn RecentTurnsReader>,
}

/// One fact plus its view-only fields for the API/Inspector.
#[derive(Debug, Clone, PartialEq)]
pub struct FactView {
    /// Stored fact row.
    pub fact: StoredFact,
    /// Weighted memory rank (present on list/search hits only).
    pub memory_rank: Option<Decimal>,
    /// True when the fact is pinned inside the latest Tier-1 core block.
    pub pinned_in_core: bool,
}

/// `POST /api/v1/memory/facts` command.
#[derive(Debug, Clone)]
pub struct IngestFactCommand {
    /// Optional pillar key.
    pub pillar_key: Option<String>,
    /// Fact content.
    pub fact_text: String,
    /// Optional importance (defaults to 0.5).
    pub importance: Option<Decimal>,
    /// Originating modality.
    pub source_modality: SourceModality,
    /// Originating device.
    pub source_device_id: Option<Uuid>,
    /// Participants.
    pub participants: Vec<String>,
    /// When raw media was purged.
    pub raw_media_purged_at: Option<DateTime<Utc>>,
}

/// `GET /api/v1/memory/facts` parameters (without the user id).
#[derive(Debug, Clone, Default)]
pub struct SearchMemoryQuery {
    /// Optional hybrid query text.
    pub query: Option<String>,
    /// Valid-time slice.
    pub scope: Option<FactScope>,
    /// Optional pillar filter.
    pub pillar_key: Option<String>,
    /// Optional modality filter.
    pub source_modality: Option<SourceModality>,
    /// Optional row cap.
    pub limit: Option<i64>,
}

/// `PATCH /api/v1/memory/facts/{id}` command.
#[derive(Debug, Clone, Default)]
pub struct EditFactCommand {
    /// New fact text.
    pub fact_text: Option<String>,
    /// New pillar key.
    pub pillar_key: Option<String>,
    /// When true, `pillar_key` is written (clears it when `None`).
    pub set_pillar: bool,
    /// New importance.
    pub importance: Option<Decimal>,
}

/// Counters returned by one nightly consolidation pass.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct ConsolidationReport {
    /// Facts that superseded an older near-duplicate.
    pub superseded: u32,
    /// Near-duplicates that reinforced the existing truth.
    pub reinforced: u32,
    /// Facts with no close neighbour (already stored as new).
    pub added: u32,
    /// Weaker duplicates that changed nothing.
    pub noop: u32,
    /// Episodes created by the 14-day transcript compression.
    pub episodes_created: usize,
}

/// The memory engine use-case service.
pub struct MemoryService {
    ports: MemoryPorts,
}

fn pin_marker(id: Uuid) -> String {
    format!("[fact:{id}]")
}

fn is_pinned(content: &str, id: Uuid) -> bool {
    content.contains(&pin_marker(id))
}

/// Pinned facts are stored as one markdown line: multi-line fact text is
/// collapsed so delete/edit can always remove or rewrite the whole entry.
fn single_line(text: &str) -> String {
    text.split_whitespace().collect::<Vec<_>>().join(" ")
}

fn pinned_fact_line(marker: &str, text: &str) -> String {
    format!("- {marker} {}", single_line(text))
}

fn validate_embedding(vectors: Vec<Vec<f32>>) -> Result<Vec<f32>, MemoryError> {
    let vector = vectors
        .into_iter()
        .next()
        .ok_or_else(|| MemoryError::Embedder("embedding worker returned no vectors".to_owned()))?;
    if vector.len() != EMBEDDING_DIM {
        return Err(MemoryError::Embedder(format!(
            "embedding worker returned dim {} instead of {EMBEDDING_DIM}",
            vector.len()
        )));
    }
    if !vector.iter().all(|value| value.is_finite()) {
        return Err(MemoryError::Embedder(
            "embedding worker returned a non-finite value".to_owned(),
        ));
    }
    Ok(vector)
}

impl MemoryService {
    /// Wires the use case over its ports.
    #[must_use]
    pub fn new(ports: MemoryPorts) -> Self {
        Self { ports }
    }

    /// Ingests one fact: validates, embeds locally, stores with provenance.
    ///
    /// # Errors
    ///
    /// [`MemoryError::InvalidFact`]/[`MemoryError::InvalidImportance`] on bad
    /// input, [`MemoryError::Embedder`] when the worker fails.
    pub async fn ingest_fact(
        &self,
        user_id: Uuid,
        command: IngestFactCommand,
    ) -> Result<FactView, MemoryError> {
        let fact_text = validate_fact_text(&command.fact_text)?;
        let importance =
            validate_importance(command.importance.unwrap_or_else(default_importance))?;
        let vectors = self
            .ports
            .embedder
            .embed(std::slice::from_ref(&fact_text))
            .await?;
        let embedding = validate_embedding(vectors)?;
        let stored = self
            .ports
            .repo
            .insert_fact(NewFactRecord {
                user_id,
                pillar_key: command.pillar_key.map(|p| p.trim().to_owned()),
                fact_text,
                importance,
                embedding,
                source_modality: command.source_modality,
                source_device_id: command.source_device_id,
                participants: normalize_participants(&command.participants),
                raw_media_purged_at: command.raw_media_purged_at,
            })
            .await?;
        let pinned = self.latest_core_content(user_id).await?;
        Ok(FactView {
            pinned_in_core: is_pinned(&pinned, stored.id),
            fact: stored,
            memory_rank: None,
        })
    }

    async fn latest_core_content(&self, user_id: Uuid) -> Result<String, MemoryError> {
        Ok(self
            .ports
            .repo
            .latest_core_block(user_id)
            .await?
            .map_or_else(String::new, |block| block.content_md))
    }

    async fn embed_query(&self, query: &str) -> Result<Vec<f32>, MemoryError> {
        let vectors = self.ports.embedder.embed(&[query.to_owned()]).await?;
        validate_embedding(vectors)
    }

    fn build_query(
        user_id: Uuid,
        query: &SearchMemoryQuery,
        query_embedding: Option<Vec<f32>>,
    ) -> FactSearchQuery {
        let limit = query
            .limit
            .unwrap_or(DEFAULT_SEARCH_LIMIT)
            .clamp(1, MAX_SEARCH_LIMIT);
        FactSearchQuery {
            user_id,
            query_text: query.query.as_ref().map(|text| text.trim().to_owned()),
            query_embedding,
            scope: query.scope.unwrap_or(FactScope::Current),
            pillar_key: query.pillar_key.clone(),
            source_modality: query.source_modality,
            limit,
        }
    }

    async fn search_raw(
        &self,
        user_id: Uuid,
        query: &SearchMemoryQuery,
    ) -> Result<Vec<RankedFactHit>, MemoryError> {
        let trimmed = query
            .query
            .as_deref()
            .map(str::trim)
            .filter(|text| !text.is_empty());
        let embedding = match trimmed {
            Some(text) => Some(self.embed_query(text).await?),
            None => None,
        };
        let built = Self::build_query(user_id, query, embedding);
        self.ports.repo.search_facts(&built).await
    }

    /// Lists or hybrid-searches facts (current truth by default).
    ///
    /// # Errors
    ///
    /// Propagates embedder/store failures.
    pub async fn search(
        &self,
        user_id: Uuid,
        query: &SearchMemoryQuery,
    ) -> Result<Vec<FactView>, MemoryError> {
        let hits = self.search_raw(user_id, query).await?;
        let core = self.latest_core_content(user_id).await?;
        Ok(hits
            .into_iter()
            .map(|hit| FactView {
                pinned_in_core: is_pinned(&core, hit.fact.id),
                fact: hit.fact,
                memory_rank: Some(hit.memory_rank),
            })
            .collect())
    }

    /// Loads one fact (tenancy-safe `None` when absent).
    ///
    /// # Errors
    ///
    /// Propagates store failures.
    pub async fn get_fact(&self, user_id: Uuid, id: Uuid) -> Result<Option<FactView>, MemoryError> {
        let Some(fact) = self.ports.repo.get_fact(user_id, id).await? else {
            return Ok(None);
        };
        let core = self.latest_core_content(user_id).await?;
        Ok(Some(FactView {
            pinned_in_core: is_pinned(&core, fact.id),
            fact,
            memory_rank: None,
        }))
    }

    /// Applies an edit to one fact.
    ///
    /// # Errors
    ///
    /// Validation errors, or store failures.
    pub async fn edit_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
        command: &EditFactCommand,
    ) -> Result<Option<FactView>, MemoryError> {
        let fact_text = match command.fact_text.as_deref() {
            Some(raw) => Some(validate_fact_text(raw)?),
            None => None,
        };
        let importance = match command.importance {
            Some(value) => Some(validate_importance(value)?),
            None => None,
        };
        let pinned_next = match fact_text.as_deref() {
            Some(text) => self.pinned_rewrite(user_id, id, text).await?,
            None => None,
        };
        let edit = FactEdit {
            fact_text,
            pillar_key: command.pillar_key.as_ref().map(|p| p.trim().to_owned()),
            set_pillar: command.set_pillar,
            importance,
        };
        let Some(fact) = self.ports.repo.update_fact(user_id, id, &edit).await? else {
            return Ok(None);
        };
        if let Some(next) = pinned_next {
            let tokens = i32::try_from(estimate_tokens(&next)).unwrap_or(i32::MAX);
            self.ports
                .repo
                .save_core_block(user_id, &next, tokens)
                .await?;
        }
        let core = self.latest_core_content(user_id).await?;
        Ok(Some(FactView {
            pinned_in_core: is_pinned(&core, fact.id),
            fact,
            memory_rank: None,
        }))
    }

    /// Deletes one fact; true when a row was removed.
    ///
    /// # Errors
    ///
    /// Propagates store failures.
    pub async fn delete_fact(&self, user_id: Uuid, id: Uuid) -> Result<bool, MemoryError> {
        let removed = self.ports.repo.delete_fact(user_id, id).await?;
        if removed {
            self.remove_pinned_line(user_id, id).await?;
        }
        Ok(removed)
    }

    /// Pins one current fact into the Tier-1 core block (≤ 800 tokens).
    ///
    /// # Errors
    ///
    /// [`MemoryError::NotFound`] when absent, [`MemoryError::InvalidFact`] for
    /// superseded facts, [`MemoryError::CoreBudgetExceeded`] on overflow.
    pub async fn pin_fact(&self, user_id: Uuid, id: Uuid) -> Result<FactView, MemoryError> {
        let fact = self.require_fact(user_id, id).await?;
        if !fact.is_current() {
            return Err(MemoryError::InvalidFact(
                "superseded facts cannot be pinned".to_owned(),
            ));
        }
        let existing = self.ports.repo.latest_core_block(user_id).await?;
        let content = existing.map_or_else(String::new, |block| block.content_md);
        if is_pinned(&content, id) {
            return Ok(FactView {
                fact,
                memory_rank: None,
                pinned_in_core: true,
            });
        }
        let line = pinned_fact_line(&pin_marker(id), &fact.fact_text);
        let next = if content.trim().is_empty() {
            line
        } else {
            format!("{}\n{line}", content.trim_end())
        };
        let tokens = estimate_tokens(&next);
        if tokens > CORE_BLOCK_TOKEN_BUDGET {
            return Err(MemoryError::CoreBudgetExceeded(format!(
                "pinning would use {tokens} tokens (budget {CORE_BLOCK_TOKEN_BUDGET})"
            )));
        }
        let token_count = i32::try_from(tokens).unwrap_or(i32::MAX);
        self.ports
            .repo
            .save_core_block(user_id, &next, token_count)
            .await?;
        Ok(FactView {
            fact,
            memory_rank: None,
            pinned_in_core: true,
        })
    }

    /// Unpins a fact from the Tier-1 core block.
    ///
    /// # Errors
    ///
    /// [`MemoryError::NotFound`] when the fact is absent; store failures.
    pub async fn unpin_fact(&self, user_id: Uuid, id: Uuid) -> Result<FactView, MemoryError> {
        self.remove_pinned_line(user_id, id).await?;
        let fact = self.require_fact(user_id, id).await?;
        Ok(FactView {
            fact,
            memory_rank: None,
            pinned_in_core: false,
        })
    }

    async fn remove_pinned_line(&self, user_id: Uuid, id: Uuid) -> Result<(), MemoryError> {
        let Some(block) = self.ports.repo.latest_core_block(user_id).await? else {
            return Ok(());
        };
        let marker = pin_marker(id);
        if !block.content_md.contains(&marker) {
            return Ok(());
        }
        let kept: Vec<&str> = block
            .content_md
            .lines()
            .filter(|line| !line.contains(&marker))
            .collect();
        let next = kept.join("\n");
        let tokens = i32::try_from(estimate_tokens(&next)).unwrap_or(i32::MAX);
        self.ports
            .repo
            .save_core_block(user_id, &next, tokens)
            .await?;
        Ok(())
    }

    /// Rewrites the pinned line of an edited fact inside the Tier-1 core
    /// block, enforcing the 800-token budget before the fact is updated.
    async fn pinned_rewrite(
        &self,
        user_id: Uuid,
        id: Uuid,
        new_text: &str,
    ) -> Result<Option<String>, MemoryError> {
        let Some(block) = self.ports.repo.latest_core_block(user_id).await? else {
            return Ok(None);
        };
        let marker = pin_marker(id);
        if !block.content_md.lines().any(|line| line.contains(&marker)) {
            return Ok(None);
        }
        let replacement = pinned_fact_line(&marker, new_text);
        let next = block
            .content_md
            .lines()
            .map(|line| {
                if line.contains(&marker) {
                    replacement.clone()
                } else {
                    line.to_owned()
                }
            })
            .collect::<Vec<String>>()
            .join("\n");
        let tokens = estimate_tokens(&next);
        if tokens > CORE_BLOCK_TOKEN_BUDGET {
            return Err(MemoryError::CoreBudgetExceeded(format!(
                "editing this pinned fact would use {tokens} tokens (budget {CORE_BLOCK_TOKEN_BUDGET})"
            )));
        }
        Ok(Some(next))
    }

    async fn require_fact(&self, user_id: Uuid, id: Uuid) -> Result<StoredFact, MemoryError> {
        self.ports
            .repo
            .get_fact(user_id, id)
            .await?
            .ok_or(MemoryError::NotFound("memory fact"))
    }

    /// Assembles the deterministic ≤ 5,500-token context for Laya/System 2.
    ///
    /// # Errors
    ///
    /// Propagates embedder/store failures.
    pub async fn assemble_context(
        &self,
        user_id: Uuid,
        query: Option<&str>,
        now: DateTime<Utc>,
    ) -> Result<AssembledContext, MemoryError> {
        let core = self.latest_core_content(user_id).await?;
        let snapshot = self.ports.snapshots.module_snapshot(user_id).await?;
        let search = SearchMemoryQuery {
            query: query.map(str::to_owned),
            scope: Some(FactScope::Current),
            limit: Some(MAX_SEARCH_LIMIT),
            ..SearchMemoryQuery::default()
        };
        let trimmed = query.map(str::trim).filter(|text| !text.is_empty());
        let embedding = match trimmed {
            Some(text) => Some(self.embed_query(text).await?),
            None => None,
        };
        let built = Self::build_query(user_id, &search, embedding);
        let fact_hits = self.ports.repo.search_facts(&built).await?;
        let mut ranked: Vec<RankedFact> = fact_hits
            .iter()
            .map(|hit| RankedFact {
                fact_text: hit.fact.fact_text.clone(),
                pillar_key: hit.fact.pillar_key.clone(),
                importance: hit.fact.importance,
                source_modality: hit.fact.provenance.source_modality,
                created_at: hit.fact.created_at,
                memory_rank: hit.memory_rank,
            })
            .collect();
        let chunk_hits = self.ports.repo.search_chunks(&built).await?;
        let chunk_cap = usize::try_from(CHUNK_HIT_LIMIT).unwrap_or(0);
        ranked.extend(chunk_hits.into_iter().take(chunk_cap).map(|hit| {
            RankedFact {
                fact_text: hit.content,
                // Knowledge chunks carry no modality column; they render with
                // the neutral chat provenance and the knowledge pillar.
                pillar_key: Some("knowledge".to_owned()),
                importance: default_importance(),
                source_modality: SourceModality::Chat,
                created_at: now,
                memory_rank: hit.memory_rank,
            }
        }));
        let turns = self
            .ports
            .turns
            .recent_turns(user_id, RECENT_TURNS_LIMIT)
            .await?;
        let context = assemble(&AssemblerInput {
            core_block: core,
            module_snapshot: snapshot,
            facts: ranked,
            recent_turns: turns,
        });
        debug_assert!(context.total_tokens <= TOTAL_CONTEXT_TOKEN_BUDGET);
        Ok(context)
    }

    /// Runs one Sleep-Time Consolidation pass for `user_id` as of `now`.
    ///
    /// Compares fresh facts against their Top-5 similar current facts and
    /// executes ADD / UPDATE-SUPERSEDE / REINFORCE / NOOP, then compresses
    /// transcripts older than 14 days into episodes (Doc 04 §5.8).
    ///
    /// # Errors
    ///
    /// Propagates store/embedder failures (the apalis job retries).
    pub async fn consolidate_once(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<ConsolidationReport, MemoryError> {
        let mut report = ConsolidationReport::default();
        let since = now - Duration::days(CONSOLIDATION_LOOKBACK_DAYS);
        self.consolidate_facts(user_id, since, &mut report).await?;
        self.compress_transcripts(user_id, now, &mut report).await?;
        Ok(report)
    }

    async fn consolidate_facts(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
        report: &mut ConsolidationReport,
    ) -> Result<(), MemoryError> {
        let ids = self.ports.repo.recent_fact_ids(user_id, since).await?;
        for id in ids {
            let Some(fact) = self.ports.repo.get_fact(user_id, id).await? else {
                continue;
            };
            if !fact.is_current() {
                continue;
            }
            let similar = self
                .ports
                .repo
                .top_similar(user_id, id, SIMILAR_LIMIT)
                .await?;
            let Some(best) = similar.first() else {
                report.added += 1;
                continue;
            };
            match decide(best.similarity, fact.importance, best.fact.importance) {
                ConsolidationDecision::Supersede => {
                    self.ports
                        .repo
                        .supersede_fact(user_id, best.fact.id, id)
                        .await?;
                    // A superseded truth must not stay pinned in Tier 1.
                    self.remove_pinned_line(user_id, best.fact.id).await?;
                    report.superseded += 1;
                }
                ConsolidationDecision::Reinforce => {
                    let next = reinforced_importance(best.fact.importance);
                    self.ports
                        .repo
                        .reinforce_fact(user_id, best.fact.id, next)
                        .await?;
                    report.reinforced += 1;
                }
                ConsolidationDecision::Add => report.added += 1,
                ConsolidationDecision::Noop => report.noop += 1,
            }
        }
        Ok(())
    }

    async fn compress_transcripts(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
        report: &mut ConsolidationReport,
    ) -> Result<(), MemoryError> {
        let cutoff = now - Duration::days(TRANSCRIPT_COMPRESSION_DAYS);
        let drafts: Vec<EpisodeDraft> = self
            .ports
            .repo
            .transcript_days_before(user_id, cutoff)
            .await?;
        for draft in drafts {
            let vectors = self
                .ports
                .embedder
                .embed(std::slice::from_ref(&draft.summary_text))
                .await?;
            let embedding = validate_embedding(vectors)?;
            self.ports
                .repo
                .insert_episode(user_id, &draft, Some(embedding))
                .await?;
            report.episodes_created += 1;
        }
        Ok(())
    }

    /// Users owning facts created in the last 7 days (nightly fan-out).
    ///
    /// # Errors
    ///
    /// Propagates store failures.
    pub async fn users_for_consolidation(
        &self,
        now: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, MemoryError> {
        self.ports
            .repo
            .users_with_recent_facts(now - Duration::days(CONSOLIDATION_LOOKBACK_DAYS))
            .await
    }

    /// Reads the latest Tier-1 core block of `user_id`.
    ///
    /// # Errors
    ///
    /// Propagates store failures.
    pub async fn core_block(&self, user_id: Uuid) -> Result<Option<CoreBlock>, MemoryError> {
        self.ports.repo.latest_core_block(user_id).await
    }
}
