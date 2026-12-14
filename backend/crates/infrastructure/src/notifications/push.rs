//! APNs dispatch via the `a2` HTTP/2 client (Doc 06 §2.3 rule 6).
//!
//! Tier 3 goes out at high priority; Tier 1/2 at normal priority without a
//! sound. A circuit breaker (reused from the Laya client) sheds sends while
//! APNs is failing. `LoggingPushDispatcher` is the dev fallback when the
//! `APNS_*` block is unset.

use std::io::Cursor;
use std::time::Duration;

use a2::{
    client::{ClientConfig, Endpoint},
    request::notification::{
        DefaultNotificationBuilder, NotificationBuilder, NotificationOptions, Priority, PushType,
    },
    Client,
};
use async_trait::async_trait;
use base64::Engine;
use lifeos_application::notifications::{NotificationError, PushDispatcher, PushRequest};
use lifeos_domain::notifications::Tier;

use crate::laya::circuit_breaker::{BreakerConfig, CircuitBreaker};

use super::config::PushConfig;

/// APNs request timeout (Doc 06 §2.3 rule 6).
pub const APNS_REQUEST_TIMEOUT_SECS: u64 = 10;

/// Push type and priority for one tier.
#[must_use]
pub const fn push_options(tier: Tier) -> (PushType, Priority) {
    match tier {
        Tier::Urgent => (PushType::Alert, Priority::High),
        Tier::Digest | Tier::Nudge => (PushType::Alert, Priority::Normal),
        Tier::SilentLog => (PushType::Background, Priority::Normal),
    }
}

/// Production APNs dispatcher.
pub struct A2PushDispatcher {
    client: Client,
    breaker: CircuitBreaker,
}

impl A2PushDispatcher {
    /// Builds the client from the `APNS_*` configuration.
    pub fn from_config(config: &PushConfig) -> Result<Self, NotificationError> {
        let pem = base64::engine::general_purpose::STANDARD
            .decode(config.key_p8_b64.trim())
            .map_err(|error| {
                NotificationError::Push(format!("APNS_KEY_P8_B64 is not valid base64: {error}"))
            })?;
        let client_config = ClientConfig {
            endpoint: if config.is_production() {
                Endpoint::Production
            } else {
                Endpoint::Sandbox
            },
            request_timeout_secs: Some(APNS_REQUEST_TIMEOUT_SECS),
            ..ClientConfig::default()
        };
        let client = Client::token(
            Cursor::new(pem),
            config.key_id.clone(),
            config.team_id.clone(),
            client_config,
        )
        .map_err(|error| NotificationError::Push(format!("APNs client setup failed: {error}")))?;
        Ok(Self {
            client,
            breaker: CircuitBreaker::new(BreakerConfig::default()),
        })
    }
}

#[async_trait]
impl PushDispatcher for A2PushDispatcher {
    async fn dispatch(&self, request: &PushRequest) -> Result<(), NotificationError> {
        self.breaker
            .allow()
            .await
            .map_err(|error| NotificationError::Push(error.to_string()))?;
        let (push_type, priority) = push_options(request.tier);
        let mut builder = DefaultNotificationBuilder::new()
            .set_title(&request.title)
            .set_body(&request.body);
        if request.tier == Tier::Urgent {
            builder = builder.set_sound("default");
        }
        let apns_id = request.notification_id.to_string();
        let options = NotificationOptions {
            apns_id: Some(apns_id.as_str()),
            apns_push_type: Some(push_type),
            apns_priority: Some(priority),
            ..NotificationOptions::default()
        };
        let mut payload = builder.build(&request.token, options);
        payload
            .add_custom_data("lifeos", &request.payload)
            .map_err(|error| NotificationError::Push(error.to_string()))?;
        match self.client.send(payload).await {
            Ok(_) => {
                self.breaker.record(true).await;
                Ok(())
            }
            Err(error) => {
                self.breaker.record(false).await;
                Err(NotificationError::Push(error.to_string()))
            }
        }
    }
}

/// Development fallback that logs instead of contacting APNs.
#[derive(Debug, Default)]
pub struct LoggingPushDispatcher;

#[async_trait]
impl PushDispatcher for LoggingPushDispatcher {
    async fn dispatch(&self, request: &PushRequest) -> Result<(), NotificationError> {
        tracing::info!(
            user_id = %request.user_id,
            notification_id = %request.notification_id,
            tier = request.tier.as_i16(),
            "push notification (APNs not configured; logged only)"
        );
        Ok(())
    }
}

/// Delay used by the exponential backoff helper (kept for parity with the
/// Laya client's breaker policy).
#[must_use]
pub fn backoff_delay(attempt: u32) -> Duration {
    Duration::from_secs(u64::from(attempt.min(6)).saturating_mul(5))
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use lifeos_domain::notifications::Tier;

    use super::{backoff_delay, push_options};
    use a2::request::notification::{Priority, PushType};

    #[test]
    fn tier_three_is_high_priority_and_gentle_tiers_are_normal() {
        let (urgent_type, urgent_priority) = push_options(Tier::Urgent);
        assert!(matches!(urgent_type, PushType::Alert));
        assert!(matches!(urgent_priority, Priority::High));
        for tier in [Tier::Nudge, Tier::Digest] {
            let (push_type, priority) = push_options(tier);
            assert!(matches!(push_type, PushType::Alert));
            assert!(matches!(priority, Priority::Normal));
        }
        let (silent_type, silent_priority) = push_options(Tier::SilentLog);
        assert!(matches!(silent_type, PushType::Background));
        assert!(matches!(silent_priority, Priority::Normal));
    }

    #[test]
    fn backoff_grows_and_is_capped() {
        assert!(backoff_delay(1) < backoff_delay(3));
        assert_eq!(backoff_delay(100), backoff_delay(6));
    }
}
