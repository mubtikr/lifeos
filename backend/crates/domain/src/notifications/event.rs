//! Typed domain-event payloads and calm notification copy (Doc 04 §8).
//!
//! The payload is the stream contract between producers (finance, health,
//! prayer, time/focus, ...) and the orchestrator. Rendering lives here so the
//! copy stays calm and guilt-free (Doc 04 §8 guardrail 2).

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use super::tier::{EventName, NotificationCategory};

/// Transaction route hint carried by `transaction.captured`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TransactionRoute {
    /// Auto-categorized; silent log only.
    Auto,
    /// Needs a one-tap review; gentle nudge.
    Review,
}

/// Severity of a health anomaly.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AnomalySeverity {
    /// Worth a gentle nudge, not an interrupt.
    Moderate,
    /// Severe multi-day anomaly: urgent interrupt.
    Severe,
}

/// ClickUp task priority hint carried by `task.synced`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TaskPriority {
    /// P0 outage: urgent interrupt.
    P0,
    /// Everything else: digest.
    Other,
}

/// Typed payload for every event the orchestrator consumes.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum EventPayload {
    /// Pre-prayer heads-up emitted twelve minutes before the adhan.
    PrayerApproaching {
        /// Prayer key (`fajr`, `dhuhr`, ...).
        prayer_name: String,
        /// Adhan instant (UTC).
        adhan_at: DateTime<Utc>,
        /// Local label for the adhan time (e.g. `05:12`).
        adhan_label: String,
        /// Lead time in minutes (Doc 04 §8: 12).
        leads_minutes: u32,
    },
    /// A captured transaction with its conformal route hint.
    TransactionCaptured {
        /// Route returned by the finance pipeline.
        route: TransactionRoute,
        /// Possible fraud flag (Tier 3 when true).
        fraud_flag: bool,
        /// Short human summary (merchant + amount).
        summary: String,
    },
    /// A detected subscription renewal.
    SubscriptionDetected {
        /// Provider name.
        provider: String,
        /// Short human summary (amount + cycle).
        summary: String,
    },
    /// A health anomaly.
    BiometricAnomaly {
        /// Severity.
        severity: AnomalySeverity,
        /// Short human summary.
        summary: String,
    },
    /// Drift detected during a focus block.
    DriftDetected {
        /// App or site label.
        app_label: String,
        /// Minutes spent drifting.
        minutes: u32,
    },
    /// Laser Mode control event.
    LaserStateChanged {
        /// `true` when a session started, `false` when it ended.
        active: bool,
    },
    /// A habit missed consecutive days.
    HabitMissed {
        /// Habit title.
        habit_title: String,
        /// Consecutive missed days.
        days: u32,
    },
    /// A critical medication was missed.
    RegimenMissedCritical {
        /// Regimen name.
        regimen_name: String,
    },
    /// A medication timing conflict.
    RegimenInteractionWarning {
        /// Regimen name.
        regimen_name: String,
        /// Human warning.
        warning: String,
    },
    /// A regimen is running out.
    RegimenRefillDue {
        /// Regimen name.
        regimen_name: String,
        /// Days left.
        days_left: i32,
    },
    /// A regimen dose was taken.
    RegimenTaken {
        /// Regimen name.
        regimen_name: String,
    },
    /// A meeting was distilled into memory.
    MeetingDistilled {
        /// Short summary.
        summary: String,
    },
    /// A commitment was captured.
    CommitmentCreated {
        /// Short description.
        description: String,
    },
    /// A ClickUp task changed.
    TaskSynced {
        /// Task title.
        title: String,
        /// Priority hint.
        priority: TaskPriority,
        /// Whether the task is overdue.
        overdue: bool,
    },
    /// A calendar proposal is ready for approval.
    CalendarProposalCreated {
        /// Proposal title.
        title: String,
    },
    /// Asset maintenance came due.
    AssetMaintenanceDue {
        /// Asset name.
        asset_name: String,
        /// Maintenance task.
        task_name: String,
    },
    /// A bound MCP goal metric updated.
    McpMetricUpdated {
        /// Goal title.
        goal_title: String,
    },
    /// Daily readiness was computed.
    ReadinessComputed {
        /// Readiness score (0-100).
        score: u8,
    },
    /// The user's active season changed.
    IdentitySeasonChanged {
        /// Season name.
        season: String,
    },
    /// The daily Highlight was locked.
    HighlightLocked {
        /// Highlight title.
        title: String,
    },
    /// The daily Highlight was completed.
    HighlightCompleted {
        /// Highlight title.
        title: String,
    },
    /// A category was assigned to an entity.
    CategoryAssigned {
        /// Category label.
        category: String,
    },
    /// A notification was dismissed by the user (cooldown control event).
    NotificationDismissed {
        /// Dismissed notification row.
        notification_id: Uuid,
        /// Nudge type the cooldown applies to (the dismissed event name).
        nudge_type: String,
    },
}

