//! Module 2 time/focus use cases: Daily Highlights, Evening Memory Anchors,
//! the life filmstrip and Memory Strip photo uploads (TASK-103A), passive
//! telemetry ingest/summary and Laser Mode (TASK-106), cross-device Laser
//! sync + prayer auto-pause (TASK-107).

pub mod error;
pub mod event;
pub mod laser;
pub mod ports;
pub mod service;
pub mod telemetry;

pub use error::TimeFocusError;
pub use event::{LaserSyncEnvelope, TimeFocusEvent};
pub use laser::{
    LaserService, LaserSessionsView, LaserToggleView, DEFAULT_SESSION_HISTORY_DAYS,
    MAX_SESSION_RANGE_DAYS, PRAYER_AUTO_PAUSE_MAX_MINUTES,
};
pub use ports::{
    BypassEventOutcome, BypassEventRecord, BypassSummary, DriftContext, DriftEventOutcome,
    DriftEventRecord, DriftSettings, DuePrayerPause, FocusSummary, HighlightRecord,
    HighlightUpdate, LaserSessionRecord, LaserStore, LaserSyncBroadcaster, LaserSyncStore,
    MemoryAnchorRecord, NewBypassEvent, NewDriftEvent, PhotoUploadSigner, PrayerPauseCandidate,
    SignedDownload, SignedUpload, TelemetryBlockRecord, TelemetryInsertOutcome, TelemetryStore,
    TimeFocusEventPublisher, TimeFocusStore,
};
pub use service::{
    Filmstrip, FilmstripSlot, LockHighlightCommand, PhotoUpload, PhotoUploadCommand,
    TimeFocusService, UpdateHighlightCommand, UpsertAnchorCommand, MAX_PHOTO_BYTES, PHOTO_URL_TTL,
};
pub use telemetry::{focus_score, SummaryView, TelemetryService, TimelineView};
