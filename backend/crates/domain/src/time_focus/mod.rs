//! Module 2 time/focus domain rules: Daily Highlights, Evening Memory
//! Anchors, the life filmstrip windows (TASK-103A), passive telemetry blocks
//! and Laser Mode (TASK-106; Doc 02 §2.2).
//!
//! Pure Rust: zero IO, zero framework imports (Doc 06 §2.2).

pub mod anchor;
pub mod filmstrip;
pub mod highlight;
pub mod laser;
pub mod telemetry;

pub use anchor::{validate_anchor, AnchorError, MemoryAnchorDraft, MAX_SENTENCE_CHARS};
pub use filmstrip::{window, FilmstripRange};
pub use highlight::{
    stale_write, validate_highlight, HighlightCategory, HighlightDraft, HighlightError,
    HighlightStatus, MAX_BLOCKER_TAG_CHARS, MAX_HIGHLIGHT_TITLE_CHARS,
};
pub use laser::{next_action, LaserAction, LaserMode, PauseKind};
pub use telemetry::{
    normalize_domain, strip_query_params, validate_batch_len, validate_block, FocusClass,
    TelemetryBlockDraft, TelemetryBlockInput, TelemetryError, MAX_APP_BUNDLE_ID_CHARS,
    MAX_BATCH_ITEMS, MAX_CLIENT_EVENT_ID_CHARS, MAX_DOMAIN_CHARS, MAX_DURATION_SECS,
    MIN_DURATION_SECS,
};
