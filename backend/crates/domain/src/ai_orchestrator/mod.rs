//! System 2 AI orchestrator domain (TASK-404; Doc 04 §3).
//!
//! Pure value objects and policy math: PII redaction for outbound prompts,
//! quota budget allocation, ZDR model tiers, pluggable tool definitions and
//! structured coach cards (Doc 07 §6.4). Zero IO, zero framework imports
//! (Doc 06 §2.2).

pub mod cards;
pub mod error;
pub mod model;
pub mod quota;
pub mod redaction;
pub mod tool;
