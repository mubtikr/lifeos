//! Structured-event publisher for `calendar.proposal_created` (TASK-501;
//! Doc 07 §3.3).
//!
//! The Valkey Streams / apalis transport is a follow-up outside this task's
//! Allowed PR Scope; the port keeps the seam so it drops in unchanged
//! (same pattern as `TracingHealthEventPublisher`).

use async_trait::async_trait;
use lifeos_application::calendar_supervisor::ports::SupervisorEventPublisher;
use lifeos_application::calendar_supervisor::SupervisorServiceError;
use uuid::Uuid;

/// Emits each `calendar.proposal_created` event as one structured JSON
/// tracing record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingSupervisorEventPublisher;

#[async_trait]
impl SupervisorEventPublisher for TracingSupervisorEventPublisher {
    async fn proposal_created(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
        title: &str,
    ) -> Result<(), SupervisorServiceError> {
        tracing::info!(
            event = "calendar.proposal_created",
            user_id = %user_id,
            proposal_id = %proposal_id,
            title,
            "calendar supervisor domain event"
        );
        Ok(())
    }
}
