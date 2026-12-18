import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/native_widget_host.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/hero_highlight_card.dart';
import 'package:lifeos_app/features/today/presentation/widgets/pending_triage_banner.dart';
import 'package:lifeos_app/features/today/presentation/widgets/quick_capture_fab.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';
import 'task104_support.dart';

Widget _wrap(
  TodayHomeState state, {
  List<Override> overrides = const [],
  SupervisorProposalsState supervisor = const SupervisorProposalsEmpty(),
}) => ProviderScope(
  overrides: [
    sensoryGatewayProvider.overrideWithValue(
      FakeSensoryGateway.empty(),
    ),
    todayHomeProvider.overrideWith(() => FakeTodayHome(state)),
    prayerHorizonProvider.overrideWith(FixedHorizon.new),
    regimenStackControllerProvider.overrideWith(
      () => FixedRegimenStackController(emptyRegimenState()),
    ),
    supervisorProposalsProvider.overrideWith(
      () => FixedSupervisorProposals(supervisor),
    ),
    ...overrides,
  ],
  child: MaterialApp(
    theme: LifeOsTheme.build(Brightness.dark),
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: TodayScreen(now: fixtureNow)),
  ),
);

/// Every top-level card: the three `LifeOsSurface`s plus the hero container.
int _topLevelCards(WidgetTester tester) =>
    find.byType(LifeOsSurface).evaluate().length +
    find.byType(HeroHighlightCard).evaluate().length;

