//! SQLx health adapters implementing the application ports (Doc 06 §2.2).

pub mod biometric_sample_repo;
pub mod condition_repo;
pub mod event_publisher;
pub mod habit_log_repo;
pub mod habit_repo;
pub mod lab_result_repo;
pub mod momentum_runtime;
pub mod readiness_repo;
pub mod readiness_window_repo;
pub mod regimen_log_repo;
pub mod regimen_repo;
pub mod regimen_runtime;

#[cfg(test)]
mod regimen_tests;
#[cfg(test)]
mod tests;

pub use biometric_sample_repo::PgBiometricSampleRepository;
pub use condition_repo::PgHealthConditionRepository;
pub use event_publisher::TracingHealthEventPublisher;
pub use habit_log_repo::PgHabitLogRepository;
pub use habit_repo::PgHabitRepository;
pub use lab_result_repo::PgLabResultRepository;
pub use momentum_runtime::{
    habit_scan_interval_from_env, spawn_habit_momentum_runtime, DEFAULT_HABIT_SCAN_INTERVAL,
};
pub use readiness_repo::PgDailyReadinessRepository;
pub use readiness_window_repo::{PgReadinessWindowRepository, PgRegimenComplianceRepository};
pub use regimen_log_repo::PgRegimenLogRepository;
pub use regimen_repo::PgRegimenRepository;
pub use regimen_runtime::{
    regimen_scan_interval_from_env, spawn_regimen_runtime, DEFAULT_REGIMEN_SCAN_INTERVAL,
};
