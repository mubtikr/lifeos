import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/fasted_buffer_pill.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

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

PrayerHorizonSnapshot _snapshot({DateTime? now}) =>
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: now ?? DateTime(2026, 12, 12, 14),
      utcOffsetSeconds: 2 * 3600,
    );

Widget _host(
  Widget child, {
  required PrayerHorizonState state,
  Locale locale = const Locale('en'),
  RegimenStackState? regimenState,
}) {
  return ProviderScope(
    overrides: [
      prayerHorizonProvider.overrideWith(() => _FakeHorizon(state)),
      regimenStackControllerProvider.overrideWith(
        () => FixedRegimenStackController(
          regimenState ?? emptyRegimenState(),
        ),
      ),
    ],
    child: MaterialApp(
      theme: LifeOsTheme.build(Brightness.dark),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  test('cityWallClock moves the device instant onto the city clock', () {
    // 12:00 UTC is 14:00 in Cairo (UTC+02:00) — the card marks that wall clock
    // so a device in another timezone still shows Cairo's prayer anchors.
    expect(
      cityWallClock(DateTime.utc(2026, 12, 12, 12), 2 * 3600),
      DateTime(2026, 12, 12, 14),
    );
  });

  testWidgets('loading state shows a geometry-matched shimmer', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerHorizonProvider.overrideWith(_PendingHorizon.new),
        ],
        child: MaterialApp(
          theme: LifeOsTheme.build(Brightness.dark),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: TemporalHorizonCard()),
          ),
        ),
      ),
    );
    expect(find.byType(LoadingShimmer), findsWidgets);
  });

  testWidgets('empty state guides and opens the city picker', (tester) async {
    await tester.pumpWidget(
      _host(const TemporalHorizonCard(), state: const PrayerHorizonEmpty()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Light up your horizon.'), findsOneWidget);
    await tester.tap(find.text('Choose city'));
    await tester.pumpAndSettle();
    expect(find.text('Your city'), findsOneWidget);
  });

  testWidgets('populated state renders the strip, countdown and city', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        TemporalHorizonCard(now: DateTime(2026, 12, 12, 14)),
        state: PrayerHorizonPopulated(_snapshot()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TemporalHorizonStrip), findsOneWidget);
    expect(find.byType(AwakeCountdown), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('You are here|أنت هنا')),
      findsOneWidget,
    );
    expect(find.text('Cairo'), findsOneWidget);
  });

  testWidgets('offline state adds the muted cached banner', (tester) async {
    await tester.pumpWidget(
      _host(
        TemporalHorizonCard(isOffline: true, now: DateTime(2026, 12, 12, 14)),
        state: PrayerHorizonPopulated(_snapshot()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.byType(TemporalHorizonStrip), findsOneWidget);
  });

  testWidgets('error state is calm, human and retryable', (tester) async {
    await tester.pumpWidget(
      _host(
        const TemporalHorizonCard(),
        state: const PrayerHorizonFailureState(
          PrayerHorizonFailure.polarDayNight,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prayer times could not be calculated.'), findsOneWidget);
    expect(
      find.text(
        'The sun does not reach the required twilight angle here today.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ErrorStateView), findsOneWidget);
  });

  testWidgets('card renders under RTL with Arabic copy without overflow', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        TemporalHorizonCard(now: DateTime(2026, 12, 12, 14)),
        state: PrayerHorizonPopulated(_snapshot()),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final context = tester.element(find.byType(TemporalHorizonCard));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('القاهرة'), findsOneWidget);
  });

  testWidgets('fasted buffer pill counts down and hides at the safe minute', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        TemporalHorizonCard(
          now: DateTime(2026, 12, 16, 7, 10),
          live: false,
        ),
        state: PrayerHorizonPopulated(
          _snapshot(now: DateTime(2026, 12, 16, 7, 10)),
        ),
        regimenState: sampleBufferState(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FastedBufferPill), findsOneWidget);
    expect(
      find.text('Fasted window · Coffee or food is safe after 35 min'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp('Fasted window after Levothyroxine'),
      ),
      findsOneWidget,
    );

    // At 07:45 the buffer has elapsed: the pill disappears.
    await tester.pumpWidget(
      _host(
        TemporalHorizonCard(
          now: DateTime(2026, 12, 16, 7, 45),
          live: false,
        ),
        state: PrayerHorizonPopulated(
          _snapshot(now: DateTime(2026, 12, 16, 7, 45)),
        ),
        regimenState: sampleBufferState(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Fasted window'), findsNothing);
  });

  testWidgets('no buffer pill renders when no fasted dose was logged', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        TemporalHorizonCard(now: DateTime(2026, 12, 16, 7, 10), live: false),
        state: PrayerHorizonPopulated(_snapshot()),
        regimenState: emptyRegimenState(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FastedBufferPill), findsNothing);
  });

  testWidgets('Today Home stays within the four-card cap (Doc 01 §8-13)', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway.empty(),
          ),
          prayerHorizonProvider.overrideWith(
            () => _FakeHorizon(PrayerHorizonPopulated(_snapshot())),
          ),
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(emptyRegimenState()),
          ),
          todayHomeProvider.overrideWith(
            () => FakeTodayHome(samplePopulatedDay()),
          ),
          supervisorProposalsProvider.overrideWith(
            () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
          ),
        ],
        child: MaterialApp(
          theme: LifeOsTheme.build(Brightness.dark),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: TodayScreen(now: fixtureNow)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TemporalHorizonCard), findsOneWidget);
    expect(find.byType(LifeOsSurface).evaluate().length, lessThanOrEqualTo(4));
  });
}
