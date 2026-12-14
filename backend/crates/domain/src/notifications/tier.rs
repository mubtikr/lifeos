//! Interruption tiers, notification categories, and the event-name contract.
//!
//! Tier semantics are verbatim from Doc 04 §8; event names are verbatim from
//! Doc 07 §3.3 (`notification.dismissed` is the TASK-202 control addition).

use std::fmt;

/// One delivery tier of the 4-tier interruption budget (Doc 04 §8).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Tier {
    /// Written to the database only; zero badge/sound.
    SilentLog,
    /// Batched into the Morning Ritual or Evening Shutdown digest.
    Digest,
    /// Silent banner / subtle haptic / Live Activity update.
    Nudge,
    /// Time-sensitive urgent interrupt that bypasses Focus and Quiet Hours.
    Urgent,
}

impl Tier {
    /// Stable integer used by the `notifications.tier` column.
    #[must_use]
    pub const fn as_i16(self) -> i16 {
        match self {
            Self::SilentLog => 0,
            Self::Digest => 1,
            Self::Nudge => 2,
            Self::Urgent => 3,
        }
    }

    /// Parses the stored integer back into a tier.
    #[must_use]
    pub const fn from_i16(value: i16) -> Option<Self> {
        match value {
            0 => Some(Self::SilentLog),
            1 => Some(Self::Digest),
            2 => Some(Self::Nudge),
            3 => Some(Self::Urgent),
            _ => None,
        }
    }
}

impl fmt::Display for Tier {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(match self {
            Self::SilentLog => "tier 0 (silent log)",
            Self::Digest => "tier 1 (digest)",
            Self::Nudge => "tier 2 (gentle nudge)",
            Self::Urgent => "tier 3 (urgent interrupt)",
        })
    }
}

/// Category used by the anti-nagging cap (transactional and prayer are exempt).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NotificationCategory {
    /// Pre-prayer heads-up and prayer-related nudges.
    Prayer,
    /// Finance triage, subscriptions, and other transactional prompts.
    Transactional,
    /// Drift Pattern Interrupt during a focus block.
    Drift,
    /// Health, medication, and readiness signals.
    Health,
    /// Money, assets, and budget signals.
    Finance,
    /// Relational reminders and commitments.
    Relationship,
    /// Work, ClickUp, calendar, and focus-block signals.
    Work,
    /// Gradual-habit nudges.
    Habit,
    /// Batched Tier 1 digest items.
    Digest,
    /// Season, category, and platform signals.
    System,
}

impl NotificationCategory {
    /// Stable wire string used by the `notifications.category` column.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Prayer => "prayer",
            Self::Transactional => "transactional",
            Self::Drift => "drift",
            Self::Health => "health",
            Self::Finance => "finance",
            Self::Relationship => "relationship",
            Self::Work => "work",
            Self::Habit => "habit",
            Self::Digest => "digest",
            Self::System => "system",
        }
    }

    /// Parses a stored category.
    #[must_use]
    pub fn from_wire(value: &str) -> Option<Self> {
        Some(match value {
            "prayer" => Self::Prayer,
            "transactional" => Self::Transactional,
            "drift" => Self::Drift,
            "health" => Self::Health,
            "finance" => Self::Finance,
            "relationship" => Self::Relationship,
            "work" => Self::Work,
            "habit" => Self::Habit,
            "digest" => Self::Digest,
            "system" => Self::System,
            _ => return None,
        })
    }
}

