//! Calendar Supervisor domain error vocabulary (TASK-501; Doc 02 §2.4).

use super::scorer::{MAX_ACTION_DURATION_MINUTES, SLOT_MINUTES};

/// Invalid calendar-supervisor value object or scoring input.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum SupervisorDomainError {
    /// A cognitive-profile wire label was not one of the five Doc 02 §2.4.8
    /// profiles.
    #[error(
        "unknown cognitive profile '{0}'; expected deep_creative, operational_work, light_admin, physical_errand or social_relational"
    )]
    UnknownProfile(String),
    /// An action duration was not a positive multiple of 15 minutes within
    /// the one-day envelope.
    #[error(
        "duration {0} minutes must be a multiple of {SLOT_MINUTES} between {SLOT_MINUTES} and {MAX_ACTION_DURATION_MINUTES}"
    )]
    InvalidDuration(u16),
}
