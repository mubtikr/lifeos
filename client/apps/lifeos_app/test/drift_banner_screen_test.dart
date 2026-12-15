import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

class _StubGateway implements LaserSyncGateway {
  _StubGateway({this.context, this.failure});

  final DriftContext? context;
  final Object? failure;
  int fetches = 0;

  @override
  Future<DriftContext> fetchDriftContext() async {
    fetches += 1;
    if (failure != null) return Future<DriftContext>.error(failure!);
    return context!;
  }

  @override
  Future<bool> startLaser({String mode = 'standard'}) async => true;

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

Widget _app(_StubGateway gateway) {
  return ProviderScope(
    overrides: [laserSyncGatewayProvider.overrideWithValue(gateway)],
    child: MaterialApp(
      theme: LifeOsTheme.build(Brightness.dark),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: DriftBannerScreen(closeTab: () async => false),
    ),
  );
}

void main() {
  testWidgets(
    'renders the Anti-Vision banner while the Highlight is incomplete',
    (
      tester,
    ) async {
      final gateway = _StubGateway(
        context: const DriftContext(
          highlightIncomplete: true,
          highlightTitle: 'Ship the banner',
          antiVisionExcerpt: 'A doomed Tuesday',
        ),
      );
      await tester.pumpWidget(_app(gateway));
      await tester.pumpAndSettle();
      expect(find.byType(DriftBannerView), findsOneWidget);
      expect(find.textContaining('A doomed Tuesday'), findsOneWidget);
      expect(find.textContaining('Ship the banner'), findsOneWidget);
      expect(
        find.text('Close Tab & Resume Highlight'),
        findsOneWidget,
      );
    },
  );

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
    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining("isn't captured yet"), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(gateway.fetches, 2, reason: 'Retry re-fetches the context');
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
}
