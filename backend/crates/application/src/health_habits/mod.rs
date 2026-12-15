//! Module 3 use cases: biometric ingestion, the conditions graph, the
//! Daily Energy Readiness engine and the Gradual Habit Engine (TASK-301,
//! TASK-302, TASK-303A; Doc 06 §2.2).

pub mod error;
pub mod ports;
pub mod service;

#[cfg(test)]
mod tests;

pub use error::HealthError;
pub use ports::{
    BiometricSampleRepository, DailyReadinessRepository, HabitActivationOutcome,
    HabitLogInsertOutcome, HabitLogRepository, HabitRepository, HabitRoutingPlan,
    HealthConditionRepository, HealthEvent, HealthEventPublisher, InsertOutcome,
    NewBiometricSample, NewDailyReadiness, NewHabit, NewHabitLog, NewHealthCondition,
    ReadinessWindowPort, RegimenCompliancePort, RegimenMiss, RoutingDecider, ScheduledHabit,
    StoredDailyReadiness, StoredHabit, UpdateHealthCondition, UserHabitState,
};
pub use service::{
    HabitLogResult, HabitService, HabitSnapshot, HealthHabitsService, NewHabitInput,
    ReadinessService,
};
