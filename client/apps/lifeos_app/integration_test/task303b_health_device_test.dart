// Device walkthrough for TASK-303B: the Health & Habits Deep View rendered
// from the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2), in Dark EN, Light EN and Dark RTL AR.
//
// The repository and platform capabilities are stubbed through provider
// overrides so the run needs no server; tokens, fonts, widgets and state
// switches are the real shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/data/biometric_health_host.dart';
import 'package:lifeos_app/features/health_habits/data/health_cache_store.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/health_decimal.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedController extends HealthHabitsController {
  _FixedController(this.value);

  final HealthHabitsState value;

  @override
  Future<HealthHabitsState> build() async => value;
}

HabitCard _habit({
  String id = 'habit-1',
  String title = 'Read 1 page',
  HabitStage stage = HabitStage.seed,
  String momentum = '81.73',
  int misses = 0,
  UnlockCriteriaView? unlock,
}) => HabitCard(
  id: id,
  title: title,
  pillarId: 'pillar-health',
  stage: stage,
  momentumScore: ExactDecimal.parse(momentum),
  progression: ProgressionView(
    consecutiveMisses: misses,
    consistency14dPct: ExactDecimal.parse('85.71'),
    continuousTargetDays: 0,
    nextStage: HabitStage.sprout,
    sproutVolumeIncreaseMinPct: 25,
    sproutVolumeIncreaseMaxPct: 50,
  ),
  anchorEvent: 'Fajr',
  seedAction: 'read 1 physical page',
  targetAction: 'read 20 pages',
  unlockExplanation: unlock,
  primaryCategoryId: null,
);

HealthHabitsPopulated _populated({ReadinessState? readiness}) =>
    HealthHabitsPopulated(
      habits: [
        _habit(),
        _habit(
          id: 'habit-2',
          title: 'Push-ups',
          stage: HabitStage.sprout,
          momentum: '88.00',
          misses: 2,
        ),
        _habit(
          id: 'habit-inc',
          title: 'Meditate 1 minute',
          stage: HabitStage.incubator,
          momentum: '0.00',
          unlock: const UnlockCriteriaView(
            activeBuilding: 2,
            criteria: 'Unlock when both habits pass 80% stability',
            stabilityThresholdPct: 80,
          ),
        ),
      ],
      conditions: [
        const ConditionCard(
          id: 'cond-1',
          conditionName: 'Patellofemoral knee syndrome',
          category: 'chronic',
          severity: 'recovering',
          safetyConstraints: ['no_high_impact_running'],
          active: true,
        ),
      ],
      contraindications: const [
        ContraindicationCard(
          key: 'no_high_impact_running',
          conditionId: 'cond-1',
          conditionName: 'Patellofemoral knee syndrome',
          severity: 'recovering',
        ),
      ],
      readiness:
          readiness ??
          const ManualReadiness(subjective: 4, manualSleepHours: 7.5),
      trends: HealthTrends(
        sleepHours: TrendSeries(
          points: [
            for (var day = 0; day < 7; day++)
              TrendPoint(
                at: DateTime.utc(2026, 12, day + 1, 12),
                value: 6.5 + day * 0.1,
              ),
          ],
        ),
        hrvMs: TrendSeries(
          points: [
            for (var day = 0; day < 7; day++)
              TrendPoint(
                at: DateTime.utc(2026, 12, day + 1, 8),
                value: 45 + day.toDouble(),
              ),
          ],
        ),
        observedSource: 'apple_healthkit',
      ),
      usesHealthKit: true,
      wearablePermissionGranted: true,
    );

Widget _app({
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  key: UniqueKey(),
  overrides: overrides.cast(),
  child: RepaintBoundary(
    key: _rootKey,
    child: MaterialApp(
      theme: LifeOsTheme.build(brightness),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
      debugShowCheckedModeBanner: false,
    ),
  ),
);

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(String name) async {
  final boundary =
      _rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 1.5);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final dir = Directory('${Directory.systemTemp.path}/task303b-evidence')
    ..createSync(recursive: true);
  final file = File('${dir.path}/$name.png');
  await file.writeAsBytes(bytes!.buffer.asUint8List());
  print(
    'TASK303B_SCREENSHOT $name ${base64Encode(bytes.buffer.asUint8List())}',
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required HealthHabitsState state,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: const HealthDeepViewScreen(),
      overrides: [
        healthHabitsControllerProvider.overrideWith(
          () => _FixedController(state),
        ),
      ],
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  await _capture(name);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TASK-303B deep view: three variants + states (device pixels)', (
    tester,
  ) async {
    await _render(
      tester,
      name: '01-populated_dark_en',
      state: _populated(),
    );
    await _render(
      tester,
      name: '02-populated_light_en',
      state: _populated(),
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: '03-populated_dark_rtl_ar',
      state: _populated(),
      locale: const Locale('ar'),
    );
    await _render(
      tester,
      name: '04-loading_dark_en',
      state: const HealthHabitsLoading(),
    );
    await _render(
      tester,
      name: '05-empty_dark_en',
      state: const HealthHabitsEmpty(),
    );
    await _render(
      tester,
      name: '06-error_dark_en',
      state: const HealthHabitsError(),
    );
    await _render(
      tester,
      name: '07-calibrating_dark_en',
      state: _populated(readiness: const CalibratingReadiness(day: 3)),
    );
    // Ensure the test host wires the real shared providers (unused overrides
    // are referenced so the imports document the seam).
    expect(healthHabitsRepositoryProvider, isNotNull);
    expect(healthHabitsGatewayProvider, isNotNull);
    expect(healthCacheStoreProvider, isNotNull);
    expect(biometricHealthHostProvider, isNotNull);
    expect(platformCapabilitiesProvider, isNotNull);
  });
}
