//! Astronomical prayer-time domain (Doc 02 §6.2, TASK-102).
//!
//! Pure, deterministic solar-position maths: zero database, HTTP or framework
//! imports (Doc 06 §2.2). The engine takes every input explicitly — date,
//! coordinates and UTC offset — so identical inputs always yield identical
//! minutes, which is what makes the Rust ↔ Dart cross-check (AC1) meaningful.
//!
//! The same canonical algorithm is mirrored in pure Dart
//! (`client/apps/lifeos_app/lib/features/spiritual/domain/prayer_times.dart`)
//! for 100% offline iPhone/macOS rendering; both implementations are pinned to
//! one shared benchmark table in their tests.

pub mod coordinates;
pub mod error;
pub mod method;
pub mod schedule;
pub mod solar;
pub mod times;

pub use coordinates::{CoordinateError, Coordinates, UtcOffsetSeconds};
pub use error::PrayerError;
pub use method::{CalculationMethod, IshaRule, MethodError};
pub use schedule::{HijriDate, PrayerSchedule};
pub use times::PrayerTimes;
