//! Connector SDK adapters: AES-256-GCM vault, SQLx repositories, the ClickUp
//! client, and the apalis sync workers (TASK-205A; Doc 03 §1–2).

pub mod apalis_jobs;
pub mod calendar;
pub mod clickup;
pub mod config;
pub mod cursor_store;
pub mod event_publisher;
pub mod external_task_repo;
pub mod rate_limiter;
pub mod registration_repo;
pub mod vault;

use chrono::{DateTime, Utc};
use lifeos_application::connectors::ConnectorClock;

pub use apalis_jobs::{spawn_connector_sync_runtime, ConnectorRuntimeHandles, ConnectorSyncJob};
pub use clickup::{
    ClickUpAdapterFactory, ClickUpConfig, ClickUpConnector, ClickUpWebhookCodec,
    HttpClickUpDiscovery, HttpClickUpOAuth,
};
pub use config::{ConnectorConfigError, ConnectorSettings};
pub use cursor_store::ValkeySyncCursorStore;
pub use event_publisher::TracingConnectorEventPublisher;
pub use external_task_repo::PgExternalTaskRepository;
pub use rate_limiter::InMemoryRateLimiter;
pub use registration_repo::PgConnectorRegistrationRepository;
pub use vault::AesGcmVault;

/// Wall-clock time source for the connector service.
#[derive(Debug, Clone, Copy, Default)]
pub struct SystemClock;

impl ConnectorClock for SystemClock {
    fn now(&self) -> DateTime<Utc> {
        Utc::now()
    }
}

#[cfg(test)]
mod tests;
