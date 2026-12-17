//! Universal MCP Client Hub domain types (TASK-504A; Doc 03 §4).
//!
//! Pure logic only (Doc 06 §2.2): SSRF host policy, deterministic JSONPath
//! metric extraction, approval value types and typed errors. Zero IO.

pub mod approval;
pub mod error;
pub mod extraction;
pub mod ssrf;

pub use approval::{ApprovalStatus, PendingApproval};
pub use error::McpHubError;
pub use extraction::{extract, extract_decimal};
pub use ssrf::{
    is_blocked_ip, redirect_policy_decision, validate_host_literal, validate_resolved_ips,
    HostPolicy,
};

#[cfg(test)]
mod tests;