impl fmt::Display for NotificationCategory {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Every domain event the orchestrator understands (Doc 07 §3.3 + control).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EventName {
    /// `identity.season_changed`
    IdentitySeasonChanged,
    /// `highlight.locked`
    HighlightLocked,
    /// `highlight.completed`
    HighlightCompleted,
    /// `laser.state_changed` (control event)
    LaserStateChanged,
    /// `telemetry.drift_detected`
    TelemetryDriftDetected,
    /// `prayer.approaching`
    PrayerApproaching,
    /// `transaction.captured`
    TransactionCaptured,
    /// `subscription.detected`
    SubscriptionDetected,
    /// `biometric.anomaly`
    BiometricAnomaly,
    /// `readiness.computed`
    ReadinessComputed,
    /// `habit.missed_consecutive`
    HabitMissedConsecutive,
    /// `task.synced`
    TaskSynced,
    /// `calendar.proposal_created`
    CalendarProposalCreated,
    /// `asset.maintenance_due`
    AssetMaintenanceDue,
    /// `mcp.metric_updated`
    McpMetricUpdated,
    /// `meeting.distilled`
    MeetingDistilled,
    /// `commitment.created`
    CommitmentCreated,
    /// `regimen.taken`
    RegimenTaken,
    /// `regimen.missed_critical`
    RegimenMissedCritical,
    /// `regimen.interaction_warning`
    RegimenInteractionWarning,
    /// `regimen.refill_due`
    RegimenRefillDue,
    /// `category.assigned`
    CategoryAssigned,
    /// `notification.dismissed` (TASK-202 control addition, Doc 04 §8 guardrail 1)
    NotificationDismissed,
}

/// Every event name, used to prove the routing table is exhaustive.
pub const EVENT_NAMES: [EventName; 23] = [
    EventName::IdentitySeasonChanged,
    EventName::HighlightLocked,
    EventName::HighlightCompleted,
    EventName::LaserStateChanged,
    EventName::TelemetryDriftDetected,
    EventName::PrayerApproaching,
    EventName::TransactionCaptured,
    EventName::SubscriptionDetected,
    EventName::BiometricAnomaly,
    EventName::ReadinessComputed,
    EventName::HabitMissedConsecutive,
    EventName::TaskSynced,
    EventName::CalendarProposalCreated,
    EventName::AssetMaintenanceDue,
    EventName::McpMetricUpdated,
    EventName::MeetingDistilled,
    EventName::CommitmentCreated,
    EventName::RegimenTaken,
    EventName::RegimenMissedCritical,
    EventName::RegimenInteractionWarning,
    EventName::RegimenRefillDue,
    EventName::CategoryAssigned,
    EventName::NotificationDismissed,
];

impl EventName {
    /// Stable stream/`event_name` string (Doc 07 §3.3 verbatim).
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::IdentitySeasonChanged => "identity.season_changed",
            Self::HighlightLocked => "highlight.locked",
            Self::HighlightCompleted => "highlight.completed",
            Self::LaserStateChanged => "laser.state_changed",
            Self::TelemetryDriftDetected => "telemetry.drift_detected",
            Self::PrayerApproaching => "prayer.approaching",
            Self::TransactionCaptured => "transaction.captured",
            Self::SubscriptionDetected => "subscription.detected",
            Self::BiometricAnomaly => "biometric.anomaly",
            Self::ReadinessComputed => "readiness.computed",
            Self::HabitMissedConsecutive => "habit.missed_consecutive",
            Self::TaskSynced => "task.synced",
            Self::CalendarProposalCreated => "calendar.proposal_created",
            Self::AssetMaintenanceDue => "asset.maintenance_due",
            Self::McpMetricUpdated => "mcp.metric_updated",
            Self::MeetingDistilled => "meeting.distilled",
            Self::CommitmentCreated => "commitment.created",
            Self::RegimenTaken => "regimen.taken",
            Self::RegimenMissedCritical => "regimen.missed_critical",
            Self::RegimenInteractionWarning => "regimen.interaction_warning",
            Self::RegimenRefillDue => "regimen.refill_due",
            Self::CategoryAssigned => "category.assigned",
            Self::NotificationDismissed => "notification.dismissed",
        }
    }

    /// Parses a stream `event` field.
    #[must_use]
    pub fn from_wire(value: &str) -> Option<Self> {
        EVENT_NAMES.into_iter().find(|name| name.as_str() == value)
    }
}

impl fmt::Display for EventName {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::{EventName, NotificationCategory, Tier, EVENT_NAMES};

    #[test]
    fn tier_integers_round_trip() {
        for tier in [Tier::SilentLog, Tier::Digest, Tier::Nudge, Tier::Urgent] {
            assert_eq!(Tier::from_i16(tier.as_i16()), Some(tier));
        }
        assert_eq!(Tier::from_i16(4), None);
        assert!(Tier::SilentLog < Tier::Digest);
        assert!(Tier::Digest < Tier::Nudge);
        assert!(Tier::Nudge < Tier::Urgent);
    }

    #[test]
    fn event_names_round_trip_and_cover_the_contract() {
        for name in EVENT_NAMES {
            assert_eq!(EventName::from_wire(name.as_str()), Some(name));
        }
        assert_eq!(EventName::from_wire("nope"), None);
        assert_eq!(
            EventName::from_wire("laser.state_changed"),
            Some(EventName::LaserStateChanged)
        );
        assert_eq!(
            EventName::from_wire("prayer.approaching"),
            Some(EventName::PrayerApproaching)
        );
    }

    #[test]
    fn categories_round_trip() {
        for category in [
            NotificationCategory::Prayer,
            NotificationCategory::Transactional,
            NotificationCategory::Drift,
            NotificationCategory::Health,
            NotificationCategory::Finance,
            NotificationCategory::Relationship,
            NotificationCategory::Work,
            NotificationCategory::Habit,
            NotificationCategory::Digest,
            NotificationCategory::System,
        ] {
            assert_eq!(
                NotificationCategory::from_wire(category.as_str()),
                Some(category)
            );
        }
        assert_eq!(NotificationCategory::from_wire("nope"), None);
    }
}