void main() {
  // A tall viewport builds every lazy ListView card so the cap is counted
  // over the whole screen, not just the first paint.
  void tallViewport(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(390, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('populated shows four cards at most and one gold CTA', (
    tester,
  ) async {
    tallViewport(tester);
    await tester.pumpWidget(_wrap(sampleDayWithTriage()));
    await tester.pumpAndSettle();
    expect(_topLevelCards(tester), 4);
    expect(find.text('Enter Laser Mode'), findsOneWidget);
    // AC1: exactly one primary (Dawn Gold) CTA per viewport.
    expect(find.byType(LifeOsButton), findsOneWidget);
  });

  testWidgets('a day without triage renders three cards', (tester) async {
    await tester.pumpWidget(_wrap(samplePopulatedDay()));
    await tester.pumpAndSettle();
    expect(_topLevelCards(tester), 3);
    expect(find.text('Pending triage'), findsNothing);
  });

  testWidgets('empty day offers Plan today as the single gold CTA', (
    tester,
  ) async {
    tallViewport(tester);
    await tester.pumpWidget(_wrap(const TodayHomeEmpty()));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(LifeOsButton, 'Plan today'),
      findsOneWidget,
    );
    expect(find.byType(LifeOsButton), findsOneWidget);
    expect(_topLevelCards(tester), lessThanOrEqualTo(4));
  });

  testWidgets('offline keeps the saved day and shows the banner', (
    tester,
  ) async {
    tallViewport(tester);
    await tester.pumpWidget(_wrap(const TodayHomeOffline()));
    await tester.pumpAndSettle();
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.byType(LifeOsButton), findsOneWidget);
    expect(_topLevelCards(tester), lessThanOrEqualTo(4));
  });

  testWidgets('loading renders calm shimmer skeletons', (tester) async {
    await tester.pumpWidget(_wrap(const TodayHomeLoading()));
    await tester.pump();
    expect(find.byType(LoadingShimmer), findsWidgets);
  });

  testWidgets('error renders calm copy and a retry', (tester) async {
    await tester.pumpWidget(_wrap(const TodayHomeError()));
    await tester.pumpAndSettle();
    expect(find.text("We couldn't load your day. Try again."), findsOne);
    expect(find.text('Retry'), findsOneWidget);
    expect(_topLevelCards(tester), 1);
  });

  testWidgets('triage banner expands to its rows', (tester) async {
    tallViewport(tester);
    await tester.pumpWidget(_wrap(sampleDayWithTriage()));
    await tester.pumpAndSettle();
    expect(find.text('2 Finance items to confirm'), findsNothing);
    await tester.tap(find.text('Pending triage'));
    await tester.pumpAndSettle();
    expect(find.text('2 Finance items to confirm'), findsOneWidget);
  });

  testWidgets('the hero shows the Highlight window in local time', (
    tester,
  ) async {
    tallViewport(tester);
    final startUtc = DateTime.utc(2026, 12, 12, 16);
    final endUtc = DateTime.utc(2026, 12, 12, 17, 30);
    String hhmm(DateTime value) {
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(value.hour)}:${two(value.minute)}';
    }

    await tester.pumpWidget(
      _wrap(
        TodayHomePopulated(
          highlight: sampleHighlight(
            scheduledStart: startUtc,
            scheduledEnd: endUtc,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The API sends +00:00; the card must render the wall-clock window.
    expect(
      find.text('${hhmm(startUtc.toLocal())}\u2013${hhmm(endUtc.toLocal())}'),
      findsOneWidget,
    );
  });

  testWidgets('every state stays within the four-card cap', (tester) async {
    final states = <TodayHomeState>[
      const TodayHomeLoading(),
      const TodayHomeEmpty(),
      samplePopulatedDay(),
      sampleDayWithTriage(),
      const TodayHomeOffline(),
      const TodayHomeError(),
    ];
    tallViewport(tester);
    for (final state in states) {
      await tester.pumpWidget(_wrap(state));
      // Fixed pumps: the loading shimmer never settles, and the card count
      // needs no further animation frames.
      await tester.pump(const Duration(milliseconds: 350));
      expect(_topLevelCards(tester), lessThanOrEqualTo(4));
    }
  });

  testWidgets(
    'supervisor proposals render inside the triage banner and keep the cap',
    (
      tester,
    ) async {
      tallViewport(tester);
      await tester.pumpWidget(
        _wrap(samplePopulatedDay(), supervisor: samplePopulated()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PendingTriageBanner), findsOneWidget);
      expect(_topLevelCards(tester), 4);
      expect(find.byType(LifeOsButton), findsOneWidget);
      await tester.tap(find.text('Pending triage'));
      await tester.pumpAndSettle();
      expect(find.text('2 schedule proposals to review'), findsOneWidget);
    },
  );

  testWidgets(
    'triage rows and supervisor proposals share the single banner card',
    (
      tester,
    ) async {
      tallViewport(tester);
      await tester.pumpWidget(
        _wrap(
          sampleDayWithTriage(),
          supervisor: samplePopulated(proposals: [sampleProposal()]),
        ),
      );
      await tester.pumpAndSettle();
      expect(_topLevelCards(tester), 4);
      await tester.tap(find.text('Pending triage'));
      await tester.pumpAndSettle();
      expect(find.text('2 Finance items to confirm'), findsOneWidget);
      expect(find.text('1 schedule proposal to review'), findsOneWidget);
    },
  );

  testWidgets(
    'every state stays within the four-card cap with supervisor proposals',
    (
      tester,
    ) async {
      final states = <TodayHomeState>[
        const TodayHomeLoading(),
        const TodayHomeEmpty(),
        samplePopulatedDay(),
        sampleDayWithTriage(),
        const TodayHomeOffline(),
        const TodayHomeError(),
      ];
      tallViewport(tester);
      for (final state in states) {
        // Fresh scope per state so the keep-alive provider picks the override.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.pumpWidget(
          _wrap(state, supervisor: samplePopulated()),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(_topLevelCards(tester), lessThanOrEqualTo(4));
      }
    },
  );

  testWidgets('the supervisor banner counts only pending proposals', (
    tester,
  ) async {
    tallViewport(tester);
    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        supervisor: samplePopulated(
          proposals: [
            sampleProposal(),
            sampleProposal(id: 'approved-1', status: 'approved'),
            sampleProposal(id: 'dismissed-1', status: 'dismissed'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending triage'));
    await tester.pumpAndSettle();
    expect(find.text('1 schedule proposal to review'), findsOneWidget);
  });

  testWidgets('the supervisor row opens the proposal sheet', (tester) async {
    tallViewport(tester);
    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        supervisor: samplePopulated(proposals: [sampleProposal()]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending triage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 schedule proposal to review'));
    await tester.pumpAndSettle();
    expect(find.text('Schedule proposals'), findsOneWidget);
    expect(find.text('Approve & Add to Calendar'), findsOneWidget);
  });

  testWidgets('tapping Enter Laser Mode invokes the laser controller', (
    tester,
  ) async {
    tallViewport(tester);
    final gateway = FakeLaserGateway();
    final host = FakeWidgetHost();
    await tester.pumpWidget(
      _wrap(
        samplePopulatedDay(),
        overrides: [
          timeFocusGatewayProvider.overrideWithValue(gateway),
          nativeWidgetHostProvider.overrideWithValue(host),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter Laser Mode'));
    await tester.pumpAndSettle();
    expect(gateway.toggleCalls, hasLength(1));
    expect(host.starts, hasLength(1));
    expect(host.starts.single.title, 'Ship the Today Home');
  });

  testWidgets('quick capture laser action invokes the laser controller', (
    tester,
  ) async {
    final gateway = FakeLaserGateway();
    final host = FakeWidgetHost();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway.empty(),
          ),
          todayHomeProvider.overrideWith(
            () => FakeTodayHome(samplePopulatedDay()),
          ),
          prayerHorizonProvider.overrideWith(FixedHorizon.new),
          timeFocusGatewayProvider.overrideWithValue(gateway),
          nativeWidgetHostProvider.overrideWithValue(host),
        ],
        child: MaterialApp(
          theme: LifeOsTheme.build(Brightness.dark),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                // In the app shell Today Home keeps this provider resolved.
                ref.watch(todayHomeProvider);
                return const QuickCaptureSheet();
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start laser session'));
    await tester.pumpAndSettle();
    expect(gateway.toggleCalls, hasLength(1));
    expect(host.starts, hasLength(1));
  });
}
