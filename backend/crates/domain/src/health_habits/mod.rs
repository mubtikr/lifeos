//! Module 3 health domain: biometric vocabulary, the clinical safety
//! constraint evaluator and the Gradual Habit Engine (Doc 03 §3.2-3.3;
//! Doc 06 §2.2 pure domain — zero IO).

pub mod conditions;
pub mod habits;
pub mod pharmacokinetics;
pub mod readiness;
pub mod regimens;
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
pub use pharmacokinetics::{
    adapt_for_ramadan, classify_taken_status, detect_conflicts, is_fasted_slot,
    mineral_ingredients, propose_safe_stack, restock_pills, ripple_shift, safe_coffee_meal_at,
    stack_group, take_stock, InteractionConflict, RamadanAdaptation, RegimenSlot, RippleShift,
    StackProposal, StockOutcome, ABSORPTION_CONFLICT_CODE, DEFAULT_FASTED_BUFFER_MINUTES,
    LATE_DOSE_WINDOW_MINUTES, MAX_FASTED_BUFFER_MINUTES, MINERAL_CONFLICT_INGREDIENTS,
    MINERAL_SEPARATION_MINUTES, MIN_FASTED_BUFFER_MINUTES,
};
pub use readiness::{
    compute, gaussian_weights, highlight_scale_for, scaled_highlight_minutes, AnomalySeverity,
    AnomalyTrigger, DailyHrv, DailyRhr, ReadinessComponents, ReadinessOutcome, ReadinessWindow,
    SleepNight, BASELINE_DAYS, CALIBRATION_SLEEP_WEIGHT, CALIBRATION_SUBJECTIVE_WEIGHT,
    DOWNSCALED_HIGHLIGHT_MINUTES, HRV_WEIGHT, READINESS_SCALE_THRESHOLD, RHR_SPIKE_BPM, RHR_WEIGHT,
    SLEEP_ARCHITECTURE_WEIGHT, SLEEP_DEPRIVATION_THRESHOLD_MIN, SLEEP_DURATION_WEIGHT,
    SUBJECTIVE_WEIGHT,
};
pub use regimens::{
    local_date, local_day_bounds, normalize_ingredient, normalize_ingredients, resolve_timezone,
    validate_regimen, zoned_instant, FoodRule, LabResult, Regimen, RegimenLog, RegimenLogStatus,
    RegimenType, TimingAnchor, DEFAULT_REFILL_THRESHOLD_DAYS, EDUCATIONAL_DISCLAIMER,
    INGREDIENT_CAFFEINE, INGREDIENT_CALCIUM, INGREDIENT_IRON, INGREDIENT_LEVOTHYROXINE,
    INGREDIENT_MAGNESIUM, INGREDIENT_OMEGA_3, INGREDIENT_VITAMIN_D, INGREDIENT_ZINC,
};
pub use sample::{BiometricSample, MetricType, MAX_BATCH_SIZE};
