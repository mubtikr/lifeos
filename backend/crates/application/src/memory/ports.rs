//! Ports (traits + records) for the 3-tier memory engine (TASK-406, Doc 06
//! §2.2 hexagonal boundaries). Every repository method takes `user_id` first
//! so every SQL statement stays tenant-scoped.

use std::collections::BTreeMap;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_domain::memory::{MemoryError, Provenance, SourceModality};
use rust_decimal::Decimal;
use uuid::Uuid;

/// Embedding width fixed by `VECTOR(1024)` columns (Doc 04 §5.7-1).
pub const EMBEDDING_DIM: usize = 1024;
/// Default page size for fact search.
pub const DEFAULT_SEARCH_LIMIT: i64 = 50;
/// Hard cap for one search page.
pub const MAX_SEARCH_LIMIT: i64 = 100;
/// Top-K neighbours compared during Sleep-Time Consolidation.
pub const SIMILAR_LIMIT: i64 = 5;
/// Recent conversation turns read for the context assembler.
pub const RECENT_TURNS_LIMIT: usize = 50;

/// Which valid-time slice a search covers (`valid_until IS NULL` default).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FactScope {
    /// Current truth only (`valid_until IS NULL`).
    Current,
    /// Historical / superseded rows (`valid_until IS NOT NULL`).
    Historical,
}

/// A stored Tier-2 bi-temporal memory fact.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StoredFact {
    /// Primary key.
    pub id: Uuid,
    /// Owner account id.
    pub user_id: Uuid,
    /// Optional pillar key.
    pub pillar_key: Option<String>,
    /// Fact content.
    pub fact_text: String,
    /// Importance in `0..=1`.
    pub importance: Decimal,
    /// Valid-time start.
    pub valid_from: DateTime<Utc>,
    /// Valid-time end; `None` means current truth.
    pub valid_until: Option<DateTime<Utc>>,
    /// Successor fact.
    pub superseded_by: Option<Uuid>,
    /// Multimodal provenance.
    pub provenance: Provenance,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
    /// When the fact was soft-deleted (`None` for live facts).
    pub deleted_at: Option<DateTime<Utc>>,
    /// Optional human-readable source title for provenance enrichment.
    pub source_title: Option<String>,
    /// Optional source excerpt (sanitized, never raw media) for provenance.
    pub source_excerpt: Option<String>,
    /// Resolved originating device name (tenanted join), when known.
    pub source_device_name: Option<String>,
}

impl StoredFact {
    /// True when the fact is current truth.
    #[must_use]
    pub const fn is_current(&self) -> bool {
        self.valid_until.is_none()
    }
}

/// Fields for one new fact insert (embedding already computed).
#[derive(Debug, Clone)]
pub struct NewFactRecord {
    /// Owner account id.
    pub user_id: Uuid,
    /// Optional pillar key.
    pub pillar_key: Option<String>,
    /// Fact content.
    pub fact_text: String,
    /// Importance in `0..=1`.
    pub importance: Decimal,
    /// Embedding vector (1024-dim).
    pub embedding: Vec<f32>,
    /// Originating modality.
    pub source_modality: SourceModality,
    /// Originating device.
    pub source_device_id: Option<Uuid>,
    /// Participants.
    pub participants: Vec<String>,
    /// When raw media was purged.
    pub raw_media_purged_at: Option<DateTime<Utc>>,
    /// Optional human-readable source title.
    pub source_title: Option<String>,
    /// Optional sanitized source excerpt.
    pub source_excerpt: Option<String>,
}

/// Sort orders for the paginated fact inspector listing.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum FactSort {
    /// Newest first (default).
    #[default]
    Recent,
    /// Oldest first.
    Oldest,
    /// Highest importance first, then newest.
    Importance,
}

/// Decoded keyset page cursor.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum FactCursor {
    /// Recent ordering cursor (`created_at DESC, id ASC`).
    Recent {
        /// Last row creation instant.
        created_at: DateTime<Utc>,
        /// Last row id.
        id: Uuid,
    },
    /// Oldest ordering cursor (`created_at ASC, id ASC`).
    Oldest {
        /// Last row creation instant.
        created_at: DateTime<Utc>,
        /// Last row id.
        id: Uuid,
    },
    /// Importance ordering cursor.
    Importance {
        /// Last row importance.
        importance: Decimal,
        /// Last row creation instant.
        created_at: DateTime<Utc>,
        /// Last row id.
        id: Uuid,
    },
    /// Hybrid relevance ordering cursor (`memory_rank DESC, id ASC`).
    Rank {
        /// Last row weighted rank.
        memory_rank: Decimal,
        /// Last row id.
        id: Uuid,
    },
}

/// Query for the paginated Memory Inspector listing/hybrid search.
#[derive(Debug, Clone)]
pub struct FactBrowseQuery {
    /// Owner account id.
    pub user_id: Uuid,
    /// Optional query text (lexical side of RRF); `None` for plain listing.
    pub query_text: Option<String>,
    /// Optional query embedding (vector side of RRF).
    pub query_embedding: Option<Vec<f32>>,
    /// Valid-time slice.
    pub scope: FactScope,
    /// Optional pillar filter.
    pub pillar_key: Option<String>,
    /// Optional modality filter.
    pub source_modality: Option<SourceModality>,
    /// Page size (`1..=100`).
    pub limit: i64,
    /// Decoded keyset cursor, when paging beyond the first page.
    pub cursor: Option<FactCursor>,
    /// Sort order (ignored when hybrid query is active).
    pub sort: FactSort,
}

