//! Dynamic Goal-Scoped MCP Tool Router (Doc 04 §3.3-30; TASK-504A).
//!
//! Implements the TASK-404 [`ToolRegistry`] port without touching the
//! orchestrator: injects ONLY (a) tools bound to the active Goal/Pillar via
//! `mcp_goal_bindings`, plus (b) the top-K semantically matching cached tools
//! (pgvector cosine over the 1024-dim embedding), capped at
//! [`TOOL_INJECTION_LIMIT`]. Write tools stay visible as definitions — the
//! execution gate in `McpHubService::invoke_tool` is what blocks them.

use std::collections::HashSet;
use std::sync::Arc;

use async_trait::async_trait;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::tool::ToolDefinition;
use uuid::Uuid;

use crate::ai_orchestrator::ports::ToolRegistry;

use super::ports::{CachedTool, ToolEmbedder, ToolIndexStore};

/// Hard cap on tools injected per System 2 request (same constant as TASK-404).
pub const TOOL_INJECTION_LIMIT: usize = 10;

/// Goal-scoped MCP tool router implementing the System 2 [`ToolRegistry`].
pub struct McpGoalScopedToolRouter {
    tools: Arc<dyn ToolIndexStore>,
    embedder: Arc<dyn ToolEmbedder>,
    top_k: i64,
}

impl McpGoalScopedToolRouter {
    /// Builds the router over the cache store + embedder.
    #[must_use]
    pub fn new(
        tools: Arc<dyn ToolIndexStore>,
        embedder: Arc<dyn ToolEmbedder>,
        top_k: i64,
    ) -> Self {
        Self {
            tools,
            embedder,
            top_k: top_k.max(0),
        }
    }
}

fn into_definition(tool: CachedTool) -> ToolDefinition {
    ToolDefinition {
        server: tool.server_name,
        name: tool.tool_name,
        description: tool.description,
        input_schema: tool.input_schema,
        read_only: tool.read_only_hint,
    }
}

#[async_trait]
impl ToolRegistry for McpGoalScopedToolRouter {
    async fn tools_for_goal(
        &self,
        user_id: Uuid,
        goal_pillar: Option<&str>,
    ) -> Result<Vec<ToolDefinition>, AiOrchestratorError> {
        let store_error = |error: lifeos_domain::mcp_hub::McpHubError| {
            AiOrchestratorError::Store(format!("MCP tool router: {error}"))
        };
        let mut definitions = Vec::new();
        let mut seen: HashSet<(String, String)> = HashSet::new();
        let mut push_unique = |tool: CachedTool, definitions: &mut Vec<ToolDefinition>| {
            if definitions.len() >= TOOL_INJECTION_LIMIT {
                return;
            }
            let key = (tool.server_name.clone(), tool.tool_name.clone());
            if seen.insert(key) {
                definitions.push(into_definition(tool));
            }
        };

        // (a) Tools bound to the active goal / pillar — always first.
        for tool in self
            .tools
            .bound_tools(user_id, goal_pillar)
            .await
            .map_err(store_error)?
        {
            push_unique(tool, &mut definitions);
        }

        // (b) Top-K semantic matches for the active context. Embedder failure
        // degrades gracefully to the bound tools only — an unavailable
        // embedding service must never turn Coach into a blanket 500.
        if definitions.len() < TOOL_INJECTION_LIMIT && self.top_k > 0 {
            let query = match goal_pillar {
                Some(pillar) => format!("goal pillar {pillar}"),
                None => "active goals".to_owned(),
            };
            match self.embedder.embed(&query).await {
                Ok(embedding) => {
                    let semantic = self
                        .tools
                        .top_k_semantic(user_id, &embedding, self.top_k)
                        .await
                        .map_err(store_error)?;
                    for tool in semantic {
                        push_unique(tool, &mut definitions);
                    }
                }
                Err(error) => {
                    tracing::warn!(
                        %error,
                        "MCP tool router: embedder unavailable; continuing with bound tools only"
                    );
                }
            }
        }

        definitions.truncate(TOOL_INJECTION_LIMIT);
        Ok(definitions)
    }
}
