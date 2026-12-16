//! Relatives Circle Cadence (Silat al-Rahim) & Floor Guard (Doc 02 §6.3,
//! TASK-401).
//!
//! Pure Rust: zero IO, zero framework imports (Doc 06 §2.2). The five
//! concentric rings match the `relationships.ring` CHECK vocabulary; the Floor
//! Guard only monitors the inner family rings (`household`, `close_kin`),
//! while `professional_network` is explicitly excluded from family Floor
//! Guards so work noise never drowns out family (Doc 02 §6.3-4).

use chrono::{DateTime, Duration, Utc};
use uuid::Uuid;

/// The five contact rings (matches `relationships.ring` CHECK).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Ring {
    /// Inner household — daily cadence (parents, spouse, children, siblings).
    Household,
    /// Close kin — weekly cadence (uncles, aunts, grandparents).
    CloseKin,
    /// Extended Silat al-Rahim — bi-weekly cadence.
    ExtendedKin,
    /// Mentors & key allies — monthly cadence.
    Mentors,
    /// Work colleagues, clients, co-founders & strategic peers (Doc 02 §6.3-4).
    ProfessionalNetwork,
}

impl Ring {
    /// Every ring in its canonical order.
    pub const ALL: [Self; 5] = [
        Self::Household,
        Self::CloseKin,
        Self::ExtendedKin,
        Self::Mentors,
        Self::ProfessionalNetwork,
    ];

    /// Stable wire / database label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Household => "household",
            Self::CloseKin => "close_kin",
            Self::ExtendedKin => "extended_kin",
            Self::Mentors => "mentors",
            Self::ProfessionalNetwork => "professional_network",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|ring| ring.as_str() == raw.trim())
    }

    /// Whether the Floor Guard monitors this ring: first-degree / inner ties
    /// (`household` and `close_kin`) only. `professional_network` is excluded
    /// by Doc 02 §6.3-4; `extended_kin` and `mentors` are display-only.
    #[must_use]
    pub const fn is_floor_guarded(self) -> bool {
        matches!(self, Self::Household | Self::CloseKin)
    }
}

/// The rings monitored by the daily Floor Guard (Doc 02 §6.3). First-degree /
/// inner ties only; `professional_network` is explicitly excluded.
pub const FLOOR_GUARD_RINGS: [Ring; 2] = [Ring::Household, Ring::CloseKin];

/// Days before (or at) the due date that surface the amber "due soon" face.
pub const DUE_SOON_LEAD_DAYS: i64 = 1;

/// Event name emitted when a guarded tie crosses into breached status
/// (Doc 02 Module 6 emits list, task AC1).
pub const FLOOR_DIPPED_EVENT: &str = "relationship.floor_dipped";

/// One-tap interaction types (Doc 02 §6.3-1): In-Person Visit, Voice Call,
/// Digital Message, Tangible Support/Gift.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum InteractionType {
    /// In-person visit.
    Visit,
    /// Voice call.
    Call,
    /// Digital message.
    Message,
    /// Tangible support / gift.
    Gift,
}

impl InteractionType {
    /// Every interaction type in the Doc 02 §6.3-1 order.
    pub const ALL: [Self; 4] = [Self::Visit, Self::Call, Self::Message, Self::Gift];

    /// Stable wire / database label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Visit => "visit",
            Self::Call => "call",
            Self::Message => "message",
            Self::Gift => "gift",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|kind| kind.as_str() == raw.trim())
    }
}

/// Computed cadence / floor status of one relationship.
///
/// `relationships` has no `current_floor_status` column in the authoritative
/// schema (Doc 07 §2), so the status is derived from `cadence_days` versus
/// `last_contact_at` on every read and floor check.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum FloorStatus {
    /// Contacted recently — green.
    Ok,
    /// Due soon / due today — amber.
    DueSoon,
    /// Beyond cadence — rose; the Floor Guard emits on transition.
    Breached,
}

impl FloorStatus {
    /// Every status in severity order.
    pub const ALL: [Self; 3] = [Self::Ok, Self::DueSoon, Self::Breached];

    /// Stable wire label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Ok => "ok",
            Self::DueSoon => "due_soon",
            Self::Breached => "breached",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|status| status.as_str() == raw.trim())
    }
}

/// One contact's cadence evaluation: status plus signed day accounting.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CadenceEvaluation {
    /// Computed status.
    pub status: FloorStatus,
    /// Whole days since the last logged interaction (`None` when never
    /// contacted), floored at zero for future-dated touches.
    pub days_since_contact: Option<i64>,
    /// Days past the cadence (`0` when not overdue).
    pub days_overdue: i64,
}