impl EventPayload {
    /// The event name this payload belongs to.
    #[must_use]
    pub const fn event_name(&self) -> EventName {
        match self {
            Self::PrayerApproaching { .. } => EventName::PrayerApproaching,
            Self::TransactionCaptured { .. } => EventName::TransactionCaptured,
            Self::SubscriptionDetected { .. } => EventName::SubscriptionDetected,
            Self::BiometricAnomaly { .. } => EventName::BiometricAnomaly,
            Self::DriftDetected { .. } => EventName::TelemetryDriftDetected,
            Self::LaserStateChanged { .. } => EventName::LaserStateChanged,
            Self::HabitMissed { .. } => EventName::HabitMissedConsecutive,
            Self::RegimenMissedCritical { .. } => EventName::RegimenMissedCritical,
            Self::RegimenInteractionWarning { .. } => EventName::RegimenInteractionWarning,
            Self::RegimenRefillDue { .. } => EventName::RegimenRefillDue,
            Self::RegimenTaken { .. } => EventName::RegimenTaken,
            Self::MeetingDistilled { .. } => EventName::MeetingDistilled,
            Self::CommitmentCreated { .. } => EventName::CommitmentCreated,
            Self::TaskSynced { .. } => EventName::TaskSynced,
            Self::CalendarProposalCreated { .. } => EventName::CalendarProposalCreated,
            Self::AssetMaintenanceDue { .. } => EventName::AssetMaintenanceDue,
            Self::McpMetricUpdated { .. } => EventName::McpMetricUpdated,
            Self::ReadinessComputed { .. } => EventName::ReadinessComputed,
            Self::IdentitySeasonChanged { .. } => EventName::IdentitySeasonChanged,
            Self::HighlightLocked { .. } => EventName::HighlightLocked,
            Self::HighlightCompleted { .. } => EventName::HighlightCompleted,
            Self::CategoryAssigned { .. } => EventName::CategoryAssigned,
            Self::NotificationDismissed { .. } => EventName::NotificationDismissed,
        }
    }

    /// Category used by the anti-nagging cap.
    #[must_use]
    pub const fn category(&self) -> NotificationCategory {
        match self {
            Self::PrayerApproaching { .. } => NotificationCategory::Prayer,
            Self::TransactionCaptured { .. } | Self::SubscriptionDetected { .. } => {
                NotificationCategory::Transactional
            }
            Self::BiometricAnomaly { .. }
            | Self::RegimenMissedCritical { .. }
            | Self::RegimenInteractionWarning { .. }
            | Self::RegimenRefillDue { .. }
            | Self::RegimenTaken { .. }
            | Self::ReadinessComputed { .. } => NotificationCategory::Health,
            Self::DriftDetected { .. } => NotificationCategory::Drift,
            Self::HabitMissed { .. } => NotificationCategory::Habit,
            Self::CommitmentCreated { .. } => NotificationCategory::Relationship,
            Self::AssetMaintenanceDue { .. } => NotificationCategory::Finance,
            Self::MeetingDistilled { .. }
            | Self::TaskSynced { .. }
            | Self::CalendarProposalCreated { .. }
            | Self::McpMetricUpdated { .. }
            | Self::HighlightLocked { .. }
            | Self::HighlightCompleted { .. } => NotificationCategory::Work,
            Self::IdentitySeasonChanged { .. }
            | Self::CategoryAssigned { .. }
            | Self::LaserStateChanged { .. }
            | Self::NotificationDismissed { .. } => NotificationCategory::System,
        }
    }
}

