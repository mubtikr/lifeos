//! SQLx/event adapters for Module 6 Spiritual & Relations (TASK-401).

pub mod event_publisher;
pub mod floor_runtime;
pub mod interaction_repo;
pub mod note_cipher;
pub mod prayer_log_repo;
pub mod prayer_settings_repo;
pub mod relationship_repo;
pub mod sleep_sample_repo;
pub mod zakat_profile_repo;
pub mod zakat_source_repo;

#[cfg(test)]
mod tests;

pub use event_publisher::TracingSpiritualRelationsEventPublisher;
pub use floor_runtime::{
    spawn_spiritual_floor_runtime, spiritual_scan_interval_from_env,
    DEFAULT_SPIRITUAL_SCAN_INTERVAL,
};
pub use interaction_repo::PgRelationshipInteractionRepository;
pub use note_cipher::AesGcmNoteCipher;
pub use prayer_log_repo::PgPrayerLogRepository;
pub use prayer_settings_repo::PgPrayerSettingsRepository;
pub use relationship_repo::PgRelationshipRepository;
pub use sleep_sample_repo::PgSleepSampleRepository;
pub use zakat_profile_repo::PgZakatProfileRepository;
pub use zakat_source_repo::PgZakatSourceRepository;
