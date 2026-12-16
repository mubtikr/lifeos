//! Tier-2 bi-temporal fact value objects and multimodal provenance
//! (Doc 04 §5.6-2, §5.9).

use chrono::{DateTime, Utc};
use rust_decimal::Decimal;
use uuid::Uuid;

use super::error::MemoryError;

/// Maximum accepted fact length in characters (defensive input bound).
pub const MAX_FACT_CHARS: usize = 4_000;

/// Default importance for facts ingested without an explicit score.
#[must_use]
pub fn default_importance() -> Decimal {
    Decimal::new(5, 1)
}

/// Where a memory came from — the seven verbatim modalities of Doc 04 §5.9.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum SourceModality {
    /// Typed chat conversation.
    Chat,
    /// Room microphone ambient session.
    RoomMic,
    /// Call audio distillation.
    CallAudio,
    /// Smart glasses second-brain capture.
    SmartGlasses,
    /// MCP tool finding.
    McpTool,
    /// Passive device telemetry.
    Telemetry,
    /// Finance ledger event.
    Finance,
}

impl SourceModality {
    /// Every modality in stable order.
    pub const ALL: [Self; 7] = [
        Self::Chat,
        Self::RoomMic,
        Self::CallAudio,
        Self::SmartGlasses,
        Self::McpTool,
        Self::Telemetry,
        Self::Finance,
    ];

    /// Wire label stored in `source_modality`.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Chat => "chat",
            Self::RoomMic => "room_mic",
            Self::CallAudio => "call_audio",
            Self::SmartGlasses => "smart_glasses",
            Self::McpTool => "mcp_tool",
            Self::Telemetry => "telemetry",
            Self::Finance => "finance",
        }
    }

    /// Parses a wire label; `None` when unknown.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim() {
            "chat" => Some(Self::Chat),
            "room_mic" => Some(Self::RoomMic),
            "call_audio" => Some(Self::CallAudio),
            "smart_glasses" => Some(Self::SmartGlasses),
            "mcp_tool" => Some(Self::McpTool),
            "telemetry" => Some(Self::Telemetry),
            "finance" => Some(Self::Finance),
            _ => None,
        }
    }
}

/// Multimodal provenance carried by every fact (Doc 04 §5.9).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Provenance {
    /// Originating modality.
    pub source_modality: SourceModality,
    /// Originating device, when known.
    pub source_device_id: Option<Uuid>,
    /// Participants involved in the captured moment.
    pub participants: Vec<String>,
    /// When raw media was purged after distillation (zero-raw-audio default).
    pub raw_media_purged_at: Option<DateTime<Utc>>,
}

/// Trims and validates fact text against the accepted bounds.
///
/// # Errors
///
/// Returns [`MemoryError::InvalidFact`] when the text is empty or too long.
pub fn validate_fact_text(raw: &str) -> Result<String, MemoryError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(MemoryError::InvalidFact(
            "fact_text must not be empty".to_owned(),
        ));
    }
    if trimmed.chars().count() > MAX_FACT_CHARS {
        return Err(MemoryError::InvalidFact(format!(
            "fact_text must be at most {MAX_FACT_CHARS} characters"
        )));
    }
    Ok(trimmed.to_owned())
}

/// Validates an importance score in the closed `0..=1` band.
///
/// # Errors
///
/// Returns [`MemoryError::InvalidImportance`] outside `0..=1`.
pub fn validate_importance(value: Decimal) -> Result<Decimal, MemoryError> {
    if value < Decimal::ZERO || value > Decimal::ONE {
        return Err(MemoryError::InvalidImportance(format!(
            "importance must be between 0 and 1 (got {value})"
        )));
    }
    Ok(value.round_dp(3))
}

/// Normalizes participant names: trimmed, empty dropped, deduped in order.
#[must_use]
pub fn normalize_participants(raw: &[String]) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    for item in raw {
        let trimmed = item.trim();
        if trimmed.is_empty() {
            continue;
        }
        if !out.iter().any(|existing| existing == trimmed) {
            out.push(trimmed.to_owned());
        }
    }
    out
}
