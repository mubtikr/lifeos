//! SQLx adapter for `external_tasks` (Doc 07 §2; tenanted on every statement,
//! Doc 06 §2.4-10). Ingest dedup is transactional on
//! `(user_id, connector_id, workspace_tag, external_id)` because the schema
//! carries no UNIQUE constraint in this task's scope (plan D11).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::connectors::{
    ConnectorServiceError, ExternalTaskRecord, ExternalTaskRepository, NewExternalTask,
    UpsertOutcome,
};
use sqlx::PgPool;
use uuid::Uuid;

/// PostgreSQL external-task repository.
pub struct PgExternalTaskRepository {
    pool: PgPool,
}

impl PgExternalTaskRepository {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct TaskRow {
    id: Uuid,
    connector_id: Option<Uuid>,
    workspace_tag: Option<String>,
    external_id: String,
    pillar_key: Option<String>,
    title: String,
    due_at: Option<DateTime<Utc>>,
    status: String,
    updated_at: DateTime<Utc>,
    priority: Option<String>,
    list_name: Option<String>,
    url: Option<String>,
    description: Option<String>,
    assignee_name: Option<String>,
    completed_at: Option<DateTime<Utc>>,
    parent_id: Option<String>,
    sync_state: String,
}

impl TaskRow {
    fn into_record(self) -> ExternalTaskRecord {
        ExternalTaskRecord {
            id: self.id,
            connector_id: self.connector_id.unwrap_or_default(),
            workspace_tag: self.workspace_tag.unwrap_or_default(),
            external_id: self.external_id,
            pillar_key: self.pillar_key.unwrap_or_default(),
            title: self.title,
            due_at: self.due_at,
            status: self.status,
            updated_at: self.updated_at,
            priority: self.priority,
            list_name: self.list_name,
            url: self.url,
            description: self.description,
            assignee_name: self.assignee_name,
            completed_at: self.completed_at,
            parent_id: self.parent_id,
            sync_state: self.sync_state,
        }
    }
}

#[async_trait]
impl ExternalTaskRepository for PgExternalTaskRepository {
    #[allow(clippy::too_many_lines)] // transactional advisory-lock upsert
    async fn upsert(
        &self,
        user_id: Uuid,
        task: &NewExternalTask,
    ) -> Result<UpsertOutcome, ConnectorServiceError> {
        type ExistingTask = (
            Uuid,
            String,
            String,
            Option<DateTime<Utc>>,
            Option<String>,
            Option<String>,
            Option<String>,
            Option<String>,
            Option<String>,
            Option<DateTime<Utc>>,
            Option<String>,
        );
        let mut transaction = self
            .pool
            .begin()
            .await
            .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        // The schema carries no UNIQUE constraint on the ingest key in this
        // task's scope (plan D11), so a row-level FOR UPDATE alone cannot
        // block two concurrent first inserts. A transaction-scoped advisory
        // lock on the ingest key serializes them until the first commits; the
        // second then observes the row and returns Unchanged.
        let lock_key = format!(
            "external_task:{}:{}:{}:{}",
            user_id, task.connector_id, task.workspace_tag, task.external_id
        );
        sqlx::query("SELECT pg_advisory_xact_lock(hashtextextended($1, 0))")
            .bind(&lock_key)
            .execute(&mut *transaction)
            .await
            .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        let existing = sqlx::query_as::<_, ExistingTask>(
            "SELECT id, title, status, due_at, priority, list_name, url, description, \
                    assignee_name, completed_at, parent_id FROM external_tasks \
             WHERE user_id = $1 AND connector_id = $2 AND workspace_tag = $3 AND external_id = $4 \
             FOR UPDATE",
        )
        .bind(user_id)
        .bind(task.connector_id)
        .bind(&task.workspace_tag)
        .bind(&task.external_id)
        .fetch_optional(&mut *transaction)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))?;

