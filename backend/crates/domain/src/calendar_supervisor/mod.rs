//! AI Calendar Supervisor domain (TASK-501; Doc 02 §2.4, Doc 04 §7).
//!
//! Pure, zero-IO deterministic logic: the Optimal Slot Scorer, the 3-Level
//! Trust Ladder, the cold-start/learned Hourly Focus Curve and the System 2
//! tool definition. No database, HTTP or framework imports (Doc 06 §2.2).

pub mod error;
pub mod focus_curve;
pub mod intervals;
pub mod prayer_windows;
pub mod profile;
pub mod scorer;
pub mod sleep_windows;
pub mod tool;
pub mod trust_ladder;

pub use error::SupervisorDomainError;
pub use focus_curve::{FocusHistogram, HourlyFocusCurve, COLD_START_MIN_DAYS, HOURS_PER_DAY};
pub use intervals::{
    local_minute_to_utc, utc_to_local_minute, LocalMinuteInterval, MINUTES_PER_DAY,
};
pub use prayer_windows::{
    clamp_buffer, prayer_windows, DEFAULT_PRAYER_BUFFER_MINUTES, MAX_PRAYER_BUFFER_MINUTES,
    MIN_PRAYER_BUFFER_MINUTES, PRAYER_WINDOW_MINUTES,
};
pub use profile::CognitiveProfile;
pub use scorer::{
    OptimalSlotScorer, ScorableAction, ScoredSlot, ScorerInputs, DEFAULT_TOP_SLOTS,
    MAX_ACTION_DURATION_MINUTES, SCAN_HORIZON_DAYS, SLOT_MINUTES,
};
pub use sleep_windows::{
    sleep_intervals, SleepWindow, DEFAULT_SLEEP_ONSET_MINUTE, DEFAULT_SLEEP_WAKE_MINUTE,
    DEFAULT_WIND_DOWN_MINUTES,
};
pub use tool::{SupervisorScheduleTool, SUPERVISOR_TOOL_NAME, SUPERVISOR_TOOL_SERVER};
pub use trust_ladder::{
    evaluate_auto_block, is_protective_rule, needs_rebalance, tag_lifeos_title, AutoBlockPlan,
    AutoRule, RebalanceTrigger, TrustLevel, LIFEOS_BLOCK_TAG, PROTECTIVE_RULE_TYPES,
    READINESS_REBALANCE_THRESHOLD,
};
