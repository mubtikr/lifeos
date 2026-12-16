//! Private ClickUp task exporter for the Experiment Converter option [C].
//!
//! The ClickUp ConnectorAdapter exposes only `SetStatus` / `LogFocus`
//! mutations (`domain/src/connectors/mutations.rs`), so task creation cannot
//! be performed through the connector SDK yet. This adapter implements the
//! typed capability seam: once the connector gains a `CreateTask` mutation,
//! this is the single place to swap in the real call.

use async_trait::async_trait;
use lifeos_application::knowledge::ports::PrivateTaskCreator;
use lifeos_domain::knowledge::KnowledgeError;
use uuid::Uuid;

/// Capability-unavailable implementation: fails with the typed
/// `ClickUpExportUnavailable` error that maps to an explicit RFC 7807 409.
#[derive(Debug, Clone, Copy, Default)]
pub struct UnavailablePrivateTaskCreator;

#[async_trait]
impl PrivateTaskCreator for UnavailablePrivateTaskCreator {
    async fn create_private_task(
        &self,
        _user_id: Uuid,
        _title: String,
        _notes: String,
    ) -> Result<Uuid, KnowledgeError> {
        Err(KnowledgeError::ClickUpExportUnavailable)
    }
}