/// One event read from the domain-event stream.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct NotificationEvent {
    /// Producer-assigned idempotency key (unique per user).
    pub event_id: String,
    /// Tenant the event belongs to.
    pub user_id: Uuid,
    /// When the event happened.
    pub occurred_at: DateTime<Utc>,
    /// Typed payload.
    pub payload: EventPayload,
}

impl NotificationEvent {
    /// The event name of this event.
    #[must_use]
    pub const fn name(&self) -> EventName {
        self.payload.event_name()
    }
}

/// Rendered copy for one notification row.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RenderedNotification {
    /// Short title.
    pub title: String,
    /// Calm, factual body (no guilt copywriting).
    pub body: String,
}

/// Renders calm, factual copy for one event (Doc 04 §8 guardrail 2).
#[must_use]
pub fn render(payload: &EventPayload) -> RenderedNotification {
    let (title, body) = match payload {
        EventPayload::PrayerApproaching {
            prayer_name,
            adhan_label,
            leads_minutes,
            ..
        } => (
            format!("{prayer_name} in {leads_minutes} minutes"),
            format!("Adhan at {adhan_label}. Wrap up or pause your focus block when you're ready."),
        ),
        EventPayload::TransactionCaptured { summary, .. } => {
            ("Review this charge".to_owned(), summary.clone())
        }
        EventPayload::SubscriptionDetected { provider, summary } => {
            (format!("{provider} renewal"), summary.clone())
        }
        EventPayload::BiometricAnomaly { summary, .. } => {
            ("Health check-in".to_owned(), summary.clone())
        }
        EventPayload::DriftDetected {
            app_label, minutes, ..
        } => (
            "Back to your Highlight?".to_owned(),
            format!("{minutes} min on {app_label}. Return when you're ready."),
        ),
        EventPayload::LaserStateChanged { active } => {
            let state = if *active { "started" } else { "ended" };
            ("Laser mode".to_owned(), format!("Focus session {state}."))
        }
        EventPayload::HabitMissed {
            habit_title, days, ..
        } => (
            "Still want this habit?".to_owned(),
            format!("{habit_title} missed {days} days. Shrink it to two minutes?"),
        ),
        EventPayload::RegimenMissedCritical { regimen_name } => (
            "Medication missed".to_owned(),
            format!("{regimen_name} was due. Take it now if safe."),
        ),
        EventPayload::RegimenInteractionWarning {
            regimen_name,
            warning,
        } => (format!("{regimen_name} timing"), warning.clone()),
        EventPayload::RegimenRefillDue {
            regimen_name,
            days_left,
        } => (
            "Refill soon".to_owned(),
            format!("{regimen_name} runs out in {days_left} days."),
        ),
        EventPayload::RegimenTaken { regimen_name } => {
            ("Dose logged".to_owned(), format!("{regimen_name} taken."))
        }
        EventPayload::MeetingDistilled { summary } => {
            ("Meeting notes ready".to_owned(), summary.clone())
        }
        EventPayload::CommitmentCreated { description } => {
            ("Commitment saved".to_owned(), description.clone())
        }
        EventPayload::TaskSynced { title, overdue, .. } => (
            if *overdue {
                "Task overdue"
            } else {
                "Task updated"
            }
            .to_owned(),
            title.clone(),
        ),
        EventPayload::CalendarProposalCreated { title } => {
            ("Schedule proposal".to_owned(), title.clone())
        }
        EventPayload::AssetMaintenanceDue {
            asset_name,
            task_name,
        } => (
            "Maintenance due".to_owned(),
            format!("{asset_name}: {task_name}."),
        ),
        EventPayload::McpMetricUpdated { goal_title } => {
            ("Goal progress".to_owned(), format!("{goal_title} updated."))
        }
        EventPayload::ReadinessComputed { score } => (
            format!("Readiness {score}%"),
            "Your daily readiness was recalculated.".to_owned(),
        ),
        EventPayload::IdentitySeasonChanged { season } => {
            ("New season".to_owned(), format!("Active season: {season}."))
        }
        EventPayload::HighlightLocked { title } => ("Highlight locked".to_owned(), title.clone()),
        EventPayload::HighlightCompleted { title } => {
            ("Highlight complete".to_owned(), title.clone())
        }
        EventPayload::CategoryAssigned { category } => ("Categorized".to_owned(), category.clone()),
        EventPayload::NotificationDismissed { .. } => (
            "Dismissed".to_owned(),
            "A notification was dismissed.".to_owned(),
        ),
    };
    RenderedNotification { title, body }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::{TimeZone, Utc};
    use uuid::Uuid;

    use super::{render, AnomalySeverity, EventPayload, NotificationEvent, TransactionRoute};
    use crate::notifications::{EventName, NotificationCategory};

    fn event(payload: EventPayload) -> NotificationEvent {
        NotificationEvent {
            event_id: "evt-1".to_owned(),
            user_id: Uuid::nil(),
            occurred_at: Utc.with_ymd_and_hms(2026, 12, 14, 6, 0, 0).unwrap(),
            payload,
        }
    }

    #[test]
    fn payloads_map_to_the_contract_event_names() {
        let cases = [
            (
                EventPayload::PrayerApproaching {
                    prayer_name: "fajr".to_owned(),
                    adhan_at: Utc.with_ymd_and_hms(2026, 12, 14, 5, 12, 0).unwrap(),
                    adhan_label: "05:12".to_owned(),
                    leads_minutes: 12,
                },
                EventName::PrayerApproaching,
                NotificationCategory::Prayer,
            ),
            (
                EventPayload::TransactionCaptured {
                    route: TransactionRoute::Auto,
                    fraud_flag: false,
                    summary: "Zayed Coffee 45.00 EGP".to_owned(),
                },
                EventName::TransactionCaptured,
                NotificationCategory::Transactional,
            ),
            (
                EventPayload::BiometricAnomaly {
                    severity: AnomalySeverity::Severe,
                    summary: "RHR +12 bpm for three nights".to_owned(),
                },
                EventName::BiometricAnomaly,
                NotificationCategory::Health,
            ),
            (
                EventPayload::LaserStateChanged { active: true },
                EventName::LaserStateChanged,
                NotificationCategory::System,
            ),
        ];
        for (payload, name, category) in &cases {
            assert_eq!(payload.event_name(), *name);
            assert_eq!(payload.category(), *category);
        }
        assert_eq!(
            event(cases[0].0.clone()).name(),
            EventName::PrayerApproaching
        );
    }

    #[test]
    fn rendered_copy_is_calm_and_never_guilt_framed() {
        let rendered = render(&EventPayload::HabitMissed {
            habit_title: "Evening walk".to_owned(),
            days: 2,
        });
        assert!(rendered.body.contains("Shrink it to two minutes"));
        let rendered = render(&EventPayload::DriftDetected {
            app_label: "YouTube".to_owned(),
            minutes: 15,
        });
        assert!(rendered.body.contains("Return when you're ready"));
        for payload in [
            EventPayload::RegimenMissedCritical {
                regimen_name: "Metformin".to_owned(),
            },
            EventPayload::ReadinessComputed { score: 62 },
            EventPayload::IdentitySeasonChanged {
                season: "Build".to_owned(),
            },
        ] {
            let rendered = render(&payload);
            assert!(!rendered.title.is_empty());
            assert!(!rendered.body.is_empty());
            assert!(!rendered.body.to_lowercase().contains("fail"));
        }
    }
}
