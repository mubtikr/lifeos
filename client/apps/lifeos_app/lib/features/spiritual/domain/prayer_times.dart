/// Pure-Dart astronomical prayer engine (TASK-102, Doc 02 §6.2).
///
/// This is the offline twin of `backend/crates/domain/src/prayer`: the same
/// canonical solar formulæ, so iPhone and macOS render prayer anchors with no
/// network at all. No Flutter imports — the engine is plain Dart and runs
/// anywhere (tests, isolates, widget layer).
///
/// Every input is explicit — date, coordinates and UTC offset — which keeps
/// the engine deterministic and lets the test suite pin both implementations
/// (Rust and Dart) to one shared benchmark table (AC1).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';

/// The kind of failure the prayer engine reports (typed for callers).
enum PrayerExceptionKind {
  /// The sun never reaches the method's twilight angle that day.
  polarDayNight,

  /// A geographic input is outside its valid range.
  invalidCoordinates,
}

/// Typed failures of the prayer engine.
class PrayerException implements Exception {
  /// Creates a failure with a human-readable [message].
  const PrayerException(this.kind, this.message);

  /// The sun never reaches the method's twilight angle that day.
  const PrayerException.polarDayNight()
    : this(
        PrayerExceptionKind.polarDayNight,
        'The sun does not reach the required twilight angle at this '
        'latitude today.',
      );

  /// A geographic input is outside its valid range.
  PrayerException.invalidCoordinates(String detail)
    : this(
        PrayerExceptionKind.invalidCoordinates,
        'Invalid coordinates: $detail',
      );

  /// What went wrong, switchable without matching on copy.
  final PrayerExceptionKind kind;

  /// Human-readable explanation.
  final String message;

  @override
  String toString() => 'PrayerException: $message';
}

/// A checked geographic position.
class Coordinates {
  /// Creates a position.
  ///
  /// Throws [PrayerException] when a value is outside its range.
  Coordinates({required this.latitude, required this.longitude}) {
    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw PrayerException.invalidCoordinates('latitude $latitude');
    }
    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw PrayerException.invalidCoordinates('longitude $longitude');
    }
  }

  /// Latitude in decimal degrees, positive north.
  final double latitude;

  /// Longitude in decimal degrees, positive east.
  final double longitude;
}

/// The five daily prayers plus sunrise, as minutes from local midnight.
@immutable
class PrayerTimes {
  /// Creates the value object.
  const PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  /// Computes the day's times for one standard, position and UTC offset.
  ///
  /// Throws [PrayerException.polarDayNight] when the sun never reaches a
  /// twilight angle on that date; the engine never fabricates a time.
  factory PrayerTimes.compute({
    required Coordinates coordinates,
    required DateTime date,
    required int utcOffsetSeconds,
    PrayerMethod method = PrayerMethod.egyptian,
    bool isRamadan = false,
  }) {
    final jd =
        _julianDate(date.year, date.month, date.day) -
        coordinates.longitude / (15 * 24);
    final offsetHours = utcOffsetSeconds / 3600;

    int toMinutes(double hours) {
      var local = (hours + offsetHours - coordinates.longitude / 15) % 24;
      if (local < 0) local += 24;
      final rounded = (local * 60).round();
      return math.min(rounded, _minutesPerDay - 1);
    }

    final fajrHours = _sunAngleTime(
      jd,
      coordinates.latitude,
      method.fajrAngle,
      5 / 24,
      counterClockwise: true,
    );
    final sunriseHours = _sunAngleTime(
      jd,
      coordinates.latitude,
      _riseSetAngle,
      6 / 24,
      counterClockwise: true,
    );
    final dhuhrHours = _midDay(jd, 12 / 24);
    final asrHours = _asrTime(jd, coordinates.latitude, 13 / 24);
    final maghribHours = _sunAngleTime(
      jd,
      coordinates.latitude,
      _riseSetAngle,
      18 / 24,
      counterClockwise: false,
    );
    if (fajrHours == null ||
        sunriseHours == null ||
        asrHours == null ||
        maghribHours == null) {
      throw const PrayerException.polarDayNight();
    }
    final maghrib = toMinutes(maghribHours);
    final int isha;
    final ishaAngle = method.ishaAngle;
    final ishaOffset = method.ishaMinutesAfterMaghrib;
    if (ishaAngle != null) {
      final ishaHours = _sunAngleTime(
        jd,
        coordinates.latitude,
        ishaAngle,
        18 / 24,
        counterClockwise: false,
      );
      if (ishaHours == null) throw const PrayerException.polarDayNight();
      isha = toMinutes(ishaHours);
    } else if (ishaOffset != null) {
      isha = math.min(maghrib + ishaOffset, _minutesPerDay - 1);
    } else {
      isha = toMinutes(maghribHours);
    }

    var times = PrayerTimes(
      fajr: toMinutes(fajrHours),
      sunrise: toMinutes(sunriseHours),
      dhuhr: toMinutes(dhuhrHours),
      asr: toMinutes(asrHours),
      maghrib: maghrib,
      isha: isha,
    );
    if (method == PrayerMethod.ummAlQura && isRamadan) {
      times = times.withIshaAfterMaghrib(
        PrayerMethod.ummAlQuraRamadanIshaMinutes,
      );
    }
    return times;
  }

