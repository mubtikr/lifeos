/// Liturgical schedule awareness for the prayer engine (Doc 02 §6.2):
/// Friday Jumu'ah and Ramadan, and the tabular civil Hijri date.
///
/// The conversion is deterministic arithmetic (the widely used "Kuwaiti"
/// algorithm) and mirrors `backend/crates/domain/src/prayer/schedule.rs`
/// exactly. The tabular calendar can differ from local moon sighting by one
/// day; sighting correction is a declared follow-up.
library;

import 'package:flutter/foundation.dart';

/// A date in the tabular civil Islamic calendar.
@immutable
class HijriDate {
  /// Creates the value object.
  const HijriDate({
    required this.day,
    required this.month,
    required this.year,
  });

  /// Day of month, 1–30.
  final int day;

  /// Month, 1–12 (9 = Ramadan).
  final int month;

  /// Year, AH.
  final int year;

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.day == day &&
      other.month == month &&
      other.year == year;

  @override
  int get hashCode => Object.hash(day, month, year);
}

/// The liturgical context of one Gregorian day.
class PrayerSchedule {
  const PrayerSchedule._({
    required this.isJumuah,
    required this.isRamadan,
    required this.hijri,
  });

  /// Builds the schedule context for [date].
  factory PrayerSchedule.forDate(DateTime date) {
    final hijri = _tabularHijri(date.year, date.month, date.day);
    return PrayerSchedule._(
      isJumuah: date.weekday == DateTime.friday,
      isRamadan: hijri.month == _ramadanMonth,
      hijri: hijri,
    );
  }

  /// True when the date is a Friday (Jumu'ah).
  final bool isJumuah;

  /// True when the tabular Hijri month is Ramadan (month 9).
  final bool isRamadan;

  /// The tabular Hijri date.
  final HijriDate hijri;
}

/// Ramadan is the ninth month of the Islamic calendar.
const _ramadanMonth = 9;

/// Converts a Gregorian date to the tabular civil Islamic calendar.
///
/// Standard arithmetic conversion: deterministic, no tables, no sighting data.
HijriDate _tabularHijri(int year, int month, int day) {
  // Integer Julian day number, mirroring the Rust implementation.
  final julianDayNumber = (_julianDate(year, month, day) + 0.5).floor();
  var l = julianDayNumber - 1948440 + 10632;
  final cycles = (l - 1) ~/ 10631;
  l = l - 10631 * cycles + 354;
  final j =
      ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l =
      l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final hijriMonth = (24 * l) ~/ 709;
  final hijriDay = l - (709 * hijriMonth) ~/ 24;
  final hijriYear = 30 * cycles + j - 30;
  return HijriDate(
    day: hijriDay.clamp(1, 30),
    month: hijriMonth.clamp(1, 12),
    year: hijriYear,
  );
}

/// Julian day of a calendar date at 00:00 UT (shared with the engine maths).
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
