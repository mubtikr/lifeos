//! Cross-device Laser sync publisher (TASK-107): fans `laser.state_changed`
//! out as a `laser.sync` WS envelope (Doc 07 §3.1-4) plus an APNs silent
//! push (`Tier::SilentLog` → `PushType::Background`) for backgrounded iOS
//! devices (Doc 02 §2.2). Other time/focus events stay tracing-only.

use std::sync::Arc;

use async_trait::async_trait;
use chrono::Utc;
use lifeos_application::notifications::{PushDispatcher, PushRequest};
use lifeos_application::time_focus::event::{LaserSyncEnvelope, TimeFocusEvent};
use lifeos_application::time_focus::ports::{
    LaserSyncBroadcaster, LaserSyncStore, TimeFocusEventPublisher,
};
use lifeos_domain::notifications::Tier;
use uuid::Uuid;

use super::event_publisher::TracingTimeFocusEventPublisher;

/// Composite time/focus event publisher: tracing + WS broadcast + APNs push.
pub struct SyncTimeFocusEventPublisher {
    broadcaster: Arc<dyn LaserSyncBroadcaster>,
    pushes: Arc<dyn PushDispatcher>,
    sync_store: Arc<dyn LaserSyncStore>,
}

impl SyncTimeFocusEventPublisher {
    /// Builds the composite publisher from its three sinks.
    #[must_use]
    pub fn new(
        broadcaster: Arc<dyn LaserSyncBroadcaster>,
        pushes: Arc<dyn PushDispatcher>,
        sync_store: Arc<dyn LaserSyncStore>,
    ) -> Self {
        Self {
            broadcaster,
            pushes,
            sync_store,
        }
    }
}

#[async_trait]
impl TimeFocusEventPublisher for SyncTimeFocusEventPublisher {
    async fn publish(&self, user_id: Uuid, event: TimeFocusEvent) {
        TracingTimeFocusEventPublisher
            .publish(user_id, event.clone())
            .await;
        let TimeFocusEvent::LaserStateChanged {
            session_id,
            active,
            mode,
            pause_kind,
        } = event
        else {
            return;
        };
        let envelope = LaserSyncEnvelope {
            session_id,
            active,
            mode,
            pause_kind,
            changed_at: Utc::now(),
        };
        self.broadcaster.broadcast(user_id, &envelope).await;
        match self.sync_store.apns_tokens(user_id).await {
            Ok(tokens) => {
                for token in tokens {
                    let request = PushRequest {
                        user_id,
                        notification_id: session_id,
                        tier: Tier::SilentLog,
                        title: String::new(),
                        body: String::new(),
                        payload: envelope.to_push_payload(),
                        token,
                    };
                    if let Err(error) = self.pushes.dispatch(&request).await {
                        tracing::warn!(
                            %error,
                            user_id = %user_id,
                            session_id = %session_id,
                            "laser.sync silent push failed; WS leg still delivered"
                        );
                    }
                }
            }
            Err(error) => {
                tracing::warn!(
                    %error,
                    user_id = %user_id,
                    "could not read APNs tokens for laser.sync fallback"
                );
            }
        }
    }
}
