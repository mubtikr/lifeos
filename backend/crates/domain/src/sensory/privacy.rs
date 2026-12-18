//! Sanctuary Privacy Engine policy evaluation (Doc 03 §5 Stage 5).

use chrono::{DateTime, Datelike, Timelike, Utc};
use serde::{Deserialize, Serialize};

/// A local-time daily window expressed in minutes since midnight.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct ClockWindow {
    /// Inclusive start minute (`0..1440`).
    pub start_minute: u16,
    /// Exclusive end minute (`0..1440`); may wrap past midnight when smaller.
    pub end_minute: u16,
}

impl ClockWindow {
    /// Returns true when local `minute` falls inside this window.
    #[must_use]
    pub const fn contains(&self, minute: u16) -> bool {
        if self.start_minute == self.end_minute {
            return false;
        }
        if self.start_minute < self.end_minute {
            minute >= self.start_minute && minute < self.end_minute
        } else {
            minute >= self.start_minute || minute < self.end_minute
        }
    }

    /// Basic validation of the minute bounds.
    #[must_use]
    pub const fn is_valid(&self) -> bool {
        self.start_minute < 1440 && self.end_minute < 1440
    }
}

/// User-configurable sanctuary policy stored in `sensory_preferences.policy`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct SanctuaryPolicy {
    /// Local UTC offset in minutes (e.g. `120` for Cairo).
    pub utc_offset_minutes: i32,
    /// Five daily prayer mute windows in local time.
    pub prayer_windows: Vec<ClockWindow>,
    /// Optional sleep-hours mute window in local time.
    pub sleep_window: Option<ClockWindow>,
    /// Private room names that mute capture when reported by a device.
    pub private_rooms: Vec<String>,
}

impl Default for SanctuaryPolicy {
    fn default() -> Self {
        Self {
            utc_offset_minutes: 120,
            prayer_windows: Vec::new(),
            sleep_window: None,
            private_rooms: Vec::new(),
        }
    }
}

/// Why capture is currently blocked.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SanctuaryReason {
    /// Inside one of the five daily prayer windows.
    PrayerWindow,
    /// Inside configured sleep hours.
    SleepHours,
    /// Device reports a private room.
    PrivateRoom,
}

impl SanctuaryReason {
    /// Stable wire/UI label.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::PrayerWindow => "prayer_window",
            Self::SleepHours => "sleep_hours",
            Self::PrivateRoom => "private_room",
        }
    }

    /// Device status pill shown while the zone is active.
    #[must_use]
    pub const fn status(self) -> &'static str {
        match self {
            Self::PrivateRoom => "paused",
            Self::PrayerWindow | Self::SleepHours => "sanctuary_muted",
        }
    }
}

impl SanctuaryPolicy {
    /// Validates all clock windows before persisting a policy update.
    pub fn validate(&self) -> Result<(), crate::sensory::SensoryError> {
        for window in self.prayer_windows.iter().chain(self.sleep_window.iter()) {
            if !window.is_valid() {
                return Err(crate::sensory::SensoryError::Validation(
                    "clock window minutes must be within 0..1440".to_owned(),
                ));
            }
        }
        if self.utc_offset_minutes.abs() > 14 * 60 {
            return Err(crate::sensory::SensoryError::Validation(
                "utc_offset_minutes must be within -840..840".to_owned(),
            ));
        }
        Ok(())
    }

    /// Local minute-of-day for `now` under the configured offset.
    #[must_use]
    pub fn local_minute(&self, now: DateTime<Utc>) -> u16 {
        let shifted = now + chrono::Duration::minutes(i64::from(self.utc_offset_minutes));
        let hour = u16::try_from(shifted.hour()).unwrap_or(0);
        let minute = u16::try_from(shifted.minute()).unwrap_or(0);
        hour * 60 + minute
    }

    /// Evaluates the active sanctuary zone, if any.
    #[must_use]
    pub fn active_reason(&self, now: DateTime<Utc>, room: Option<&str>) -> Option<SanctuaryReason> {
        let zone = room.map(str::trim).filter(|value| !value.is_empty());
        if let Some(zone) = zone {
            let muted = self
                .private_rooms
                .iter()
                .any(|configured| configured.trim().eq_ignore_ascii_case(zone));
            if muted {
                return Some(SanctuaryReason::PrivateRoom);
            }
        }
        let minute = self.local_minute(now);
        if self
            .prayer_windows
            .iter()
            .any(|window| window.contains(minute))
        {
            return Some(SanctuaryReason::PrayerWindow);
        }
        if self
            .sleep_window
            .is_some_and(|window| window.contains(minute))
        {
            return Some(SanctuaryReason::SleepHours);
        }
        None
    }

    /// Local weekday (0 = Sunday, matching Arabic week labels).
    #[must_use]
    pub fn local_weekday(&self, now: DateTime<Utc>) -> u32 {
        let shifted = now + chrono::Duration::minutes(i64::from(self.utc_offset_minutes));
        shifted.weekday().num_days_from_sunday()
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used)]

    use super::*;
    use chrono::TimeZone as _;

    #[test]
    fn prayer_window_blocks_and_wraps_midnight() {
        let policy = SanctuaryPolicy {
            utc_offset_minutes: 120,
            prayer_windows: vec![ClockWindow {
                start_minute: 23 * 60 + 50,
                end_minute: 40,
            }],
            sleep_window: None,
            private_rooms: Vec::new(),
        };
        // 22:30 UTC = 00:30 Cairo local.
        let now = Utc.with_ymd_and_hms(2026, 12, 18, 22, 30, 0).unwrap();
        assert_eq!(
            policy.active_reason(now, None),
            Some(SanctuaryReason::PrayerWindow)
        );
        assert_eq!(SanctuaryReason::PrayerWindow.status(), "sanctuary_muted");
        let free = Utc.with_ymd_and_hms(2026, 12, 18, 10, 0, 0).unwrap();
        assert_eq!(policy.active_reason(free, None), None);
    }

    #[test]
    fn private_room_mutes_case_insensitively_before_windows() {
        let policy = SanctuaryPolicy {
            utc_offset_minutes: 0,
            prayer_windows: Vec::new(),
            sleep_window: None,
            private_rooms: vec!["Bedroom".to_owned()],
        };
        let now = Utc.with_ymd_and_hms(2026, 12, 18, 12, 0, 0).unwrap();
        assert_eq!(
            policy.active_reason(now, Some("bedroom")),
            Some(SanctuaryReason::PrivateRoom)
        );
        assert_eq!(SanctuaryReason::PrivateRoom.status(), "paused");
        assert_eq!(policy.active_reason(now, Some("office")), None);
    }

    #[test]
    fn sleep_window_blocks() {
        let policy = SanctuaryPolicy {
            utc_offset_minutes: 0,
            prayer_windows: Vec::new(),
            sleep_window: Some(ClockWindow {
                start_minute: 22 * 60 + 30,
                end_minute: 6 * 60 + 30,
            }),
            private_rooms: Vec::new(),
        };
        let night = Utc.with_ymd_and_hms(2026, 12, 18, 23, 0, 0).unwrap();
        assert_eq!(
            policy.active_reason(night, None),
            Some(SanctuaryReason::SleepHours)
        );
        assert_eq!(SanctuaryReason::SleepHours.status(), "sanctuary_muted");
    }

    #[test]
    fn invalid_policy_rejected() {
        let policy = SanctuaryPolicy {
            utc_offset_minutes: 900,
            ..SanctuaryPolicy::default()
        };
        assert!(policy.validate().is_err());
    }
}
