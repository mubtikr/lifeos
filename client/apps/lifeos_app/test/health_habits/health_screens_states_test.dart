import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/condition_editor_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/contraindications_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/readiness_ring_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import 'task303b_support.dart';

void _noop() {}

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpFixed(
    WidgetTester tester,
    HealthHabitsState state, {
    bool arabic = false,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final variant = goldenVariants[arabic ? 2 : 0];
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
  }

  Future<void> pumpWithRepository(
    WidgetTester tester, {
    required CachedHealthHabitsRepository repository,
    bool arabic = false,
    TargetPlatform platform = TargetPlatform.android,
    Widget home = const HealthDeepViewScreen(),
  }) async {
    tester.view
      ..physicalSize = const Size(390, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final variant = goldenVariants[arabic ? 2 : 0];
    await tester.pumpWidget(
      goldenApp(
        home: home,
        variant: variant,
        overrides: [
          healthHabitsRepositoryProvider.overrideWith(
            (ref) async => repository,
          ),
          platformCapabilitiesProvider.overrideWithValue(
            PlatformCapabilities(platform: platform),
          ),
        ],
      ),
    );
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  group('deep view five states (AC1 state coverage)', () {
    testWidgets('Loading shows the obsidian shimmer skeleton', (tester) async {
      await pumpFixed(tester, const HealthHabitsLoading());
      expect(find.byType(LoadingShimmer), findsWidgets);
      expect(find.text('Health & Habits'), findsOneWidget);
    });

    testWidgets('Empty shows purposeful guidance and one CTA', (tester) async {
      await pumpFixed(tester, const HealthHabitsEmpty());
      expect(find.text('Set up your health baseline'), findsOneWidget);
      expect(find.text('Add habit'), findsOneWidget);
    });

    testWidgets('Populated shows every section and the disclaimer', (
      tester,
    ) async {
      await pumpFixed(tester, samplePopulatedState());
      expect(find.text('Daily Energy Readiness'), findsOneWidget);
      expect(find.text('Sleep & HRV trends'), findsOneWidget);
      expect(find.text('Active building habits'), findsOneWidget);
      expect(find.text('Habit incubator'), findsOneWidget);
      expect(
        find.text('Medical conditions & safety constraints'),
        findsOneWidget,
      );
      expect(find.text('Connected wearable & DIY webhook'), findsOneWidget);
      expect(
        find.textContaining('Educational tracking only'),
        findsOneWidget,
      );
      expect(find.text('Subjective · you rated 4/5'), findsOneWidget);
      expect(find.byType(OfflineBanner), findsNothing);
    });

    testWidgets('Offline shows the cached banner over data', (tester) async {
      await pumpFixed(
        tester,
        HealthHabitsOffline(
          habits: [sampleHabit()],
          conditions: [sampleCondition()],
          contraindications: [sampleContraindication()],
          readiness: const ManualReadiness(subjective: 4),
          trends: null,
          usesHealthKit: false,
          wearablePermissionGranted: null,
        ),
      );
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(find.textContaining('Showing saved health data'), findsOneWidget);
      expect(find.text('Read 1 page'), findsOneWidget);
    });

    testWidgets('Error shows a calm message and 1-tap retry', (tester) async {
      await pumpFixed(tester, const HealthHabitsError());
      expect(find.text("Couldn't load your health view"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Arabic RTL renders populated state with zero overflow', (
      tester,
    ) async {
      await pumpFixed(
        tester,
        samplePopulatedState(usesHealthKit: true, trends: sampleTrends()),
        arabic: true,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('الصحة والعادات'), findsOneWidget);
      expect(find.textContaining('تتبع تعليمي فقط'), findsOneWidget);
    });
  });

  group('readiness faces', () {
    testWidgets('manual state shows slider and subjective caption', (
      tester,
    ) async {
      await pumpFixed(
        tester,
        samplePopulatedState(
          readiness: const ManualReadiness(subjective: 4),
        ),
      );
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Subjective · you rated 4/5'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
    });

    testWidgets('calibrating state shows Day X/7 badge with no score', (
      tester,
    ) async {
      await pumpFixed(
        tester,
        samplePopulatedState(readiness: const CalibratingReadiness(day: 3)),
      );
      expect(find.text('Calibrating Baseline (Day 3/7)'), findsOneWidget);
      expect(find.text('Sleep 70% · check-in 30%'), findsOneWidget);
    });

    testWidgets('computed state shows score, breakdown and anomaly pills', (
      tester,
    ) async {
      await pumpFixed(
        tester,
        samplePopulatedState(
          readiness: const ComputedReadiness(
            score: 84,
            isCalibrating: false,
            calibratingDay: null,
            components: ComputedReadiness.fullComponents,
            anomalies: [ReadinessAnomaly.sleepDeprivation],
          ),
        ),
      );
      expect(find.text('Score 84/100'), findsOneWidget);
      expect(find.text('Sleep duration'), findsOneWidget);
      expect(find.text('35%'), findsOneWidget);
      expect(find.text('Short sleep — rest suggested'), findsOneWidget);
    });

    testWidgets('empty readiness shows an interactive slider, never a '
        'fabricated rating', (tester) async {
      final committed = <int>[];
      tester.view
        ..physicalSize = const Size(390, 1000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        goldenApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ReadinessRingCard(
                face: HealthCardFace.populated,
                readiness: null,
                onSubjectiveCommitted: (value, _) async {
                  committed.add(value);
                  return true;
                },
                onRetry: () {},
              ),
            ),
          ),
          variant: goldenVariants[0],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No energy reading yet'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      // Nothing persisted before the user interacts with the slider.
      expect(committed, isEmpty);
      await tester.drag(find.byType(Slider), const Offset(160, 0));
      await tester.pump();
      expect(committed, isNotEmpty);
      expect(committed.last, greaterThanOrEqualTo(3));
    });

    testWidgets('contraindications card implements loading and error faces', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(390, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var retried = 0;
      await tester.pumpWidget(
        goldenApp(
          home: Scaffold(
            body: Column(
              children: [
                const ContraindicationsCard(
                  face: HealthCardFace.loading,
                  contraindications: [],
                  onRetry: _noop,
                ),
                ContraindicationsCard(
                  face: HealthCardFace.error,
                  contraindications: const [],
                  onRetry: () => retried += 1,
                ),
              ],
            ),
          ),
          variant: goldenVariants[0],
        ),
      );
      await tester.pump();
      expect(find.byType(LoadingShimmer), findsWidgets);
      expect(find.text("Couldn't load safety rules"), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(retried, 1);
    });
  });

  group('real controller over fake repository', () {
    late FakeHealthGateway gateway;
    late MemoryHealthCache cache;
    late FakeBiometricHealthHost host;
    late CachedHealthHabitsRepository repository;

    setUp(() {
      gateway = FakeHealthGateway()
        ..habits = [sampleHabit()]
        ..conditions = [sampleCondition()]
        ..rules = [sampleContraindication()];
      cache = MemoryHealthCache();
      host = FakeBiometricHealthHost();
      repository = buildHealthRepository(
        gateway: gateway,
        cache: cache,
        host: host,
      );
    });

    testWidgets('manual subjective slider persists locally on commit', (
      tester,
    ) async {
      cache.values['readiness.subjective'] = '{"subjective":3}';
      await pumpWithRepository(tester, repository: repository);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Subjective · you rated 3/5'), findsOneWidget);
      await tester.drag(find.byType(Slider), const Offset(200, 0));
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(cache.values['readiness.subjective'], contains('"subjective":5'));
      expect(find.text('Subjective · you rated 5/5'), findsOneWidget);
    });

    testWidgets('habit check-in logs a deterministic idempotency key', (
      tester,
    ) async {
      await pumpWithRepository(tester, repository: repository);
      await tester.tap(find.text('Done').first);
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(gateway.loggedStatuses, ['done']);
      expect(gateway.loggedKeys.single, startsWith('hci-'));
      expect(
        gateway.loggedDates.single,
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')),
      );
    });

    testWidgets(
      'activate refusal re-renders the unchanged incubator snapshot',
      (tester) async {
        final incubator = sampleHabit(
          id: 'habit-inc',
          title: 'Meditate 1 minute',
          stage: HabitStage.incubator,
          unlockExplanation: const UnlockCriteriaView(
            activeBuilding: 2,
            criteria: 'Unlock when both habits pass 80% stability',
            stabilityThresholdPct: 80,
          ),
        );
        gateway.habits = [
          sampleHabit(),
          sampleHabit(id: 'habit-2', title: 'Push-ups', momentum: '88.00'),
          incubator,
        ];
        await pumpWithRepository(tester, repository: repository);
        expect(find.text('Capacity 2/2'), findsOneWidget);
        await tester.tap(find.text('Activate'));
        await tester.pump();
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(gateway.activatedIds, ['habit-inc']);
        expect(
          find.text('Still waiting — a building slot is busy.'),
          findsOneWidget,
        );
        expect(find.text('Meditate 1 minute'), findsOneWidget);
      },
    );

    testWidgets('missing friction audit prompt appears after two misses', (
      tester,
    ) async {
      gateway.habits = [
        sampleHabit(
          momentum: '67.00',
          consecutiveMisses: 2,
          consistency14dPct: '57.14',
        ),
      ];
      await pumpWithRepository(tester, repository: repository);
      expect(
        find.text('2 days missed — a friction audit is suggested'),
        findsOneWidget,
      );
      expect(find.byType(MomentumRing), findsWidgets);
    });

    testWidgets('single-sample trends show no fabricated delta percentage', (
      tester,
    ) async {
      host.samples = [
        {
          'metricType': 'hrv_rmssd',
          'recordedAtIso': '2026-12-15T06:00:00Z',
          'value': '48.5',
        },
      ];
      await pumpWithRepository(
        tester,
        repository: repository,
        platform: TargetPlatform.iOS,
      );
      expect(find.text('HRV (ms)'), findsOneWidget);
      expect(find.textContaining('+0%'), findsNothing);
      expect(find.text('Not enough recent samples yet.'), findsOneWidget);
    });

    testWidgets('editing a condition preserves a non-preset stored category', (
      tester,
    ) async {
      gateway.conditions = [
        sampleCondition(category: 'musculoskeletal'),
      ];
      await pumpWithRepository(
        tester,
        repository: repository,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ConditionEditorSheet(condition: gateway.conditions.first),
          ),
        ),
      );
      expect(find.text('musculoskeletal'), findsOneWidget);
      await tester.tap(find.byType(LifeOsButton));
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(gateway.conditions.first.category, 'musculoskeletal');
    });

    testWidgets('conditions editor validates the name inline before saving', (
      tester,
    ) async {
      await pumpWithRepository(
        tester,
        repository: repository,
        home: const Scaffold(
          body: SingleChildScrollView(child: ConditionEditorSheet()),
        ),
      );
      await tester.tap(find.byType(LifeOsButton));
      await tester.pump();
      expect(find.text('Enter a condition name'), findsOneWidget);
      expect(gateway.conditions, hasLength(1));
      await tester.enterText(find.byType(TextField).first, 'Asthma');
      await tester.tap(find.byType(LifeOsButton));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(gateway.conditions.first.conditionName, 'Asthma');
    });

    testWidgets('condition editor renders the mandatory disclaimer', (
      tester,
    ) async {
      await pumpWithRepository(
        tester,
        repository: repository,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: ConditionEditorSheet(),
          ),
        ),
      );
      expect(
        find.textContaining('Educational tracking only'),
        findsOneWidget,
      );
    });

    testWidgets('iOS platform loads trends and granted permission face', (
      tester,
    ) async {
      gateway.habits = [sampleHabit()];
      host.samples = [
        {
          'metricType': 'sleep_stage_deep',
          'recordedAtIso': '2026-12-14T23:00:00Z',
          'value': '6.5',
          'source': 'apple_healthkit',
        },
        {
          'metricType': 'hrv_rmssd',
          'recordedAtIso': '2026-12-15T06:00:00Z',
          'value': '52.0',
          'source': 'apple_healthkit',
        },
      ];
      await pumpWithRepository(
        tester,
        repository: repository,
        platform: TargetPlatform.iOS,
      );
      expect(host.sinceRequests, isNotEmpty);
      expect(find.text('Sleep (h)'), findsOneWidget);
      expect(find.text('HRV (ms)'), findsOneWidget);
      expect(find.text('HealthKit access needed'), findsOneWidget);
      await tester.tap(find.text('Connect Apple Health'));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(host.permissionCalls, 1);
      expect(find.text('Connected via Apple Health'), findsOneWidget);
      // A later refresh (habit check-in) must keep the granted verdict.
      await tester.tap(find.text('Done').first);
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(gateway.loggedStatuses, ['done']);
      expect(find.text('Connected via Apple Health'), findsOneWidget);
      expect(find.text('HealthKit access needed'), findsNothing);
    });

    testWidgets('non-iOS platform shows guidance faces, never fake trends', (
      tester,
    ) async {
      await pumpWithRepository(
        tester,
        repository: repository,
        platform: TargetPlatform.macOS,
      );
      expect(find.text('Connect on iPhone'), findsWidgets);
      expect(host.sinceRequests, isEmpty);
      expect(find.text('Sleep (h)'), findsNothing);
    });
  });
}
