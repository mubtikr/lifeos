//! The five daily prayer times plus sunrise (Doc 02 §6.2).
//!
//! All outputs are whole minutes from local midnight — the unit the ±1 minute
//! acceptance tolerance is expressed in — computed from explicit inputs only.

use chrono::NaiveDate;

use super::coordinates::{Coordinates, UtcOffsetSeconds};
use super::error::PrayerError;
use super::method::{CalculationMethod, IshaRule};
use super::solar::{self, RISE_SET_ANGLE};

/// Minutes in one civil day.
const MINUTES_PER_DAY: u16 = 24 * 60;

/// The five daily prayers plus sunrise, as minutes from local midnight.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PrayerTimes {
    /// Fajr — dawn twilight.
    pub fajr: u16,
    /// Sunrise — end of the Fajr window.
    pub sunrise: u16,
    /// Dhuhr — solar noon.
    pub dhuhr: u16,
    /// Asr — afternoon shadow.
    pub asr: u16,
    /// Maghrib — sunset.
    pub maghrib: u16,
    /// Isha — night twilight (or a fixed offset after Maghrib).
    pub isha: u16,
}

impl PrayerTimes {
    /// Computes the day's times for one standard, position and UTC offset.
    ///
    /// # Errors
    ///
    /// Returns [`PrayerError::PolarDayNight`] when the sun never reaches one of
    /// the method's twilight angles on that date (high latitudes) — the engine
    /// never fabricates a time.
    pub fn compute(
        coordinates: Coordinates,
        date: NaiveDate,
        utc_offset: UtcOffsetSeconds,
        method: CalculationMethod,
    ) -> Result<Self, PrayerError> {
        let julian_day = solar::julian_date(date) - coordinates.longitude() / (15.0 * 24.0);
        // `local` is wrapped into [0, 24), so the rounded minute value is a
        // non-negative integer below 1440: the narrowing cast cannot fail.
        #[allow(clippy::cast_possible_truncation, clippy::cast_sign_loss)]
        let to_minutes = |hours: f64| -> u16 {
            let local = fix_hour(hours + utc_offset.as_hours() - coordinates.longitude() / 15.0);
            let rounded = (local * 60.0).round();
            // 24:00 rounds back to 00:00 rather than leaving the civil day.
            (rounded as u16).min(MINUTES_PER_DAY - 1)
        };

        let fajr_hours = solar::sun_angle_time(
            julian_day,
            coordinates.latitude(),
            method.fajr_angle(),
            5.0 / 24.0,
            true,
        )
        .ok_or(PrayerError::PolarDayNight)?;
        let sunrise_hours = solar::sun_angle_time(
            julian_day,
            coordinates.latitude(),
            RISE_SET_ANGLE,
            6.0 / 24.0,
            true,
        )
        .ok_or(PrayerError::PolarDayNight)?;
        let dhuhr_hours = solar::mid_day(julian_day, 12.0 / 24.0);
        let asr_hours = solar::asr_time(
            julian_day,
            coordinates.latitude(),
            method.asr_shadow_factor(),
            13.0 / 24.0,
        )
        .ok_or(PrayerError::PolarDayNight)?;
        let maghrib_hours = solar::sun_angle_time(
            julian_day,
            coordinates.latitude(),
            RISE_SET_ANGLE,
            18.0 / 24.0,
            false,
        )
        .ok_or(PrayerError::PolarDayNight)?;
        let maghrib = to_minutes(maghrib_hours);
        let isha = match method.isha_rule() {
            IshaRule::Angle(angle) => {
                let isha_hours = solar::sun_angle_time(
                    julian_day,
                    coordinates.latitude(),
                    angle,
                    18.0 / 24.0,
                    false,
                )
                .ok_or(PrayerError::PolarDayNight)?;
                to_minutes(isha_hours)
            }
            IshaRule::MinutesAfterMaghrib(minutes) => {
                maghrib.saturating_add(minutes).min(MINUTES_PER_DAY - 1)
            }
        };

        Ok(Self {
            fajr: to_minutes(fajr_hours),
            sunrise: to_minutes(sunrise_hours),
            dhuhr: to_minutes(dhuhr_hours),
            asr: to_minutes(asr_hours),
            maghrib,
            isha,
        })
    }

    /// Returns a copy with Isha moved to `minutes` after Maghrib.
    ///
    /// Used for Umm al-Qura's Ramadan convention (120 minutes after Maghrib).
    #[must_use]
    pub fn with_isha_after_maghrib(self, minutes: u16) -> Self {
        Self {
            isha: self
                .maghrib
                .saturating_add(minutes)
                .min(MINUTES_PER_DAY - 1),
            ..self
        }
    }
}

