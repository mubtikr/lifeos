//! Structured-event publisher for `identity.season_changed` (Doc 02 module
//! metadata line 13).
//!
//! The Redis Streams / apalis transport is a follow-up outside this task's
//! Allowed PR Scope; the port keeps the seam so it drops in unchanged.

use async_trait::async_trait;
use lifeos_application::identity::event::IdentityEvent;
use lifeos_application::identity::ports::IdentityEventPublisher;
use uuid::Uuid;

/// Emits each identity event as one structured JSON tracing record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingIdentityEventPublisher;

#[async_trait]
impl IdentityEventPublisher for TracingIdentityEventPublisher {
    async fn publish(&self, user_id: Uuid, event: IdentityEvent) {
        match event {
            IdentityEvent::SeasonChanged { season_name } => {
                tracing::info!(
                    event = "identity.season_changed",
                    user_id = %user_id,
                    season_name = season_name.as_str(),
                    "identity domain event"
                );
            }
        }
    }
}
