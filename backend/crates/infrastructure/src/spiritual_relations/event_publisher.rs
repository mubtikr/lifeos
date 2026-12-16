//! Structured-event publisher for Module 6 domain events
//! (`relationship.floor_dipped`, Doc 02 Module 6 emits list, TASK-401).
//!
//! The Redis Streams / apalis transport is a follow-up outside this task's
//! Allowed PR Scope; the port keeps the seam so it drops in unchanged (same
//! pattern as the finance and health tracing publishers).

use async_trait::async_trait;
use lifeos_application::spiritual_relations::ports::{
    SpiritualRelationsEvent, SpiritualRelationsEventPublisher,
};
use uuid::Uuid;

/// Emits each spiritual-relations event as one structured JSON tracing
/// record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingSpiritualRelationsEventPublisher;

#[async_trait]
impl SpiritualRelationsEventPublisher for TracingSpiritualRelationsEventPublisher {
    async fn publish(&self, user_id: Uuid, event: SpiritualRelationsEvent) {
        match event {
            SpiritualRelationsEvent::RelationshipFloorDipped {
                relationship_id,
                name,
                ring,
                cadence_days,
                days_overdue,
                last_contact_at,
                checked_at,
            } => {
                tracing::warn!(
                    event = "relationship.floor_dipped",
                    user_id = %user_id,
                    relationship_id = %relationship_id,
                    name = %name,
                    ring = ring.as_str(),
                    cadence_days = cadence_days.unwrap_or(0),
                    days_overdue,
                    last_contact_at = last_contact_at.map(|at| at.to_rfc3339()),
                    checked_at = %checked_at,
                    "spiritual relations domain event — Silat al-Rahim Floor Guard dipped"
                );
            }
        }
    }
}
