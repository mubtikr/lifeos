//! Pure ownership guard — the calendar write guardrail (Doc 02 §2.4,
//! TASK-205B AC-1).
//!
//! LifeOS may only mutate or delete events that carry its idempotent
//! `lifeos_event_id` tag. Every external event (no tag) is refused.

use super::errors::OwnershipViolation;
use super::event::{CalendarEvent, CalendarEventKind};

/// Verifies that `event` was created by LifeOS; external events are refused
/// with an [`OwnershipViolation`] (mapped to HTTP 403 at the interface edge).
pub fn ensure_owned(event: &CalendarEvent) -> Result<(), OwnershipViolation> {
    match event.kind() {
        CalendarEventKind::LifeOsOwned => Ok(()),
        CalendarEventKind::External => Err(OwnershipViolation {
            event_id: event
                .provider_event_id
                .clone()
                .unwrap_or_else(|| "unknown".to_owned()),
        }),
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::DateTime;
    use uuid::Uuid;

    use super::*;
    use crate::connectors::calendar::event::LifeOsEventId;

    fn event(lifeos_event_id: Option<LifeOsEventId>) -> CalendarEvent {
        let start = DateTime::from_timestamp(1_800_000_000, 0).unwrap();
        let end = DateTime::from_timestamp(1_800_003_600, 0).unwrap();
        CalendarEvent {
            provider_event_id: Some("evt-123".to_owned()),
            calendar_id: Some("primary".to_owned()),
            lifeos_event_id,
            title: "Coworker sync".to_owned(),
            start,
            end,
            notes: None,
            location: None,
            all_day: false,
        }
    }

    #[test]
    fn ownership_guard_rejects_external_event() {
        let external = event(None);
        let violation = ensure_owned(&external).unwrap_err();
        assert_eq!(violation.event_id, "evt-123");
        assert_eq!(violation.code(), "guardrail_not_owner");
        assert_eq!(OwnershipViolation::CODE, "guardrail_not_owner");
    }

    #[test]
    fn ownership_guard_allows_lifeos_owned_event() {
        let owned = event(Some(LifeOsEventId::from_uuid(Uuid::new_v4())));
        assert!(ensure_owned(&owned).is_ok());
    }
}
