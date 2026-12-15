//! Structured-event publisher for `task.synced` (Doc 03 §1, Doc 07 §3.3).
//!
//! The Redis Streams / apalis transport is a follow-up outside this task's
//! Allowed PR Scope; the port keeps the seam so it drops in unchanged.

use async_trait::async_trait;
use lifeos_application::connectors::{ConnectorEvent, ConnectorEventPublisher};
use uuid::Uuid;

/// Emits each connector event as one structured JSON tracing record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingConnectorEventPublisher;

#[async_trait]
impl ConnectorEventPublisher for TracingConnectorEventPublisher {
    async fn publish(&self, user_id: Uuid, event: ConnectorEvent) {
        tracing::info!(
            event = "task.synced",
            user_id = %user_id,
            workspace_tag = %event.workspace_tag,
            pillar_key = %event.pillar_key,
            external_id = %event.external_id,
            title = %event.title,
            status = %event.status,
            "connector domain event"
        );
    }
}
