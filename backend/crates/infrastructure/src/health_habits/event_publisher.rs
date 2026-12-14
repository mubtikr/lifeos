//! Structured-event publisher for `biometric.synced` (TASK-301).
//!
//! The Redis Streams / apalis transport is a follow-up outside this task's
//! Allowed PR Scope; the port keeps the seam so it drops in unchanged.

use async_trait::async_trait;
use lifeos_application::health_habits::ports::{HealthEvent, HealthEventPublisher};
use uuid::Uuid;

/// Emits each health event as one structured JSON tracing record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingHealthEventPublisher;

#[async_trait]
impl HealthEventPublisher for TracingHealthEventPublisher {
    async fn publish(&self, user_id: Uuid, event: HealthEvent) {
        match event {
            HealthEvent::BiometricSynced {
                persisted,
                duplicates,
            } => {
                tracing::info!(
                    event = "biometric.synced",
                    user_id = %user_id,
                    persisted,
                    duplicates,
                    "health domain event"
                );
            }
        }
    }
}
