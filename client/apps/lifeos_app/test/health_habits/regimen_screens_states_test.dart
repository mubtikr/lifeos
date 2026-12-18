import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/application/lab_trends_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_buffer_activity_host.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/dose_pill.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_section_switch.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_labs_section.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import 'task303b_support.dart';
import 'task304b_support.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpRegimenTab(
    WidgetTester tester, {
    RegimenStackState? state,
    List<Object> extraOverrides = const [],
    bool arabic = false,
    bool selectRegimenTab = true,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 3200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final variant = goldenVariants[arabic ? 2 : 0];
    await tester.pumpWidget(
      goldenApp(
        home: const HealthDeepViewScreen(),
        variant: variant,
        overrides: [
          healthHabitsControllerProvider.overrideWith(
            () => FixedHealthHabitsController(samplePopulatedState()),
          ),
          if (state != null)
            regimenStackControllerProvider.overrideWith(
              () => FixedRegimenStackController(state),
            ),
          ...extraOverrides,
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    if (selectRegimenTab) {
      final label = arabic ? 'الأدوية والتحاليل' : 'Regimen & Labs';
      await tester.ensureVisible(find.text(label).first);
      await tester.tap(find.text(label).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  testWidgets('deep view shows the section switch; Overview stays default', (
    tester,
  ) async {
    await pumpRegimenTab(
      tester,
      state: sampleRegimenState(),
      selectRegimenTab: false,
    );
    expect(find.byType(HealthSectionSwitch), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.byType(RegimenLabsSection), findsNothing);
    expect(find.text('Today’s energy readiness'), findsOneWidget);
  });

  testWidgets('fresh-user empty habits state can still open Regimen & Labs', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 3200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      goldenApp(
        home: const HealthDeepViewScreen(),
        variant: goldenVariants[0],
        overrides: [
          healthHabitsControllerProvider.overrideWith(
            () => FixedHealthHabitsController(const HealthHabitsEmpty()),
          ),
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(const RegimenStackEmpty()),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(HealthSectionSwitch), findsOneWidget);
    expect(find.byType(RegimenLabsSection), findsNothing);
    await tester.tap(find.text('Regimen & Labs'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(RegimenLabsSection), findsOneWidget);
    expect(
      find.text('Add your first medication'),
      findsOneWidget,
    );
    expect(find.text('Add medication'), findsOneWidget);
  });

  testWidgets('loading face shows skeleton shimmer and the disclaimer', (
    tester,
  ) async {
    await pumpRegimenTab(tester, state: const RegimenStackLoading());
    expect(find.byType(RegimenLabsSection), findsOneWidget);
    expect(find.byType(LoadingShimmer), findsWidgets);
    expect(
      find.textContaining('Educational tracking and standard spacing checks'),
      findsOneWidget,
    );
  });

  testWidgets('empty face offers one primary CTA and the disclaimer (AC7)', (
    tester,
  ) async {
    await pumpRegimenTab(tester, state: const RegimenStackEmpty());
    expect(
      find.text('Add your first medication'),
      findsOneWidget,
    );
    expect(find.byType(LifeOsButton), findsOneWidget);
    expect(find.text('Add medication'), findsOneWidget);
    expect(
      find.textContaining('Educational tracking and standard spacing checks'),
      findsOneWidget,
    );
  });

  testWidgets('populated face renders every card and the disclaimer (AC7)', (
    tester,
  ) async {
    await pumpRegimenTab(tester, state: sampleRegimenState());
    expect(find.text('My daily medications'), findsOneWidget);
    expect(find.text('Morning, empty stomach'), findsOneWidget);
    expect(find.text('With lunch'), findsOneWidget);
    expect(find.text('Before sleep'), findsOneWidget);
    expect(find.text('Log all'), findsNWidgets(3));
    expect(find.text('Today’s times and safe spacing'), findsOneWidget);
    expect(find.text('Timing conflict alerts'), findsOneWidget);
    expect(find.text('Re-space times safely'), findsOneWidget);
    expect(find.text('Stock & refill'), findsOneWidget);
    expect(find.text('Lab results & Doctor Summary'), findsOneWidget);
    expect(find.text('Export Doctor Summary'), findsOneWidget);
    expect(find.text('Outside range'), findsOneWidget);
    expect(find.text('Within range'), findsWidgets);
    expect(
      find.textContaining('Educational tracking and standard spacing checks'),
      findsOneWidget,
    );
    // Single Dawn Gold CTA law: populated section has no gold button.
    expect(find.byType(LifeOsButton), findsNothing);
    // Every dose pill meets the 48dp touch target (Doc 01 §8-12).
    expect(
      tester.getSize(find.byType(DosePill).first).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('offline face shows the cached banner over populated content', (
    tester,
  ) async {
    final data = sampleRegimenState();
    await pumpRegimenTab(
      tester,
      state: RegimenStackOffline(
        stack: data.stack,
        regimens: data.regimens,
        labs: data.labs,
        buffer: data.buffer,
        refillDueIds: data.refillDueIds,
        labsFailed: data.labsFailed,
      ),
    );
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.text('My daily medications'), findsOneWidget);
    expect(
      find.textContaining('Educational tracking and standard spacing checks'),
      findsOneWidget,
    );
  });

  testWidgets('error face is calm and retryable with the disclaimer', (
    tester,
  ) async {
    await pumpRegimenTab(tester, state: const RegimenStackError());
    expect(find.text('Couldn’t load your medications'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.textContaining('Educational tracking and standard spacing checks'),
      findsOneWidget,
    );
  });

  testWidgets('labs fetch failure shows the labs error face inside the stack', (
    tester,
  ) async {
    await pumpRegimenTab(
      tester,
      state: sampleRegimenState(labs: [], labsFailed: true),
    );
    expect(find.text('Couldn’t load lab results'), findsOneWidget);
    expect(find.text('My daily medications'), findsOneWidget);
  });

  testWidgets('no-conflict quiet state renders when conflicts are empty', (
    tester,
  ) async {
    await pumpRegimenTab(
      tester,
      state: sampleRegimenState(
        stack: sampleDayStack(withConflict: false, withProposals: false),
      ),
    );
    expect(find.text('No conflicts between today’s times'), findsOneWidget);
    expect(find.text('Re-space times safely'), findsNothing);
  });

  testWidgets('Warm Paper Light uses dark text tokens on pills and switches', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 3200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      goldenApp(
        home: const HealthDeepViewScreen(),
        variant: goldenVariants[1],
        overrides: [
          healthHabitsControllerProvider.overrideWith(
            () => FixedHealthHabitsController(samplePopulatedState()),
          ),
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(sampleRegimenState()),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Regimen & Labs').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    // Pending dose pill text is the dark light-mode primary token (Doc 01
    // §8-15 contrast), never the near-white dark-mode token.
    final pillText = tester.widget<Text>(
      find
          .descendant(
            of: find.byType(DosePill).first,
            matching: find.byType(Text),
          )
          .first,
    );
    expect(pillText.style?.color, LifeOSTokens.textPrimaryLight);
    // The selected switch segment also uses the dark token in light mode.
    final switchWidget = tester.widget<SegmentedButton<HealthDeepViewSection>>(
      find.byType(SegmentedButton<HealthDeepViewSection>),
    );
    final style = switchWidget.style;
    expect(
      style?.foregroundColor?.resolve({WidgetState.selected}),
      LifeOSTokens.textPrimaryLight,
    );
  });

  testWidgets('RTL Arabic renders fully localized with no overflow', (
    tester,
  ) async {
    await pumpRegimenTab(tester, state: sampleRegimenState(), arabic: true);
    expect(tester.takeException(), isNull);
    final context = tester.element(find.byType(RegimenLabsSection));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('أدويتي اليومية'), findsOneWidget);
    expect(find.text('صباحاً على معدة فارغة'), findsOneWidget);
    expect(find.text('رتّب المواعيد بأمان'), findsOneWidget);
    expect(
      find.textContaining('تتبع تعليمي وفحص قياسي للتباعد فقط'),
      findsOneWidget,
    );
  });

  group('mutations through the real controller', () {
    late FakeRegimenGateway gateway;
    late FakeRegimenBufferActivityHost host;
    late CachedRegimenRepository repository;
    late List<String> haptics;

    setUp(() {
      gateway = FakeRegimenGateway();
      host = FakeRegimenBufferActivityHost();
      repository = CachedRegimenRepository(
        gateway: gateway,
        cache: MemoryHealthCache(),
      );
      haptics = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add('${call.arguments}');
            }
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Future<void> pumpLive(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(390, 3600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        goldenApp(
          home: const HealthDeepViewScreen(),
          variant: goldenVariants[0],
          overrides: [
            healthHabitsControllerProvider.overrideWith(
              () => FixedHealthHabitsController(samplePopulatedState()),
            ),
            regimenRepositoryProvider.overrideWith((ref) async => repository),
            regimenBufferActivityHostProvider.overrideWithValue(host),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.ensureVisible(find.text('Regimen & Labs').first);
      await tester.tap(find.text('Regimen & Labs').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
    }

    testWidgets('tapping a dose pill logs it with light-impact haptic', (
      tester,
    ) async {
      await pumpLive(tester);
      final pill = find.byType(DosePill).first;
      await tester.ensureVisible(pill);
      await tester.tap(pill);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(gateway.logDoseCalls, hasLength(1));
      expect(gateway.logDoseCalls.single.action, 'taken');
      expect(haptics, isNotEmpty);
    });

    testWidgets('Take all in slot logs every pending slot in the group', (
      tester,
    ) async {
      await pumpLive(tester);
      final takeAll = find.text('Log all').first;
      await tester.ensureVisible(takeAll);
      await tester.tap(takeAll);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(gateway.logDoseCalls, hasLength(1));
      expect(gateway.logDoseCalls.single.regimenId, 'reg-levo');
    });

    testWidgets('Auto-Space Safely applies every proposal anchor', (
      tester,
    ) async {
      await pumpLive(tester);
      final cta = find.text('Re-space times safely');
      await tester.ensureVisible(cta);
      await tester.tap(cta);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(gateway.anchorPatches, hasLength(2));
      expect(gateway.anchorPatches.first.proposedAnchor, 'with_main_meal');
    });

    testWidgets('Restock adds the pack size through the live route', (
      tester,
    ) async {
      await pumpLive(tester);
      final restock = find.textContaining('Restock (+').first;
      await tester.ensureVisible(restock);
      await tester.tap(restock);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(gateway.restockCalls.single.pillsAdded, 30);
    });

    testWidgets('Empty state CTA opens the Add regimen sheet and validates', (
      tester,
    ) async {
      gateway
        ..stack = const DayStackView.empty()
        ..regimens = []
        ..labs = [];
      await pumpLive(tester);
      expect(
        find.text('Add your first medication'),
        findsOneWidget,
      );
      await tester.tap(find.text('Add medication'));
      await tester.pumpAndSettle();
      expect(find.text('Add medication'), findsWidgets);
      // Save without a name → inline validation, no gateway call.
      await tester.tap(find.text('Save medication'));
      await tester.pump();
      expect(find.text('Enter the medication name'), findsOneWidget);
      expect(gateway.createRegimenCalls, isEmpty);
      // Fill the name and save.
      await tester.enterText(find.byType(TextField).first, 'Vitamin D3');
      await tester.tap(find.text('Save medication'));
      await tester.pumpAndSettle();
      expect(gateway.createRegimenCalls, hasLength(1));
      expect(gateway.createRegimenCalls.single['name'], 'Vitamin D3');
    });

    testWidgets('Add lab result sheet validates then saves', (tester) async {
      gateway.labs = [];
      await pumpLive(tester);
      final addLab = find.text('Add lab result');
      await tester.ensureVisible(addLab.first);
      await tester.tap(addLab.first);
      await tester.pumpAndSettle();
      expect(find.text('Add lab result'), findsWidgets);
      await tester.tap(find.text('Save lab result'));
      await tester.pump();
      expect(find.text('Choose a test type'), findsOneWidget);
      expect(find.text('Enter a valid number'), findsOneWidget);
      expect(gateway.createLabCalls, isEmpty);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'tsh');
      await tester.enterText(fields.at(2), '3.2000');
      await tester.tap(find.text('Save lab result'));
      await tester.pumpAndSettle();
      expect(gateway.createLabCalls, hasLength(1));
      expect(gateway.createLabCalls.single['biomarker_key'], 'tsh');
      expect(gateway.createLabCalls.single['value'], '3.2000');
    });

    testWidgets('Doctor Summary sheet shows markdown, copies, and disclaims', (
      tester,
    ) async {
      await pumpLive(tester);
      final export = find.text('Export Doctor Summary');
      await tester.ensureVisible(export);
      await tester.pumpAndSettle();
      await tester.tap(export);
      await tester.pumpAndSettle();
      expect(find.text('Doctor Summary'), findsOneWidget);
      expect(
        find.textContaining('| TSH | Thyroid Panel | 3.2 |'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Educational tracking only'),
        findsOneWidget,
      );
      await tester.tap(find.text('Copy summary'));
      await tester.pumpAndSettle();
      expect(
        find.text('Summary copied — paste it into any app'),
        findsOneWidget,
      );
    });
  });

  testWidgets('Doctor Summary sheet error face retries calmly', (tester) async {
    await pumpRegimenTab(
      tester,
      state: sampleRegimenState(),
      extraOverrides: [
        labSummaryControllerProvider.overrideWith(
          () => FixedLabSummaryController(const LabSummaryError()),
        ),
      ],
    );
    final export = find.text('Export Doctor Summary');
    await tester.ensureVisible(export);
    await tester.pumpAndSettle();
    await tester.tap(export);
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load the summary'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
