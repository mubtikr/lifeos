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
    #[allow(clippy::too_many_lines)] // one exhaustive match over every health event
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
            HealthEvent::RegimenTaken {
                regimen_id,
                regimen_name,
                status,
                taken_at,
                safe_coffee_meal_at,
                pills_remaining,
            } => {
                tracing::info!(
                    event = "regimen.taken",
                    user_id = %user_id,
                    regimen_id = %regimen_id,
                    regimen_name = %regimen_name,
                    status = status.as_str(),
                    taken_at = %taken_at,
                    safe_coffee_meal_at = safe_coffee_meal_at.map(|at| at.to_rfc3339()),
                    pills_remaining = pills_remaining.unwrap_or(-1),
                    "health domain event"
                );
            }
            HealthEvent::RegimenInteractionWarning {
                regimen_id,
                conflicting_regimen_id,
                code,
                message,
            } => {
                tracing::warn!(
                    event = "regimen.interaction_warning",
                    user_id = %user_id,
                    regimen_id = %regimen_id,
                    conflicting_regimen_id = %conflicting_regimen_id,
                    code = %code,
                    message = %message,
                    "health domain event — educational interaction alert"
                );
            }
            HealthEvent::RegimenRefillDue {
                regimen_id,
                regimen_name,
                pills_remaining,
                refill_threshold_days,
                estimated_pack_cost_egp,
            } => {
                tracing::warn!(
                    event = "regimen.refill_due",
                    user_id = %user_id,
                    regimen_id = %regimen_id,
                    regimen_name = %regimen_name,
                    pills_remaining,
                    refill_threshold_days,
                    estimated_pack_cost_egp = estimated_pack_cost_egp.map(|cost| cost.to_string()),
                    "health domain event — Tier 1/2 refill alert"
                );
            }
            HealthEvent::RegimenMissedCritical {
                regimen_id,
                regimen_name,
                date,
            } => {
                tracing::warn!(
                    event = "regimen.missed_critical",
                    user_id = %user_id,
                    regimen_id = %regimen_id,
                    regimen_name = %regimen_name,
                    date = %date,
                    "health domain event — Tier 3 urgent missed critical dose"
                );
            }
        }
    }
}
