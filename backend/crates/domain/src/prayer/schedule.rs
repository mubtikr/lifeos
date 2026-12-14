//! Liturgical schedule awareness (Doc 02 §6.2): Friday Jumu'ah and Ramadan.
//!
//! Jumu'ah is the Friday congregational midday prayer. Ramadan detection uses
//! the tabular civil Islamic calendar — a deterministic arithmetic conversion
//! (`chrono` ships no Hijri calendar). The tabular calendar can differ from
//! local moon sighting by one day; sighting correction is a declared
//! follow-up, and the flag feeds only parameter selection.
//!
//! During Ramadan the Umm al-Qura standard moves Isha to 120 minutes after
//! Maghrib, so the schedule-aware entry point applies that convention.

use chrono::{Datelike, NaiveDate, Weekday};

use super::coordinates::{Coordinates, UtcOffsetSeconds};
use super::error::PrayerError;
use super::method::{CalculationMethod, UMM_AL_QURA_RAMADAN_ISHA_MINUTES};
use super::times::PrayerTimes;

/// A date in the tabular civil Islamic calendar.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct HijriDate {
    /// Day of month, 1–30.
    pub day: u8,
    /// Month, 1–12 (9 = Ramadan).
    pub month: u8,
    /// Year, AH.
    pub year: i32,
}

/// The liturgical context of one Gregorian day.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PrayerSchedule {
    /// True when the date is a Friday (Jumu'ah).
    pub is_jumuah: bool,
    /// True when the tabular Hijri month is Ramadan (month 9).
    pub is_ramadan: bool,
    /// The tabular Hijri date.
    pub hijri: HijriDate,
}

/// Ramadan is the ninth month of the Islamic calendar.
const RAMADAN_MONTH: u8 = 9;

impl PrayerSchedule {
    /// Builds the schedule context for `date`.
    #[must_use]
    pub fn for_date(date: NaiveDate) -> Self {
        let hijri = tabular_hijri(date);
        Self {
            is_jumuah: date.weekday() == Weekday::Fri,
            is_ramadan: hijri.month == RAMADAN_MONTH,
            hijri,
        }
    }

    /// Computes the day's prayer times with Ramadan conventions applied.
    ///
    /// # Errors
    ///
    /// Propagates [`PrayerError::PolarDayNight`] from the solar engine.
    pub fn times(
        self,
        coordinates: Coordinates,
        date: NaiveDate,
        utc_offset: UtcOffsetSeconds,
        method: CalculationMethod,
    ) -> Result<PrayerTimes, PrayerError> {
        let base = PrayerTimes::compute(coordinates, date, utc_offset, method)?;
        if method == CalculationMethod::UmmAlQura && self.is_ramadan {
            Ok(base.with_isha_after_maghrib(UMM_AL_QURA_RAMADAN_ISHA_MINUTES))
        } else {
            Ok(base)
        }
    }
}

/// Converts a Gregorian date to the tabular civil Islamic calendar.
///
/// Standard arithmetic conversion (the widely used "Kuwaiti" algorithm):
/// deterministic, no tables, no sighting data.
#[allow(clippy::cast_possible_truncation)] // Julian days fit i64 exactly.
fn tabular_hijri(date: NaiveDate) -> HijriDate {
    // Integer Julian day number (the algorithm counts whole days from noon).
    let julian_day_number = (super::solar::julian_date(date) + 0.5).floor() as i64;
    let mut l = julian_day_number - 1_948_440 + 10_632;
    let cycles = (l - 1).div_euclid(10_631);
    l = l - 10_631 * cycles + 354;
    let j = ((10_985 - l).div_euclid(5_316)) * ((50 * l).div_euclid(17_719))
        + (l.div_euclid(5_670)) * ((43 * l).div_euclid(15_238));
    l = l
        - ((30 - j).div_euclid(15)) * ((17_719 * j).div_euclid(50))
        - (j.div_euclid(16)) * ((15_238 * j).div_euclid(43))
        + 29;
    let month = (24 * l).div_euclid(709);
    let day = l - (709 * month).div_euclid(24);
    let year = 30 * cycles + j - 30;
    HijriDate {
        day: u8::try_from(day).unwrap_or(1),
        month: u8::try_from(month).unwrap_or(1),
        year: i32::try_from(year).unwrap_or(0),
    }
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).expect("test literals are valid dates")
    }

    #[test]
    fn friday_marks_jumuah_and_saturday_does_not() {
        let friday = PrayerSchedule::for_date(date(2026, 12, 18));
        assert!(friday.is_jumuah, "2026-12-18 is a Friday");
        let saturday = PrayerSchedule::for_date(date(2026, 12, 19));
        assert!(!saturday.is_jumuah, "2026-12-19 is a Saturday");
    }

    #[test]
    fn tabular_hijri_flags_ramadan() {
        // Mid-Ramadan 1448 in the tabular calendar; 3 Rajab 1448 otherwise.
        let ramadan = PrayerSchedule::for_date(date(2026, 3, 1));
        assert_eq!(ramadan.hijri.month, 9);
        assert!(ramadan.is_ramadan);
        let rajab = PrayerSchedule::for_date(date(2026, 12, 12));
        assert_eq!(rajab.hijri.month, 7);
        assert!(!rajab.is_ramadan);
    }

    #[test]
    fn hijri_year_is_plausible() {
        let schedule = PrayerSchedule::for_date(date(2026, 12, 12));
        assert!(
            (1447..=1449).contains(&schedule.hijri.year),
            "expected 1448 AH ± 1, got {}",
            schedule.hijri.year
        );
        assert!((1..=30).contains(&schedule.hijri.day));
        assert!((1..=12).contains(&schedule.hijri.month));
    }

    #[test]
    fn umm_al_qura_shifts_isha_only_in_ramadan() {
        let coordinates = Coordinates::new(21.4225, 39.8262).unwrap();
        let offset = UtcOffsetSeconds::new(3 * 3600).unwrap();

        let ramadan = PrayerSchedule::for_date(date(2026, 3, 1));
        assert!(ramadan.is_ramadan);
        let during = ramadan
            .times(
                coordinates,
                date(2026, 3, 1),
                offset,
                CalculationMethod::UmmAlQura,
            )
            .unwrap();
        assert_eq!(during.isha, during.maghrib + 120);

        let ordinary = PrayerSchedule::for_date(date(2026, 12, 12));
        let outside = ordinary
            .times(
                coordinates,
                date(2026, 12, 12),
                offset,
                CalculationMethod::UmmAlQura,
            )
            .unwrap();
        assert_eq!(outside.isha, outside.maghrib + 90);
    }

    #[test]
    fn other_methods_ignore_the_ramadan_isha_convention() {
        let coordinates = Coordinates::new(30.0444, 31.2357).unwrap();
        let offset = UtcOffsetSeconds::new(2 * 3600).unwrap();
        let ramadan = PrayerSchedule::for_date(date(2026, 3, 1));
        let during = ramadan
            .times(
                coordinates,
                date(2026, 3, 1),
                offset,
                CalculationMethod::Egyptian,
            )
            .unwrap();
        let direct = PrayerTimes::compute(
            coordinates,
            date(2026, 3, 1),
            offset,
            CalculationMethod::Egyptian,
        )
        .unwrap();
        assert_eq!(during, direct);
    }
}
