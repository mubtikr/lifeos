//! WS fan-out for `laser.sync` (TASK-107): publishes server-originated
//! envelopes into the user's existing authenticated `/api/v1/ws` room.

use std::sync::Arc;

use async_trait::async_trait;
use lifeos_application::time_focus::ports::LaserSyncBroadcaster;
use lifeos_application::time_focus::LaserSyncEnvelope;
use uuid::Uuid;

use crate::ws::WsHub;

/// Publishes each `laser.sync` envelope to every live socket of the user.
pub struct HubLaserSyncBroadcaster {
    hub: Arc<WsHub>,
}

impl HubLaserSyncBroadcaster {
    /// Wraps the shared in-process room hub.
    #[must_use]
    pub fn new(hub: Arc<WsHub>) -> Self {
        Self { hub }
    }
}

#[async_trait]
impl LaserSyncBroadcaster for HubLaserSyncBroadcaster {
    async fn broadcast(&self, user_id: Uuid, envelope: &LaserSyncEnvelope) {
        let delivered = self.hub.publish(user_id, &envelope.to_ws_envelope());
        tracing::debug!(
            user_id = %user_id,
            session_id = %envelope.session_id,
            active = envelope.active,
            delivered,
            "laser.sync broadcast"
        );
    }
}
