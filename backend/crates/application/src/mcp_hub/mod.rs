//! Universal MCP Client Hub use-case layer (TASK-504A; Doc 03 §4).

pub mod ports;
pub mod router;
pub mod service;

pub use ports::*;
pub use router::McpGoalScopedToolRouter;
pub use service::{InvokeOutcome, McpHubConfig, McpHubPorts, McpHubService, RegisterServerCommand};

#[cfg(test)]
mod tests;
