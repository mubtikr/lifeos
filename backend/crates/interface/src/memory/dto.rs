//! Request/response bodies for `/api/v1/memory/*` (TASK-406 + T-API-02).

use std::collections::BTreeMap;

use lifeos_application::memory::ports::FactScope;
use lifeos_application::memory::service::{
    BrowseFactsResult, EditFactCommand, FactView, IngestFactCommand, MemoryStatsView,
    SearchMemoryQuery,
};
use lifeos_domain::memory::{MemoryError, SourceModality};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

/// `POST /api/v1/memory/facts` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct IngestFactRequest {
    /// Fact content.
    pub fact_text: String,
    /// Optional pillar key (`deen`, `health`, …).
    pub pillar_key: Option<String>,
    /// Importance decimal string in `0..=1` (default `0.5`).
    pub importance: Option<String>,
    /// Provenance modality wire value (`chat`, `room_mic`, `call_audio`,
    /// `smart_glasses`, `mcp_tool`, `telemetry`, `finance`; default `chat`).
    pub source_modality: Option<String>,
    /// Originating device id.
    pub source_device_id: Option<Uuid>,
    /// Participants of the captured moment.
    #[serde(default)]
    pub participants: Vec<String>,
    /// RFC 3339 instant when raw media was purged after distillation
    /// (zero-raw-audio retention provenance, Doc 04 §5.9).
    pub raw_media_purged_at: Option<String>,
    /// Optional human-readable source title for provenance enrichment.
    pub source_title: Option<String>,
    /// Optional sanitized source excerpt for provenance enrichment.
    pub source_excerpt: Option<String>,
}

/// `GET /api/v1/memory/facts` query parameters.
#[derive(Debug, Deserialize, ToSchema, utoipa::IntoParams)]
pub struct SearchFactsQuery {
    /// Optional hybrid search query (vector + lexical RRF when present).
    pub query: Option<String>,
    /// `current` (default, `valid_until IS NULL`) or `historical`.
    pub scope: Option<String>,
    /// Optional pillar filter.
    pub pillar_key: Option<String>,
    /// Optional provenance modality filter.
    pub source_modality: Option<String>,
    /// Optional page size (1–100, default 50).
    pub limit: Option<i64>,
    /// Opaque keyset cursor returned as `next_cursor` by the previous page.
    pub cursor: Option<String>,
    /// Sort order (`recent` default, `oldest`, `importance`).
    pub sort: Option<String>,
}

/// `PATCH /api/v1/memory/facts/{id}` body (all fields optional).
#[derive(Debug, Deserialize, ToSchema)]
pub struct EditFactRequest {
    /// New fact text.
    pub fact_text: Option<String>,
    /// New pillar key.
    pub pillar_key: Option<String>,
    /// When true, clears `pillar_key` (unless `pillar_key` is present).
    #[serde(default)]
    pub clear_pillar: bool,
    /// New importance decimal string in `0..=1`.
    pub importance: Option<String>,
}

/// One memory fact with provenance and inspector view flags.
#[derive(Debug, Serialize, ToSchema)]
pub struct FactDto {
    /// Primary key.
    pub id: Uuid,
    /// Optional pillar key.
    pub pillar_key: Option<String>,
    /// Fact content.
    pub fact_text: String,
    /// Importance decimal string.
    pub importance: String,
    /// RFC 3339 valid-time start.
    pub valid_from: String,
    /// RFC 3339 valid-time end (`None` for current truth).
    pub valid_until: Option<String>,
    /// Successor fact id when superseded.
    pub superseded_by: Option<Uuid>,
    /// Provenance modality wire value.
    pub source_modality: String,
    /// Provenance device id.
    pub source_device_id: Option<Uuid>,
    /// Provenance participants.
    pub participants: Vec<String>,
    /// RFC 3339 purge instant for raw media.
    pub raw_media_purged_at: Option<String>,
    /// RFC 3339 creation instant.
    pub created_at: String,
    /// RFC 3339 update instant.
    pub updated_at: String,
    /// True when pinned inside the Tier-1 core persona block.
    pub pinned_in_core: bool,
    /// Weighted memory rank decimal string (list/search hits only).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub memory_rank: Option<String>,
    /// Optional sanitized source excerpt (provenance enrichment).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub source_excerpt: Option<String>,
    /// Optional source title (provenance enrichment).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub source_title: Option<String>,
    /// Optional originating device name (provenance enrichment).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub source_device_name: Option<String>,
}

