//! Calendar event value objects (TASK-205B; Doc 02 §2.4 Calendar Write &
//! Safety Architecture).

use std::fmt;
use std::str::FromStr;

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use super::errors::CalendarError;

/// Idempotent LifeOS ownership tag carried by every LifeOS-created event
/// (`extendedPrivateData.lifeos_event_id` on Google Calendar; mirrored in the
/// EventKit mapping store). The canonical wire form is `lifeos:<uuid>`; the
/// bare UUID is also accepted when parsed back.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(transparent)]
pub struct LifeOsEventId(Uuid);

impl LifeOsEventId {
    /// Wraps an existing UUID.
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    /// Deterministic idempotent id derived from a `calendar_proposals` row
    /// (`lifeos_event_id = proposal_id`, Doc 06 §2.3-5).
    #[must_use]
    pub const fn from_proposal(proposal_id: Uuid) -> Self {
        Self(proposal_id)
    }

    /// Parses `lifeos:<uuid>` or a bare UUID.
    pub fn parse(raw: &str) -> Result<Self, CalendarError> {
        let trimmed = raw.trim();
        let candidate = trimmed.strip_prefix("lifeos:").unwrap_or(trimmed);
        Uuid::parse_str(candidate)
            .map(Self)
            .map_err(|_| CalendarError::InvalidLifeOsEventId(raw.to_owned()))
    }

    /// Underlying database UUID (`calendar_proposals.lifeos_event_id`).
    #[must_use]
    pub const fn as_uuid(&self) -> Uuid {
        self.0
    }

    /// Canonical wire tag stored in provider metadata.
    #[must_use]
    pub fn tag(&self) -> String {
        format!("lifeos:{}", self.0)
    }
}

impl fmt::Display for LifeOsEventId {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "lifeos:{}", self.0)
    }
}

impl FromStr for LifeOsEventId {
    type Err = CalendarError;

    fn from_str(raw: &str) -> Result<Self, Self::Err> {
        Self::parse(raw)
    }
}

/// Ownership classification of one calendar event.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum CalendarEventKind {
    /// Created by LifeOS and tagged with `lifeos_event_id`.
    LifeOsOwned,
    /// External event that LifeOS did not create.
    External,
}

/// One calendar event as read from or written to a provider.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CalendarEvent {
    /// Provider-native event identifier (Google event id / EventKit identifier).
    pub provider_event_id: Option<String>,
    /// Calendar the event belongs to (e.g. `primary`).
    pub calendar_id: Option<String>,
    /// Ownership tag; `None` means the event is external to LifeOS.
    pub lifeos_event_id: Option<LifeOsEventId>,
    /// Event title/summary.
    pub title: String,
    /// Start instant (UTC).
    pub start: DateTime<Utc>,
    /// End instant (UTC).
    pub end: DateTime<Utc>,
    /// Optional description/notes.
    pub notes: Option<String>,
    /// Optional location.
    pub location: Option<String>,
    /// Whether the event spans whole days.
    pub all_day: bool,
}

impl CalendarEvent {
    /// Classifies the event by presence of the `lifeos_event_id` tag.
    #[must_use]
    pub fn kind(&self) -> CalendarEventKind {
        if self.lifeos_event_id.is_some() {
            CalendarEventKind::LifeOsOwned
        } else {
            CalendarEventKind::External
        }
    }

    /// Rejects inverted event ranges.
    pub fn validate(&self) -> Result<(), CalendarError> {
        if self.end < self.start {
            return Err(CalendarError::InvalidRange(
                "event end must not precede start".to_owned(),
            ));
        }
        Ok(())
    }
}

/// A provider-reported busy block (Google `freebusy.query`).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BusyInterval {
    /// Start instant (UTC).
    pub start: DateTime<Utc>,
    /// End instant (UTC).
    pub end: DateTime<Utc>,
    /// Calendar that owns the block.
    pub calendar_id: Option<String>,
}

/// Draft for a LifeOS-created event (always carries the ownership tag).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NewCalendarEvent {
    /// Idempotent ownership tag assigned by LifeOS.
    pub lifeos_event_id: LifeOsEventId,
    /// Event title/summary.
    pub title: String,
    /// Start instant (UTC).
    pub start: DateTime<Utc>,
    /// End instant (UTC).
    pub end: DateTime<Utc>,
    /// Optional description/notes.
    pub notes: Option<String>,
    /// Optional location.
    pub location: Option<String>,
    /// Whether the event spans whole days.
    pub all_day: bool,
}

impl NewCalendarEvent {
    /// Rejects inverted event ranges.
    pub fn validate(&self) -> Result<(), CalendarError> {
        if self.end < self.start {
            return Err(CalendarError::InvalidRange(
                "event end must not precede start".to_owned(),
            ));
        }
        Ok(())
    }
}

/// Partial update applied to a LifeOS-owned event.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct EventPatch {
    /// New title, when present.
    pub title: Option<String>,
    /// New start, when present.
    pub start: Option<DateTime<Utc>>,
    /// New end, when present.
    pub end: Option<DateTime<Utc>>,
    /// New notes, when present.
    pub notes: Option<String>,
    /// New location, when present.
    pub location: Option<String>,
}

impl EventPatch {
    /// True when no field would change.
    #[must_use]
    pub const fn is_empty(&self) -> bool {
        self.title.is_none()
            && self.start.is_none()
            && self.end.is_none()
            && self.notes.is_none()
            && self.location.is_none()
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn lifeos_event_id_parses_prefixed_and_bare_forms() {
        let uuid = Uuid::from_u128(0x1234_5678_9abc_def0_1234_5678_9abc_def0);
        let from_proposal = LifeOsEventId::from_proposal(uuid);
        assert_eq!(from_proposal.as_uuid(), uuid);
        let tag = from_proposal.tag();
        assert!(tag.starts_with("lifeos:"));
        assert_eq!(LifeOsEventId::parse(&tag).unwrap(), from_proposal);
        assert_eq!(
            LifeOsEventId::parse(&uuid.to_string()).unwrap(),
            from_proposal
        );
        assert!(matches!(
            LifeOsEventId::parse("not-an-id"),
            Err(CalendarError::InvalidLifeOsEventId(_))
        ));
    }

    #[test]
    fn kind_is_derived_from_the_ownership_tag() {
        let start = DateTime::from_timestamp(1_800_000_000, 0).unwrap();
        let end = DateTime::from_timestamp(1_800_003_600, 0).unwrap();
        let owned = CalendarEvent {
            provider_event_id: Some("evt-1".to_owned()),
            calendar_id: Some("primary".to_owned()),
            lifeos_event_id: Some(LifeOsEventId::from_uuid(Uuid::new_v4())),
            title: "Deep work".to_owned(),
            start,
            end,
            notes: None,
            location: None,
            all_day: false,
        };
        assert_eq!(owned.kind(), CalendarEventKind::LifeOsOwned);
        assert!(owned.validate().is_ok());

        let mut external = owned.clone();
        external.lifeos_event_id = None;
        assert_eq!(external.kind(), CalendarEventKind::External);

        let mut inverted = owned;
        inverted.end = start - chrono::Duration::hours(1);
        assert!(matches!(
            inverted.validate(),
            Err(CalendarError::InvalidRange(_))
        ));
    }
}
