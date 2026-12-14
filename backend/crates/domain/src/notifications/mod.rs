//! 4-Tier notification orchestrator (TASK-202, Doc 04 §8).
//!
//! Pure, zero-IO routing rules: tier classification, anti-nagging guardrails,
//! quiet hours, and the routing decision table consumed by the application
//! service. No database, HTTP, or framework imports (Doc 06 §2.2).

pub mod event;
pub mod guardrails;
pub mod quiet_hours;
pub mod rules;
pub mod tier;

pub use event::{
    render, AnomalySeverity, EventPayload, NotificationEvent, RenderedNotification, TaskPriority,
    TransactionRoute,
};
pub use guardrails::{
    advance_cooldown, cap_demotes_to_digest, is_capped_nudge, CooldownUpdate, NUDGE_CAP_DAILY,
};
pub use quiet_hours::{
    is_quiet, local_now, next_evening_digest, next_quiet_end, TimeWindowError, EVENING_DIGEST_HOUR,
    PRE_PRAYER_LEAD_MINUTES, QUIET_END_HOUR, QUIET_START_HOUR,
};
pub use rules::{route, tier_for, ControlAction, RoutingContext, RoutingDecision};
pub use tier::{EventName, NotificationCategory, Tier, EVENT_NAMES};
