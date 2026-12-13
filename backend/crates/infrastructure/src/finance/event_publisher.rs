//! Structured-event publisher for `transaction.captured` /
//! `subscription.detected` (Doc 03 module metadata line 13).
//!
//! The Redis Streams / apalis transport is a follow-up outside this task's
//! Allowed PR Scope; the port keeps the seam so it drops in unchanged.

use async_trait::async_trait;
use lifeos_application::finance::ports::{FinanceEvent, FinanceEventPublisher};
use uuid::Uuid;

/// Emits each finance event as one structured JSON tracing record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingFinanceEventPublisher;

#[async_trait]
impl FinanceEventPublisher for TracingFinanceEventPublisher {
    async fn publish(&self, user_id: Uuid, event: FinanceEvent) {
        match event {
            FinanceEvent::TransactionCaptured {
                transaction_id,
                direction,
                amount,
                currency,
                intent_bucket,
            } => {
                tracing::info!(
                    event = "transaction.captured",
                    user_id = %user_id,
                    transaction_id = %transaction_id,
                    direction = direction.as_str(),
                    amount = %amount,
                    currency = currency.as_char3(),
                    intent_bucket = intent_bucket.map_or("none", |bucket| bucket.as_str()),
                    "finance domain event"
                );
            }
            FinanceEvent::SubscriptionDetected {
                merchant,
                amount,
                currency,
            } => {
                tracing::info!(
                    event = "subscription.detected",
                    user_id = %user_id,
                    merchant,
                    amount = %amount,
                    currency = currency.as_char3(),
                    "finance domain event"
                );
            }
        }
    }
}
