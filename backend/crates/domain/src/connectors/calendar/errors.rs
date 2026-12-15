//! Calendar domain error vocabulary (TASK-205B; Doc 02 §2.4).

/// Invalid calendar value object or time range.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum CalendarError {
    /// A `lifeos_event_id` tag could not be parsed as a UUID.
    #[error("invalid lifeos_event_id '{0}': expected a UUID")]
    InvalidLifeOsEventId(String),
    /// An event or query range has `end` before `start`.
    #[error("invalid calendar time range: {0}")]
    InvalidRange(String),
}

/// Ownership guardrail refusal: the target event carries no `lifeos_event_id`
/// tag, so LifeOS did not create it and must not mutate or delete it without
/// explicit user approval (Doc 02 §2.4 Ownership Guardrail; TASK-205B AC-1).
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error(
    "event '{event_id}' has no lifeos_event_id tag; LifeOS refuses to mutate external events without explicit user approval"
)]
pub struct OwnershipViolation {
    /// Identifier of the refused event (provider id when available).
    pub event_id: String,
}

impl OwnershipViolation {
    /// Stable RFC 7807 `code` member for this refusal (AC-1 → HTTP 403).
    pub const CODE: &'static str = "guardrail_not_owner";

    /// Stable RFC 7807 `code` member for this refusal.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        Self::CODE
    }
}
