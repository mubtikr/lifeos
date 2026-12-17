//! Pluggable Tool Registry contract (TASK-404).
//!
//! Phase 5 superpowers (Calendar Supervisor, Asset Valuator, Universal MCP
//! tools) plug directly into System 2 by implementing [`System2Tool`] and
//! registering it with a `ToolRegistry` port — no orchestrator refactor.

use serde::{Deserialize, Serialize};
use serde_json::Value;

/// Wire definition of one System 2 tool (OpenAI-compatible function shape).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ToolDefinition {
    /// Owning MCP server (`lifeos` for built-in Phase 5 tools).
    pub server: String,
    /// Tool name passed to the model.
    pub name: String,
    /// Human/model readable description.
    pub description: String,
    /// JSON Schema of the tool arguments.
    pub input_schema: Value,
    /// True when the tool only reads (auto-executable in reviews/chats);
    /// write tools always require a 1-tap approval card (Doc 04 §3.3-30).
    pub read_only: bool,
}

/// A pluggable System 2 tool. Implement this trait to add a superpower.
pub trait System2Tool: Send + Sync {
    /// Returns the wire definition the model sees and the host executes.
    fn definition(&self) -> ToolDefinition;
}

/// Convenience wrapper for static (non-dynamic) tools.
#[derive(Debug, Clone)]
pub struct StaticTool {
    definition: ToolDefinition,
}

impl StaticTool {
    /// Wraps one fixed definition.
    #[must_use]
    pub const fn new(definition: ToolDefinition) -> Self {
        Self { definition }
    }
}

impl System2Tool for StaticTool {
    fn definition(&self) -> ToolDefinition {
        self.definition.clone()
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;
    use serde_json::json;

    #[test]
    fn static_tool_exposes_its_definition() {
        let definition = ToolDefinition {
            server: "lifeos".to_owned(),
            name: "asset_valuator".to_owned(),
            description: "Estimate resale value".to_owned(),
            input_schema: json!({"type": "object", "properties": {"asset_id": {"type": "string"}}}),
            read_only: true,
        };
        let tool = StaticTool::new(definition.clone());
        assert_eq!(tool.definition(), definition);
    }
}
