//! Typed prayer-engine failures (Doc 06 §2.3: zero panics in production).

use super::coordinates::CoordinateError;

/// Failures the prayer engine can report.
#[derive(Debug, Clone, PartialEq, thiserror::Error)]
pub enum PrayerError {
    /// The sun never reaches one of the method's twilight angles that day.
    #[error("the sun does not reach the required twilight angle at this latitude today")]
    PolarDayNight,
    /// A geographic input was outside its valid range.
    #[error(transparent)]
    Coordinates(#[from] CoordinateError),
}
