//! Geographic inputs of the prayer engine (Doc 02 §6.2).
//!
//! Both value objects are checked at construction: latitude/longitude ranges
//! are enforced so the solar maths never receives a meaningless position, and
//! the UTC offset is bounded to the real-world ±26 h envelope.

/// A geographic position on Earth.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Coordinates {
    latitude: f64,
    longitude: f64,
}

impl Coordinates {
    /// Creates a checked position.
    ///
    /// # Errors
    ///
    /// Returns [`CoordinateError`] when the latitude is not in `[-90, 90]`,
    /// the longitude is not in `[-180, 180]`, or either value is not finite.
    pub fn new(latitude: f64, longitude: f64) -> Result<Self, CoordinateError> {
        if !latitude.is_finite() || !(-90.0..=90.0).contains(&latitude) {
            return Err(CoordinateError::Latitude(latitude));
        }
        if !longitude.is_finite() || !(-180.0..=180.0).contains(&longitude) {
            return Err(CoordinateError::Longitude(longitude));
        }
        Ok(Self {
            latitude,
            longitude,
        })
    }

    /// Latitude in decimal degrees, positive north.
    #[must_use]
    pub const fn latitude(self) -> f64 {
        self.latitude
    }

    /// Longitude in decimal degrees, positive east.
    #[must_use]
    pub const fn longitude(self) -> f64 {
        self.longitude
    }
}

/// Offset of local civil time from UTC, in whole seconds.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct UtcOffsetSeconds(i64);

/// The widest real UTC offset is UTC+14; the envelope allows ±26 h of slack.
const MAX_OFFSET_SECONDS: i64 = 26 * 60 * 60;

impl UtcOffsetSeconds {
    /// Creates a checked UTC offset.
    ///
    /// # Errors
    ///
    /// Returns [`CoordinateError::UtcOffset`] when `seconds` is outside
    /// `[-26 h, +26 h]`.
    pub const fn new(seconds: i64) -> Result<Self, CoordinateError> {
        if seconds < -MAX_OFFSET_SECONDS || seconds > MAX_OFFSET_SECONDS {
            return Err(CoordinateError::UtcOffset(seconds));
        }
        Ok(Self(seconds))
    }

    /// The offset expressed in fractional hours.
    #[must_use]
    #[allow(clippy::cast_precision_loss)] // |seconds| ≤ 93 600, exactly representable.
    pub fn as_hours(self) -> f64 {
        self.0 as f64 / 3600.0
    }
}

/// Typed failures of geographic inputs.
#[derive(Debug, Clone, PartialEq, thiserror::Error)]
pub enum CoordinateError {
    /// Latitude outside `[-90, 90]` or not finite.
    #[error("latitude must be a finite value in [-90, 90], got {0}")]
    Latitude(f64),
    /// Longitude outside `[-180, 180]` or not finite.
    #[error("longitude must be a finite value in [-180, 180], got {0}")]
    Longitude(f64),
    /// UTC offset outside the ±26 h envelope.
    #[error("UTC offset seconds outside the ±26 h envelope: {0}")]
    UtcOffset(i64),
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

    use super::*;

    #[test]
    fn accepts_egyptian_positions() {
        let cairo = Coordinates::new(30.0444, 31.2357).expect("Cairo is a valid position");
        assert!((cairo.latitude() - 30.0444).abs() < f64::EPSILON);
        assert!((cairo.longitude() - 31.2357).abs() < f64::EPSILON);
    }

    #[test]
    fn rejects_out_of_range_positions() {
        assert!(Coordinates::new(91.0, 31.0).is_err());
        assert!(Coordinates::new(-91.0, 31.0).is_err());
        assert!(Coordinates::new(30.0, 181.0).is_err());
        assert!(Coordinates::new(f64::NAN, 31.0).is_err());
        assert!(Coordinates::new(30.0, f64::INFINITY).is_err());
    }

    #[test]
    fn utc_offset_envelope() {
        assert_eq!(
            UtcOffsetSeconds::new(7200).map(UtcOffsetSeconds::as_hours),
            Ok(2.0)
        );
        assert!(UtcOffsetSeconds::new(100_000).is_err());
        assert!(UtcOffsetSeconds::new(-100_000).is_err());
    }
}
