//! Domain events emitted by Module 2 time/focus (Doc 07 §3.3:
//! `highlight.locked`, `highlight.completed`).

use chrono::NaiveDate;
use uuid::Uuid;

/// One Module 2 time/focus domain event.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum TimeFocusEvent {
    /// The day's Highlight was declared or re-locked (`highlight.locked`).
    Locked {
        /// Stored Highlight id.
        highlight_id: Uuid,
        /// The Highlight's calendar day.
        date: NaiveDate,
        /// Why it matters (`urgency|satisfaction|joy`).
        category: String,
    },
    /// The Evening Shutdown closed the Highlight (`highlight.completed`).
    Completed {
        /// Stored Highlight id.
        highlight_id: Uuid,
        /// The Highlight's calendar day.
        date: NaiveDate,
    },
}