/// Wraps an hour value into `[0, 24)`.
fn fix_hour(hours: f64) -> f64 {
    let mut wrapped = hours % 24.0;
    if wrapped < 0.0 {
        wrapped += 24.0;
    }
    wrapped
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    /// AC1 benchmark table — Egyptian General Authority of Survey,
    /// 2026-12-12, Africa/Cairo (UTC+02:00), minutes from local midnight.
    ///
    /// Source: the published Egyptian General Authority (method 5) timetable
    /// for Cairo and Damietta on that date, cross-checked against the
    /// canonical solar algorithm. Values are the contract's ±1 minute anchor.
    struct Benchmark {
        name: &'static str,
        latitude: f64,
        longitude: f64,
        fajr: u16,
        sunrise: u16,
        dhuhr: u16,
        asr: u16,
        maghrib: u16,
        isha: u16,
    }

    const BENCHMARKS: [Benchmark; 2] = [
        Benchmark {
            name: "Cairo",
            latitude: 30.0444,
            longitude: 31.2357,
            fajr: 5 * 60 + 9,
            sunrise: 6 * 60 + 41,
            dhuhr: 11 * 60 + 49,
            asr: 14 * 60 + 38,
            maghrib: 16 * 60 + 56,
            isha: 18 * 60 + 19,
        },
        Benchmark {
            name: "Damietta",
            latitude: 31.4175,
            longitude: 31.8144,
            fajr: 5 * 60 + 8,
            sunrise: 6 * 60 + 42,
            dhuhr: 11 * 60 + 46,
            asr: 14 * 60 + 32,
            maghrib: 16 * 60 + 50,
            isha: 18 * 60 + 15,
        },
    ];

    fn assert_within_minute(name: &str, actual: u16, expected: u16) {
        let delta = actual.abs_diff(expected);
        assert!(
            delta <= 1,
            "{name}: expected {expected} ± 1 minute, got {actual} (delta {delta})"
        );
    }

    #[test]
    fn cairo_and_damietta_match_egyptian_authority_benchmarks() {
        let date = NaiveDate::from_ymd_opt(2026, 12, 12).unwrap();
        let offset = UtcOffsetSeconds::new(2 * 3600).unwrap();
        for benchmark in BENCHMARKS {
            let coordinates = Coordinates::new(benchmark.latitude, benchmark.longitude).unwrap();
            let times =
                PrayerTimes::compute(coordinates, date, offset, CalculationMethod::Egyptian)
                    .unwrap();
            assert_within_minute(benchmark.name, times.fajr, benchmark.fajr);
            assert_within_minute(benchmark.name, times.sunrise, benchmark.sunrise);
            assert_within_minute(benchmark.name, times.dhuhr, benchmark.dhuhr);
            assert_within_minute(benchmark.name, times.asr, benchmark.asr);
            assert_within_minute(benchmark.name, times.maghrib, benchmark.maghrib);
            assert_within_minute(benchmark.name, times.isha, benchmark.isha);
        }
    }

    #[test]
    fn prayer_order_is_monotonic() {
        let times = PrayerTimes::compute(
            Coordinates::new(30.0444, 31.2357).unwrap(),
            NaiveDate::from_ymd_opt(2026, 12, 12).unwrap(),
            UtcOffsetSeconds::new(7200).unwrap(),
            CalculationMethod::Egyptian,
        )
        .unwrap();
        assert!(times.fajr < times.sunrise);
        assert!(times.sunrise < times.dhuhr);
        assert!(times.dhuhr < times.asr);
        assert!(times.asr < times.maghrib);
        assert!(times.maghrib < times.isha);
    }

    #[test]
    fn umm_al_qura_fixes_isha_after_maghrib() {
        let times = PrayerTimes::compute(
            Coordinates::new(21.4225, 39.8262).unwrap(),
            NaiveDate::from_ymd_opt(2026, 12, 12).unwrap(),
            UtcOffsetSeconds::new(3 * 3600).unwrap(),
            CalculationMethod::UmmAlQura,
        )
        .unwrap();
        assert_eq!(times.isha, times.maghrib + 90);
    }

    #[test]
    fn with_isha_after_maghrib_moves_only_isha() {
        let base = PrayerTimes {
            fajr: 300,
            sunrise: 400,
            dhuhr: 700,
            asr: 880,
            maghrib: 1010,
            isha: 1090,
        };
        let shifted = base.with_isha_after_maghrib(120);
        assert_eq!(shifted.isha, 1130);
        assert_eq!(shifted.maghrib, base.maghrib);
        assert_eq!(shifted.fajr, base.fajr);
    }

    #[test]
    fn same_inputs_same_outputs() {
        let coordinates = Coordinates::new(30.0444, 31.2357).unwrap();
        let date = NaiveDate::from_ymd_opt(2026, 12, 12).unwrap();
        let offset = UtcOffsetSeconds::new(7200).unwrap();
        let first = PrayerTimes::compute(coordinates, date, offset, CalculationMethod::Egyptian);
        for _ in 0..100 {
            let again =
                PrayerTimes::compute(coordinates, date, offset, CalculationMethod::Egyptian);
            assert_eq!(first, again);
        }
    }

    #[test]
    fn polar_day_night_returns_error_not_panicking() {
        // Tromsø in midsummer: the sun never dips to the Fajr angle.
        let result = PrayerTimes::compute(
            Coordinates::new(69.6492, 18.9553).unwrap(),
            NaiveDate::from_ymd_opt(2026, 6, 21).unwrap(),
            UtcOffsetSeconds::new(2 * 3600).unwrap(),
            CalculationMethod::Egyptian,
        );
        assert_eq!(result, Err(PrayerError::PolarDayNight));
    }
}
