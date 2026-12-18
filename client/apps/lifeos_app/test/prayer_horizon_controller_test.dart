import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_times.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PolarSource extends OfflinePrayerTimesSource {
  const _PolarSource();

  @override
  PrayerHorizonSnapshot build({
    required LifeOsCity city,
    required DateTime now,
    int? utcOffsetSeconds,
    PrayerMethod method = PrayerMethod.egyptian,
  }) {
    throw const PrayerException.polarDayNight();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  ProviderContainer container() {
    final result = ProviderContainer();
    addTearDown(result.dispose);
    return result;
  }

  test('no city selected renders the empty state', () async {
    final c = container();
    final state = await c.read(prayerHorizonProvider.future);
    expect(state, isA<PrayerHorizonEmpty>());
  });

  test('selecting a city populates with real engine times', () async {
    final c = container();
    await c.read(prayerHorizonProvider.future);

    final cairo = cityById('cairo')!;
    await c.read(prayerHorizonProvider.notifier).selectCity(cairo);

    final state = c.read(prayerHorizonProvider).requireValue;
    expect(state, isA<PrayerHorizonPopulated>());
    final snapshot = (state as PrayerHorizonPopulated).snapshot;
    expect(snapshot.city.id, 'cairo');
    expect(snapshot.prayerTimes.fajr, lessThan(snapshot.prayerTimes.isha));

    // Persisted: a fresh container restores the same city.
    final restored = container();
    final restoredState = await restored.read(prayerHorizonProvider.future);
    expect(restoredState, isA<PrayerHorizonPopulated>());
    expect(
      (restoredState as PrayerHorizonPopulated).snapshot.city.id,
      'cairo',
    );
  });

  test('clearing the city returns to the empty state', () async {
    final c = container();
    await c.read(prayerHorizonProvider.notifier).selectCity(cityById('giza')!);
    await c.read(prayerHorizonProvider.notifier).clearCity();
    expect(
      c.read(prayerHorizonProvider).requireValue,
      isA<PrayerHorizonEmpty>(),
    );
  });

  test('polar failure maps to the typed error state', () async {
    final c = ProviderContainer(
      overrides: [
        prayerTimesSourceProvider.overrideWithValue(const _PolarSource()),
      ],
    );
    addTearDown(c.dispose);
    await c.read(prayerHorizonProvider.future);
    await c.read(prayerHorizonProvider.notifier).selectCity(cityById('cairo')!);
    final state = c.read(prayerHorizonProvider).requireValue;
    expect(
      state,
      isA<PrayerHorizonFailureState>().having(
        (failure) => failure.failure,
        'failure',
        PrayerHorizonFailure.polarDayNight,
      ),
    );
  });

  test('refresh recomputes without throwing', () async {
    final c = container();
    await c.read(prayerHorizonProvider.notifier).selectCity(cityById('tanta')!);
    await c.read(prayerHorizonProvider.notifier).refresh();
    expect(
      c.read(prayerHorizonProvider).requireValue,
      isA<PrayerHorizonPopulated>(),
    );
  });
}
