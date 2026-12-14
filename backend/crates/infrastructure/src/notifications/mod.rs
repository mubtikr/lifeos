//! Notification orchestrator adapters (TASK-202, Doc 06 §2.2).
//!
//! `store` holds the tenanted Postgres adapters, `push` the APNs client,
//! `streams` the Valkey Streams transport, and `apalis_jobs` the worker
//! runtime. Composition-root wiring lives with the interface task.

pub mod apalis_jobs;
pub mod config;
pub mod push;
pub mod store;
pub mod streams;

#[cfg(test)]
mod tests;

pub use apalis_jobs::{spawn_notification_runtime, NotificationJob, RuntimeHandles};
pub use config::{NotificationSettings, PushConfig};
pub use push::{A2PushDispatcher, LoggingPushDispatcher};
pub use store::{
    PgDeviceTokenReader, PgLaserStateProvider, PgNotificationStore, PgNudgeStateStore,
};
pub use streams::StreamsEventBus;
