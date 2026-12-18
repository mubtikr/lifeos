//! SQLx PostgreSQL repositories for the Universal MCP Hub (TASK-504A).
//!
//! Every statement is tenanted on `user_id` (Doc 06 §2.4-10). Metric writes are
//! transactional: the trajectory snapshot and `goals.metric_current` update
//! commit together. Hub-owned server rows never overlap connector vault
//! prefixes (`clickup:%`, `google-calendar:%`).

use std::sync::Arc;

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::mcp_hub::ports::{
    ApprovalRecord, ApprovalStore, CachedTool, GoalBinding, GoalBindingStore, GoalMetricState,
    HabitVerifier, IndexedTool, McpEventPublisher, McpServerStore, MetricSnapshotRecord, MetricStore,
    NewBinding, NewServer, ServerRef, ToolIndexStore, TransportKind,
};
use lifeos_domain::mcp_hub::{ApprovalStatus, McpHubError};
use lifeos_domain::notifications::{EventPayload, NotificationEvent};
use rust_decimal::Decimal;
use serde_json::Value;
use sqlx::PgPool;
use uuid::Uuid;

use crate::memory::hybrid_search::vector_literal;
use crate::notifications::streams::StreamsEventBus;

const CONNECTOR_PREFIX_1: &str = "clickup:%";
const CONNECTOR_PREFIX_2: &str = "google-calendar:%";

#[derive(sqlx::FromRow)]
struct ServerRow {
    id: Uuid,
    user_id: Uuid,
    name: String,
    transport: String,
    endpoint_or_cmd: Option<String>,
    subscriptions_enabled: bool,
    trusted_local: bool,
    auth_config: Option<Value>,
}

impl ServerRow {
    fn into_server(self) -> Result<ServerRef, McpHubError> {
        let transport = TransportKind::parse(&self.transport).ok_or_else(|| {
            McpHubError::Store(format!("unknown transport in storage: {}", self.transport))
        })?;
        Ok(ServerRef {
            id: self.id,
            user_id: self.user_id,
            name: self.name,
            transport,
            endpoint_or_cmd: self.endpoint_or_cmd,
            subscriptions_enabled: self.subscriptions_enabled,
            trusted_local: self.trusted_local,
            auth_config: self.auth_config,
        })
    }
}

const SERVER_COLUMNS: &str =
    "id, user_id, name, transport, endpoint_or_cmd, subscriptions_enabled, trusted_local, auth_config";

/// `mcp_servers` repository (hub-owned rows only).
pub struct PgMcpServerStore {
    pool: PgPool,
}

