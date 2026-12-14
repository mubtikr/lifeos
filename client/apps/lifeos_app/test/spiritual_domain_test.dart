import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_schedule.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_times.dart';

/// AC1 benchmark table (mirrors the Rust domain tests exactly): Egyptian
/// General Authority of Survey, 2026-12-12, UTC+02:00, minutes from midnight.
typedef _Benchmark = ({
  String name,
  double latitude,
  double longitude,
  int fajr,
  int sunrise,
  int dhuhr,
  int asr,
  int maghrib,
  int isha,
});

const List<_Benchmark> _benchmarks = [
  (
    name: 'Cairo',
    latitude: 30.0444,
    longitude: 31.2357,
    fajr: 5 * 60 + 9,
    sunrise: 6 * 60 + 41,
    dhuhr: 11 * 60 + 49,
    asr: 14 * 60 + 38,
    maghrib: 16 * 60 + 56,
    isha: 18 * 60 + 19,
  ),
  (
    name: 'Damietta',
    latitude: 31.4175,
    longitude: 31.8144,
    fajr: 5 * 60 + 8,
    sunrise: 6 * 60 + 42,
    dhuhr: 11 * 60 + 46,
    asr: 14 * 60 + 32,
    maghrib: 16 * 60 + 50,
    isha: 18 * 60 + 15,
  ),
];

void _expectWithinMinute(String city, String field, int actual, int expected) {
  final delta = (actual - expected).abs();
  expect(
    delta,
    lessThanOrEqualTo(1),
    reason: '$city $field: expected $expected ± 1 min, got $actual',
  );
}

void main() {
  final date = DateTime(2026, 12, 12);

  test('Dart engine matches the Egyptian Authority benchmark table (AC1)', () {
    for (final benchmark in _benchmarks) {
      final times = PrayerTimes.compute(
        coordinates: Coordinates(
          latitude: benchmark.latitude,
          longitude: benchmark.longitude,
        ),
        date: date,
        utcOffsetSeconds: 2 * 3600,
      );
      _expectWithinMinute(benchmark.name, 'fajr', times.fajr, benchmark.fajr);
      _expectWithinMinute(
        benchmark.name,
        'sunrise',
        times.sunrise,
        benchmark.sunrise,
      );
      _expectWithinMinute(
        benchmark.name,
        'dhuhr',
        times.dhuhr,
        benchmark.dhuhr,
      );
      _expectWithinMinute(benchmark.name, 'asr', times.asr, benchmark.asr);
      _expectWithinMinute(
        benchmark.name,
        'maghrib',
        times.maghrib,
        benchmark.maghrib,
      );
      _expectWithinMinute(benchmark.name, 'isha', times.isha, benchmark.isha);
    }
  });

  test('method parameter table matches the Rust implementation', () {
    expect(PrayerMethod.egyptian.fajrAngle, 19.5);
    expect(PrayerMethod.egyptian.ishaAngle, 17.5);
    expect(PrayerMethod.isna.fajrAngle, 15);
    expect(PrayerMethod.isna.ishaAngle, 15);
    expect(PrayerMethod.mwl.fajrAngle, 18);
    expect(PrayerMethod.mwl.ishaAngle, 17);
    expect(PrayerMethod.ummAlQura.fajrAngle, 18.5);
    expect(PrayerMethod.ummAlQura.ishaMinutesAfterMaghrib, 90);
    for (final method in PrayerMethod.values) {
      expect(method.slug, isNotEmpty);
    }
  });

  test('Umm al-Qura fixes Isha after Maghrib and Ramadan adds 30 min', () {
    final coordinates = Coordinates(latitude: 21.4225, longitude: 39.8262);
    final standard = PrayerTimes.compute(
      coordinates: coordinates,
      date: date,
      utcOffsetSeconds: 3 * 3600,
      method: PrayerMethod.ummAlQura,
    );
    expect(standard.isha, standard.maghrib + 90);

    final ramadan = PrayerTimes.compute(
      coordinates: coordinates,
      date: DateTime(2026, 3),
      utcOffsetSeconds: 3 * 3600,
      method: PrayerMethod.ummAlQura,
      isRamadan: true,
    );
    expect(ramadan.isha, ramadan.maghrib + 120);
  });

  test("Jumu'ah and Ramadan schedule flags", () {
    final friday = PrayerSchedule.forDate(DateTime(2026, 12, 18));
    expect(friday.isJumuah, isTrue);
    final saturday = PrayerSchedule.forDate(DateTime(2026, 12, 19));
    expect(saturday.isJumuah, isFalse);

    final ramadan = PrayerSchedule.forDate(DateTime(2026, 3));
    expect(ramadan.hijri.month, 9);
    expect(ramadan.isRamadan, isTrue);
    final rajab = PrayerSchedule.forDate(date);
    expect(rajab.hijri.month, 7);
    expect(rajab.isRamadan, isFalse);
    expect(rajab.hijri.year, inInclusiveRange(1447, 1449));
  });

  test('polar day/night raises a typed exception, never a fake time', () {
    expect(
      () => PrayerTimes.compute(
        coordinates: Coordinates(latitude: 69.6492, longitude: 18.9553),
        date: DateTime(2026, 6, 21),
        utcOffsetSeconds: 2 * 3600,
      ),
      throwsA(isA<PrayerException>()),
    );
  });

  test('coordinates are validated', () {
    expect(
      () => Coordinates(latitude: 91, longitude: 31),
      throwsA(isA<PrayerException>()),
    );
    expect(
      () => Coordinates(latitude: 30, longitude: 181),
      throwsA(isA<PrayerException>()),
    );
  });

  test('engine is deterministic for identical inputs', () {
    final coordinates = Coordinates(latitude: 30.0444, longitude: 31.2357);
    final first = PrayerTimes.compute(
      coordinates: coordinates,
      date: date,
      utcOffsetSeconds: 7200,
    );
    for (var i = 0; i < 50; i++) {
      expect(
        PrayerTimes.compute(
          coordinates: coordinates,
          date: date,
          utcOffsetSeconds: 7200,
        ),
        first,
      );
    }
  });

  test('anchors follow the city offset, never the device timezone', () {
    // Even with the runner in UTC the Cairo anchors stay Cairo wall clock.
    final snapshot = const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: DateTime(2026, 12, 12, 14),
    );
    expect(snapshot.city.utcOffsetSeconds, 2 * 3600);
    expect(snapshot.prayerTimes.fajr, 5 * 60 + 9);
    expect(snapshot.prayerTimes.isha, 18 * 60 + 19);
    expect(
      snapshot.clockTimes['fajr'],
      DateTime(2026, 12, 12, 5, 9),
    );
  });

  test('offline source anchors the day and sleeps two hours after Isha', () {
    const source = OfflinePrayerTimesSource();
    final city = cityById('cairo')!;
    final snapshot = source.build(
      city: city,
      now: DateTime(2026, 12, 12, 14),
      utcOffsetSeconds: 2 * 3600,
    );
    expect(snapshot.city.id, 'cairo');
    expect(snapshot.clockTimes.keys, containsAll(['fajr', 'dhuhr', 'isha']));
    expect(
      snapshot.sleepAt.difference(snapshot.clockTimes['isha']!),
      const Duration(hours: sleepAnchorHoursAfterIsha),
    );
    expect(snapshot.prayerTimes.fajr, lessThan(snapshot.prayerTimes.isha));
  });
}