/// Computes the cadence status of one relationship at `now`.
///
/// * `cadence_days == None`, or non-positive, means no enforced cadence → `Ok`.
/// * Never contacted (`last_contact_at == None`) with a cadence → `Breached`.
/// * `days_since > cadence` → `Breached`.
/// * `cadence - days_since` within `DUE_SOON_LEAD_DAYS` → `DueSoon` (a
///   one-day household cadence only turns amber on the contact day itself, so
///   a same-day touch stays green).
/// * Otherwise → `Ok`.
#[must_use]
pub fn evaluate_cadence(
    cadence_days: Option<i32>,
    last_contact_at: Option<DateTime<Utc>>,
    now: DateTime<Utc>,
) -> CadenceEvaluation {
    let Some(cadence) = cadence_days.filter(|days| *days > 0) else {
        return CadenceEvaluation {
            status: FloorStatus::Ok,
            days_since_contact: last_contact_at.map(|at| (now - at).num_days().max(0)),
            days_overdue: 0,
        };
    };
    let cadence = i64::from(cadence);
    let Some(last_contact) = last_contact_at else {
        return CadenceEvaluation {
            status: FloorStatus::Breached,
            days_since_contact: None,
            days_overdue: cadence,
        };
    };
    let days_since = (now - last_contact).num_days().max(0);
    let remaining = cadence - days_since;
    let status = if remaining < 0 {
        FloorStatus::Breached
    } else if remaining == 0 || (remaining == DUE_SOON_LEAD_DAYS && cadence >= 2) {
        FloorStatus::DueSoon
    } else {
        FloorStatus::Ok
    };
    let days_overdue = (-remaining).max(0);
    CadenceEvaluation {
        status,
        days_since_contact: Some(days_since),
        days_overdue,
    }
}

/// One public relationship view with decrypted care notes (Doc 07 §2).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Relationship {
    /// Primary key.
    pub id: Uuid,
    /// Display name.
    pub name: String,
    /// Concentric contact ring.
    pub ring: Ring,
    /// Enforced cadence in days (`None` = no enforced cadence).
    pub cadence_days: Option<i32>,
    /// Most recent log interaction instant.
    pub last_contact_at: Option<DateTime<Utc>>,
    /// Decrypted care notes (never the ciphertext).
    pub notes: Option<String>,
    /// Preferred communication style.
    pub communication_style: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
    /// Last update instant.
    pub updated_at: DateTime<Utc>,
}

/// One `relationship_interactions` row (`Doc 07 §2`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RelationshipInteraction {
    /// Primary key.
    pub id: Uuid,
    /// Owning relationship.
    pub relationship_id: Uuid,
    /// One-tap interaction type.
    pub interaction_type: InteractionType,
    /// When the interaction happened.
    pub occurred_at: DateTime<Utc>,
    /// Optional one-line context.
    pub summary: Option<String>,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

/// Computes whole days since `last_contact_at` at `now` (floored at 0).
#[must_use]
pub fn days_since(last_contact_at: DateTime<Utc>, now: DateTime<Utc>) -> i64 {
    (now - last_contact_at).num_days().max(0)
}

/// Returns the earliest of `a` and `b` (used to keep `last_contact_at`
/// monotonic when back-dated interactions are logged).
#[must_use]
pub fn latest_touch(current: Option<DateTime<Utc>>, occurred_at: DateTime<Utc>) -> DateTime<Utc> {
    match current {
        Some(existing) if existing > occurred_at => existing,
        _ => occurred_at,
    }
}

