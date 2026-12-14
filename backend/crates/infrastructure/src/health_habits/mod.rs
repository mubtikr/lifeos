//! SQLx health adapters implementing the application ports (Doc 06 §2.2).

pub mod biometric_sample_repo;
pub mod condition_repo;
pub mod event_publisher;

pub use biometric_sample_repo::PgBiometricSampleRepository;
pub use condition_repo::PgHealthConditionRepository;
pub use event_publisher::TracingHealthEventPublisher;
