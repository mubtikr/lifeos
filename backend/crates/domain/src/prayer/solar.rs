//! Solar-position maths for the astronomical prayer engine.
//!
//! Canonical, publicly documented low-precision solar equations (mean anomaly,
//! mean longitude, obliquity, right ascension, declination, equation of time)
//! — the same formulation every open prayer-time reference uses. Pure
//! functions only; `f64` trigonometry is deliberate here (Doc 06's float ban
//! is scoped to money, and the outputs are rounded to whole minutes).

use chrono::{Datelike, NaiveDate};

/// Degrees per radian, used for the degree-based formulæ below.
pub(crate) const DEGREES_PER_RADIAN: f64 = 180.0 / std::f64::consts::PI;

/// Sunset/sunrise zenith: refraction plus the solar disc's apparent radius.
pub(crate) const RISE_SET_ANGLE: f64 = 0.833;

/// The sun's declination and the equation of time at a Julian day.
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) struct SunPosition {
    /// Declination in degrees.
    pub(crate) declination: f64,
    /// Equation of time in hours (how far solar noon leads/lags mean noon).
    pub(crate) equation_of_time: f64,
}

fn radians(degrees: f64) -> f64 {
    degrees / DEGREES_PER_RADIAN
}

fn degrees(radians: f64) -> f64 {
    radians * DEGREES_PER_RADIAN
}

/// Wraps `angle` into `[0, modulus)`.
fn fix_angle(angle: f64, modulus: f64) -> f64 {
    let mut wrapped = angle % modulus;
    if wrapped < 0.0 {
        wrapped += modulus;
    }
    wrapped
}

/// Wraps an hour value into `[0, 24)`.
fn fix_hour(hours: f64) -> f64 {
    fix_angle(hours, 24.0)
}

/// Julian day of `date` at 00:00 UT.
pub(crate) fn julian_date(date: NaiveDate) -> f64 {
    let mut year = date.year();
    // Gregorian months are 1..=12, so the narrowing never fails.
    let mut month = i32::try_from(date.month()).unwrap_or(1);
    let day = f64::from(date.day());
    if month <= 2 {
        year -= 1;
        month += 12;
    }
    let century = (f64::from(year) / 100.0).floor();
    let correction = 2.0 - century + (century / 4.0).floor();
    (365.25 * (f64::from(year) + 4716.0)).floor()
        + (30.6001 * (f64::from(month) + 1.0)).floor()
        + day
        + correction
        - 1524.5
}

/// Solar declination and equation of time at `julian_day`.
pub(crate) fn sun_position(julian_day: f64) -> SunPosition {
    let d = julian_day - 2_451_545.0;
    let mean_anomaly = fix_angle(357.529 + 0.985_600_28 * d, 360.0);
    let mean_longitude = fix_angle(280.459 + 0.985_647_36 * d, 360.0);
    let ecliptic_longitude = fix_angle(
        mean_longitude
            + 1.915 * radians(mean_anomaly).sin()
            + 0.020 * radians(2.0 * mean_anomaly).sin(),
        360.0,
    );
    let obliquity = 23.439 - 0.000_000_36 * d;
    let right_ascension_hours = fix_hour(
        degrees(
            (radians(obliquity).cos() * radians(ecliptic_longitude).sin())
                .atan2(radians(ecliptic_longitude).cos()),
        ) / 15.0,
    );
    let declination =
        degrees((radians(obliquity).sin() * radians(ecliptic_longitude).sin()).asin());
    SunPosition {
        declination,
        equation_of_time: mean_longitude / 15.0 - right_ascension_hours,
    }
}

/// Local solar noon in hours, refined at the day fraction `t`.
pub(crate) fn mid_day(julian_day: f64, t: f64) -> f64 {
    fix_hour(12.0 - sun_position(julian_day + t).equation_of_time)
}

/// When the sun sits `angle` degrees below the horizon, in hours.
///
/// `counter_clockwise` selects the morning (before noon) solution. Returns
/// `None` when the sun never reaches that angle that day (polar day/night).
pub(crate) fn sun_angle_time(
    julian_day: f64,
    latitude: f64,
    angle: f64,
    t: f64,
    counter_clockwise: bool,
) -> Option<f64> {
    let declination = sun_position(julian_day + t).declination;
    let numerator = -radians(angle).sin() - radians(declination).sin() * radians(latitude).sin();
    let denominator = radians(declination).cos() * radians(latitude).cos();
    let ratio = numerator / denominator;
    if !(-1.0..=1.0).contains(&ratio) {
        return None;
    }
    let delta_hours = degrees(ratio.acos()) / 15.0;
    let noon = mid_day(julian_day, t);
    Some(if counter_clockwise {
        noon - delta_hours
    } else {
        noon + delta_hours
    })
}

/// Asr time: when an object's shadow equals `shadow_factor` × its height.
pub(crate) fn asr_time(julian_day: f64, latitude: f64, shadow_factor: f64, t: f64) -> Option<f64> {
    let declination = sun_position(julian_day + t).declination;
    let shadow_angle =
        -degrees((1.0 / (shadow_factor + radians((latitude - declination).abs()).tan())).atan());
    sun_angle_time(julian_day, latitude, shadow_angle, t, false)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    fn date(year: i32, month: u32, day: u32) -> NaiveDate {
        NaiveDate::from_ymd_opt(year, month, day).expect("test literals are valid dates")
    }

    #[test]
    fn julian_date_matches_reference_epoch() {
        // 2000-01-01 12:00 UT is JD 2451545.0, so midnight is half a day less.
        assert!((julian_date(date(2000, 1, 1)) - 2_451_544.5).abs() < 1e-9);
    }

    #[test]
    fn solar_declination_is_negative_in_december() {
        let position = sun_position(julian_date(date(2026, 12, 12)));
        assert!(
            position.declination < -20.0,
            "December declination should be about -23°, got {}",
            position.declination
        );
    }
}