impl PgMcpServerStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl McpServerStore for PgMcpServerStore {
    async fn insert(&self, user_id: Uuid, server: NewServer) -> Result<ServerRef, McpHubError> {
        let sql = format!(
            "INSERT INTO mcp_servers \
               (user_id, name, transport, endpoint_or_cmd, auth_config, subscriptions_enabled, trusted_local) \
             VALUES ($1, $2, $3, $4, $5, $6, $7) \
             RETURNING {SERVER_COLUMNS}"
        );
        let row: ServerRow = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(&server.name)
            .bind(server.transport.as_str())
            .bind(&server.endpoint_or_cmd)
            .bind(&server.auth_config)
            .bind(server.subscriptions_enabled)
            .bind(server.trusted_local)
            .fetch_one(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        row.into_server()
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<ServerRef>, McpHubError> {
        let sql = format!(
            "SELECT {SERVER_COLUMNS} FROM mcp_servers \
             WHERE user_id = $1 AND name NOT LIKE '{CONNECTOR_PREFIX_1}' \
               AND name NOT LIKE '{CONNECTOR_PREFIX_2}' \
             ORDER BY created_at ASC, name ASC"
        );
        let rows: Vec<ServerRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        rows.into_iter().map(ServerRow::into_server).collect()
    }

    async fn get(&self, user_id: Uuid, server_id: Uuid) -> Result<Option<ServerRef>, McpHubError> {
        let sql = format!(
            "SELECT {SERVER_COLUMNS} FROM mcp_servers \
             WHERE user_id = $1 AND id = $2 \
               AND name NOT LIKE '{CONNECTOR_PREFIX_1}' AND name NOT LIKE '{CONNECTOR_PREFIX_2}'"
        );
        let row: Option<ServerRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(server_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        row.map(ServerRow::into_server).transpose()
    }

    async fn find_by_name(
        &self,
        user_id: Uuid,
        name: &str,
    ) -> Result<Option<ServerRef>, McpHubError> {
        let sql = format!(
            "SELECT {SERVER_COLUMNS} FROM mcp_servers \
             WHERE user_id = $1 AND name = $2 \
               AND name NOT LIKE '{CONNECTOR_PREFIX_1}' AND name NOT LIKE '{CONNECTOR_PREFIX_2}'"
        );
        let row: Option<ServerRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(name)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        row.map(ServerRow::into_server).transpose()
    }

    async fn delete(&self, user_id: Uuid, server_id: Uuid) -> Result<bool, McpHubError> {
        let sql = format!(
            "DELETE FROM mcp_servers WHERE user_id = $1 AND id = $2 \
             AND name NOT LIKE '{CONNECTOR_PREFIX_1}' AND name NOT LIKE '{CONNECTOR_PREFIX_2}'"
        );
        let result = sqlx::query(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(server_id)
            .execute(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }

    async fn set_subscriptions(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        enabled: bool,
    ) -> Result<Option<ServerRef>, McpHubError> {
        let sql = format!(
            "UPDATE mcp_servers SET subscriptions_enabled = $3 \
             WHERE user_id = $1 AND id = $2 \
               AND name NOT LIKE '{CONNECTOR_PREFIX_1}' AND name NOT LIKE '{CONNECTOR_PREFIX_2}' \
             RETURNING {SERVER_COLUMNS}"
        );
        let row: Option<ServerRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(server_id)
            .bind(enabled)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        row.map(ServerRow::into_server).transpose()
    }

    async fn list_subscription_servers(&self) -> Result<Vec<ServerRef>, McpHubError> {
        let sql = format!(
            "SELECT {SERVER_COLUMNS} FROM mcp_servers \
             WHERE subscriptions_enabled = TRUE AND transport = 'streamable_http' \
               AND name NOT LIKE '{CONNECTOR_PREFIX_1}' AND name NOT LIKE '{CONNECTOR_PREFIX_2}' \
             ORDER BY created_at ASC"
        );
        let rows: Vec<ServerRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        rows.into_iter().map(ServerRow::into_server).collect()
    }
}

#[derive(sqlx::FromRow)]
struct ToolRow {
    id: Uuid,
    server_id: Uuid,
    server_name: String,
    tool_name: String,
    description: String,
    input_schema: Value,
    read_only_hint: bool,
}

impl ToolRow {
    fn into_tool(self) -> CachedTool {
        CachedTool {
            id: self.id,
            server_id: self.server_id,
            server_name: self.server_name,
            tool_name: self.tool_name,
            description: self.description,
            input_schema: self.input_schema,
            read_only_hint: self.read_only_hint,
        }
    }
}

const TOOL_SELECT: &str = "SELECT t.id, t.server_id, srv.name AS server_name, t.tool_name, \
    COALESCE(t.description, '') AS description, \
    COALESCE(t.input_schema, '{}'::jsonb) AS input_schema, \
    t.read_only_hint \
    FROM mcp_tools_cache t \
    JOIN mcp_servers srv ON srv.id = t.server_id AND srv.user_id = t.user_id";

/// `mcp_tools_cache` repository with embedding writes + pgvector search.
pub struct PgToolIndexStore {
    pool: PgPool,
}

impl PgToolIndexStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl ToolIndexStore for PgToolIndexStore {
    async fn replace_tools(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tools: &[IndexedTool],
    ) -> Result<(), McpHubError> {
        let mut tx = self
            .pool
            .begin()
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        for tool in tools {
            let embedding = tool.embedding.as_deref().map(vector_literal);
            sqlx::query(
                "INSERT INTO mcp_tools_cache \
                   (user_id, server_id, tool_name, description, input_schema, read_only_hint, embedding) \
                 VALUES ($1, $2, $3, $4, $5, $6, $7::vector) \
                 ON CONFLICT (server_id, tool_name) DO UPDATE SET \
                   description = EXCLUDED.description, \
                   input_schema = EXCLUDED.input_schema, \
                   read_only_hint = EXCLUDED.read_only_hint, \
                   embedding = EXCLUDED.embedding",
            )
            .bind(user_id)
            .bind(server_id)
            .bind(&tool.spec.name)
            .bind(&tool.spec.description)
            .bind(&tool.spec.input_schema)
            .bind(tool.spec.read_only_hint)
            .bind(embedding)
            .execute(&mut *tx)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        }
        let keep: Vec<String> = tools.iter().map(|tool| tool.spec.name.clone()).collect();
        sqlx::query(
            "DELETE FROM mcp_tools_cache \
             WHERE user_id = $1 AND server_id = $2 AND tool_name <> ALL($3::text[])",
        )
        .bind(user_id)
        .bind(server_id)
        .bind(&keep)
        .execute(&mut *tx)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        tx.commit()
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(())
    }

    async fn list(&self, user_id: Uuid, server_id: Uuid) -> Result<Vec<CachedTool>, McpHubError> {
        let sql = format!(
            "{TOOL_SELECT} WHERE t.user_id = $1 AND t.server_id = $2 ORDER BY t.tool_name ASC"
        );
        let rows: Vec<ToolRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(server_id)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(ToolRow::into_tool).collect())
    }

    async fn find(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tool_name: &str,
    ) -> Result<Option<CachedTool>, McpHubError> {
        let sql =
            format!("{TOOL_SELECT} WHERE t.user_id = $1 AND t.server_id = $2 AND t.tool_name = $3");
        let row: Option<ToolRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(server_id)
            .bind(tool_name)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(row.map(ToolRow::into_tool))
    }

    async fn bound_tools(
        &self,
        user_id: Uuid,
        goal_pillar: Option<&str>,
    ) -> Result<Vec<CachedTool>, McpHubError> {
        let sql = format!(
            "{TOOL_SELECT} \
             WHERE t.user_id = $1 \
               AND EXISTS ( \
                 SELECT 1 FROM mcp_goal_bindings b \
                 JOIN goals g ON g.id = b.goal_id AND g.user_id = b.user_id \
                 JOIN life_pillars p ON p.id = g.pillar_id AND p.user_id = g.user_id \
                 WHERE b.server_id = t.server_id AND b.user_id = t.user_id \
                   AND ($2::text IS NULL OR p.pillar_key = $2) \
                   AND (b.metric_tool = t.tool_name OR t.tool_name = ANY(b.analysis_tools))) \
             ORDER BY srv.name, t.tool_name LIMIT 20"
        );
        let rows: Vec<ToolRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(goal_pillar)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(ToolRow::into_tool).collect())
    }

    async fn top_k_semantic(
        &self,
        user_id: Uuid,
        query_embedding: &[f32],
        limit: i64,
    ) -> Result<Vec<CachedTool>, McpHubError> {
        let literal = vector_literal(query_embedding);
        let sql = format!(
            "{TOOL_SELECT} \
             WHERE t.user_id = $1 AND t.embedding IS NOT NULL \
             ORDER BY t.embedding <=> $2::text::vector \
             LIMIT $3"
        );
        let rows: Vec<ToolRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(literal)
            .bind(limit.max(0))
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(ToolRow::into_tool).collect())
    }
}

#[derive(sqlx::FromRow)]
struct BindingRow {
    id: Uuid,
    user_id: Uuid,
    goal_id: Uuid,
    goal_title: String,
    server_id: Uuid,
    metric_tool: String,
    jsonpath_expr: Option<String>,
    analysis_tools: Vec<String>,
    poll_interval_min: Option<i32>,
    habit_id: Option<Uuid>,
}

impl BindingRow {
    fn into_binding(self) -> GoalBinding {
        GoalBinding {
            id: self.id,
            user_id: self.user_id,
            goal_id: self.goal_id,
            goal_title: self.goal_title,
            server_id: self.server_id,
            metric_tool: self.metric_tool,
            jsonpath_expr: self.jsonpath_expr,
            analysis_tools: self.analysis_tools,
            poll_interval_min: self.poll_interval_min,
            habit_id: self.habit_id,
        }
    }
}

const BINDING_SELECT: &str =
    "SELECT b.id, b.user_id, b.goal_id, g.title AS goal_title, b.server_id, \
    b.metric_tool, b.jsonpath_expr, b.analysis_tools, b.poll_interval_min, b.habit_id \
    FROM mcp_goal_bindings b \
    JOIN goals g ON g.id = b.goal_id AND g.user_id = b.user_id";

/// `mcp_goal_bindings` repository.
pub struct PgGoalBindingStore {
    pool: PgPool,
}

impl PgGoalBindingStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl GoalBindingStore for PgGoalBindingStore {
    async fn insert(&self, user_id: Uuid, binding: NewBinding) -> Result<GoalBinding, McpHubError> {
        let goal_owned: Option<Uuid> =
            sqlx::query_scalar("SELECT id FROM goals WHERE id = $1 AND user_id = $2")
                .bind(binding.goal_id)
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(|error| McpHubError::Store(error.to_string()))?;
        if goal_owned.is_none() {
            return Err(McpHubError::InvalidConfig(
                "goal not found for this user".to_owned(),
            ));
        }
        if let Some(habit_id) = binding.habit_id {
            let habit_owned: Option<Uuid> =
                sqlx::query_scalar("SELECT id FROM habits WHERE id = $1 AND user_id = $2")
                    .bind(habit_id)
                    .bind(user_id)
                    .fetch_optional(&self.pool)
                    .await
                    .map_err(|error| McpHubError::Store(error.to_string()))?;
            if habit_owned.is_none() {
                return Err(McpHubError::InvalidConfig(
                    "habit not found for this user".to_owned(),
                ));
            }
        }
        let id: Uuid = sqlx::query_scalar(
            "INSERT INTO mcp_goal_bindings \
               (user_id, goal_id, server_id, metric_tool, jsonpath_expr, analysis_tools, poll_interval_min, habit_id) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8) \
             RETURNING id",
        )
        .bind(user_id)
        .bind(binding.goal_id)
        .bind(binding.server_id)
        .bind(&binding.metric_tool)
        .bind(&binding.jsonpath_expr)
        .bind(&binding.analysis_tools)
        .bind(binding.poll_interval_min)
        .bind(binding.habit_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        let sql = format!("{BINDING_SELECT} WHERE b.user_id = $1 AND b.id = $2");
        let row: BindingRow = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(id)
            .fetch_one(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(row.into_binding())
    }

    async fn delete(&self, user_id: Uuid, binding_id: Uuid) -> Result<bool, McpHubError> {
        let result = sqlx::query("DELETE FROM mcp_goal_bindings WHERE user_id = $1 AND id = $2")
            .bind(user_id)
            .bind(binding_id)
            .execute(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }

    async fn list(&self, user_id: Uuid) -> Result<Vec<GoalBinding>, McpHubError> {
        let sql = format!("{BINDING_SELECT} WHERE b.user_id = $1 ORDER BY b.created_at ASC");
        let rows: Vec<BindingRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(BindingRow::into_binding).collect())
    }

    async fn get(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
    ) -> Result<Option<GoalBinding>, McpHubError> {
        let sql = format!("{BINDING_SELECT} WHERE b.user_id = $1 AND b.id = $2");
        let row: Option<BindingRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(binding_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(row.map(BindingRow::into_binding))
    }

    async fn due_bindings(&self, now: DateTime<Utc>) -> Result<Vec<GoalBinding>, McpHubError> {
        let sql = format!(
            "{BINDING_SELECT} \
             LEFT JOIN LATERAL ( \
               SELECT MAX(s.recorded_at) AS last_recorded FROM mcp_metric_snapshots s \
               WHERE s.binding_id = b.id AND s.user_id = b.user_id) last ON TRUE \
             WHERE b.poll_interval_min IS NOT NULL AND b.poll_interval_min > 0 \
               AND (last.last_recorded IS NULL \
                    OR last.last_recorded <= $1 - make_interval(mins => b.poll_interval_min)) \
             ORDER BY b.created_at ASC"
        );
        let rows: Vec<BindingRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(now)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(rows.into_iter().map(BindingRow::into_binding).collect())
    }
}

/// Snapshot + goal metric repository (transactional).
pub struct PgMetricStore {
    pool: PgPool,
}

impl PgMetricStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl MetricStore for PgMetricStore {
    async fn record_metric(
        &self,
        user_id: Uuid,
        goal_id: Uuid,
        binding_id: Uuid,
        recorded_at: DateTime<Utc>,
        value: Decimal,
    ) -> Result<Option<Decimal>, McpHubError> {
        let mut tx = self
            .pool
            .begin()
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        let goal_exists: Option<Uuid> =
            sqlx::query_scalar("SELECT id FROM goals WHERE id = $1 AND user_id = $2 FOR UPDATE")
                .bind(goal_id)
                .bind(user_id)
                .fetch_optional(&mut *tx)
                .await
                .map_err(|error| McpHubError::Store(error.to_string()))?;
        if goal_exists.is_none() {
            return Err(McpHubError::Store("bound goal not found".to_owned()));
        }
        let previous: Option<Decimal> =
            sqlx::query_scalar("SELECT metric_current FROM goals WHERE id = $1 AND user_id = $2")
                .bind(goal_id)
                .bind(user_id)
                .fetch_one(&mut *tx)
                .await
                .map_err(|error| McpHubError::Store(error.to_string()))?;
        sqlx::query(
            "INSERT INTO mcp_metric_snapshots (user_id, binding_id, recorded_at, metric_value) \
             VALUES ($1, $2, $3, $4)",
        )
        .bind(user_id)
        .bind(binding_id)
        .bind(recorded_at)
        .bind(value)
        .execute(&mut *tx)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        sqlx::query(
            "UPDATE goals SET metric_current = $3, metric_source_type = 'mcp_tool', \
               mcp_binding_id = $4, updated_at = NOW() \
             WHERE id = $1 AND user_id = $2",
        )
        .bind(goal_id)
        .bind(user_id)
        .bind(value)
        .bind(binding_id)
        .execute(&mut *tx)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        tx.commit()
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(previous)
    }

    async fn list_snapshots(
        &self,
        user_id: Uuid,
        binding_id: Uuid,
        limit: i64,
    ) -> Result<Vec<MetricSnapshotRecord>, McpHubError> {
        let rows: Vec<(DateTime<Utc>, Decimal)> = sqlx::query_as(
            "SELECT recorded_at, metric_value FROM ( \
               SELECT recorded_at, metric_value FROM mcp_metric_snapshots \
               WHERE user_id = $1 AND binding_id = $2 \
               ORDER BY recorded_at DESC LIMIT $3 \
             ) recent ORDER BY recorded_at ASC",
        )
        .bind(user_id)
        .bind(binding_id)
        .bind(limit)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(rows
            .into_iter()
            .map(|(recorded_at, value)| MetricSnapshotRecord { recorded_at, value })
            .collect())
    }

    async fn goal_metrics(
        &self,
        user_id: Uuid,
        goal_id: Uuid,
    ) -> Result<Option<GoalMetricState>, McpHubError> {
        let row: Option<(Option<Decimal>, Option<Decimal>)> = sqlx::query_as(
            "SELECT metric_current, metric_target FROM goals WHERE id = $1 AND user_id = $2",
        )
        .bind(goal_id)
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(row.map(|(metric_current, metric_target)| GoalMetricState {
            metric_current,
            metric_target,
        }))
    }
}

#[derive(sqlx::FromRow)]
struct ApprovalRow {
    id: Uuid,
    user_id: Uuid,
    server_id: Uuid,
    server_name: String,
    tool_name: String,
    arguments_json: Value,
    status: String,
    expires_at: DateTime<Utc>,
}

impl ApprovalRow {
    fn into_record(self) -> Result<ApprovalRecord, McpHubError> {
        let status = ApprovalStatus::parse(&self.status).ok_or_else(|| {
            McpHubError::Store(format!(
                "unknown approval status in storage: {}",
                self.status
            ))
        })?;
        Ok(ApprovalRecord {
            id: self.id,
            user_id: self.user_id,
            server_id: self.server_id,
            server_name: self.server_name,
            tool_name: self.tool_name,
            arguments: self.arguments_json,
            status,
            expires_at: self.expires_at,
        })
    }
}

const APPROVAL_SELECT: &str = "SELECT a.id, a.user_id, a.server_id, srv.name AS server_name, \
    a.tool_name, a.arguments_json, a.status, a.expires_at \
    FROM mcp_tool_approvals a \
    JOIN mcp_servers srv ON srv.id = a.server_id AND srv.user_id = a.user_id";

/// `mcp_tool_approvals` repository.
pub struct PgApprovalStore {
    pool: PgPool,
}

impl PgApprovalStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl ApprovalStore for PgApprovalStore {
    async fn create(
        &self,
        user_id: Uuid,
        server_id: Uuid,
        tool_name: &str,
        arguments: &Value,
        expires_at: DateTime<Utc>,
    ) -> Result<ApprovalRecord, McpHubError> {
        let id: Uuid = sqlx::query_scalar(
            "INSERT INTO mcp_tool_approvals \
               (user_id, server_id, tool_name, arguments_json, expires_at) \
             VALUES ($1, $2, $3, $4, $5) RETURNING id",
        )
        .bind(user_id)
        .bind(server_id)
        .bind(tool_name)
        .bind(arguments)
        .bind(expires_at)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        let sql = format!("{APPROVAL_SELECT} WHERE a.user_id = $1 AND a.id = $2");
        let row: ApprovalRow = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(id)
            .fetch_one(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        row.into_record()
    }

    async fn get(
        &self,
        user_id: Uuid,
        approval_id: Uuid,
    ) -> Result<Option<ApprovalRecord>, McpHubError> {
        let sql = format!("{APPROVAL_SELECT} WHERE a.user_id = $1 AND a.id = $2");
        let row: Option<ApprovalRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(approval_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        row.map(ApprovalRow::into_record).transpose()
    }

    async fn decide(
        &self,
        user_id: Uuid,
        approval_id: Uuid,
        status: ApprovalStatus,
    ) -> Result<Option<ApprovalRecord>, McpHubError> {
        let updated: Option<Uuid> = sqlx::query_scalar(
            "UPDATE mcp_tool_approvals SET status = $3, decided_at = NOW(), updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 AND status = 'pending' \
             RETURNING id",
        )
        .bind(user_id)
        .bind(approval_id)
        .bind(status.as_str())
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        match updated {
            None => Ok(None),
            Some(id) => {
                let sql = format!("{APPROVAL_SELECT} WHERE a.user_id = $1 AND a.id = $2");
                let row: ApprovalRow = sqlx::query_as(sqlx::AssertSqlSafe(sql))
                    .bind(user_id)
                    .bind(id)
                    .fetch_one(&self.pool)
                    .await
                    .map_err(|error| McpHubError::Store(error.to_string()))?;
                Ok(Some(row.into_record()?))
            }
        }
    }

    async fn list_pending(&self, user_id: Uuid) -> Result<Vec<ApprovalRecord>, McpHubError> {
        let sql = format!(
            "{APPROVAL_SELECT} WHERE a.user_id = $1 AND a.status = 'pending' AND a.expires_at > NOW() ORDER BY a.created_at ASC"
        );
        let rows: Vec<ApprovalRow> = sqlx::query_as(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
            .map_err(|error| McpHubError::Store(error.to_string()))?;
        rows.into_iter().map(ApprovalRow::into_record).collect()
    }
}

/// Valkey Streams publisher for `mcp.metric_updated` (Doc 07 §3.3).
pub struct PgMcpEventPublisher {
    valkey_url: String,
    stream_key: String,
    bus: tokio::sync::OnceCell<StreamsEventBus>,
}

impl PgMcpEventPublisher {
    /// Builds the publisher (connects lazily on first event).
    #[must_use]
    pub fn new(valkey_url: impl Into<String>, stream_key: impl Into<String>) -> Self {
        Self {
            valkey_url: valkey_url.into(),
            stream_key: stream_key.into(),
            bus: tokio::sync::OnceCell::new(),
        }
    }

    async fn bus(&self) -> Result<&StreamsEventBus, McpHubError> {
        self.bus
            .get_or_try_init(|| async {
                StreamsEventBus::connect(&self.valkey_url, self.stream_key.clone())
                    .await
                    .map_err(|error| McpHubError::Store(error.to_string()))
            })
            .await
    }
}

#[async_trait]
impl McpEventPublisher for PgMcpEventPublisher {
    async fn metric_updated(
        &self,
        user_id: Uuid,
        _binding_id: Uuid,
        _goal_id: Uuid,
        goal_title: &str,
        _value: Decimal,
    ) -> Result<(), McpHubError> {
        let event = NotificationEvent {
            event_id: format!("mcp-metric-{}", Uuid::new_v4()),
            user_id,
            occurred_at: Utc::now(),
            payload: EventPayload::McpMetricUpdated {
                goal_title: goal_title.to_owned(),
            },
        };
        self.bus()
            .await?
            .publish(&event)
            .await
            .map(|_| ())
            .map_err(|error| McpHubError::Store(error.to_string()))
    }
}

/// `habit_logs` writer for optional MCP habit auto-verification.
pub struct PgHabitVerifier {
    pool: PgPool,
}

impl PgHabitVerifier {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl HabitVerifier for PgHabitVerifier {
    async fn mark_done(
        &self,
        user_id: Uuid,
        habit_id: Uuid,
        date: NaiveDate,
        client_event_id: &str,
    ) -> Result<bool, McpHubError> {
        let habit_owned: Option<Uuid> =
            sqlx::query_scalar("SELECT id FROM habits WHERE id = $1 AND user_id = $2")
                .bind(habit_id)
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(|error| McpHubError::Store(error.to_string()))?;
        if habit_owned.is_none() {
            return Ok(false);
        }
        let inserted: Option<Uuid> = sqlx::query_scalar(
            "INSERT INTO habit_logs (user_id, habit_id, date, status, client_event_id) \
             VALUES ($1, $2, $3, 'done', $4) \
             ON CONFLICT (user_id, client_event_id) DO NOTHING \
             RETURNING id",
        )
        .bind(user_id)
        .bind(habit_id)
        .bind(date)
        .bind(client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| McpHubError::Store(error.to_string()))?;
        Ok(inserted.is_some())
    }
}

/// `Arc` helper so `StreamsEventBus`-backed publishers can share one bus in tests.
pub type SharedEventPublisher = Arc<PgMcpEventPublisher>;
