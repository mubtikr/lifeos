//! Module 2 time/focus domain rules (TASK-103A): Daily Highlights, Evening
//! Memory Anchors and the life filmstrip windows (Doc 02 §2.2).
//!
//! Pure Rust: zero IO, zero framework imports (Doc 06 §2.2).

pub mod anchor;
pub mod filmstrip;
pub mod highlight;

pub use anchor::{validate_anchor, AnchorError, MemoryAnchorDraft, MAX_SENTENCE_CHARS};
pub use filmstrip::{window, FilmstripRange};
pub use highlight::{
    stale_write, validate_highlight, HighlightCategory, HighlightDraft, HighlightError,
    HighlightStatus, MAX_BLOCKER_TAG_CHARS, MAX_HIGHLIGHT_TITLE_CHARS,
};
