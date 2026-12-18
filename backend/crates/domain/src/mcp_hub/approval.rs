//! Level 1 approval value types for MCP write tools (Doc 07 §6.4-50; AC 2).

use serde_json::Value;
use uuid::Uuid;

use crate::ai_orchestrator::cards::CoachCard;

/// Lifecycle status of one persisted MCP tool approval.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ApprovalStatus {
    /// Waiting for the user's 1-tap confirmation (execution is halted).
    Pending,
    /// User confirmed; the host executed the tool exactly once.
    Confirmed,
    /// User dismissed the card; the tool never executes.
    Denied,
    /// Pending approval outlived its TTL; the tool never executes.
    Expired,
}

impl ApprovalStatus {
    /// Wire/storage string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Pending => "pending",
            Self::Confirmed => "confirmed",
            Self::Denied => "denied",
            Self::Expired => "expired",
        }
    }

    /// Parses a stored status string.
    #[must_use]
    pub fn parse(value: &str) -> Option<Self> {
        match value {
            "pending" => Some(Self::Pending),
            "confirmed" => Some(Self::Confirmed),
            "denied" => Some(Self::Denied),
            "expired" => Some(Self::Expired),
            _ => None,
        }
    }
}

/// One pending Level 1 approval request (the card the user sees before an
/// MCP write tool executes).
#[derive(Debug, Clone, PartialEq)]
pub struct PendingApproval {
    /// Approval row id.
    pub id: Uuid,
    /// Owning MCP server name (explicit on the card).
    pub server: String,
    /// Tool name (explicit on the card).
    pub tool: String,
    /// Exact JSON arguments shown before execution.
    pub arguments: Value,
}

impl PendingApproval {
    /// Maps to the existing `CoachCard::McpApproval` variant (TASK-404
    /// `mcp_approval_card.dart` renders it) with `read_only: false` — the
    /// card exists only for write tools.
    #[must_use]
    pub fn to_card(&self) -> CoachCard {
        CoachCard::McpApproval {
            server: self.server.clone(),
            tool: self.tool.clone(),
            arguments: self.arguments.clone(),
            read_only: false,
            approval_id: Some(self.id),
            expires: None,
            status: Some(crate::mcp_hub::ApprovalStatus::Pending.as_str().to_owned()),
        }
    }
}
