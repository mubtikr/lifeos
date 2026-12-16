@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'health_habits/task304b_support.dart';

class _FakeHorizon extends PrayerHorizon {
  _FakeHorizon(this.value);

  final PrayerHorizonState value;

  @override
  Future<PrayerHorizonState> build() async => value;
}

class _PendingHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() => Completer<PrayerHorizonState>().future;
}

PrayerHorizonSnapshot _snapshot(DateTime now, {String cityId = 'cairo'}) =>
    const OfflinePrayerTimesSource().build(
      city: cityById(cityId)!,
      now: now,
      // Fixed UTC+02:00 (Africa/Cairo): golden clock times must not depend on
      // the render machine's timezone (CI runners are UTC).
      utcOffsetSeconds: 2 * 3600,
    );

Widget _scene({
  required PrayerHorizonState state,
  required GoldenVariant variant,
  DateTime? now,
  bool isOffline = false,
  bool pending = false,
}) {
  return goldenApp(
    variant: variant,
    overrides: [
      prayerHorizonProvider.overrideWith(
        () => pending ? _PendingHorizon() : _FakeHorizon(state),
      ),
      regimenStackControllerProvider.overrideWith(
        () => FixedRegimenStackController(emptyRegimenState()),
      ),
    ],
    home: Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: TemporalHorizonCard(
            isOffline: isOffline,
            now: now ?? DateTime(2026, 12, 12, 14),
            live: false,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  final saturday = DateTime(2026, 12, 12, 14);
  final friday = DateTime(2026, 12, 18, 11);

  final scenes = <String, Widget Function(GoldenVariant)>{
    'horizon_populated': (variant) => _scene(
      state: PrayerHorizonPopulated(_snapshot(saturday)),
      variant: variant,
      now: saturday,
    ),
    'horizon_populated_jumuah': (variant) => _scene(
      state: PrayerHorizonPopulated(_snapshot(friday)),
      variant: variant,
      now: friday,
    ),
    'horizon_empty': (variant) => _scene(
      state: const PrayerHorizonEmpty(),
      variant: variant,
    ),
    'horizon_loading': (variant) => _scene(
      state: const PrayerHorizonEmpty(),
      variant: variant,
      pending: true,
    ),
    'horizon_offline': (variant) => _scene(
      state: PrayerHorizonPopulated(_snapshot(saturday)),
      variant: variant,
      now: saturday,
      isOffline: true,
    ),
    'horizon_error': (variant) => _scene(
      state: const PrayerHorizonFailureState(
        PrayerHorizonFailure.polarDayNight,
      ),
      variant: variant,
    ),
  };

  for (final scene in scenes.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${scene.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
        await tester.pumpWidget(scene.value(variant));
        await tester.pump(const Duration(milliseconds: 350));
        // The loading shimmer repeats forever, so it can never "settle".
        if (!scene.key.contains('loading')) {
          await tester.pumpAndSettle();
        }
        await expectLater(
          find.byType(TemporalHorizonCard),
          matchesGoldenFile('goldens/${scene.key}_${variant.name}.png'),
        );
      });
    }
  }
}
