//! Use-case ports consumed by the interface layer (Doc 06 §2.2).

#![forbid(unsafe_code)]

pub mod account;
pub mod ai_orchestrator;
pub mod assets;
pub mod auth;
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
pub mod priority;
pub mod sensory;
pub mod spiritual_relations;
pub mod time_focus;

use lifeos_domain::DependencyState;

/// A single external dependency that readiness can probe.
#[async_trait::async_trait]
pub trait DependencyProbe: Send + Sync {
    /// Returns the current state of the dependency.
    async fn check(&self) -> DependencyState;
}
