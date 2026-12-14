//! Module 2 time/focus use cases: Daily Highlights, Evening Memory Anchors,
//! the life filmstrip and Memory Strip photo uploads (TASK-103A), passive
//! telemetry ingest/summary and Laser Mode (TASK-106).

pub mod error;
pub mod event;
pub mod laser;
pub mod ports;
pub mod service;
pub mod telemetry;

pub use error::TimeFocusError;
pub use event::TimeFocusEvent;
pub use laser::{LaserService, LaserToggleView};
pub use ports::{
    FocusSummary, HighlightRecord, HighlightUpdate, LaserSessionRecord, LaserStore,
    MemoryAnchorRecord, PhotoUploadSigner, SignedUpload, TelemetryBlockRecord,
    TelemetryInsertOutcome, TelemetryStore, TimeFocusEventPublisher, TimeFocusStore,
};
pub use service::{
    Filmstrip, FilmstripSlot, LockHighlightCommand, PhotoUpload, PhotoUploadCommand,
    TimeFocusService, UpdateHighlightCommand, UpsertAnchorCommand, MAX_PHOTO_BYTES, PHOTO_URL_TTL,
};
pub use telemetry::{SummaryView, TelemetryService};
