//! Module 3 health domain: biometric vocabulary and the clinical safety
//! constraint evaluator (Doc 03 §3.2; Doc 06 §2.2 pure domain — zero IO).

pub mod conditions;
pub mod sample;

pub use conditions::{
    evaluate_contraindications, Contraindication, HealthCondition, SafetyConstraint,
    NO_HIGH_IMPACT_RUNNING,
};
pub use sample::{BiometricSample, MetricType, MAX_BATCH_SIZE};
