import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/prayer_auto_pause_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';

void main() {
  test('pauses laser at adhan when enabled and active', () async {
    var pauseCalls = 0;
    final controller = PrayerAutoPauseController(
      isEnabled: () async => true,
      isLaserActive: () => true,
      pauseLaser: () async {
        pauseCalls += 1;
        return true;
      },
    );

    expect(await controller.onAdhan(), isTrue);
    expect(pauseCalls, 1, reason: 'AC2: one clean pause at Adhan');
  });

  test('does nothing when auto-pause is disabled', () async {
    var pauseCalls = 0;
    final controller = PrayerAutoPauseController(
      isEnabled: () async => false,
      isLaserActive: () => true,
      pauseLaser: () async {
        pauseCalls += 1;
        return true;
      },
    );

    expect(await controller.onAdhan(), isFalse);
    expect(pauseCalls, 0);
  });

  test('does nothing when no Laser session is active', () async {
    var pauseCalls = 0;
    final controller = PrayerAutoPauseController(
      isEnabled: () async => true,
      isLaserActive: () => false,
      pauseLaser: () async {
        pauseCalls += 1;
        return true;
      },
    );

    expect(await controller.onAdhan(), isFalse);
    expect(pauseCalls, 0);
  });

  test('nextAdhan returns the earliest anchor after now', () {
    final snapshot = const OfflinePrayerTimesSource().build(
      city: lifeOsCities.first,
      now: DateTime(2026, 12, 15, 12),
    );
    final times = snapshot.clockTimes;
    final beforeFajr = snapshot.date.subtract(const Duration(minutes: 1));
    expect(nextAdhan(snapshot, beforeFajr), times['fajr']);
    final afterIsha = DateTime(2026, 12, 15, 23, 59);
    expect(nextAdhan(snapshot, afterIsha), isNull);
  });
}
