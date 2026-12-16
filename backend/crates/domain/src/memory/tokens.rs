//! Deterministic context token budgets and the script-aware token estimator
//! (Doc 04 §5.7-3). Pure and zero-IO — no tokenizer crate is available in the
//! workspace and domain code may not do IO (Doc 06 §2.2-1), so the estimator
//! is character-based, deterministic, and deliberately over-counts relative to
//! BPE tokenizers on Egyptian Arabic + English text (plan D9).

/// Tier-1 Core Persona Block budget.
pub const CORE_BLOCK_TOKEN_BUDGET: u32 = 800;
/// Active Module Snapshot budget.
pub const MODULE_SNAPSHOT_TOKEN_BUDGET: u32 = 1_200;
/// Top-K deduplicated hybrid facts budget.
pub const HYBRID_FACTS_TOKEN_BUDGET: u32 = 2_000;
/// Recent conversation turns budget.
pub const RECENT_TURNS_TOKEN_BUDGET: u32 = 1_500;
/// Total deterministic context budget (Doc 08 §TASK-406 verbatim).
pub const TOTAL_CONTEXT_TOKEN_BUDGET: u32 = 5_500;

/// Characters of running text per estimated token for non-Arabic script.
const LATIN_CHARS_PER_TOKEN: u32 = 4;
/// Characters per estimated token for Arabic script (denser tokens).
const ARABIC_CHARS_PER_TOKEN: u32 = 2;

/// True when `ch` is an Arabic-script letter or mark.
#[must_use]
pub fn is_arabic_char(ch: char) -> bool {
    matches!(
        u32::from(ch),
        0x0600..=0x06FF | 0x0750..=0x077F | 0x08A0..=0x08FF | 0xFB50..=0xFDFF | 0xFE70..=0xFEFF
    )
}

/// Deterministic token estimate: `ceil(arabic_chars / 2) + ceil(other_chars / 4)`.
#[must_use]
pub fn estimate_tokens(text: &str) -> u32 {
    let mut arabic: u32 = 0;
    let mut other: u32 = 0;
    for ch in text.chars() {
        if is_arabic_char(ch) {
            arabic += 1;
        } else {
            other += 1;
        }
    }
    arabic.div_ceil(ARABIC_CHARS_PER_TOKEN) + other.div_ceil(LATIN_CHARS_PER_TOKEN)
}

/// Clips `text` deterministically to fit `budget` estimated tokens.
///
/// Drops whole trailing lines first (markdown-safe); a single over-long line
/// is clipped by character prefix via binary search.
#[must_use]
pub fn clip_to_budget(text: &str, budget: u32) -> String {
    if estimate_tokens(text) <= budget {
        return text.trim().to_owned();
    }
    let mut lines: Vec<&str> = text.lines().collect();
    while !lines.is_empty() {
        let candidate = lines.join("\n");
        if estimate_tokens(&candidate) <= budget {
            return candidate.trim().to_owned();
        }
        lines.pop();
    }
    let chars: Vec<char> = text.chars().collect();
    let mut low = 0_usize;
    let mut high = chars.len();
    while low < high {
        let mid = low + (high - low).div_ceil(2);
        let candidate: String = chars[..mid].iter().collect();
        if estimate_tokens(&candidate) <= budget {
            low = mid;
        } else {
            high = mid - 1;
        }
    }
    chars[..low].iter().collect::<String>().trim().to_owned()
}
