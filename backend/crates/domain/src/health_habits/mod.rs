//! Module 3 health domain: biometric vocabulary, the clinical safety
//! constraint evaluator and the Gradual Habit Engine (Doc 03 §3.2-3.3;
//! Doc 06 §2.2 pure domain — zero IO).

pub mod conditions;
pub mod habits;
pub mod readiness;
pub mod sample;

pub use conditions::{
    evaluate_contraindications, Contraindication, HealthCondition, SafetyConstraint,
    NO_HIGH_IMPACT_RUNNING,
};
pub use habits::{
    advance_stage, apply_day, evaluate_habit, evaluate_momentum, route_new_habit,
    trailing_consistency, BuildingHabit, EvaluatedHabit, HabitLogStatus, HabitStage, HabitWindow,
    MomentumEvaluation, ProgressionState, RoutingDecision, TinyHabitSpec, UnlockCriteria,
    ACTIVATION_STABILITY_THRESHOLD_PCT, CONSISTENCY_PROMOTION_THRESHOLD_PCT,
    CONSISTENCY_WINDOW_DAYS, MAX_ACTIVE_BUILDING_HABITS, MISS_PENALTY_BASE_PCT,
    MOMENTUM_CEILING_PCT, MOMENTUM_WINDOW_DAYS, PROGRESSION_REPLAY_HORIZON_DAYS,
    ROOTED_TARGET_RUN_DAYS, SEED_PHASE_MIN_DAYS, SPROUT_PHASE_MIN_DAYS,
    SPROUT_VOLUME_INCREASE_MAX_PCT, SPROUT_VOLUME_INCREASE_MIN_PCT,
    SUCCESS_RECOVERY_RATE_HUNDREDTHS,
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
