//! Module 6 use cases (Doc 02 §6.2–6.3, TASK-401; Doc 06 §2.2).

pub mod error;
pub mod ports;
pub mod service;

#[cfg(test)]
mod tests;

pub use error::SpiritualError;
pub use ports::{
    InteractionInsertOutcome, NewInteraction, NewPrayerLog, NewRelationshipRecord, NoteCipher,
    PrayerLogInsertOutcome, PrayerLogRepository, PrayerSettings, PrayerSettingsRepository,
    PrayerSettingsUpdate, RelationshipInteraction, RelationshipInteractionRepository,
    RelationshipRecord, RelationshipRepository, SleepSamplePort, SpiritualRelationsEvent,
    SpiritualRelationsEventPublisher, UpdateRelationshipRecord, ZakatProfile,
    ZakatProfileRepository, ZakatSourcePort,
};
pub use service::{
    CadenceEntry, FloorBreach, FloorCheckOutcome, FloorStatusReport, NewRelationshipInput,
    PrayerAnalytics, PrayerDayEntry, PrayerDayState, PrayerSummary, PrayerSummaryEntry,
    SpiritualRelationsService, UpdateRelationshipInput, ZakatHawlReport, FLOOR_SCAN_PAGE_SIZE,
    MAX_ANALYTICS_DAYS, MAX_NAME_CHARS, MAX_NOTE_CHARS,
};
