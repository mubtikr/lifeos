//! Structured-event publisher for Module 5 domain events
//! (`subscription.unused_warning`, `subscription.catalog_indexed`).
//!
//! Mirrors every other module's tracing publisher: the Valkey Streams / apalis
//! transport is a repo-wide follow-up outside this task's Allowed PR Scope;
//! the port keeps the seam so it drops in unchanged.

use async_trait::async_trait;
use lifeos_application::knowledge::events::KnowledgeEvent;
use lifeos_application::knowledge::ports::KnowledgeEventPublisher;
use uuid::Uuid;

/// Emits each knowledge event as one structured JSON tracing record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingKnowledgeEventPublisher;

#[async_trait]
impl KnowledgeEventPublisher for TracingKnowledgeEventPublisher {
    async fn publish(&self, user_id: Uuid, event: KnowledgeEvent) {
        match event {
            KnowledgeEvent::SubscriptionUnusedWarning {
                provider,
                renewal_date,
                cost,
                currency,
                annual_savings,
            } => {
                tracing::info!(
                    event = "subscription.unused_warning",
                    user_id = %user_id,
                    provider,
                    renewal_date = %renewal_date,
                    cost = %cost,
                    currency = currency.as_char3(),
                    annual_savings = %annual_savings,
                    "knowledge domain event"
                );
            }
            KnowledgeEvent::SubscriptionCatalogIndexed {
                provider,
                indexed_items,
            } => {
                tracing::info!(
                    event = "subscription.catalog_indexed",
                    user_id = %user_id,
                    provider,
                    indexed_items,
                    "knowledge domain event"
                );
            }
        }
    }
}
