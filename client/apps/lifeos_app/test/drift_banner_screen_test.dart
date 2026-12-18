import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/data/drift_events_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'task105_support.dart';

class _StubGateway implements LaserSyncGateway {
  _StubGateway({this.context, this.failure});

  final DriftContext? context;
  final Object? failure;
  int fetches = 0;
  int startCalls = 0;
  bool startResult = true;
  String? lastMode;

  @override
  Future<DriftContext> fetchDriftContext() async {
    fetches += 1;
    if (failure != null) return Future<DriftContext>.error(failure!);
    return context!;
  }

  @override
  Future<bool> startLaser({String mode = 'standard'}) async {
    startCalls += 1;
    lastMode = mode;
    return startResult;
  }

  @override
  Future<bool> completeLaser() async => true;

  @override
  Future<bool> prayerPauseLaser() async => true;

  @override
  Future<bool> fetchPrayerAutoPause() async => true;

  @override
  Future<bool> setPrayerAutoPause(bool enabled) async => enabled;

  @override
  Future<void> setPrayerAutoPauseLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  }) async {}
}

Widget _app(
  _StubGateway gateway, {
  FakeDriftEventsGateway? events,
  Future<bool> Function()? closeTab,
  bool preview = false,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      laserSyncGatewayProvider.overrideWithValue(gateway),
      driftEventsGatewayProvider.overrideWithValue(
        events ?? FakeDriftEventsGateway(),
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
      home: preview
          ? DriftBannerScreen(
              closeTab: closeTab ?? () async => false,
              preview: true,
            )
          : Scaffold(
              body: DriftBannerScreen(
                closeTab: closeTab ?? () async => false,
              ),
            ),
    ),
  );
}

