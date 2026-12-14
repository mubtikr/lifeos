//! Module 3 use cases: biometric ingestion and the conditions graph
//! (TASK-301; Doc 06 §2.2).

pub mod error;
pub mod ports;
pub mod service;

pub use error::HealthError;
pub use service::HealthHabitsService;