        let outcome = if let Some((
            id,
            title,
            status,
            due_at,
            priority,
            list_name,
            url,
            description,
            assignee_name,
            completed_at,
            parent_id,
        )) = existing
        {
            if title == task.title
                && status == task.status
                && due_at == task.due_at
                && priority == task.priority
                && list_name == task.list_name
                && url == task.url
                && description == task.description
                && assignee_name == task.assignee_name
                && completed_at == task.completed_at
                && parent_id == task.parent_id
            {
                UpsertOutcome::Unchanged(id)
            } else {
                sqlx::query(
                    "UPDATE external_tasks \
                     SET title = $3, due_at = $4, status = $5, pillar_key = $6, \
                         priority = $7, list_name = $8, url = $9, description = $10, \
                         assignee_name = $11, completed_at = $12, parent_id = $13, \
                         sync_state = 'synced', updated_at = NOW() \
                     WHERE user_id = $1 AND id = $2",
                )
                .bind(user_id)
                .bind(id)
                .bind(&task.title)
                .bind(task.due_at)
                .bind(&task.status)
                .bind(&task.pillar_key)
                .bind(&task.priority)
                .bind(&task.list_name)
                .bind(&task.url)
                .bind(&task.description)
                .bind(&task.assignee_name)
                .bind(task.completed_at)
                .bind(&task.parent_id)
                .execute(&mut *transaction)
                .await
                .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
                UpsertOutcome::Updated(id)
            }
        } else {
            let id = sqlx::query_scalar::<_, Uuid>(
                "INSERT INTO external_tasks \
                 (user_id, connector_id, workspace_tag, external_id, pillar_key, title, due_at, \
                  status, priority, list_name, url, description, assignee_name, completed_at, \
                  parent_id) \
                 VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15) \
                 RETURNING id",
            )
            .bind(user_id)
            .bind(task.connector_id)
            .bind(&task.workspace_tag)
            .bind(&task.external_id)
            .bind(&task.pillar_key)
            .bind(&task.title)
            .bind(task.due_at)
            .bind(&task.status)
            .bind(&task.priority)
            .bind(&task.list_name)
            .bind(&task.url)
            .bind(&task.description)
            .bind(&task.assignee_name)
            .bind(task.completed_at)
            .bind(&task.parent_id)
            .fetch_one(&mut *transaction)
            .await
            .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
            UpsertOutcome::Inserted(id)
        };
        transaction
            .commit()
            .await
            .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        Ok(outcome)
    }

    async fn get_for_user(
        &self,
        user_id: Uuid,
        task_id: Uuid,
    ) -> Result<Option<ExternalTaskRecord>, ConnectorServiceError> {
        let row = sqlx::query_as::<_, TaskRow>(
            "SELECT id, connector_id, workspace_tag, external_id, pillar_key, title, due_at, \
                    status, updated_at, priority, list_name, url, description, assignee_name, \
                    completed_at, parent_id, sync_state \
             FROM external_tasks WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(task_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        Ok(row.map(TaskRow::into_record))
    }

    async fn update_status(
        &self,
        user_id: Uuid,
        task_id: Uuid,
        status: &str,
    ) -> Result<bool, ConnectorServiceError> {
        let result = sqlx::query(
            "UPDATE external_tasks SET status = $3, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(task_id)
        .bind(status)
        .execute(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }

    async fn list_for_user(
        &self,
        user_id: Uuid,
        workspace_tag: Option<&str>,
    ) -> Result<Vec<ExternalTaskRecord>, ConnectorServiceError> {
        let rows = if let Some(tag) = workspace_tag {
            sqlx::query_as::<_, TaskRow>(
                "SELECT id, connector_id, workspace_tag, external_id, pillar_key, title, due_at, \
                        status, updated_at, priority, list_name, url, description, assignee_name, \
                        completed_at, parent_id, sync_state \
                 FROM external_tasks WHERE user_id = $1 AND workspace_tag = $2 \
                 ORDER BY due_at NULLS LAST, created_at, id",
            )
            .bind(user_id)
            .bind(tag)
            .fetch_all(&self.pool)
            .await
        } else {
            sqlx::query_as::<_, TaskRow>(
                "SELECT id, connector_id, workspace_tag, external_id, pillar_key, title, due_at, \
                        status, updated_at, priority, list_name, url, description, assignee_name, \
                        completed_at, parent_id, sync_state \
                 FROM external_tasks WHERE user_id = $1 \
                 ORDER BY due_at NULLS LAST, created_at, id",
            )
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
        }
        .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        Ok(rows.into_iter().map(TaskRow::into_record).collect())
    }
}
