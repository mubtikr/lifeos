//! Structured-event publisher for `highlight.locked` / `highlight.completed`
//! (Doc 07 §3.3).
//!
//! The Redis Streams / apalis transport is a follow-up outside this task's
//! Allowed PR Scope; the port keeps the seam so it drops in unchanged.

use async_trait::async_trait;
use lifeos_application::time_focus::event::TimeFocusEvent;
use lifeos_application::time_focus::ports::TimeFocusEventPublisher;
use uuid::Uuid;

/// Emits each time/focus event as one structured JSON tracing record.
#[derive(Debug, Clone, Copy, Default)]
pub struct TracingTimeFocusEventPublisher;

#[async_trait]
impl TimeFocusEventPublisher for TracingTimeFocusEventPublisher {
    async fn publish(&self, user_id: Uuid, event: TimeFocusEvent) {
        match event {
            TimeFocusEvent::Locked {
                highlight_id,
                date,
                category,
            } => {
                tracing::info!(
                    event = "highlight.locked",
                    user_id = %user_id,
                    highlight_id = %highlight_id,
                    date = %date,
                    category,
                    "time/focus domain event"
                );
            }
            TimeFocusEvent::Completed { highlight_id, date } => {
                tracing::info!(
                    event = "highlight.completed",
                    user_id = %user_id,
                    highlight_id = %highlight_id,
                    date = %date,
                    "time/focus domain event"
                );
            }
            TimeFocusEvent::LaserStateChanged {
                session_id,
                active,
                mode,
                pause_kind,
            } => {
                tracing::info!(
                    event = "laser.state_changed",
                    user_id = %user_id,
                    session_id = %session_id,
                    active,
                    mode,
                    pause_kind = pause_kind.map(lifeos_domain::time_focus::PauseKind::as_str),
                    "time/focus domain event"
                );
            }
        }
    }
}
