@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/condition_editor_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'health_habits/task303b_support.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> expectScreen(
    WidgetTester tester,
    GoldenVariant variant,
    String scene,
    HealthHabitsState state, {
    Size surface = const Size(390, 2600),
  }) async {
    applyVariant(tester, variant, surface: surface);
    await tester.pumpWidget(
      goldenApp(
        home: const HealthDeepViewScreen(),
        variant: variant,
        overrides: [
          healthHabitsControllerProvider.overrideWith(
            () => FixedHealthHabitsController(state),
          ),
        ],
      ),
    );
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/health_${scene}_${variant.name}.png'),
    );
  }

  Future<void> expectSheet(
    WidgetTester tester,
    GoldenVariant variant,
    String scene, {
    bool validateEmpty = false,
  }) async {
    applyVariant(tester, variant, surface: const Size(390, 1500));
    await tester.pumpWidget(
      goldenApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ConditionEditorSheet(
              condition: validateEmpty ? null : sampleCondition(),
            ),
          ),
        ),
        variant: variant,
      ),
    );
    await tester.pump();
    if (validateEmpty) {
      await tester.tap(find.byType(LifeOsButton));
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    } else {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/health_${scene}_${variant.name}.png'),
    );
  }

  final fullCapHabits = [
    sampleHabit(),
    sampleHabit(
      id: 'habit-2',
      title: 'Push-ups',
      momentum: '88.00',
      stage: HabitStage.sprout,
      anchorEvent: 'After Fajr',
      seedAction: 'do 2 push-ups',
      targetAction: 'do 20 push-ups',
    ),
    sampleHabit(
      id: 'habit-inc',
      title: 'Meditate 1 minute',
      momentum: '0.00',
      stage: HabitStage.incubator,
      consistency14dPct: null,
      nextStage: null,
      unlockExplanation: const UnlockCriteriaView(
        activeBuilding: 2,
        criteria: 'Unlock when both habits pass 80% stability',
        stabilityThresholdPct: 80,
      ),
    ),
  ];

  for (final variant in goldenVariants) {
    testWidgets('golden health_loading_${variant.name}', (tester) async {
      await expectScreen(
        tester,
        variant,
        'loading',
        const HealthHabitsLoading(),
      );
    });
    testWidgets('golden health_empty_${variant.name}', (tester) async {
      await expectScreen(tester, variant, 'empty', const HealthHabitsEmpty());
    });
    testWidgets('golden health_populated_${variant.name}', (tester) async {
      await expectScreen(
        tester,
        variant,
        'populated',
        samplePopulatedState(),
      );
    });
    testWidgets('golden health_offline_${variant.name}', (tester) async {
      await expectScreen(
        tester,
        variant,
        'offline',
        HealthHabitsOffline(
          habits: [
            sampleHabit(),
            sampleHabit(id: 'habit-2', title: 'Push-ups', momentum: '88.00'),
          ],
          conditions: [sampleCondition()],
          contraindications: [sampleContraindication()],
          readiness: const ManualReadiness(
            subjective: 4,
            manualSleepHours: 7.5,
          ),
          trends: null,
          usesHealthKit: false,
          wearablePermissionGranted: null,
        ),
      );
    });
    testWidgets('golden health_error_${variant.name}', (tester) async {
      await expectScreen(
        tester,
        variant,
        'error',
        const HealthHabitsError(),
      );
    });
    testWidgets('golden health_readiness_calibrating_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'readiness_calibrating',
        samplePopulatedState(
          readiness: const CalibratingReadiness(day: 3),
        ),
      );
    });
    testWidgets('golden health_readiness_computed_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'readiness_computed',
        samplePopulatedState(
          readiness: const ComputedReadiness(
            score: 84,
            isCalibrating: false,
            calibratingDay: null,
            components: ComputedReadiness.fullComponents,
            anomalies: [],
          ),
        ),
      );
    });
    testWidgets('golden health_readiness_anomaly_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'readiness_anomaly',
        samplePopulatedState(
          readiness: const ComputedReadiness(
            score: 42,
            isCalibrating: false,
            calibratingDay: null,
            components: ComputedReadiness.fullComponents,
            anomalies: [
              ReadinessAnomaly.sleepDeprivation,
              ReadinessAnomaly.rhrSpike,
            ],
          ),
        ),
      );
    });
    testWidgets('golden health_trends_populated_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'trends_populated',
        samplePopulatedState(trends: sampleTrends(), usesHealthKit: true),
      );
    });
    testWidgets('golden health_habits_capacity_full_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'habits_capacity_full',
        samplePopulatedState(habits: fullCapHabits),
      );
    });
    testWidgets('golden health_habits_missed_two_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'habits_missed_two',
        samplePopulatedState(
          habits: [
            sampleHabit(
              momentum: '67.00',
              consecutiveMisses: 2,
              consistency14dPct: '57.14',
            ),
          ],
        ),
      );
    });
    testWidgets('golden health_incubator_refused_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'incubator_refused',
        samplePopulatedState(
          habits: fullCapHabits,
          activationRefused: true,
        ),
      );
    });
    testWidgets('golden health_conditions_contraindications_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'conditions_contraindications',
        samplePopulatedState(
          conditions: [
            sampleCondition(),
            sampleCondition(
              id: 'cond-2',
              name: 'Exercise-induced asthma',
              category: 'temporary',
              severity: null,
              constraints: const [],
              active: false,
            ),
          ],
        ),
      );
    });
    testWidgets('golden health_wearable_connected_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'wearable_connected',
        samplePopulatedState(
          trends: sampleTrends(),
          usesHealthKit: true,
          wearablePermissionGranted: true,
        ),
      );
    });
    testWidgets('golden health_wearable_needs_permission_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'wearable_needs_permission',
        samplePopulatedState(
          usesHealthKit: true,
          wearablePermissionGranted: false,
        ),
      );
    });
    testWidgets('golden health_other_platform_${variant.name}', (
      tester,
    ) async {
      await expectScreen(
        tester,
        variant,
        'other_platform',
        samplePopulatedState(),
      );
    });
    testWidgets('golden health_editor_populated_${variant.name}', (
      tester,
    ) async {
      await expectSheet(tester, variant, 'editor_populated');
    });
    testWidgets('golden health_editor_validation_${variant.name}', (
      tester,
    ) async {
      await expectSheet(
        tester,
        variant,
        'editor_validation',
        validateEmpty: true,
      );
    });
  }
}
