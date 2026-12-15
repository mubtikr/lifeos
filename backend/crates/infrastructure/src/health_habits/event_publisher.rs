//! Structured-event publisher for Module 3 domain events
//! (`biometric.synced`, `readiness.computed`, `biometric.anomaly`,
//! `habit.missed_consecutive`).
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
            HealthEvent::ReadinessComputed {
                date,
                score,
                is_calibrating,
                highlight_scale_to_minutes,
            } => {
                tracing::info!(
                    event = "readiness.computed",
                    user_id = %user_id,
                    date = %date,
                    score,
                    is_calibrating,
                    highlight_scale_to_minutes = highlight_scale_to_minutes.unwrap_or(0),
                    "health domain event"
                );
            }
            HealthEvent::BiometricAnomaly {
                date,
                triggers,
                severity,
            } => {
                tracing::warn!(
                    event = "biometric.anomaly",
                    user_id = %user_id,
                    date = %date,
                    trigger_count = triggers.len(),
                    severity = ?severity,
                    "health domain event — Tier 3 Urgent Interrupt contract"
                );
            }
            HealthEvent::HabitMissedConsecutive {
                habit_id,
                habit_title,
                consecutive_days,
                date,
            } => {
                tracing::warn!(
                    event = "habit.missed_consecutive",
                    user_id = %user_id,
                    habit_id = %habit_id,
                    habit_title = %habit_title,
                    consecutive_days,
                    date = %date,
                    "health domain event — friction audit / micro-downgrade prompt"
                );
            }
        }
    }
}
