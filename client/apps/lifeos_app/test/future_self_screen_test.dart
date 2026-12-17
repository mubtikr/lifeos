import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/data/future_self_cache_store.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/presentation/future_self_screen.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'future_self/future_self_support.dart';
import 'golden_shared.dart';
import 'task103b_support.dart';

Widget _screen({
  required FakeFutureSelfGateway gateway,
  MemoryFutureSelfCache? cache,
}) => goldenApp(
  home: const FutureSelfScreen(),
  variant: goldenVariants.first,
  overrides: [
    futureSelfGatewayProvider.overrideWithValue(gateway),
    futureSelfCacheStoreProvider.overrideWith(
      (ref) async => cache ?? MemoryFutureSelfCache(),
    ),
    filmstripProvider.overrideWith(
      () => FakeFilmstrip(FilmstripPopulated(slots: sampleWeek().slots)),
    ),
  ],
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('populated Future Self renders North Star, Goal Tree and coach', (
    tester,
  ) async {
    applyVariant(tester, goldenVariants.first, surface: const Size(390, 2600));
    final gateway = FakeFutureSelfGateway(snapshot: sampleSnapshot());
    await tester.pumpWidget(_screen(gateway: gateway));
    await tester.pumpAndSettle();

    expect(find.text('North Star'), findsOneWidget);
    expect(find.text('Vision'), findsOneWidget);
    expect(find.text('Anti-Vision'), findsOneWidget);
    expect(find.text('Goal Tree'), findsOneWidget);
    expect(find.text('Ship the LifeOS System 2 gateway'), findsOneWidget);
    expect(find.text('Coach'), findsOneWidget);
    expect(find.text('Message your coach'), findsOneWidget);
  });

  testWidgets('empty face renders exact guidance copy and one CTA', (
    tester,
  ) async {
    final gateway = FakeFutureSelfGateway(snapshot: emptySnapshot);
    await tester.pumpWidget(_screen(gateway: gateway));
    await tester.pumpAndSettle();
    expect(
      find.text('Your Future Self starts with one sentence.'),
      findsOneWidget,
    );
    expect(find.text('Refresh'), findsOneWidget);
  });

  testWidgets('server failure renders calm error copy with 1-tap Retry', (
    tester,
  ) async {
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      failure: const FutureSelfFailure('down'),
    );
    await tester.pumpWidget(_screen(gateway: gateway));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load your Future Self"), findsOneWidget);
    expect(
      find.text(
        "The coach couldn't respond. Check your connection and try again.",
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(gateway.snapshotCalls, 2);
  });

  testWidgets('offline with cache renders the muted Offline banner over data', (
    tester,
  ) async {
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      failure: const FutureSelfFailure(
        'down',
        kind: FutureSelfFailureKind.offline,
      ),
    );
    final cache = MemoryFutureSelfCache()
      ..values['snapshot'] =
          '{"anti_vision":"x","vision_statements":["v"],'
          '"goals":[]}'
      ..values['thread'] = '[]';
    await tester.pumpWidget(_screen(gateway: gateway, cache: cache));
    await tester.pumpAndSettle();
    expect(find.text('Showing saved data — reconnecting…'), findsOneWidget);
    expect(find.text('North Star'), findsOneWidget);
  });

  testWidgets('sending a chat message renders the coach reply cards', (
    tester,
  ) async {
    applyVariant(tester, goldenVariants.first, surface: const Size(390, 3000));
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      reply: sampleCoachReply(),
    );
    await tester.pumpWidget(_screen(gateway: gateway));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('future-self-coach-input')),
      'How did my week look?',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('future-self-coach-send')),
    );
    await tester.pumpAndSettle();

    expect(gateway.sentMessages, ['How did my week look?']);
    expect(find.text('How did my week look?'), findsOneWidget);
    expect(
      find.text('Here is your plan and this week’s review.'),
      findsOneWidget,
    );
    expect(find.text('Acquisition ROI'), findsOneWidget);
    expect(find.text('Weekly Life Review'), findsOneWidget);
    expect(find.text('MCP tool approval'), findsOneWidget);
  });
}