/// Adds `days` to an instant (pure helper for tests and callers).
#[must_use]
pub fn plus_days(at: DateTime<Utc>, days: i64) -> DateTime<Utc> {
    at + Duration::days(days)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use chrono::{Duration, TimeZone, Utc};

    use super::FloorStatus;
    use super::{
        days_since, evaluate_cadence, latest_touch, InteractionType, Ring, FLOOR_DIPPED_EVENT,
        FLOOR_GUARD_RINGS,
    };

    fn now() -> chrono::DateTime<Utc> {
        Utc.with_ymd_and_hms(2026, 12, 16, 12, 0, 0).unwrap()
    }

    #[test]
    fn ring_round_trips_sql_check_vocabulary() {
        let labels = [
            "household",
            "close_kin",
            "extended_kin",
            "mentors",
            "professional_network",
        ];
        assert_eq!(Ring::ALL.len(), labels.len());
        for (ring, label) in Ring::ALL.into_iter().zip(labels) {
            assert_eq!(ring.as_str(), label);
            assert_eq!(Ring::parse(label), Some(ring));
        }
        assert_eq!(Ring::parse("friends"), None);
    }

    #[test]
    fn floor_guard_only_applies_to_household_and_close_kin_rings() {
        assert_eq!(FLOOR_GUARD_RINGS, [Ring::Household, Ring::CloseKin]);
        assert!(Ring::Household.is_floor_guarded());
        assert!(Ring::CloseKin.is_floor_guarded());
        assert!(!Ring::ExtendedKin.is_floor_guarded());
        assert!(!Ring::Mentors.is_floor_guarded());
        assert!(!Ring::ProfessionalNetwork.is_floor_guarded());
    }

    #[test]
    fn interaction_type_round_trips_doc_vocabulary() {
        let labels = ["visit", "call", "message", "gift"];
        for (kind, label) in InteractionType::ALL.into_iter().zip(labels) {
            assert_eq!(kind.as_str(), label);
            assert_eq!(InteractionType::parse(label), Some(kind));
        }
        assert_eq!(InteractionType::parse("email"), None);
    }

    #[test]
    fn ac1_close_kin_seven_day_cadence_ten_days_since_contact_is_breached() {
        let evaluation = evaluate_cadence(Some(7), Some(now() - Duration::days(10)), now());
        assert_eq!(evaluation.status, FloorStatus::Breached);
        assert_eq!(evaluation.days_since_contact, Some(10));
        assert_eq!(evaluation.days_overdue, 3);
        assert_eq!(FLOOR_DIPPED_EVENT, "relationship.floor_dipped");
    }

    #[test]
    fn floor_status_is_ok_when_contacted_within_cadence() {
        let evaluation = evaluate_cadence(Some(7), Some(now() - Duration::days(3)), now());
        assert_eq!(evaluation.status, FloorStatus::Ok);
        assert_eq!(evaluation.days_overdue, 0);
    }

    #[test]
    fn floor_status_is_due_soon_one_day_before_and_on_due_date() {
        assert_eq!(
            evaluate_cadence(Some(7), Some(now() - Duration::days(6)), now()).status,
            FloorStatus::DueSoon
        );
        assert_eq!(
            evaluate_cadence(Some(7), Some(now() - Duration::days(7)), now()).status,
            FloorStatus::DueSoon
        );
        assert_eq!(
            evaluate_cadence(Some(7), Some(now() - Duration::days(8)), now()).status,
            FloorStatus::Breached
        );
    }

    #[test]
    fn daily_household_cadence_is_green_on_contact_day_and_amber_next_day() {
        assert_eq!(
            evaluate_cadence(Some(1), Some(now()), now()).status,
            FloorStatus::Ok
        );
        assert_eq!(
            evaluate_cadence(Some(1), Some(now() - Duration::days(1)), now()).status,
            FloorStatus::DueSoon
        );
        assert_eq!(
            evaluate_cadence(Some(1), Some(now() - Duration::days(2)), now()).status,
            FloorStatus::Breached
        );
    }

    #[test]
    fn null_cadence_is_always_ok_and_never_contacted_is_breached() {
        assert_eq!(
            evaluate_cadence(None, Some(now() - Duration::days(400)), now()).status,
            FloorStatus::Ok
        );
        assert_eq!(
            evaluate_cadence(Some(0), None, now()).status,
            FloorStatus::Ok
        );
        let never = evaluate_cadence(Some(7), None, now());
        assert_eq!(never.status, FloorStatus::Breached);
        assert_eq!(never.days_since_contact, None);
        assert_eq!(never.days_overdue, 7);
    }

    #[test]
    fn floor_status_round_trips_wire_labels() {
        for status in FloorStatus::ALL {
            assert_eq!(FloorStatus::parse(status.as_str()), Some(status));
        }
        assert_eq!(FloorStatus::parse("unknown"), None);
    }

    #[test]
    fn helper_math_is_monotonic_and_deterministic() {
        let base = now();
        assert_eq!(days_since(base - Duration::days(5), base), 5);
        assert_eq!(days_since(base + Duration::days(5), base), 0);
        assert_eq!(latest_touch(None, base), base);
        assert_eq!(latest_touch(Some(base), base - Duration::days(2)), base);
        assert_eq!(
            latest_touch(Some(base), base + Duration::days(2)),
            base + Duration::days(2)
        );
    }
}
