/// Offline prayer-times source (TASK-102, D9/D11/D13).
///
/// Computes the day's prayer anchors entirely on-device with the pure-Dart
/// engine: no network, no OS location call, no server round-trip. Until the
/// location connector task ships, the only input is the user's chosen city
/// (Doc 07 §6.1's documented fallback mode).
///
/// The sleep anchor defaults to Isha + 2 h — the Phase-1 pre-chronotype
/// default (Doc 01 §5-27 anchors Evening Shutdown "post-Isha or custom time");
/// the chronotype-aware refinement is a declared follow-up (D13).
library;

import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_schedule.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_times.dart';

/// One day's computed prayer context, before localization.
class PrayerHorizonSnapshot {
  /// Creates the snapshot.
  const PrayerHorizonSnapshot({
    required this.city,
    required this.prayerTimes,
    required this.schedule,
    required this.sleepAt,
    required this.date,
    this.utcOffsetSeconds = egyptUtcOffsetSeconds,
    this.method = PrayerMethod.egyptian,
  });

  /// The city the times were computed for.
  final LifeOsCity city;

  /// The five times plus sunrise, as minutes from local midnight.
  final PrayerTimes prayerTimes;

  /// Jumu'ah / Ramadan context of the day.
  final PrayerSchedule schedule;

  /// The sleep boundary (Isha + 2 h, D13).
  final DateTime sleepAt;

  /// The civil day the times belong to.
  final DateTime date;

  /// The civil UTC offset actually used for [date] (DST-aware).
  final int utcOffsetSeconds;

  /// The calculation standard used for the day.
  final PrayerMethod method;

  /// Anchors as clock times on [date] (Fajr → … → Isha), minutes-based.
  Map<String, DateTime> get clockTimes {
    DateTime at(int minutes) => DateTime(date.year, date.month, date.day).add(
      Duration(minutes: minutes),
    );
    return {
      'fajr': at(prayerTimes.fajr),
      'dhuhr': at(prayerTimes.dhuhr),
      'asr': at(prayerTimes.asr),
      'maghrib': at(prayerTimes.maghrib),
      'isha': at(prayerTimes.isha),
    };
  }
}

/// Default hours between Isha and the sleep anchor (D13).
const sleepAnchorHoursAfterIsha = 2;

/// Computes prayer anchors for a city and moment, fully offline.
class OfflinePrayerTimesSource {
  /// Creates the source.
  const OfflinePrayerTimesSource();

  /// Builds the day's [PrayerHorizonSnapshot] for [city] around [now].
  ///
  /// When [utcOffsetSeconds] is omitted the city's civil offset at [now] is
  /// used — including Egypt's daylight-saving schedule (UTC+03:00 in summer).
  /// The civil date is always the city's wall-clock date, never the device's.
  /// Fixtures (goldens, widget tests) pass the same value explicitly.
  ///
  /// Throws [PrayerException.polarDayNight] only in latitudes no Egyptian
  /// city reaches; callers map that to the error state (D6).
  PrayerHorizonSnapshot build({
    required LifeOsCity city,
    required DateTime now,
    int? utcOffsetSeconds,
    PrayerMethod method = PrayerMethod.egyptian,
  }) {
    final instant = now.toUtc();
    final offset = utcOffsetSeconds ?? city.utcOffsetAt(instant);
    final cityClock = instant.add(Duration(seconds: offset));
    final date = DateTime(cityClock.year, cityClock.month, cityClock.day);
    final schedule = PrayerSchedule.forDate(date);
    final times = PrayerTimes.compute(
      coordinates: Coordinates(
        latitude: city.latitude,
        longitude: city.longitude,
      ),
      date: date,
      utcOffsetSeconds: offset,
      method: method,
      isRamadan: schedule.isRamadan,
    );
    final sleepAt = DateTime(
      date.year,
      date.month,
      date.day,
    ).add(Duration(minutes: times.isha + sleepAnchorHoursAfterIsha * 60));
    return PrayerHorizonSnapshot(
      city: city,
      prayerTimes: times,
      schedule: schedule,
      sleepAt: sleepAt,
      date: date,
      utcOffsetSeconds: offset,
      method: method,
    );
  }
}
