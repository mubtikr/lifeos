//! Sleep and wind-down hard-exclusion windows (TASK-501; Doc 02 §2.4-7).
//!
//! A sleep window is `[onset − wind-down, wake)` across midnight. Per civil
//! day that yields up to two blocked intervals: the tail of last night
//! `[00:00, wake)` and the head of tonight `[onset − wind-down, 24:00)`.

use super::intervals::{LocalMinuteInterval, MINUTES_PER_DAY};

/// Default sleep onset (23:00 local) when telemetry carries no onset.
pub const DEFAULT_SLEEP_ONSET_MINUTE: u16 = 23 * 60;
/// Default wake time (06:00 local) when telemetry carries no wake minute.
pub const DEFAULT_SLEEP_WAKE_MINUTE: u16 = 6 * 60;
/// Wind-down minutes protected before sleep onset.
pub const DEFAULT_WIND_DOWN_MINUTES: u16 = 30;

/// Local-time sleep window with its protective wind-down.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SleepWindow {
    /// Sleep onset minute of day (`0..1440`).
    pub onset_minute: u16,
    /// Wake minute of day (`0..1440`).
    pub wake_minute: u16,
    /// Wind-down minutes blocked before onset.
    pub wind_down_minutes: u16,
}

impl SleepWindow {
    /// The default 23:00–06:00 window with a 30-minute wind-down.
    #[must_use]
    pub const fn default_window() -> Self {
        Self {
            onset_minute: DEFAULT_SLEEP_ONSET_MINUTE,
            wake_minute: DEFAULT_SLEEP_WAKE_MINUTE,
            wind_down_minutes: DEFAULT_WIND_DOWN_MINUTES,
        }
    }

    /// Builds a window from telemetry onset/wake minutes when both are
    /// present, in range and distinct; `None` otherwise (caller falls back to
    /// [`SleepWindow::default_window`]).
    #[must_use]
    pub fn from_night_onset_wake(
        onset_minute: Option<i16>,
        wake_minute: Option<i16>,
    ) -> Option<Self> {
        let onset = onset_minute?;
        let wake = wake_minute?;
        if onset == wake {
            return None;
        }
        let onset = u16::try_from(onset)
            .ok()
            .filter(|minute| *minute < MINUTES_PER_DAY)?;
        let wake = u16::try_from(wake)
            .ok()
            .filter(|minute| *minute < MINUTES_PER_DAY)?;
        Some(Self {
            onset_minute: onset,
            wake_minute: wake,
            wind_down_minutes: DEFAULT_WIND_DOWN_MINUTES,
        })
    }
}

/// The blocked local intervals of one civil day for the sleep + wind-down
/// window. Returned intervals are sorted and never empty for a valid window.
#[must_use]
pub fn sleep_intervals(window: &SleepWindow) -> Vec<LocalMinuteInterval> {
    let wind_down_start = window.onset_minute.saturating_sub(window.wind_down_minutes);
    if window.onset_minute < window.wake_minute {
        // Daytime sleep inside one civil day: [onset − wind-down, wake).
        return vec![LocalMinuteInterval::new(
            wind_down_start,
            window.wake_minute,
        )];
    }
    if window.onset_minute == window.wake_minute {
        return Vec::new();
    }
    // Overnight window: tail of last night and head of tonight.
    let mut intervals = Vec::with_capacity(2);
    if window.wake_minute > 0 {
        intervals.push(LocalMinuteInterval::new(0, window.wake_minute));
    }
    intervals.push(LocalMinuteInterval::new(
        wind_down_start.min(MINUTES_PER_DAY),
        MINUTES_PER_DAY,
    ));
    intervals
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn default_window_wraps_midnight_into_two_intervals() {
        let intervals = sleep_intervals(&SleepWindow::default_window());
        assert_eq!(
            intervals,
            vec![
                LocalMinuteInterval::new(0, 6 * 60),
                LocalMinuteInterval::new(22 * 60 + 30, MINUTES_PER_DAY),
            ]
        );
    }

    #[test]
    fn daytime_window_is_one_interval() {
        let window = SleepWindow {
            onset_minute: 13 * 60,
            wake_minute: 15 * 60,
            wind_down_minutes: 30,
        };
        assert_eq!(
            sleep_intervals(&window),
            vec![LocalMinuteInterval::new(12 * 60 + 30, 15 * 60)]
        );
    }

    #[test]
    fn degenerate_windows_are_empty_or_rejected() {
        assert!(SleepWindow::from_night_onset_wake(None, Some(360)).is_none());
        assert!(SleepWindow::from_night_onset_wake(Some(1380), None).is_none());
        assert!(SleepWindow::from_night_onset_wake(Some(360), Some(360)).is_none());
        assert!(SleepWindow::from_night_onset_wake(Some(-1), Some(360)).is_none());
        assert!(SleepWindow::from_night_onset_wake(Some(1440), Some(360)).is_none());
        assert!(SleepWindow::from_night_onset_wake(Some(1000), Some(1000)).is_none());
        let empty = SleepWindow {
            onset_minute: 10 * 60,
            wake_minute: 10 * 60,
            wind_down_minutes: 30,
        };
        assert!(sleep_intervals(&empty).is_empty());
    }

    #[test]
    fn telemetry_window_roundtrips() {
        let window = SleepWindow::from_night_onset_wake(Some(1350), Some(390)).unwrap();
        assert_eq!(window.onset_minute, 1350);
        assert_eq!(window.wake_minute, 390);
        assert_eq!(window.wind_down_minutes, DEFAULT_WIND_DOWN_MINUTES);
    }

    #[test]
    fn zero_wake_or_zero_onset_edges_keep_only_the_relevant_interval() {
        let zero_wake = SleepWindow {
            onset_minute: 23 * 60,
            wake_minute: 0,
            wind_down_minutes: 30,
        };
        assert_eq!(
            sleep_intervals(&zero_wake),
            vec![LocalMinuteInterval::new(22 * 60 + 30, MINUTES_PER_DAY)]
        );
        let zero_onset = SleepWindow {
            onset_minute: 0,
            wake_minute: 6 * 60,
            wind_down_minutes: 30,
        };
        assert_eq!(
            sleep_intervals(&zero_onset),
            vec![LocalMinuteInterval::new(0, 6 * 60)]
        );
    }
}