void main() {
  testWidgets(
    'renders the Anti-Vision banner while the Highlight is incomplete',
    (tester) async {
      final gateway = _StubGateway(
        context: const DriftContext(
          highlightIncomplete: true,
          highlightTitle: 'Ship the banner',
          antiVisionExcerpt: 'A doomed Tuesday',
        ),
      );
      final events = FakeDriftEventsGateway();
      await tester.pumpWidget(_app(gateway, events: events));
      await tester.pumpAndSettle();
      expect(find.byType(DriftBannerView), findsOneWidget);
      expect(find.textContaining('A doomed Tuesday'), findsOneWidget);
      expect(find.textContaining('Ship the banner'), findsOneWidget);
      expect(
        find.text('Close Tab & Resume Highlight'),
        findsOneWidget,
      );
      expect(find.text('Return to focus only'), findsOneWidget);
      expect(
        events.events.map((event) => event.type),
        contains(DriftEventType.ack),
      );
    },
  );

  testWidgets('names the drift summary and remaining Highlight time', (
    tester,
  ) async {
    final gateway = _StubGateway(
      context: DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
        antiVisionExcerpt: 'A doomed Tuesday',
        driftMinutes: 12,
        domain: 'youtube.com',
        highlightScheduledEnd: DateTime.now().add(
          const Duration(minutes: 20),
        ),
      ),
    );
    await tester.pumpWidget(_app(gateway));
    await tester.pumpAndSettle();
    expect(
      find.text('You spent 12 minutes drifting on youtube.com.'),
      findsOneWidget,
    );
    expect(find.textContaining('Highlight ends in'), findsOneWidget);
    // The live ticker is cleaned up with the tree at teardown.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('hides the banner when the Highlight is completed', (
    tester,
  ) async {
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: false,
        highlightTitle: 'Already done',
        antiVisionExcerpt: 'A doomed Tuesday',
      ),
    );
    await tester.pumpWidget(_app(gateway));
    await tester.pumpAndSettle();
    expect(find.byType(DriftBannerView), findsNothing);
    expect(find.textContaining('A doomed Tuesday'), findsNothing);
  });

  testWidgets('first-load network failure shows the Error face with Retry', (
    tester,
  ) async {
    final gateway = _StubGateway(failure: const GatewayNetwork());
    await tester.pumpWidget(_app(gateway));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorStateView), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining("isn't captured yet"), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(gateway.fetches, 2, reason: 'Retry re-fetches the context');
  });

  testWidgets('dismiss hides the banner and records the dismiss event', (
    tester,
  ) async {
    final events = FakeDriftEventsGateway();
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
        antiVisionExcerpt: 'A doomed Tuesday',
      ),
    );
    await tester.pumpWidget(_app(gateway, events: events));
    await tester.pumpAndSettle();
    expect(find.byType(DriftBannerView), findsOneWidget);

    await tester.tap(
      find.byTooltip('Dismiss the drift banner'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DriftBannerView), findsNothing);
    expect(
      events.events.map((event) => event.type),
      contains(DriftEventType.dismiss),
    );
  });

  testWidgets('close-tab failure shows a calm inline error and never resumes', (
    tester,
  ) async {
    final events = FakeDriftEventsGateway();
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
        antiVisionExcerpt: 'A doomed Tuesday',
        mode: 'deep',
        driftMinutes: 10,
        domain: 'youtube.com',
      ),
    );
    await tester.pumpWidget(
      _app(gateway, events: events, closeTab: () async => false),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Close Tab & Resume Highlight'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Couldn't close the tab — close it yourself, then return to focus.",
      ),
      findsOneWidget,
    );
    expect(gateway.startCalls, 0);
    final types = events.events.map((event) => event.type).toList();
    expect(types, isNot(contains(DriftEventType.closedTab)));
    expect(types, isNot(contains(DriftEventType.returned)));
  });

  testWidgets('successful close-tab resumes Laser and logs both events', (
    tester,
  ) async {
    final events = FakeDriftEventsGateway();
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
        antiVisionExcerpt: 'A doomed Tuesday',
        mode: 'deep',
        driftMinutes: 12,
        domain: 'youtube.com',
      ),
    );
    var closeCalls = 0;
    await tester.pumpWidget(
      _app(
        gateway,
        events: events,
        closeTab: () async {
          closeCalls += 1;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Close Tab & Resume Highlight'));
    await tester.pumpAndSettle();

    expect(closeCalls, 1);
    expect(gateway.startCalls, 1);
    expect(gateway.lastMode, 'deep');
    expect(find.text('Laser Mode resumed'), findsOneWidget);
    final types = events.events.map((event) => event.type).toList();
    expect(types, contains(DriftEventType.closedTab));
    expect(types, contains(DriftEventType.returned));
    final closed = events.events.firstWhere(
      (event) => event.type == DriftEventType.closedTab,
    );
    expect(closed.driftMinutes, 12);
    expect(closed.domain, 'youtube.com');
  });

  testWidgets('Return to focus only resumes without closing the tab', (
    tester,
  ) async {
    final events = FakeDriftEventsGateway();
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
        antiVisionExcerpt: 'A doomed Tuesday',
      ),
    );
    await tester.pumpWidget(
      _app(gateway, events: events, closeTab: () async => false),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Return to focus only'));
    await tester.pumpAndSettle();

    expect(gateway.startCalls, 1);
    expect(gateway.lastMode, 'standard');
    expect(
      events.events.map((event) => event.type),
      contains(DriftEventType.returned),
    );
    expect(
      events.events.map((event) => event.type),
      isNot(contains(DriftEventType.closedTab)),
    );
  });

  testWidgets('a failed resume shows the calm inline error', (tester) async {
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
        antiVisionExcerpt: 'A doomed Tuesday',
      ),
    )..startResult = false;
    await tester.pumpWidget(_app(gateway));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Return to focus only'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't resume Laser Mode. Try again."), findsOneWidget);
  });

  testWidgets('empty Anti-Vision shows the Empty face', (tester) async {
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
      ),
    );
    await tester.pumpWidget(_app(gateway));
    await tester.pumpAndSettle();
    expect(find.textContaining("isn't captured yet"), findsOneWidget);
    expect(find.text('Resume Highlight'), findsOneWidget);
  });

  testWidgets('preview mode renders inside a readable Scaffold', (
    tester,
  ) async {
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'Ship the banner',
        antiVisionExcerpt: 'A doomed Tuesday',
      ),
    );
    await tester.pumpWidget(_app(gateway, preview: true));
    await tester.pumpAndSettle();
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.text('Drift banner'), findsOneWidget);
    expect(find.byType(DriftBannerView), findsOneWidget);
  });

  testWidgets('preview explains when today’s Highlight is already complete', (
    tester,
  ) async {
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: false,
        highlightTitle: 'Done',
      ),
    );
    await tester.pumpWidget(_app(gateway, preview: true));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The banner appears only while today’s Highlight is incomplete.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Arabic RTL banner renders localized copy and button labels', (
    tester,
  ) async {
    final gateway = _StubGateway(
      context: const DriftContext(
        highlightIncomplete: true,
        highlightTitle: 'إطلاق اللافتة',
        antiVisionExcerpt: 'ثلاثاء لن أريده',
        driftMinutes: 12,
        domain: 'youtube.com',
      ),
    );
    await tester.pumpWidget(
      _app(gateway, locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(find.text('شرود في التركيز'), findsOneWidget);
    expect(
      find.text('أمضيت 12 دقيقة في شرود على youtube.com.'),
      findsOneWidget,
    );
    expect(
      find.text('أغلق التبويب واستأنف إنجاز اليوم'),
      findsOneWidget,
    );
    expect(find.text('العودة إلى التركيز فقط'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(DriftBannerView))),
      TextDirection.rtl,
    );
  });
}
