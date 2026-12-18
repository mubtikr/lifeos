//! Module 3 use cases: biometric ingestion, the conditions graph, the
//! Daily Energy Readiness engine, the Gradual Habit Engine and the smart
//! medication/supplement/lab protocol engine (TASK-301, TASK-302, TASK-303A,
//! TASK-304A; Doc 06 §2.2).

pub mod error;
pub mod ports;
pub mod regimen_service;
pub mod service;

#[cfg(test)]
mod regimen_tests;
#[cfg(test)]
mod tests;

pub use error::HealthError;
pub use ports::{
    BiometricSampleRepository, DailyReadinessRepository, HabitActivationOutcome,
    HabitLogInsertOutcome, HabitLogRepository, HabitRepository, HabitRoutingPlan,
    HealthConditionRepository, HealthEvent, HealthEventPublisher, InsertOutcome,
    LabResultRepository, NewBiometricSample, NewDailyReadiness, NewHabit, NewHabitLog,
    NewHealthCondition, NewLabResult, NewRegimen, NewRegimenLog, ReadinessWindowPort,
    RegimenCompliancePort, RegimenLogInsertOutcome, RegimenLogRepository, RegimenLogWriteOutcome,
    RegimenMiss, RegimenRepository, RoutingDecider, ScheduledHabit, StockDecrement,
    StoredDailyReadiness, StoredHabit, UpdateHealthCondition, UpdateLabResult, UpdateRegimen,
    UserHabitState,
};
pub use regimen_service::{
    DayStack, InteractionWarning, RamadanResult, RegimenLogResult, RegimenMutationResult,
    RegimenService, StackSlot, MAX_RESTOCK_PILLS, REGIMEN_SCAN_PAGE_SIZE,
};
pub use service::{
    HabitLogResult, HabitService, HabitSnapshot, HealthHabitsService, NewHabitInput,
    ReadinessAnomalyView, ReadinessComponentView, ReadinessService, ReadinessView,
};
