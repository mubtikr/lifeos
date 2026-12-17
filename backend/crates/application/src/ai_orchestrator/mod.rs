//! System 2 AI orchestrator use cases (TASK-404; Doc 06 §2.2 ports & services).

pub mod briefing;
pub mod ports;
pub mod service;
#[cfg(test)]
mod tests;

pub use service::{ChatCommand, OrchestratorPorts, OrchestratorService, WeeklyReviewScheduler};
