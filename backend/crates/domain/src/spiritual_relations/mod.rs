//! Module 6 Spiritual & Relational Core (Doc 02 §6.2–6.3, TASK-401).
//!
//! Pure Rust: zero IO, zero framework imports (Doc 06 §2.2). Owns prayer
//! logging vocabulary, the non-judgmental bedtime/Fajr correlation, the
//! Relatives Circle Cadence & Floor Guard maths, Zakat Lunar Hawl exact-decimal
//! calculations and the Quran/Adhkar tiny-habit presets.

pub mod analytics;
pub mod floor_guard;
pub mod prayer;
pub mod tiny_habits;
pub mod zakat;

pub use analytics::{
    bedtime_night, correlate_bedtime_with_fajr, is_late_bedtime, pair_observations,
    BedtimeFajrCorrelation, DayObservation, DayPrayerCounts, LATE_BEDTIME_HOUR,
};
pub use floor_guard::{
    days_since, evaluate_cadence, latest_touch, plus_days, CadenceEvaluation, FloorStatus,
    InteractionType, Relationship, RelationshipInteraction, Ring, DUE_SOON_LEAD_DAYS,
    FLOOR_DIPPED_EVENT, FLOOR_GUARD_RINGS,
};
pub use prayer::{PrayerLog, PrayerLogStatus, PrayerName};
pub use tiny_habits::{TinyHabitPreset, TINY_HABIT_PRESETS};
pub use zakat::{
    hawl_completion_date, hawl_state, zakat_due, zakat_rate, HawlState, ZakatableAssets,
    LUNAR_YEAR_DAYS, ZAKATABLE_LIQUIDITY_TIERS,
};
