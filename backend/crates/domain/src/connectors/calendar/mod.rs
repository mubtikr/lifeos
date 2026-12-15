//! Two-way calendar sync domain (TASK-205B; Doc 02 §2.4).
//!
//! Pure zero-IO Rust: no database, HTTP, or framework imports (Doc 06 §2.2).

pub mod errors;
pub mod event;
pub mod ownership;

pub use errors::{CalendarError, OwnershipViolation};
pub use event::{
    BusyInterval, CalendarEvent, CalendarEventKind, EventPatch, LifeOsEventId, NewCalendarEvent,
};
pub use ownership::ensure_owned;
