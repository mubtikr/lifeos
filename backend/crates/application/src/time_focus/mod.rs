//! Module 2 time/focus use cases (TASK-103A): Daily Highlights, Evening
//! Memory Anchors, the life filmstrip and Memory Strip photo uploads.

pub mod error;
pub mod event;
pub mod ports;
pub mod service;

pub use error::TimeFocusError;
pub use event::TimeFocusEvent;
pub use ports::{
    HighlightRecord, HighlightUpdate, MemoryAnchorRecord, PhotoUploadSigner, SignedUpload,
    TimeFocusEventPublisher, TimeFocusStore,
};
pub use service::{
    Filmstrip, FilmstripSlot, LockHighlightCommand, PhotoUpload, PhotoUploadCommand,
    TimeFocusService, UpdateHighlightCommand, UpsertAnchorCommand, MAX_PHOTO_BYTES, PHOTO_URL_TTL,
};