/// Facet counts for the inspector filter chips.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct FactFacets {
    /// Live fact count per pillar key.
    pub pillars: BTreeMap<String, i64>,
    /// Live fact count per provenance modality.
    pub modalities: BTreeMap<String, i64>,
}

/// One paginated browse result.
#[derive(Debug, Clone)]
pub struct FactBrowseResult {
    /// This page's ranked hits.
    pub hits: Vec<RankedFactHit>,
    /// Total matching live facts for the filter set.
    pub total: i64,
    /// Facet counts.
    pub facets: FactFacets,
    /// True when at least one more page remains after this one.
    pub has_more: bool,
}

/// One node of a supersession history chain.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FactHistoryItem {
    /// Fact id.
    pub id: Uuid,
    /// Fact content.
    pub fact_text: String,
    /// Valid-time start.
    pub valid_from: DateTime<Utc>,
    /// Valid-time end (`None` for current truth).
    pub valid_until: Option<DateTime<Utc>>,
    /// `superseded` for historical nodes, `current` for the latest node.
    pub relation: String,
}

/// Supersession chain for one fact (oldest first).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FactHistory {
    /// Ordered chain, oldest first.
    pub chain: Vec<FactHistoryItem>,
    /// Direct predecessor superseded by the requested fact, if any.
    pub supersedes: Option<Uuid>,
    /// Successor that superseded the requested fact, if any.
    pub superseded_by: Option<Uuid>,
}

/// Aggregate memory counts for the inspector header.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct FactStatsCounts {
    /// Live (non-deleted) facts.
    pub total_facts: i64,
    /// Live current-truth facts (`valid_until IS NULL`).
    pub current_count: i64,
    /// Live historical facts (`valid_until IS NOT NULL`).
    pub historical_count: i64,
    /// Most recent fact update instant.
    pub last_updated_at: Option<DateTime<Utc>>,
    /// Live fact counts grouped by pillar key.
    pub pillar_counts: BTreeMap<String, i64>,
    /// Live fact counts grouped by source modality.
    pub modality_counts: BTreeMap<String, i64>,
}

/// A search hit with its weighted memory rank.
#[derive(Debug, Clone, PartialEq)]
pub struct RankedFactHit {
    /// Stored fact row.
    pub fact: StoredFact,
    /// Weighted hybrid rank (RRF × importance × recency).
    pub memory_rank: Decimal,
}

/// Latest Tier-1 core persona block of a user.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CoreBlock {
    /// Markdown content.
    pub content_md: String,
    /// Estimated token count stored with the block.
    pub token_count: i32,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

/// Search/list parameters; `user_id` is mandatory (tenancy).
#[derive(Debug, Clone)]
pub struct FactSearchQuery {
    /// Owner account id.
    pub user_id: Uuid,
    /// Optional query text (lexical side of the RRF).
    pub query_text: Option<String>,
    /// Optional query embedding (vector side of the RRF).
    pub query_embedding: Option<Vec<f32>>,
    /// Valid-time slice.
    pub scope: FactScope,
    /// Optional pillar filter.
    pub pillar_key: Option<String>,
    /// Optional modality filter.
    pub source_modality: Option<SourceModality>,
    /// Row cap.
    pub limit: i64,
}

/// Editable fields of a fact (provenance is immutable).
#[derive(Debug, Clone, Default)]
pub struct FactEdit {
    /// New fact text.
    pub fact_text: Option<String>,
    /// New pillar key when `set_pillar` is true.
    pub pillar_key: Option<String>,
    /// When true, `pillar_key` is written (including `None` to clear it).
    pub set_pillar: bool,
    /// New importance.
    pub importance: Option<Decimal>,
}

/// A similar current fact with its cosine similarity to the candidate.
#[derive(Debug, Clone, PartialEq)]
pub struct SimilarFact {
    /// Existing neighbour.
    pub fact: StoredFact,
    /// Cosine similarity in `[-1, 1]` (numeric approximation).
    pub similarity: Decimal,
}

/// A Tier-3 knowledge chunk hit.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct KnowledgeChunkHit {
    /// Chunk primary key.
    pub id: Uuid,
    /// Parent knowledge item.
    pub knowledge_item_id: Uuid,
    /// Chunk content.
    pub content: String,
    /// RRF rank without the Tier-2 fact bonus.
    pub memory_rank: Decimal,
}

/// Deterministic day-period episode drafted from old meeting transcripts.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EpisodeDraft {
    /// Period start (UTC day boundary).
    pub period_start: DateTime<Utc>,
    /// Period end.
    pub period_end: DateTime<Utc>,
    /// Deterministic extractive summary.
    pub summary_text: String,
    /// Number of source transcripts compressed into the day.
    pub transcript_count: i64,
}

