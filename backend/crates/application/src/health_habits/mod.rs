//! Module 3 use cases: biometric ingestion, the conditions graph and the
//! Daily Energy Readiness engine (TASK-301, TASK-302; Doc 06 §2.2).

pub mod error;
pub mod ports;
pub mod service;

#[cfg(test)]
mod tests;

pub use error::HealthError;
pub use ports::{
    BiometricSampleRepository, DailyReadinessRepository, HealthConditionRepository, HealthEvent,
    HealthEventPublisher, InsertOutcome, NewBiometricSample, NewDailyReadiness, NewHealthCondition,
    ReadinessWindowPort, RegimenCompliancePort, RegimenMiss, StoredDailyReadiness,
    UpdateHealthCondition,
};
pub use service::{HealthHabitsService, ReadinessService};