impl From<&FactView> for FactDto {
    fn from(view: &FactView) -> Self {
        let fact = &view.fact;
        Self {
            id: fact.id,
            pillar_key: fact.pillar_key.clone(),
            fact_text: fact.fact_text.clone(),
            importance: fact.importance.normalize().to_string(),
            valid_from: fact.valid_from.to_rfc3339(),
            valid_until: fact.valid_until.map(|instant| instant.to_rfc3339()),
            superseded_by: fact.superseded_by,
            source_modality: fact.provenance.source_modality.as_str().to_owned(),
            source_device_id: fact.provenance.source_device_id,
            participants: fact.provenance.participants.clone(),
            raw_media_purged_at: fact
                .provenance
                .raw_media_purged_at
                .map(|instant| instant.to_rfc3339()),
            created_at: fact.created_at.to_rfc3339(),
            updated_at: fact.updated_at.to_rfc3339(),
            pinned_in_core: view.pinned_in_core,
            memory_rank: view.memory_rank.map(|rank| rank.to_string()),
            source_excerpt: fact.source_excerpt.clone(),
            source_title: fact.source_title.clone(),
            source_device_name: fact.source_device_name.clone(),
        }
    }
}

/// Facet counts for the inspector filter chips.
#[derive(Debug, Serialize, ToSchema)]
pub struct FactFacetsDto {
    /// Live fact count per pillar key.
    pub pillars: BTreeMap<String, i64>,
    /// Live fact count per provenance modality.
    pub modalities: BTreeMap<String, i64>,
}

/// Tier-1 core block budget meter.
#[derive(Debug, Serialize, ToSchema)]
pub struct CoreBudgetDto {
    /// Tokens currently consumed by the latest core block.
    pub used_tokens: i64,
    /// Hard Tier-1 token limit.
    pub limit_tokens: i64,
}

/// Paginated Memory Inspector envelope returned by `GET /memory/facts`.
#[derive(Debug, Serialize, ToSchema)]
pub struct MemoryFactsResponse {
    /// This page of facts.
    pub facts: Vec<FactDto>,
    /// Opaque cursor for the next page (omitted on the last page).
    #[serde(skip_serializing_if = "Option::is_none")]
    pub next_cursor: Option<String>,
    /// Total matching live facts for the filter set.
    pub total: i64,
    /// Facet counts.
    pub facets: FactFacetsDto,
    /// Core block token budget meter.
    pub core_budget: CoreBudgetDto,
}

impl From<&BrowseFactsResult> for MemoryFactsResponse {
    fn from(page: &BrowseFactsResult) -> Self {
        Self {
            facts: page.facts.iter().map(FactDto::from).collect(),
            next_cursor: page.next_cursor.clone(),
            total: page.total,
            facets: FactFacetsDto {
                pillars: page.facets.pillars.clone(),
                modalities: page.facets.modalities.clone(),
            },
            core_budget: CoreBudgetDto {
                used_tokens: page.used_tokens,
                limit_tokens: page.limit_tokens,
            },
        }
    }
}

/// One node of a supersession history chain.
#[derive(Debug, Serialize, ToSchema)]
pub struct HistoryChainItemDto {
    /// Fact id.
    pub id: Uuid,
    /// Fact content.
    pub fact_text: String,
    /// RFC 3339 valid-time start.
    pub valid_from: String,
    /// RFC 3339 valid-time end (`None` for current truth).
    pub valid_until: Option<String>,
    /// `superseded` for historical nodes, `current` for the latest node.
    pub relation: String,
}

/// `GET /api/v1/memory/facts/{id}/history` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct MemoryHistoryResponse {
    /// Supersession chain ordered oldest first.
    pub chain: Vec<HistoryChainItemDto>,
    /// Direct predecessor superseded by the requested fact, if any.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub supersedes: Option<Uuid>,
    /// Successor that superseded the requested fact, if any.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub superseded_by: Option<Uuid>,
}

/// `GET /api/v1/memory/stats` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct MemoryStatsDto {
    /// Live non-deleted facts.
    pub total_facts: i64,
    /// Live current-truth facts.
    pub current_count: i64,
    /// Live historical facts.
    pub historical_count: i64,
    /// Live facts pinned in the latest core block.
    pub pinned_count: i64,
    /// Tokens used by the latest core block.
    pub core_tokens_used: i64,
    /// Hard Tier-1 token limit.
    pub core_tokens_limit: i64,
    /// Most recent update across facts and the core block (RFC 3339).
    pub last_updated_at: Option<String>,
    /// Live fact counts grouped by pillar key.
    pub pillar_counts: BTreeMap<String, i64>,
    /// Live fact counts grouped by source modality.
    pub modality_counts: BTreeMap<String, i64>,
}

impl From<&MemoryStatsView> for MemoryStatsDto {
    fn from(view: &MemoryStatsView) -> Self {
        Self {
            total_facts: view.counts.total_facts,
            current_count: view.counts.current_count,
            historical_count: view.counts.historical_count,
            pinned_count: view.pinned_count,
            core_tokens_used: view.core_tokens_used,
            core_tokens_limit: view.core_tokens_limit,
            last_updated_at: view.last_updated_at.map(|at| at.to_rfc3339()),
            pillar_counts: view.counts.pillar_counts.clone(),
            modality_counts: view.counts.modality_counts.clone(),
        }
    }
}

