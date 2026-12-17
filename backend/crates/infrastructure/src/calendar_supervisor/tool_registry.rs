//! Composite System 2 tool registry that appends the built-in Calendar
//! Supervisor proposal tool to the tenant's cached MCP tools (TASK-501;
//! TASK-404 `ToolRegistry` port, Doc 04 §3.3-30).

use std::sync::Arc;

use async_trait::async_trait;
use lifeos_application::ai_orchestrator::ports::ToolRegistry;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::tool::{System2Tool, ToolDefinition};
use lifeos_domain::calendar_supervisor::SupervisorScheduleTool;
use uuid::Uuid;

/// Decorates any [`ToolRegistry`] with the Calendar Supervisor tool.
pub struct SupervisorAwareToolRegistry {
    inner: Arc<dyn ToolRegistry>,
}

impl SupervisorAwareToolRegistry {
    /// Wraps an existing registry.
    #[must_use]
    pub fn new(inner: Arc<dyn ToolRegistry>) -> Self {
        Self { inner }
    }
}

#[async_trait]
impl ToolRegistry for SupervisorAwareToolRegistry {
    async fn tools_for_goal(
        &self,
        user_id: Uuid,
        goal_pillar: Option<&str>,
    ) -> Result<Vec<ToolDefinition>, AiOrchestratorError> {
        let mut tools = self.inner.tools_for_goal(user_id, goal_pillar).await?;
        let supervisor = SupervisorScheduleTool.definition();
        let already_present = tools
            .iter()
            .any(|tool| tool.server == supervisor.server && tool.name == supervisor.name);
        if !already_present {
            tools.push(supervisor);
        }
        Ok(tools)
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use lifeos_domain::calendar_supervisor::SUPERVISOR_TOOL_NAME;
    use serde_json::json;

    use super::*;

    struct StaticRegistry(Vec<ToolDefinition>);

    #[async_trait]
    impl ToolRegistry for StaticRegistry {
        async fn tools_for_goal(
            &self,
            _user_id: Uuid,
            _goal_pillar: Option<&str>,
        ) -> Result<Vec<ToolDefinition>, AiOrchestratorError> {
            Ok(self.0.clone())
        }
    }

    fn mcp_tool(name: &str) -> ToolDefinition {
        ToolDefinition {
            server: "clickup".to_owned(),
            name: name.to_owned(),
            description: "MCP tool".to_owned(),
            input_schema: json!({"type": "object"}),
            read_only: true,
        }
    }

    #[tokio::test]
    async fn appends_the_supervisor_tool_once() {
        let inner = Arc::new(StaticRegistry(vec![mcp_tool("clickup_search")]));
        let registry = SupervisorAwareToolRegistry::new(inner);
        let tools = registry
            .tools_for_goal(Uuid::from_u128(1), Some("career"))
            .await
            .unwrap();
        assert_eq!(tools.len(), 2);
        assert_eq!(tools[0].name, "clickup_search");
        assert_eq!(tools[1].name, SUPERVISOR_TOOL_NAME);
        assert_eq!(tools[1].server, "lifeos");
        assert!(tools[1].read_only);

        // A registry that already exposes the supervisor tool is not duplicated.
        let already = Arc::new(StaticRegistry(vec![SupervisorScheduleTool.definition()]));
        let registry = SupervisorAwareToolRegistry::new(already);
        let tools = registry
            .tools_for_goal(Uuid::from_u128(1), None)
            .await
            .unwrap();
        assert_eq!(tools.len(), 1);
    }
}
