//! Deterministic 5,500-token Context Assembler (Doc 04 §5.7-3, Doc 08
//! §TASK-406 item 3): 800 Core + 1,200 Module Snapshot + 2,000 Hybrid Facts +
//! 1,500 Recent Turns.

use std::collections::HashSet;

use chrono::{DateTime, Utc};
use rust_decimal::Decimal;

use super::fact::SourceModality;
use super::tokens::{
    clip_to_budget, estimate_tokens, CORE_BLOCK_TOKEN_BUDGET, HYBRID_FACTS_TOKEN_BUDGET,
    MODULE_SNAPSHOT_TOKEN_BUDGET, RECENT_TURNS_TOKEN_BUDGET,
};

/// One ranked hybrid fact candidate fed to the assembler.
#[derive(Debug, Clone, PartialEq)]
pub struct RankedFact {
    /// Fact text.
    pub fact_text: String,
    /// Optional pillar key.
    pub pillar_key: Option<String>,
    /// Importance in `0..=1`.
    pub importance: Decimal,
    /// Provenance modality.
    pub source_modality: SourceModality,
    /// Row creation instant (for the rendered date).
    pub created_at: DateTime<Utc>,
    /// Weighted hybrid rank (descending order is the packing order).
    pub memory_rank: Decimal,
}

/// Inputs for one deterministic assembly pass.
#[derive(Debug, Clone, PartialEq)]
pub struct AssemblerInput {
    /// Latest Tier-1 core block markdown (may be empty).
    pub core_block: String,
    /// Active module snapshot markdown (may be empty).
    pub module_snapshot: String,
    /// Hybrid fact candidates (any order; sorted by `memory_rank` desc here).
    pub facts: Vec<RankedFact>,
    /// Recent conversation turns, oldest first.
    pub recent_turns: Vec<String>,
}

/// Output of [`assemble`] with per-section tokens and the rendered markdown.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AssembledContext {
    /// Tier-1 core block text (≤ 800 tokens).
    pub core: String,
    /// Module snapshot text (≤ 1,200 tokens).
    pub module_snapshot: String,
    /// Packed fact lines (≤ 2,000 tokens).
    pub facts: String,
    /// Packed recent turns, chronological (≤ 1,500 tokens).
    pub recent_turns: String,
    /// Estimated tokens of `core`.
    pub core_tokens: u32,
    /// Estimated tokens of `module_snapshot`.
    pub module_tokens: u32,
    /// Estimated tokens of `facts`.
    pub fact_tokens: u32,
    /// Estimated tokens of `recent_turns`.
    pub recent_tokens: u32,
    /// Sum of the four section budgets — never above 5,500.
    pub total_tokens: u32,
}

impl AssembledContext {
    /// Renders the deterministic markdown payload consumed by Laya/System 2.
    #[must_use]
    pub fn render(&self) -> String {
        format!(
            "## Core Persona Block\n{}\n\n## Active Module Snapshot\n{}\n\n## Hybrid Facts\n{}\n\n## Recent Conversation Turns\n{}",
            self.core, self.module_snapshot, self.facts, self.recent_turns
        )
    }
}

fn normalize_fact_key(raw: &str) -> String {
    raw.split_whitespace()
        .collect::<Vec<_>>()
        .join(" ")
        .to_lowercase()
}

fn format_fact_line(fact: &RankedFact) -> String {
    let pillar = fact.pillar_key.as_deref().unwrap_or("general");
    let date = fact.created_at.format("%Y-%m-%d");
    format!(
        "- [{pillar}] {} (importance {}, {}, {date})",
        fact.fact_text,
        fact.importance.round_dp(2),
        fact.source_modality.as_str()
    )
}

/// Packs the four sections deterministically within their token budgets.
///
/// Facts are packed in `memory_rank` descending order (stable tie-break by
/// original order), deduplicated by normalized text, and dropped whole when
/// the budget would be exceeded. Recent turns are packed newest-first and
/// emitted chronologically so on overflow the oldest turns are evicted.
#[must_use]
pub fn assemble(input: &AssemblerInput) -> AssembledContext {
    let core = clip_to_budget(&input.core_block, CORE_BLOCK_TOKEN_BUDGET);
    let module_snapshot = clip_to_budget(&input.module_snapshot, MODULE_SNAPSHOT_TOKEN_BUDGET);

    let mut ordered: Vec<&RankedFact> = input.facts.iter().collect();
    ordered.sort_by(|a, b| {
        b.memory_rank
            .cmp(&a.memory_rank)
            .then_with(|| normalize_fact_key(&a.fact_text).cmp(&normalize_fact_key(&b.fact_text)))
    });

    let mut seen: HashSet<String> = HashSet::new();
    let mut fact_lines: Vec<String> = Vec::new();
    let mut fact_tokens: u32 = 0;
    for fact in ordered {
        let key = normalize_fact_key(&fact.fact_text);
        if key.is_empty() || !seen.insert(key) {
            continue;
        }
        let line_tokens = estimate_tokens(&format_fact_line(fact));
        if fact_tokens + line_tokens > HYBRID_FACTS_TOKEN_BUDGET {
            break;
        }
        fact_tokens += line_tokens;
        fact_lines.push(format_fact_line(fact));
    }

    let mut recent_selected: Vec<&str> = Vec::new();
    let mut recent_tokens: u32 = 0;
    for turn in input.recent_turns.iter().rev() {
        let trimmed = turn.trim();
        if trimmed.is_empty() {
            continue;
        }
        let turn_tokens = estimate_tokens(trimmed);
        if recent_tokens + turn_tokens > RECENT_TURNS_TOKEN_BUDGET {
            break;
        }
        recent_tokens += turn_tokens;
        recent_selected.push(trimmed);
    }
    recent_selected.reverse();

    let facts = fact_lines.join("\n");
    let recent_turns = recent_selected.join("\n");
    let core_tokens = estimate_tokens(&core);
    let module_tokens = estimate_tokens(&module_snapshot);

    AssembledContext {
        core,
        module_snapshot,
        facts,
        recent_turns,
        core_tokens,
        module_tokens,
        fact_tokens,
        recent_tokens,
        total_tokens: core_tokens + module_tokens + fact_tokens + recent_tokens,
    }
}
