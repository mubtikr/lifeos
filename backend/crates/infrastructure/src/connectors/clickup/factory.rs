//! Adapter factory binding each registered workspace to its own
//! [`ClickUpConnector`] instance (structural isolation, TASK-205A AC).

use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use async_trait::async_trait;
use lifeos_application::connectors::{
    ConnectorAdapter, ConnectorAdapterFactory, ConnectorClock, ConnectorRateLimiter,
    ConnectorServiceError, TokenVault,
};
use uuid::Uuid;

use super::client::{CircuitBreaker, ClickUpConfig, ClickUpConnector, ClickUpDeps};

/// Loads decrypted credentials from the vault and builds a per-workspace
/// ClickUp adapter with its own rate-limit budget and circuit breaker.
pub struct ClickUpAdapterFactory {
    vault: Arc<dyn TokenVault>,
    limiter: Arc<dyn ConnectorRateLimiter>,
    clock: Arc<dyn ConnectorClock>,
    config: ClickUpConfig,
    /// One shared breaker per connector id so open state persists across the
    /// adapter instances built for successive service calls.
    breakers: Mutex<HashMap<Uuid, Arc<CircuitBreaker>>>,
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
            breakers: Mutex::new(HashMap::new()),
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
        let breaker = {
            let mut breakers = self
                .breakers
                .lock()
                .unwrap_or_else(std::sync::PoisonError::into_inner);
            Arc::clone(breakers.entry(connector_id).or_insert_with(|| {
                Arc::new(CircuitBreaker::new(
                    self.config.breaker_failure_threshold,
                    self.config.breaker_open_for,
                ))
            }))
        };
        let connector = ClickUpConnector::new(
            user_id,
            connector_id,
            credentials,
            self.config.clone(),
            ClickUpDeps {
                vault: Arc::clone(&self.vault),
                limiter: Arc::clone(&self.limiter),
                clock: Arc::clone(&self.clock),
                breaker,
            },
        )?;
        Ok(Arc::new(connector))
    }
}