/// `POST /api/v1/memory/facts/bulk` body.
#[derive(Debug, Deserialize, ToSchema)]
pub struct BulkFactsRequest {
    /// Fact ids to act on (1–100).
    pub ids: Vec<Uuid>,
    /// `pin`, `unpin` or `delete`.
    pub action: String,
}

/// One per-item bulk outcome.
#[derive(Debug, Serialize, ToSchema)]
pub struct BulkFactResultDto {
    /// Requested fact id.
    pub id: Uuid,
    /// Whether the action succeeded for this id.
    pub success: bool,
    /// Machine code when this item failed.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub code: Option<String>,
    /// Detail when this item failed.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub detail: Option<String>,
    /// Attempted token count on `memory_core_budget` failure.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub used_tokens: Option<i64>,
    /// Hard Tier-1 limit on `memory_core_budget` failure.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub limit_tokens: Option<i64>,
}

/// `POST /api/v1/memory/facts/bulk` response.
#[derive(Debug, Serialize, ToSchema)]
pub struct BulkFactsResponse {
    /// Number of successful items.
    pub succeeded: i64,
    /// Number of failed items.
    pub failed: i64,
    /// Per-item results in request order.
    pub results: Vec<BulkFactResultDto>,
}

/// Parses a decimal string strictly (money/score inputs never look like floats).
pub fn parse_decimal(raw: &str, field: &str) -> Result<rust_decimal::Decimal, MemoryError> {
    use std::str::FromStr;
    rust_decimal::Decimal::from_str(raw.trim())
        .map_err(|_| MemoryError::InvalidImportance(format!("{field} must be a decimal string")))
}

/// Converts the request into an [`IngestFactCommand`].
///
/// # Errors
///
/// [`MemoryError::InvalidImportance`]/[`MemoryError::UnknownModality`] on
/// malformed enum/decimal inputs.
pub fn parse_ingest(body: &IngestFactRequest) -> Result<IngestFactCommand, MemoryError> {
    let importance = match body.importance.as_deref() {
        Some(raw) => Some(parse_decimal(raw, "importance")?),
        None => None,
    };
    let modality = match body.source_modality.as_deref() {
        Some(raw) => SourceModality::parse(raw)
            .ok_or_else(|| MemoryError::UnknownModality(raw.to_owned()))?,
        None => SourceModality::Chat,
    };
    let raw_media_purged_at = match body.raw_media_purged_at.as_deref() {
        Some(raw) => Some(
            chrono::DateTime::parse_from_rfc3339(raw.trim())
                .map_err(|_| {
                    MemoryError::InvalidFact(
                        "raw_media_purged_at must be an RFC 3339 timestamp".to_owned(),
                    )
                })?
                .with_timezone(&chrono::Utc),
        ),
        None => None,
    };
    Ok(IngestFactCommand {
        pillar_key: body.pillar_key.clone(),
        fact_text: body.fact_text.clone(),
        importance,
        source_modality: modality,
        source_device_id: body.source_device_id,
        participants: body.participants.clone(),
        raw_media_purged_at,
        source_title: body.source_title.clone(),
        source_excerpt: body.source_excerpt.clone(),
    })
}

/// Converts the query parameters into a [`SearchMemoryQuery`].
///
/// # Errors
///
/// [`MemoryError::InvalidFact`]/[`MemoryError::UnknownModality`] on unknown
/// `scope` or modality values.
pub fn parse_search(query: &SearchFactsQuery) -> Result<SearchMemoryQuery, MemoryError> {
    let scope = match query.scope.as_deref().map(str::trim) {
        None | Some("" | "current") => Some(FactScope::Current),
        Some("historical") => Some(FactScope::Historical),
        Some(other) => {
            return Err(MemoryError::InvalidFact(format!(
                "scope must be current or historical (got {other})"
            )))
        }
    };
    let modality = match query.source_modality.as_deref().map(str::trim) {
        Some(raw) if !raw.is_empty() => Some(
            SourceModality::parse(raw)
                .ok_or_else(|| MemoryError::UnknownModality(raw.to_owned()))?,
        ),
        _ => None,
    };
    Ok(SearchMemoryQuery {
        query: query.query.clone(),
        scope,
        pillar_key: query.pillar_key.clone(),
        source_modality: modality,
        limit: query.limit,
        cursor: query.cursor.clone(),
        sort: query.sort.clone(),
    })
}

/// Converts the edit request into an [`EditFactCommand`].
///
/// # Errors
///
/// [`MemoryError::InvalidImportance`] when `importance` is not a decimal.
pub fn parse_edit(body: &EditFactRequest) -> Result<EditFactCommand, MemoryError> {
    let importance = match body.importance.as_deref() {
        Some(raw) => Some(parse_decimal(raw, "importance")?),
        None => None,
    };
    let (pillar_key, set_pillar) = if body.clear_pillar && body.pillar_key.is_none() {
        (None, true)
    } else {
        (body.pillar_key.clone(), body.pillar_key.is_some())
    };
    Ok(EditFactCommand {
        fact_text: body.fact_text.clone(),
        pillar_key,
        set_pillar,
        importance,
    })
}
