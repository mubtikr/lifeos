//! WS fan-out for `sensory.status_changed` (TASK-505A).

use std::sync::Arc;

use lifeos_application::sensory::ports::SensoryEventSink;
use uuid::Uuid;

use crate::ws::WsHub;

/// Publishes sensory node status transitions into the user's room.
pub struct HubSensoryEvents {
    hub: Arc<WsHub>,
}

impl HubSensoryEvents {
    /// Wraps the shared in-process room hub.
    #[must_use]
    pub fn new(hub: Arc<WsHub>) -> Self {
        Self { hub }
    }
}

impl SensoryEventSink for HubSensoryEvents {
    fn status_changed(&self, user_id: Uuid, device_id: Option<Uuid>, status: &str) {
        let envelope = serde_json::json!({
            "type": "sensory.status_changed",
            "device_id": device_id,
            "status": status,
        });
        let delivered = self.hub.publish(user_id, &envelope.to_string());
        tracing::debug!(%user_id, ?device_id, status, delivered, "sensory.status_changed");
    }
}
