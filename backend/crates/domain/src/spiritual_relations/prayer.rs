//! Prayer logging vocabulary (Doc 02 §6.2-4, TASK-401).
//!
//! Pure Rust: zero IO, zero framework imports (Doc 06 §2.2). The enums mirror
//! the `prayer_logs` CHECK vocabularies verbatim so stored rows always
//! round-trip.

use chrono::{DateTime, NaiveDate, Utc};
use uuid::Uuid;

/// The five daily prayers (matches `prayer_logs.prayer_name` CHECK).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum PrayerName {
    /// Dawn prayer.
    Fajr,
    /// Midday prayer.
    Dhuhr,
    /// Afternoon prayer.
    Asr,
    /// Sunset prayer.
    Maghrib,
    /// Night prayer.
    Isha,
}

impl PrayerName {
    /// Every prayer in canonical order.
    pub const ALL: [Self; 5] = [
        Self::Fajr,
        Self::Dhuhr,
        Self::Asr,
        Self::Maghrib,
        Self::Isha,
    ];

    /// Stable wire / database label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Fajr => "fajr",
            Self::Dhuhr => "dhuhr",
            Self::Asr => "asr",
            Self::Maghrib => "maghrib",
            Self::Isha => "isha",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|name| name.as_str() == raw.trim())
    }
}

/// Four discrete execution states (Doc 02 §6.2-4; matches the
/// `prayer_logs.status` CHECK vocabulary).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum PrayerLogStatus {
    /// On-time in congregation.
    Congregation,
    /// On-time individually.
    Ontime,
    /// Late within the prayer window.
    Late,
    /// Missed.
    Missed,
}

impl PrayerLogStatus {
    /// Every state in the Doc 02 §6.2-4 order.
    pub const ALL: [Self; 4] = [Self::Congregation, Self::Ontime, Self::Late, Self::Missed];

    /// Stable wire / database label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Congregation => "congregation",
            Self::Ontime => "ontime",
            Self::Late => "late",
            Self::Missed => "missed",
        }
    }

    /// Parses a stored or wire label; `None` for unknown values.
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        Self::ALL
            .into_iter()
            .find(|status| status.as_str() == raw.trim())
    }

    /// Whether this log counts as a missed prayer.
    #[must_use]
    pub const fn is_missed(self) -> bool {
        matches!(self, Self::Missed)
    }

    /// Whether this log counts as a performed prayer (any non-missed state).
    #[must_use]
    pub const fn is_performed(self) -> bool {
        !self.is_missed()
    }
}

/// One `prayer_logs` row (`Doc 07 §2`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrayerLog {
    /// Primary key.
    pub id: Uuid,
    /// Calendar day of the prayer.
    pub date: NaiveDate,
    /// Which of the five prayers.
    pub prayer_name: PrayerName,
    /// Execution state.
    pub status: PrayerLogStatus,
    /// Creation instant.
    pub created_at: DateTime<Utc>,
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::{PrayerLogStatus, PrayerName};

    #[test]
    fn prayer_name_round_trips_sql_check_vocabulary() {
        let labels = ["fajr", "dhuhr", "asr", "maghrib", "isha"];
        assert_eq!(PrayerName::ALL.len(), labels.len());
        for (name, label) in PrayerName::ALL.into_iter().zip(labels) {
            assert_eq!(name.as_str(), label);
            assert_eq!(PrayerName::parse(label), Some(name));
            assert_eq!(PrayerName::parse(&format!(" {label} ")), Some(name));
        }
        assert_eq!(PrayerName::parse("sleep"), None);
    }

    #[test]
    fn prayer_log_status_round_trips_sql_check_vocabulary() {
        let labels = ["congregation", "ontime", "late", "missed"];
        assert_eq!(PrayerLogStatus::ALL.len(), labels.len());
        for (status, label) in PrayerLogStatus::ALL.into_iter().zip(labels) {
            assert_eq!(status.as_str(), label);
            assert_eq!(PrayerLogStatus::parse(label), Some(status));
        }
        assert_eq!(PrayerLogStatus::parse("skipped"), None);
        assert!(PrayerLogStatus::Missed.is_missed());
        assert!(!PrayerLogStatus::Late.is_missed());
        assert!(PrayerLogStatus::Late.is_performed());
        assert!(!PrayerLogStatus::Missed.is_performed());
    }
}
