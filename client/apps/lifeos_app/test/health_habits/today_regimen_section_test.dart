import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_buffer_activity_host.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/dose_pill.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_slot_section.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/hero_highlight_card.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import '../sensory/sensory_support.dart';
import '../supervisor_support.dart';
import '../task103b_support.dart';
import 'task303b_support.dart';
import 'task304b_support.dart';

Widget _wrap(
  TodayHomeState today, {
  List<Object> overrides = const [],
  Locale locale = const Locale('en'),
}) => ProviderScope(
  overrides: [
    sensoryGatewayProvider.overrideWithValue(
      FakeSensoryGateway.empty(),
    ),
    todayHomeProvider.overrideWith(() => FakeTodayHome(today)),
    prayerHorizonProvider.overrideWith(FixedHorizon.new),
    supervisorProposalsProvider.overrideWith(
      () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
    ),
    ...overrides.cast(),
  ],
  child: MaterialApp(
    theme: LifeOsTheme.build(Brightness.dark),
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: TodayScreen(now: fixtureNow)),
  ),
);

int _topLevelCards(WidgetTester tester) =>
    find.byType(LifeOsSurface).evaluate().length +
    find.byType(HeroHighlightCard).evaluate().length;

void main() {
  setUpAll(loadAppFonts);

  void tallViewport(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(390, 2200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Card 4 renders grouped slots and keeps the four-card cap', (
    tester,
  ) async {
    tallViewport(tester);
    await tester.pumpWidget(
      _wrap(
        sampleDayWithTriage(),
        overrides: [
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(sampleRegimenState()),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RegimenSlotSection), findsOneWidget);
    expect(find.text('Today’s medication'), findsOneWidget);
    expect(find.text('Morning, empty stomach'), findsOneWidget);
    expect(find.text('With lunch'), findsOneWidget);
    expect(find.text('Before sleep'), findsOneWidget);
    expect(find.byType(DosePill), findsNWidgets(3));
    expect(_topLevelCards(tester), lessThanOrEqualTo(4));
    // Exactly four top-level cards remain (3 LifeOsSurfaces + the hero).
    expect(_topLevelCards(tester), 4);
  });

  testWidgets('empty stack leaves Card 4 visually self-hidden', (tester) async {
    tallViewport(tester);
    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        overrides: [
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(emptyRegimenState()),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Today’s medication'), findsNothing);
    expect(find.byType(DosePill), findsNothing);
    expect(_topLevelCards(tester), lessThanOrEqualTo(4));
  });

  testWidgets('error state is calm with one-tap retry inside Card 4', (
    tester,
  ) async {
    tallViewport(tester);
    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        overrides: [
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(const RegimenStackError()),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load your medications'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(_topLevelCards(tester), lessThanOrEqualTo(4));
  });

  testWidgets('taken fasted dose shows its exact timestamp on the pill', (
    tester,
  ) async {
    tallViewport(tester);
    final taken = sampleSlot(
      status: DoseStatus.taken,
      takenAt: DateTime(2026, 12, 16, 7, 5),
    );
    final stack = DayStackView(
      date: '2026-12-16',
      disclaimer: 'Educational only',
      slots: [taken],
      conflicts: const [],
      proposals: const [],
      rippleShifts: const [],
    );
    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        overrides: [
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(
              RegimenStackPopulated(
                stack: stack,
                regimens: sampleRegimens(),
                labs: const [],
                buffer: null,
                refillDueIds: const {},
                labsFailed: false,
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Levothyroxine · Taken · 07:05'), findsOneWidget);
    // A taken pill is inert: no Take all remains for that group.
    expect(find.text('Log all'), findsNothing);
  });

  testWidgets('Take all in slot fan-outs and fires the light-impact haptic', (
    tester,
  ) async {
    tallViewport(tester);
    final gateway = FakeRegimenGateway();
    final host = FakeRegimenBufferActivityHost();
    final repository = CachedRegimenRepository(
      gateway: gateway,
      cache: MemoryHealthCache(),
    );
    final haptics = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add('${call.arguments}');
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        overrides: [
          regimenRepositoryProvider.overrideWith((ref) async => repository),
          regimenBufferActivityHostProvider.overrideWithValue(host),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final takeAll = find.text('Log all').first;
    await tester.ensureVisible(takeAll);
    await tester.tap(takeAll);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(gateway.logDoseCalls, hasLength(1));
    expect(gateway.logDoseCalls.single.action, 'taken');
    expect(haptics, isNotEmpty);
    expect(host.starts, hasLength(1));
  });

  testWidgets('RTL Arabic shows localized group labels in Card 4', (
    tester,
  ) async {
    tallViewport(tester);
    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        locale: const Locale('ar'),
        overrides: [
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(sampleRegimenState()),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('أدويتك اليوم'), findsOneWidget);
    expect(find.text('صباحاً على معدة فارغة'), findsOneWidget);
    expect(find.text('سجّل الكل'), findsWidgets);
  });
}