  /// Fajr — dawn twilight, minutes from local midnight.
  final int fajr;

  /// Sunrise — end of the Fajr window.
  final int sunrise;

  /// Dhuhr — solar noon.
  final int dhuhr;

  /// Asr — afternoon shadow.
  final int asr;

  /// Maghrib — sunset.
  final int maghrib;

  /// Isha — night twilight or a fixed offset after Maghrib.
  final int isha;

  /// Returns a copy with Isha moved to [minutes] after Maghrib.
  PrayerTimes withIshaAfterMaghrib(int minutes) => PrayerTimes(
    fajr: fajr,
    sunrise: sunrise,
    dhuhr: dhuhr,
    asr: asr,
    maghrib: maghrib,
    isha: math.min(maghrib + minutes, _minutesPerDay - 1),
  );

  @override
  bool operator ==(Object other) =>
      other is PrayerTimes &&
      other.fajr == fajr &&
      other.sunrise == sunrise &&
      other.dhuhr == dhuhr &&
      other.asr == asr &&
      other.maghrib == maghrib &&
      other.isha == isha;

  @override
  int get hashCode => Object.hash(fajr, sunrise, dhuhr, asr, maghrib, isha);
}

/// Minutes in one civil day.
const int _minutesPerDay = 24 * 60;

/// Sunset/sunrise zenith: refraction plus the solar disc's apparent radius.
const double _riseSetAngle = 0.833;

/// Degrees per radian.
const double _degreesPerRadian = 180 / math.pi;

double _radians(double degrees) => degrees / _degreesPerRadian;

double _degrees(double radians) => radians * _degreesPerRadian;

double _fixAngle(double angle, double modulus) {
  var wrapped = angle % modulus;
  if (wrapped < 0) wrapped += modulus;
  return wrapped;
}

double _fixHour(double hours) => _fixAngle(hours, 24);

/// Julian day of a calendar date at 00:00 UT.
double _julianDate(int year, int month, int day) {
  var y = year;
  var m = month;
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final century = (y / 100).floorToDouble();
  final correction = 2 - century + (century / 4).floorToDouble();
  return (365.25 * (y + 4716)).floorToDouble() +
      (30.6001 * (m + 1)).floorToDouble() +
      day +
      correction -
      1524.5;
}

/// Solar declination (degrees) and equation of time (hours).
({double declination, double equationOfTime}) _sunPosition(double jd) {
  final d = jd - 2451545.0;
  final meanAnomaly = _fixAngle(357.529 + 0.98560028 * d, 360);
  final meanLongitude = _fixAngle(280.459 + 0.98564736 * d, 360);
  final eclipticLongitude = _fixAngle(
    meanLongitude +
        1.915 * math.sin(_radians(meanAnomaly)) +
        0.02 * math.sin(_radians(2 * meanAnomaly)),
    360,
  );
  final obliquity = 23.439 - 0.00000036 * d;
  final rightAscensionHours = _fixHour(
    _degrees(
          math.atan2(
            math.cos(_radians(obliquity)) *
                math.sin(_radians(eclipticLongitude)),
            math.cos(_radians(eclipticLongitude)),
          ),
        ) /
        15,
  );
  final declination = _degrees(
    math.asin(
      math.sin(_radians(obliquity)) * math.sin(_radians(eclipticLongitude)),
    ),
  );
  return (
    declination: declination,
    equationOfTime: meanLongitude / 15 - rightAscensionHours,
  );
}

/// Local solar noon in hours, refined at the day fraction [t].
double _midDay(double jd, double t) =>
    _fixHour(12 - _sunPosition(jd + t).equationOfTime);

/// When the sun sits [angle] degrees below the horizon, in hours.
double? _sunAngleTime(
  double jd,
  double latitude,
  double angle,
  double t, {
  required bool counterClockwise,
}) {
  final declination = _sunPosition(jd + t).declination;
  final numerator =
      -math.sin(_radians(angle)) -
      math.sin(_radians(declination)) * math.sin(_radians(latitude));
  final denominator =
      math.cos(_radians(declination)) * math.cos(_radians(latitude));
  final ratio = numerator / denominator;
  if (ratio < -1 || ratio > 1) return null;
  final deltaHours = _degrees(math.acos(ratio)) / 15;
  final noon = _midDay(jd, t);
  return counterClockwise ? noon - deltaHours : noon + deltaHours;
}

/// Asr time: when an object's shadow equals the factor times its height.
double? _asrTime(double jd, double latitude, double t) {
  final declination = _sunPosition(jd + t).declination;
  final shadowAngle = -_degrees(
    math.atan(
      1 /
          (PrayerMethod.asrShadowFactor +
              math.tan(_radians((latitude - declination).abs()))),
    ),
  );
  return _sunAngleTime(
    jd,
    latitude,
    shadowAngle,
    t,
    counterClockwise: false,
  );
}
