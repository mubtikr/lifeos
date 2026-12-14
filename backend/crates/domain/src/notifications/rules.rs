//! The 4-tier routing table (Doc 04 §8) — pure and exhaustive.

use super::event::{
    AnomalySeverity, EventPayload, NotificationEvent, TaskPriority, TransactionRoute,
};
use super::guardrails::{cap_demotes_to_digest, is_capped_nudge};
use super::tier::{NotificationCategory, Tier};

/// Everything the rules need to know about the user's current context.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct RoutingContext {
    /// Whether a Laser session is running for the user right now.
    pub laser_active: bool,
    /// Whether the user is inside Sleep Hours right now.
    pub quiet_hours_active: bool,
    /// Capped Tier 2 nudges already delivered today (local day).
    pub capped_nudges_sent_today: u32,
    /// Whether the nudge type is inside its dismissal cooldown.
    pub in_cooldown: bool,
}

/// Control actions that change orchestrator state instead of notifying.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ControlAction {
    /// A Laser session started (queueing is decided per event anyway).
    LaserStarted,
    /// A Laser session ended: flush queued notifications.
    LaserEnded,
    /// A notification was dismissed: advance the cooldown streak.
    Dismissal,
}

/// What to do with one event.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RoutingDecision {
    /// Deliver immediately at this tier (Tier 0 persists silently).
    Dispatch(Tier),
    /// Hold until the Laser session ends.
    QueueUntilLaserEnd,
    /// Hold until Sleep Hours end.
    DeferUntilQuietEnd,
    /// Demote into the next Evening Digest.
    DemoteToEveningDigest,
    /// Suppress silently while the nudge type is cooling down.
    SuppressCooldown,
    /// Change orchestrator state; never notify.
    Control(ControlAction),
}

/// Classifies one event into its interruption tier (Doc 04 §8 table).
#[must_use]
pub const fn tier_for(payload: &EventPayload) -> Tier {
    match payload {
        EventPayload::TransactionCaptured {
            route, fraud_flag, ..
        } => {
            if *fraud_flag {
                Tier::Urgent
            } else if matches!(route, TransactionRoute::Review) {
                Tier::Nudge
            } else {
                Tier::SilentLog
            }
        }
        EventPayload::BiometricAnomaly { severity, .. } => {
            if matches!(severity, AnomalySeverity::Severe) {
                Tier::Urgent
            } else {
                Tier::Nudge
            }
        }
        EventPayload::RegimenMissedCritical { .. } => Tier::Urgent,
        EventPayload::TaskSynced { priority, .. } => {
            if matches!(priority, TaskPriority::P0) {
                Tier::Urgent
            } else {
                Tier::Digest
            }
        }
        EventPayload::PrayerApproaching { .. }
        | EventPayload::SubscriptionDetected { .. }
        | EventPayload::DriftDetected { .. }
        | EventPayload::HabitMissed { .. }
        | EventPayload::RegimenInteractionWarning { .. }
        | EventPayload::MeetingDistilled { .. }
        | EventPayload::CommitmentCreated { .. } => Tier::Nudge,
        EventPayload::RegimenRefillDue { .. }
        | EventPayload::CalendarProposalCreated { .. }
        | EventPayload::AssetMaintenanceDue { .. }
        | EventPayload::IdentitySeasonChanged { .. } => Tier::Digest,
        EventPayload::RegimenTaken { .. }
        | EventPayload::McpMetricUpdated { .. }
        | EventPayload::ReadinessComputed { .. }
        | EventPayload::HighlightLocked { .. }
        | EventPayload::HighlightCompleted { .. }
        | EventPayload::CategoryAssigned { .. }
        | EventPayload::LaserStateChanged { .. }
        | EventPayload::NotificationDismissed { .. } => Tier::SilentLog,
    }
}

