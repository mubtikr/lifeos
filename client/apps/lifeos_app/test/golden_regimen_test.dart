@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/application/lab_trends_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/add_edit_regimen_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/add_lab_result_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/doctor_summary_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_section_switch.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'health_habits/task303b_support.dart';
import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpRegimenTab(
    WidgetTester tester,
    GoldenVariant variant,
    String scene,
    RegimenStackState state, {
    Size surface = const Size(390, 3000),
  }) async {
    applyVariant(tester, variant, surface: surface);
    await tester.pumpWidget(
      goldenApp(
        variant: variant,
        overrides: [
          healthHabitsControllerProvider.overrideWith(
            () => FixedHealthHabitsController(samplePopulatedState()),
          ),
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(state),
          ),
        ],
        home: const HealthDeepViewScreen(),
      ),
    );
    await tester.pump();
    final switchWidget = tester.widget<HealthSectionSwitch>(
      find.byType(HealthSectionSwitch),
    );
    switchWidget.onChanged(HealthDeepViewSection.regimenLabs);
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/regimen_${scene}_${variant.name}.png'),
    );
  }

  Future<void> pumpSheet(
    WidgetTester tester,
    GoldenVariant variant,
    String scene,
    Widget sheet, {
    List<Object> overrides = const [],
    bool validate = false,
  }) async {
    applyVariant(tester, variant, surface: const Size(390, 2600));
    await tester.pumpWidget(
      goldenApp(
        variant: variant,
        overrides: overrides,
        home: Scaffold(
          body: SingleChildScrollView(child: sheet),
        ),
      ),
    );
    await tester.pump();
    if (validate) {
      final submit = find.byType(LifeOsButton).last;
      await tester.ensureVisible(submit);
      await tester.pump();
      await tester.tap(submit);
      await tester.pump();
    }
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/regimen_${scene}_${variant.name}.png'),
    );
  }

  final cleanState = sampleRegimenState(
    stack: sampleDayStack(withConflict: false, withProposals: false),
    labs: sampleLabs(withBreach: false),
  );
  final conflictState = sampleRegimenState();
  final lateShiftState = sampleRegimenState(
    stack: sampleDayStack(
      lateDose: true,
      withRippleShift: true,
    ),
    regimens: sampleRegimens(pillsRemaining: 7),
    refillDueIds: const {'reg-levo'},
  );
  final offlineState = RegimenStackOffline(
    stack: conflictState.stack,
    regimens: conflictState.regimens,
    labs: conflictState.labs,
    buffer: conflictState.buffer,
    refillDueIds: conflictState.refillDueIds,
    labsFailed: false,
  );

  for (final variant in goldenVariants) {
    final scenes = <String, RegimenStackState>{
      'tab_loading': const RegimenStackLoading(),
      'tab_empty': const RegimenStackEmpty(),
      'tab_populated': cleanState,
      'tab_conflict': conflictState,
      'tab_late_shift': lateShiftState,
      'tab_labs_error': sampleRegimenState(labs: [], labsFailed: true),
      'tab_offline': offlineState,
      'tab_error': const RegimenStackError(),
    };
    for (final entry in scenes.entries) {
      testWidgets('golden regimen_${entry.key}_${variant.name}', (
        tester,
      ) async {
        await pumpRegimenTab(tester, variant, entry.key, entry.value);
      });
    }

    testWidgets('golden regimen_summary_sheet_${variant.name}', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        variant,
        'summary_sheet',
        const DoctorSummarySheet(),
        overrides: [
          labSummaryControllerProvider.overrideWith(
            () => FixedLabSummaryController(
              LabSummaryLoaded(sampleSummary()),
            ),
          ),
        ],
      );
    });

    testWidgets('golden regimen_summary_sheet_error_${variant.name}', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        variant,
        'summary_sheet_error',
        const DoctorSummarySheet(),
        overrides: [
          labSummaryControllerProvider.overrideWith(
            () => FixedLabSummaryController(const LabSummaryError()),
          ),
        ],
      );
    });

    testWidgets('golden regimen_add_sheet_${variant.name}', (tester) async {
      await pumpSheet(
        tester,
        variant,
        'add_sheet',
        const RegimenEditorSheet(),
      );
    });

    testWidgets('golden regimen_add_sheet_validation_${variant.name}', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        variant,
        'add_sheet_validation',
        const RegimenEditorSheet(),
        validate: true,
      );
    });

    testWidgets('golden regimen_lab_sheet_${variant.name}', (tester) async {
      await pumpSheet(
        tester,
        variant,
        'lab_sheet',
        const AddLabResultSheet(),
      );
    });

    testWidgets('golden regimen_lab_sheet_validation_${variant.name}', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        variant,
        'lab_sheet_validation',
        const AddLabResultSheet(),
        validate: true,
      );
    });

    testWidgets('golden regimen_today_card4_${variant.name}', (tester) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        goldenApp(
          variant: variant,
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway.empty(),
            ),
            todayHomeProvider.overrideWith(
              () => FakeTodayHome(samplePopulatedDay()),
            ),
            prayerHorizonProvider.overrideWith(FixedHorizon.new),
            supervisorProposalsProvider.overrideWith(
              () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
            ),
            regimenStackControllerProvider.overrideWith(
              () => FixedRegimenStackController(cleanState),
            ),
          ],
          home: Scaffold(body: TodayScreen(now: fixtureNow)),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(TodayScreen),
        matchesGoldenFile(
          'goldens/regimen_today_card4_${variant.name}.png',
        ),
      );
    });

    testWidgets('golden regimen_today_card4_taken_${variant.name}', (
      tester,
    ) async {
      applyVariant(tester, variant);
      final takenState = sampleRegimenState(
        stack: sampleDayStack(withTakenFasted: true),
      );
      await tester.pumpWidget(
        goldenApp(
          variant: variant,
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway.empty(),
            ),
            todayHomeProvider.overrideWith(
              () => FakeTodayHome(samplePopulatedDay()),
            ),
            prayerHorizonProvider.overrideWith(FixedHorizon.new),
            supervisorProposalsProvider.overrideWith(
              () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
            ),
            regimenStackControllerProvider.overrideWith(
              () => FixedRegimenStackController(takenState),
            ),
          ],
          home: Scaffold(body: TodayScreen(now: fixtureNow)),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(TodayScreen),
        matchesGoldenFile(
          'goldens/regimen_today_card4_taken_${variant.name}.png',
        ),
      );
    });

    testWidgets('golden regimen_horizon_buffer_${variant.name}', (
      tester,
    ) async {
      applyVariant(tester, variant);
      final fixtureNow = DateTime(2026, 12, 16, 7, 10);
      await tester.pumpWidget(
        goldenApp(
          variant: variant,
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway.empty(),
            ),
            prayerHorizonProvider.overrideWith(FixedHorizon.new),
            supervisorProposalsProvider.overrideWith(
              () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
            ),
            regimenStackControllerProvider.overrideWith(
              () => FixedRegimenStackController(sampleBufferState()),
            ),
          ],
          home: Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(
                  LifeOSTokens.spaceMd,
                ),
                child: TemporalHorizonCard(now: fixtureNow, live: false),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(TemporalHorizonCard),
        matchesGoldenFile(
          'goldens/regimen_horizon_buffer_${variant.name}.png',
        ),
      );
    });
  }
}
