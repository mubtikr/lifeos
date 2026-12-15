//! SQLx health adapters implementing the application ports (Doc 06 §2.2).

pub mod biometric_sample_repo;
pub mod condition_repo;
pub mod event_publisher;
pub mod habit_log_repo;
pub mod habit_repo;
pub mod momentum_runtime;
pub mod readiness_repo;
pub mod readiness_window_repo;

#[cfg(test)]
mod tests;

pub use biometric_sample_repo::PgBiometricSampleRepository;
pub use condition_repo::PgHealthConditionRepository;
pub use event_publisher::TracingHealthEventPublisher;
pub use habit_log_repo::PgHabitLogRepository;
pub use habit_repo::PgHabitRepository;
pub use momentum_runtime::{
    habit_scan_interval_from_env, spawn_habit_momentum_runtime, DEFAULT_HABIT_SCAN_INTERVAL,
};
pub use readiness_repo::PgDailyReadinessRepository;
pub use readiness_window_repo::{PgReadinessWindowRepository, PgRegimenComplianceRepository};
