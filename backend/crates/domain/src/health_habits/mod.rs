//! Module 3 health domain: biometric vocabulary and the clinical safety
//! constraint evaluator (Doc 03 §3.2; Doc 06 §2.2 pure domain — zero IO).

pub mod conditions;
pub mod readiness;
pub mod sample;

pub use conditions::{
    evaluate_contraindications, Contraindication, HealthCondition, SafetyConstraint,
    NO_HIGH_IMPACT_RUNNING,
};
pub use readiness::{
    compute, gaussian_weights, highlight_scale_for, scaled_highlight_minutes, AnomalySeverity,
    AnomalyTrigger, DailyHrv, DailyRhr, ReadinessComponents, ReadinessOutcome, ReadinessWindow,
    SleepNight, BASELINE_DAYS, CALIBRATION_SLEEP_WEIGHT, CALIBRATION_SUBJECTIVE_WEIGHT,
    DOWNSCALED_HIGHLIGHT_MINUTES, HRV_WEIGHT, READINESS_SCALE_THRESHOLD, RHR_SPIKE_BPM, RHR_WEIGHT,
    SLEEP_ARCHITECTURE_WEIGHT, SLEEP_DEPRIVATION_THRESHOLD_MIN, SLEEP_DURATION_WEIGHT,
    SUBJECTIVE_WEIGHT,
};
pub use sample::{BiometricSample, MetricType, MAX_BATCH_SIZE};