/// Local embedding provider port (implemented by the laya-service HTTP client).
#[async_trait]
pub trait Embedder: Send + Sync {
    /// Embeds a non-empty batch of texts, preserving order.
    async fn embed(&self, texts: &[String]) -> Result<Vec<Vec<f32>>, MemoryError>;
}

/// Persistence port for the three memory tiers.
#[async_trait]
pub trait MemoryRepository: Send + Sync {
    /// Inserts one fact and returns the stored row.
    async fn insert_fact(&self, fact: NewFactRecord) -> Result<StoredFact, MemoryError>;
    /// Loads one fact for `user_id`.
    async fn get_fact(&self, user_id: Uuid, id: Uuid) -> Result<Option<StoredFact>, MemoryError>;
    /// Lists/searches facts honouring scope, filters and the hybrid RRF.
    async fn search_facts(
        &self,
        query: &FactSearchQuery,
    ) -> Result<Vec<RankedFactHit>, MemoryError>;
    /// Searches Tier-3 knowledge chunks (RRF only, no fact bonus).
    async fn search_chunks(
        &self,
        query: &FactSearchQuery,
    ) -> Result<Vec<KnowledgeChunkHit>, MemoryError>;
    /// Applies an edit to one fact; `None` when absent.
    async fn update_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
        edit: &FactEdit,
    ) -> Result<Option<StoredFact>, MemoryError>;
    /// Hard-deletes one fact (edges cascade); true when a row was removed.
    async fn delete_fact(&self, user_id: Uuid, id: Uuid) -> Result<bool, MemoryError>;
    /// Soft-deletes a live fact (`deleted_at = NOW()`); true when a row changed.
    async fn soft_delete_fact(&self, user_id: Uuid, id: Uuid) -> Result<bool, MemoryError>;
    /// Restores a soft-deleted fact; `None` when no deleted row matches.
    async fn restore_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
    ) -> Result<Option<StoredFact>, MemoryError>;
    /// Paginated listing / hybrid search with totals and facets.
    async fn browse_facts(&self, query: &FactBrowseQuery) -> Result<FactBrowseResult, MemoryError>;
    /// Supersession chain for one live fact; `None` when absent.
    async fn fact_history(
        &self,
        user_id: Uuid,
        id: Uuid,
    ) -> Result<Option<FactHistory>, MemoryError>;
    /// Aggregate counts over live facts for `user_id`.
    async fn fact_stats(&self, user_id: Uuid) -> Result<FactStatsCounts, MemoryError>;
    /// Reads the latest Tier-1 core block.
    async fn latest_core_block(&self, user_id: Uuid) -> Result<Option<CoreBlock>, MemoryError>;
    /// Persists the Tier-1 core block (update latest or insert first).
    async fn save_core_block(
        &self,
        user_id: Uuid,
        content_md: &str,
        token_count: i32,
    ) -> Result<CoreBlock, MemoryError>;
    /// Top-K current facts most similar to `fact_id`.
    async fn top_similar(
        &self,
        user_id: Uuid,
        fact_id: Uuid,
        limit: i64,
    ) -> Result<Vec<SimilarFact>, MemoryError>;
    /// Supersedes `old_id` with `new_id` (valid_until + superseded_by + edge).
    async fn supersede_fact(
        &self,
        user_id: Uuid,
        old_id: Uuid,
        new_id: Uuid,
    ) -> Result<(), MemoryError>;
    /// Bumps a fact's importance (REINFORCE).
    async fn reinforce_fact(
        &self,
        user_id: Uuid,
        id: Uuid,
        importance: Decimal,
    ) -> Result<(), MemoryError>;
    /// Current fact ids created since `since` (consolidation candidates).
    async fn recent_fact_ids(
        &self,
        user_id: Uuid,
        since: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, MemoryError>;
    /// Users owning facts created since `since` (nightly fan-out).
    async fn users_with_recent_facts(&self, since: DateTime<Utc>)
        -> Result<Vec<Uuid>, MemoryError>;
    /// Uncompressed transcript day periods older than `cutoff`.
    async fn transcript_days_before(
        &self,
        user_id: Uuid,
        cutoff: DateTime<Utc>,
    ) -> Result<Vec<EpisodeDraft>, MemoryError>;
    /// Inserts one episodic archive row.
    async fn insert_episode(
        &self,
        user_id: Uuid,
        draft: &EpisodeDraft,
        embedding: Option<Vec<f32>>,
    ) -> Result<(), MemoryError>;
}

/// Read-only Module Snapshot source for the Context Assembler.
#[async_trait]
pub trait ModuleSnapshotReader: Send + Sync {
    /// Builds the tenanted module snapshot markdown.
    async fn module_snapshot(&self, user_id: Uuid) -> Result<String, MemoryError>;
}

/// Read-only Recent Conversation Turns source for the Context Assembler.
#[async_trait]
pub trait RecentTurnsReader: Send + Sync {
    /// Returns recent turns, oldest first, at most `limit`.
    async fn recent_turns(&self, user_id: Uuid, limit: usize) -> Result<Vec<String>, MemoryError>;
}
