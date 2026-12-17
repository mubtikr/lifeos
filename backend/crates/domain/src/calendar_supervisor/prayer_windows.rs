//! Prayer-window exclusions for the Slot Scorer (TASK-501; Doc 02 §2.4-7,
//! §6.2-2).
//!
//! Every prayer blocks `[time − buffer, time + 20m + buffer)`: the 20-minute
//! liturgical window (Doc 02 §6.2-2 lets an active focus session pause for up
//! to 20 minutes at prayer onset) plus a configurable 10–15 minute buffer
//! (Doc 02 §2.4-7).

use crate::prayer::PrayerTimes;

use super::intervals::{LocalMinuteInterval, MINUTES_PER_DAY};

/// Length of the liturgical prayer window starting at prayer onset.
pub const PRAYER_WINDOW_MINUTES: u16 = 20;
/// Lowest accepted pre/post-prayer buffer (Doc 02 §2.4-7: 10–15 min).
pub const MIN_PRAYER_BUFFER_MINUTES: u16 = 10;
/// Highest accepted pre/post-prayer buffer.
pub const MAX_PRAYER_BUFFER_MINUTES: u16 = 15;
/// Default buffer when no rule configures one.
pub const DEFAULT_PRAYER_BUFFER_MINUTES: u16 = 15;

/// Clamps a configured buffer into the documented 10–15 minute envelope.
#[must_use]
pub fn clamp_buffer(buffer_minutes: u16) -> u16 {
    buffer_minutes.clamp(MIN_PRAYER_BUFFER_MINUTES, MAX_PRAYER_BUFFER_MINUTES)
}

/// The five buffered prayer windows for one local day (`Fajr`, `Dhuhr`,
/// `Asr`, `Maghrib`, `Isha`). Windows are clamped to the civil day.
#[must_use]
pub fn prayer_windows(times: &PrayerTimes, buffer_minutes: u16) -> Vec<LocalMinuteInterval> {
    let buffer = clamp_buffer(buffer_minutes);
    [
        times.fajr,
        times.dhuhr,
        times.asr,
        times.maghrib,
        times.isha,
    ]
    .into_iter()
    .map(|prayer| {
        let start = prayer.saturating_sub(buffer);
        let end = prayer
            .saturating_add(PRAYER_WINDOW_MINUTES)
            .saturating_add(buffer)
            .min(MINUTES_PER_DAY);
        LocalMinuteInterval::new(start, end)
    })
    .collect()
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn times() -> PrayerTimes {
        PrayerTimes {
            fajr: 5 * 60 + 9,
            sunrise: 6 * 60 + 41,
            dhuhr: 11 * 60 + 49,
            asr: 14 * 60 + 38,
            maghrib: 16 * 60 + 56,
            isha: 18 * 60 + 19,
        }
    }

    #[test]
    fn five_windows_cover_prayer_plus_window_and_buffer() {
        let windows = prayer_windows(&times(), 15);
        assert_eq!(windows.len(), 5);
        // Fajr 05:09 → [04:54, 05:44) with the 20-min window + 15-min buffers.
        assert_eq!(windows[0], LocalMinuteInterval::new(294, 344));
        // Asr 14:38 → [14:23, 15:13).
        assert_eq!(windows[2], LocalMinuteInterval::new(863, 913));
        // Every window fully contains its prayer and the whole window.
        let t = times();
        for (prayer, window) in [t.fajr, t.dhuhr, t.asr, t.maghrib, t.isha]
            .into_iter()
            .zip(&windows)
        {
            assert!(window.start <= prayer);
            assert!(window.end >= prayer + PRAYER_WINDOW_MINUTES);
        }
    }

    #[test]
    fn buffer_is_clamped_into_the_documented_band() {
        assert_eq!(clamp_buffer(0), 10);
        assert_eq!(clamp_buffer(5), 10);
        assert_eq!(clamp_buffer(10), 10);
        assert_eq!(clamp_buffer(15), 15);
        assert_eq!(clamp_buffer(45), 15);
        let tight = prayer_windows(&times(), 1);
        let wide = prayer_windows(&times(), 99);
        assert_eq!(tight[0], LocalMinuteInterval::new(299, 339));
        assert_eq!(wide[0], LocalMinuteInterval::new(294, 344));
    }

    #[test]
    fn windows_clamp_at_the_civil_day_boundary() {
        let mut late = times();
        late.isha = 23 * 60 + 58;
        let windows = prayer_windows(&late, 15);
        assert_eq!(windows[4].end, MINUTES_PER_DAY);
        let mut early = times();
        early.fajr = 5;
        let windows = prayer_windows(&early, 15);
        assert_eq!(windows[0].start, 0);
    }
}
