//! MCP-cache-backed tool registry (TASK-404; Doc 04 §3.3-30).
//!
//! Serves the tenant's cached MCP tools bound to the active goal pillar so
//! Phase 5 tools and registered MCP servers plug into System 2 without
//! touching the orchestrator. Tenancy: every row filters `user_id = $1`.

use async_trait::async_trait;
use lifeos_application::ai_orchestrator::ports::ToolRegistry;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use lifeos_domain::ai_orchestrator::tool::ToolDefinition;
use sqlx::PgPool;
use uuid::Uuid;

/// Default top-K tools injected per request to avoid context bloat.
pub const TOOL_INJECTION_LIMIT: i64 = 10;

#[derive(sqlx::FromRow)]
struct ToolRow {
    server_name: String,
    tool_name: String,
    description: String,
    input_schema: serde_json::Value,
    read_only_hint: bool,
}

impl ToolRow {
    fn into_definition(self) -> ToolDefinition {
        ToolDefinition {
            server: self.server_name,
            name: self.tool_name,
            description: self.description,
            input_schema: self.input_schema,
            read_only: self.read_only_hint,
        }
    }
}

const SELECT_ALL_SQL: &str = "SELECT srv.name AS server_name, t.tool_name AS tool_name, \
    COALESCE(t.description, '') AS description, \
    COALESCE(t.input_schema, '{}'::jsonb) AS input_schema, \
    t.read_only_hint AS read_only_hint \
    FROM mcp_tools_cache t \
    JOIN mcp_servers srv ON srv.id = t.server_id AND srv.user_id = t.user_id \
    WHERE t.user_id = $1 \
    GROUP BY srv.name, t.tool_name, t.description, t.input_schema, t.read_only_hint \
    ORDER BY srv.name, t.tool_name LIMIT $2";

const SELECT_BY_PILLAR_SQL: &str = "SELECT srv.name AS server_name, t.tool_name AS tool_name, \
    COALESCE(t.description, '') AS description, \
    COALESCE(t.input_schema, '{}'::jsonb) AS input_schema, \
    t.read_only_hint AS read_only_hint \
    FROM mcp_tools_cache t \
    JOIN mcp_servers srv ON srv.id = t.server_id AND srv.user_id = t.user_id \
    WHERE t.user_id = $1 AND EXISTS ( \
      SELECT 1 FROM mcp_goal_bindings b \
      JOIN goals g ON g.id = b.goal_id AND g.user_id = b.user_id \
      JOIN life_pillars p ON p.id = g.pillar_id AND p.user_id = g.user_id \
      WHERE b.server_id = srv.id AND b.user_id = t.user_id AND p.pillar_key = $2) \
    GROUP BY srv.name, t.tool_name, t.description, t.input_schema, t.read_only_hint \
    ORDER BY srv.name, t.tool_name LIMIT $3";

/// Registry over `mcp_tools_cache` + `mcp_goal_bindings`.
pub struct CachedMcpToolRegistry {
    pool: PgPool,
}

impl CachedMcpToolRegistry {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl ToolRegistry for CachedMcpToolRegistry {
    async fn tools_for_goal(
        &self,
        user_id: Uuid,
        goal_pillar: Option<&str>,
    ) -> Result<Vec<ToolDefinition>, AiOrchestratorError> {
        let rows = match goal_pillar {
            Some(pillar) => {
                sqlx::query_as::<_, ToolRow>(SELECT_BY_PILLAR_SQL)
                    .bind(user_id)
                    .bind(pillar)
                    .bind(TOOL_INJECTION_LIMIT)
                    .fetch_all(&self.pool)
                    .await
            }
            None => {
                sqlx::query_as::<_, ToolRow>(SELECT_ALL_SQL)
                    .bind(user_id)
                    .bind(TOOL_INJECTION_LIMIT)
                    .fetch_all(&self.pool)
                    .await
            }
        }
        .map_err(|error| AiOrchestratorError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(ToolRow::into_definition).collect())
    }
}
