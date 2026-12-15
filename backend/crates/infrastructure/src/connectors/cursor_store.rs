//! Valkey-backed sync cursor store (Doc 03 §1 "sync cursor states").

use async_trait::async_trait;
use lifeos_application::connectors::{ConnectorServiceError, SyncCursorStore};
use uuid::Uuid;

/// Cursor TTL: a stale cursor expires after 90 days.
const CURSOR_TTL_SECS: u64 = 90 * 24 * 60 * 60;

/// Stores one cursor token per connector id in Valkey/Redis.
pub struct ValkeySyncCursorStore {
    client: redis::Client,
}

impl ValkeySyncCursorStore {
    /// Wraps an existing Valkey client.
    #[must_use]
    pub const fn new(client: redis::Client) -> Self {
        Self { client }
    }

    fn key(connector_id: Uuid) -> String {
        format!("connectors:cursor:{connector_id}")
    }

    async fn connection(&self) -> Result<redis::aio::MultiplexedConnection, ConnectorServiceError> {
        self.client
            .get_multiplexed_async_connection()
            .await
            .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }
}

#[async_trait]
impl SyncCursorStore for ValkeySyncCursorStore {
    async fn get(&self, connector_id: Uuid) -> Result<Option<String>, ConnectorServiceError> {
        let mut connection = self.connection().await?;
        redis::cmd("GET")
            .arg(Self::key(connector_id))
            .query_async::<Option<String>>(&mut connection)
            .await
            .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }

    async fn set(&self, connector_id: Uuid, cursor: &str) -> Result<(), ConnectorServiceError> {
        let mut connection = self.connection().await?;
        redis::cmd("SET")
            .arg(Self::key(connector_id))
            .arg(cursor)
            .arg("EX")
            .arg(CURSOR_TTL_SECS)
            .query_async::<()>(&mut connection)
            .await
            .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }

    async fn clear(&self, connector_id: Uuid) -> Result<(), ConnectorServiceError> {
        let mut connection = self.connection().await?;
        redis::cmd("DEL")
            .arg(Self::key(connector_id))
            .query_async::<i64>(&mut connection)
            .await
            .map(|_| ())
            .map_err(|error| ConnectorServiceError::store(error.to_string()))
    }
}
