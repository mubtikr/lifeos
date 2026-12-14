//! Notification orchestrator ports and service (TASK-202).

pub mod error;
pub mod ports;
pub mod service;

#[cfg(test)]
mod tests;

pub use error::NotificationError;
pub use ports::{
    DeviceToken, DeviceTokenReader, LaserStateProvider, NewNotification, NotificationRecord,
    NotificationStatus, NotificationStore, NudgeState, NudgeStateStore, PushDispatcher,
    PushRequest,
};
pub use service::{HandleOutcome, MaintenanceOutcome, NotificationOrchestratorService};
