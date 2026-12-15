//! Adapter factory binding each registered workspace to its own
//! [`ClickUpConnector`] instance (structural isolation, TASK-205A AC).

use std::sync::Arc;

use async_trait::async_trait;
use lifeos_application::connectors::{
    ConnectorAdapter, ConnectorAdapterFactory, ConnectorClock, ConnectorRateLimiter,
    ConnectorServiceError, TokenVault,
};
use uuid::Uuid;

use super::client::{ClickUpConfig, ClickUpConnector};

/// Loads decrypted credentials from the vault and builds a per-workspace
/// ClickUp adapter with its own rate-limit budget and circuit breaker.
pub struct ClickUpAdapterFactory {
    vault: Arc<dyn TokenVault>,
    limiter: Arc<dyn ConnectorRateLimiter>,
    clock: Arc<dyn ConnectorClock>,
    config: ClickUpConfig,
}

impl ClickUpAdapterFactory {
    /// Wraps the vault, rate limiter, clock, and ClickUp HTTP configuration.
    #[must_use]
    pub fn new(
        vault: Arc<dyn TokenVault>,
        limiter: Arc<dyn ConnectorRateLimiter>,
        clock: Arc<dyn ConnectorClock>,
        config: ClickUpConfig,
    ) -> Self {
        Self {
            vault,
            limiter,
            clock,
            config,
        }
    }
}

#[async_trait]
impl ConnectorAdapterFactory for ClickUpAdapterFactory {
    async fn adapter_for(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<Arc<dyn ConnectorAdapter>, ConnectorServiceError> {
        let credentials = self
            .vault
            .load(user_id, connector_id)
            .await?
            .ok_or_else(|| {
                ConnectorServiceError::NotFound(format!(
                    "connector {connector_id} credentials not found"
                ))
            })?;
        let connector = ClickUpConnector::new(
            user_id,
            connector_id,
            credentials,
            Arc::clone(&self.vault),
            Arc::clone(&self.limiter),
            Arc::clone(&self.clock),
            self.config.clone(),
        )?;
        Ok(Arc::new(connector))
    }
}
