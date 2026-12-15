//! SQLx registration adapter over `mcp_servers` (tenanted on every statement;
//! Doc 06 §2.4-10, Doc 07 §2). ClickUp workspaces are stored as
//! `name = 'clickup:<workspace_tag>'`, `transport = 'streamable_http'`,
//! encrypted credentials in `auth_encrypted` — see plan D4.

use async_trait::async_trait;
use lifeos_application::connectors::{
    ConnectorRegistrationRepository, ConnectorServiceError, RegistrationRef,
};
use lifeos_domain::connectors::WorkspaceTag;
use sqlx::PgPool;
use uuid::Uuid;

/// PostgreSQL registration repository.
pub struct PgConnectorRegistrationRepository {
    pool: PgPool,
}

impl PgConnectorRegistrationRepository {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl ConnectorRegistrationRepository for PgConnectorRegistrationRepository {
    async fn create(
        &self,
        user_id: Uuid,
        workspace_tag: &WorkspaceTag,
    ) -> Result<Uuid, ConnectorServiceError> {
        let name = format!("clickup:{}", workspace_tag.as_str());
        sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO mcp_servers (user_id, name, transport, endpoint_or_cmd) \
             VALUES ($1, $2, 'streamable_http', 'https://api.clickup.com') RETURNING id",
        )
        .bind(user_id)
        .bind(&name)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }

    async fn list_ids(&self, user_id: Uuid) -> Result<Vec<Uuid>, ConnectorServiceError> {
        sqlx::query_scalar::<_, Uuid>(
            "SELECT id FROM mcp_servers WHERE user_id = $1 AND name LIKE 'clickup:%' \
             ORDER BY created_at, id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }

    async fn list_all(&self) -> Result<Vec<RegistrationRef>, ConnectorServiceError> {
        let rows = sqlx::query_as::<_, (Uuid, Uuid)>(
            "SELECT user_id, id FROM mcp_servers WHERE name LIKE 'clickup:%' \
             ORDER BY created_at, id",
        )
        .fetch_all(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        Ok(rows
            .into_iter()
            .map(|(user_id, connector_id)| RegistrationRef {
                user_id,
                connector_id,
            })
            .collect())
    }

    async fn owner_of(&self, connector_id: Uuid) -> Result<Option<Uuid>, ConnectorServiceError> {
        // Routing lookup by connector UUID alone: the owner resolved here is
        // only used to load the encrypted registration secret so the inbound
        // HMAC signature can be verified before any user data is touched
        // (Doc 06 §2.4-10).
        sqlx::query_scalar::<_, Uuid>(
            "SELECT user_id FROM mcp_servers WHERE id = $1 AND name LIKE 'clickup:%'",
        )
        .bind(connector_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }

    async fn exists(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<bool, ConnectorServiceError> {
        sqlx::query_scalar::<_, bool>(
            "SELECT EXISTS( \
               SELECT 1 FROM mcp_servers \
               WHERE user_id = $1 AND id = $2 AND name LIKE 'clickup:%' \
             )",
        )
        .bind(user_id)
        .bind(connector_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }

    async fn delete(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<bool, ConnectorServiceError> {
        let result = sqlx::query(
            "DELETE FROM mcp_servers WHERE user_id = $1 AND id = $2 AND name LIKE 'clickup:%'",
        )
        .bind(user_id)
        .bind(connector_id)
        .execute(&self.pool)
        .await
        .map_err(|error| ConnectorServiceError::store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }
}