/// Decides how one event is delivered, in this order:
/// control → Tier 3 bypass → Tier 0/1 → cooldown → Laser queue → Sleep Hours
/// → daily cap → dispatch (Doc 04 §8).
#[must_use]
pub fn route(event: &NotificationEvent, context: RoutingContext) -> RoutingDecision {
    match &event.payload {
        EventPayload::LaserStateChanged { active } => {
            return RoutingDecision::Control(if *active {
                ControlAction::LaserStarted
            } else {
                ControlAction::LaserEnded
            });
        }
        EventPayload::NotificationDismissed { .. } => {
            return RoutingDecision::Control(ControlAction::Dismissal);
        }
        _ => {}
    }
    let tier = tier_for(&event.payload);
    let category = event.payload.category();
    match tier {
        Tier::Urgent => RoutingDecision::Dispatch(Tier::Urgent),
        Tier::SilentLog | Tier::Digest => RoutingDecision::Dispatch(tier),
        Tier::Nudge => {
            if context.in_cooldown {
                return RoutingDecision::SuppressCooldown;
            }
            let laser_exempt = matches!(
                category,
                NotificationCategory::Drift | NotificationCategory::Prayer
            );
            if context.laser_active && !laser_exempt {
                return RoutingDecision::QueueUntilLaserEnd;
            }
            if context.quiet_hours_active {
                return RoutingDecision::DeferUntilQuietEnd;
            }
            if is_capped_nudge(tier, category)
                && cap_demotes_to_digest(context.capped_nudges_sent_today)
            {
                return RoutingDecision::DemoteToEveningDigest;
            }
            RoutingDecision::Dispatch(Tier::Nudge)
        }
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::{TimeZone, Utc};
    use uuid::Uuid;

    use super::{route, tier_for, ControlAction, RoutingContext, RoutingDecision};
    use crate::notifications::event::{
        AnomalySeverity, EventPayload, NotificationEvent, TaskPriority, TransactionRoute,
    };
    use crate::notifications::{EventName, Tier, EVENT_NAMES};

    fn event(payload: EventPayload) -> NotificationEvent {
        NotificationEvent {
            event_id: "evt-1".to_owned(),
            user_id: Uuid::nil(),
            occurred_at: Utc.with_ymd_and_hms(2026, 12, 14, 6, 0, 0).unwrap(),
            payload,
        }
    }

    fn relative_reminder() -> NotificationEvent {
        event(EventPayload::CommitmentCreated {
            description: "Call your uncle".to_owned(),
        })
    }

    fn health_anomaly() -> NotificationEvent {
        event(EventPayload::BiometricAnomaly {
            severity: AnomalySeverity::Severe,
            summary: "RHR +12 bpm for three nights".to_owned(),
        })
    }

    fn habit_nudge() -> NotificationEvent {
        event(EventPayload::HabitMissed {
            habit_title: "Evening walk".to_owned(),
            days: 2,
        })
    }

    #[test]
    fn every_contract_event_has_a_tier() {
        for name in EVENT_NAMES {
            let payload = match name {
                EventName::IdentitySeasonChanged => EventPayload::IdentitySeasonChanged {
                    season: "Build".to_owned(),
                },
                EventName::HighlightLocked => EventPayload::HighlightLocked {
                    title: "Ship TASK-202".to_owned(),
                },
                EventName::HighlightCompleted => EventPayload::HighlightCompleted {
                    title: "Ship TASK-202".to_owned(),
                },
                EventName::LaserStateChanged => EventPayload::LaserStateChanged { active: true },
                EventName::TelemetryDriftDetected => EventPayload::DriftDetected {
                    app_label: "YouTube".to_owned(),
                    minutes: 15,
                },
                EventName::PrayerApproaching => EventPayload::PrayerApproaching {
                    prayer_name: "fajr".to_owned(),
                    adhan_at: Utc.with_ymd_and_hms(2026, 12, 14, 5, 12, 0).unwrap(),
                    adhan_label: "05:12".to_owned(),
                    leads_minutes: 12,
                },
                EventName::TransactionCaptured => EventPayload::TransactionCaptured {
                    route: TransactionRoute::Auto,
                    fraud_flag: false,
                    summary: "Zayed Coffee 45.00 EGP".to_owned(),
                },
                EventName::SubscriptionDetected => EventPayload::SubscriptionDetected {
                    provider: "Chess.com".to_owned(),
                    summary: "USD 5.00 monthly".to_owned(),
                },
                EventName::BiometricAnomaly => EventPayload::BiometricAnomaly {
                    severity: AnomalySeverity::Moderate,
                    summary: "Sleep 5h 10m".to_owned(),
                },
                EventName::ReadinessComputed => EventPayload::ReadinessComputed { score: 62 },
                EventName::HabitMissedConsecutive => EventPayload::HabitMissed {
                    habit_title: "Evening walk".to_owned(),
                    days: 2,
                },
                EventName::TaskSynced => EventPayload::TaskSynced {
                    title: "Ship TASK-202".to_owned(),
                    priority: TaskPriority::Other,
                    overdue: false,
                },
                EventName::CalendarProposalCreated => EventPayload::CalendarProposalCreated {
                    title: "Deep work 09:00".to_owned(),
                },
                EventName::AssetMaintenanceDue => EventPayload::AssetMaintenanceDue {
                    asset_name: "Speranza".to_owned(),
                    task_name: "Oil change".to_owned(),
                },
                EventName::McpMetricUpdated => EventPayload::McpMetricUpdated {
                    goal_title: "Chess rating".to_owned(),
                },
                EventName::MeetingDistilled => EventPayload::MeetingDistilled {
                    summary: "Q3 roadmap sync".to_owned(),
                },
                EventName::CommitmentCreated => EventPayload::CommitmentCreated {
                    description: "Send the API spec".to_owned(),
                },
                EventName::RegimenTaken => EventPayload::RegimenTaken {
                    regimen_name: "Vitamin D".to_owned(),
                },
                EventName::RegimenMissedCritical => EventPayload::RegimenMissedCritical {
                    regimen_name: "Metformin".to_owned(),
                },
                EventName::RegimenInteractionWarning => EventPayload::RegimenInteractionWarning {
                    regimen_name: "Iron".to_owned(),
                    warning: "Iron and coffee must be 4h apart".to_owned(),
                },
                EventName::RegimenRefillDue => EventPayload::RegimenRefillDue {
                    regimen_name: "Magnesium".to_owned(),
                    days_left: 5,
                },
                EventName::CategoryAssigned => EventPayload::CategoryAssigned {
                    category: "Religion".to_owned(),
                },
                EventName::NotificationDismissed => EventPayload::NotificationDismissed {
                    notification_id: Uuid::nil(),
                    nudge_type: "habit.missed_consecutive".to_owned(),
                },
            };
            let payload_name = payload.event_name();
            assert_eq!(payload_name, name, "payload/name mismatch for {name}");
            let tier = tier_for(&payload);
            assert!(
                matches!(
                    tier,
                    Tier::SilentLog | Tier::Digest | Tier::Nudge | Tier::Urgent
                ),
                "{name} has a tier"
            );
            let decision = route(&event(payload), RoutingContext::default());
            assert!(
                !matches!(decision, RoutingDecision::QueueUntilLaserEnd),
                "{name} cannot queue without an active Laser session"
            );
        }
    }

    #[test]
    fn acceptance_one_demotes_the_fourth_nudge_to_the_evening_digest() {
        let context = RoutingContext {
            capped_nudges_sent_today: 3,
            ..RoutingContext::default()
        };
        assert_eq!(
            route(&habit_nudge(), context),
            RoutingDecision::DemoteToEveningDigest
        );
        // Boundary: the third nudge still goes out.
        let context = RoutingContext {
            capped_nudges_sent_today: 2,
            ..RoutingContext::default()
        };
        assert_eq!(
            route(&habit_nudge(), context),
            RoutingDecision::Dispatch(Tier::Nudge)
        );
        // Transactional and prayer nudges never count against the cap.
        let context = RoutingContext {
            capped_nudges_sent_today: 3,
            ..RoutingContext::default()
        };
        let prayer = event(EventPayload::PrayerApproaching {
            prayer_name: "asr".to_owned(),
            adhan_at: Utc.with_ymd_and_hms(2026, 12, 14, 15, 0, 0).unwrap(),
            adhan_label: "15:00".to_owned(),
            leads_minutes: 12,
        });
        assert_eq!(
            route(&prayer, context),
            RoutingDecision::Dispatch(Tier::Nudge)
        );
    }

    #[test]
    fn acceptance_two_laser_bypasses_urgent_but_queues_gentle_nudges() {
        let context = RoutingContext {
            laser_active: true,
            ..RoutingContext::default()
        };
        assert_eq!(
            route(&health_anomaly(), context),
            RoutingDecision::Dispatch(Tier::Urgent),
            "Tier 3 bypasses the quiet queue immediately"
        );
        assert_eq!(
            route(&relative_reminder(), context),
            RoutingDecision::QueueUntilLaserEnd,
            "Tier 2 relative reminder waits for Laser end"
        );
        // Drift and prayer heads-up bypass the Laser queue (Doc 04 §8).
        let drift = event(EventPayload::DriftDetected {
            app_label: "YouTube".to_owned(),
            minutes: 15,
        });
        assert_eq!(
            route(&drift, context),
            RoutingDecision::Dispatch(Tier::Nudge)
        );
    }

    #[test]
    fn quiet_hours_defer_tier_two_but_never_tier_three() {
        let context = RoutingContext {
            quiet_hours_active: true,
            ..RoutingContext::default()
        };
        assert_eq!(
            route(&relative_reminder(), context),
            RoutingDecision::DeferUntilQuietEnd
        );
        assert_eq!(
            route(&health_anomaly(), context),
            RoutingDecision::Dispatch(Tier::Urgent)
        );
        // Tier 0 and Tier 1 are never muted.
        assert_eq!(
            route(
                &event(EventPayload::ReadinessComputed { score: 62 }),
                context
            ),
            RoutingDecision::Dispatch(Tier::SilentLog)
        );
    }

    #[test]
    fn cooldown_suppresses_the_nudge_type_silently() {
        let context = RoutingContext {
            in_cooldown: true,
            ..RoutingContext::default()
        };
        assert_eq!(
            route(&habit_nudge(), context),
            RoutingDecision::SuppressCooldown
        );
        // Cooldown is Tier 2 only; Tier 3 still interrupts.
        assert_eq!(
            route(&health_anomaly(), context),
            RoutingDecision::Dispatch(Tier::Urgent)
        );
    }

    #[test]
    fn control_events_never_notify() {
        assert_eq!(
            route(
                &event(EventPayload::LaserStateChanged { active: true }),
                RoutingContext::default()
            ),
            RoutingDecision::Control(ControlAction::LaserStarted)
        );
        assert_eq!(
            route(
                &event(EventPayload::LaserStateChanged { active: false }),
                RoutingContext::default()
            ),
            RoutingDecision::Control(ControlAction::LaserEnded)
        );
        assert_eq!(
            route(
                &event(EventPayload::NotificationDismissed {
                    notification_id: Uuid::nil(),
                    nudge_type: "habit.missed_consecutive".to_owned(),
                }),
                RoutingContext::default()
            ),
            RoutingDecision::Control(ControlAction::Dismissal)
        );
    }
}
