//! Pure domain layer: zero IO, zero framework imports (Doc 06 §2.2).

#![forbid(unsafe_code)]

pub mod ai_orchestrator;
pub mod assets;
pub mod calendar_supervisor;
pub mod connectors;
pub mod finance;
pub mod health_habits;
pub mod identity;
pub mod knowledge;
pub mod laya;
pub mod mcp_hub;
pub mod memory;
pub mod notifications;
pub mod prayer;
pub mod priority;
pub mod sensory;
pub mod spiritual_relations;
pub mod time_focus;

/// Outcome of one dependency readiness probe.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DependencyState {
    /// The dependency answered successfully.
    Ready,
    /// The dependency refused or failed to answer.
    Unavailable,
}

impl DependencyState {
    /// Stable wire string used by the readiness payload.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Ready => "ok",
            Self::Unavailable => "unavailable",
        }
    }
}
