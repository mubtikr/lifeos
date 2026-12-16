//! Request/response bodies for `/api/v1/memory/*` (TASK-406, Doc 07 §6.5).

use lifeos_application::memory::ports::FactScope;
use lifeos_application::memory::service::{
    EditFactCommand, FactView, IngestFactCommand, SearchMemoryQuery,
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
        }
    }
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
