import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/data/future_self_cache_store.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/presentation/future_self_screen.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'future_self/future_self_support.dart';
import 'golden_shared.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

Widget _screen({
  required FakeFutureSelfGateway gateway,
  MemoryFutureSelfCache? cache,
  SupervisorProposalsState supervisor = const SupervisorProposalsEmpty(),
  GoldenVariant? variant,
}) => goldenApp(
  home: const FutureSelfScreen(),
  variant: variant ?? goldenVariants.first,
  overrides: [
    futureSelfGatewayProvider.overrideWithValue(gateway),
    futureSelfCacheStoreProvider.overrideWith(
      (ref) async => cache ?? MemoryFutureSelfCache(),
    ),
    filmstripProvider.overrideWith(
      () => FakeFilmstrip(FilmstripPopulated(slots: sampleWeek().slots)),
    ),
    supervisorProposalsProvider.overrideWith(
      () => FixedSupervisorProposals(supervisor),
    ),
    mcpBoundProgressProvider.overrideWith((ref) async => const []),
  ],
);

/// Live Supervisor controller (fake gateway + in-memory cache) so card
/// actions execute the real controller path.
Widget _liveScreen({
  required FakeFutureSelfGateway gateway,
  required FakeSupervisorGateway supervisorGateway,
  required ScopedCacheStore store,
}) => goldenApp(
  home: const FutureSelfScreen(),
  variant: goldenVariants.first,
  overrides: [
    futureSelfGatewayProvider.overrideWithValue(gateway),
    futureSelfCacheStoreProvider.overrideWith(
      (ref) async => MemoryFutureSelfCache(),
    ),
    filmstripProvider.overrideWith(
      () => FakeFilmstrip(FilmstripPopulated(slots: sampleWeek().slots)),
    ),
    supervisorGatewayProvider.overrideWithValue(supervisorGateway),
    scopedCacheStoreProvider.overrideWith((ref) async => store),
    mcpBoundProgressProvider.overrideWith((ref) async => const []),
  ],
);

/// Drives one coach turn so the card-bearing reply renders.
Future<void> _sendCoachTurn(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey<String>('future-self-coach-input')),
    'How did my week look?',
  );
  await tester.tap(
    find.byKey(const ValueKey<String>('future-self-coach-send')),
  );
  await tester.pumpAndSettle();
}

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
    expect(find.text('Write your North Star'), findsOneWidget);
    expect(find.text('Refresh'), findsNothing);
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
        "Couldn't load your data. Check your connection and try again.",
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

  testWidgets('bound proposal card shows slot, rationale and three actions', (
    tester,
  ) async {
    applyVariant(tester, goldenVariants.first, surface: const Size(390, 3000));
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      reply: sampleCoachReply(),
    );
    await tester.pumpWidget(
      _screen(gateway: gateway, supervisor: sampleCoachSupervisorState()),
    );
    await tester.pumpAndSettle();
    await _sendCoachTurn(tester);

    expect(find.text('Shift deep work'), findsOneWidget);
    expect(find.textContaining('10:00–11:00'), findsOneWidget);
    expect(
      find.text('Move the 9:00 block to 10:00 on Tuesday.'),
      findsOneWidget,
    );
    expect(find.text('Approve & Add to Calendar'), findsOneWidget);
    expect(find.text('Shift Time'), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);
    expect(find.text('Review in Today'), findsNothing);
  });

  testWidgets('bound proposal card actions run through the shared controller', (
    tester,
  ) async {
    applyVariant(tester, goldenVariants.first, surface: const Size(390, 3200));
    final store = await memoryScopedStore();
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      reply: sampleCoachReply(),
    );
    final supervisorGateway = FakeSupervisorGateway(
      pending: [
        sampleProposal(
          id: 'coach-proposal-1',
          title: 'Shift deep work',
          sourceModule: 'ai_coach',
          start: DateTime(2026, 12, 17, 10),
          end: DateTime(2026, 12, 17, 11),
        ),
      ],
    );
    await tester.pumpWidget(
      _liveScreen(
        gateway: gateway,
        supervisorGateway: supervisorGateway,
        store: store,
      ),
    );
    await tester.pumpAndSettle();
    await _sendCoachTurn(tester);

    await tester.tap(find.text('Approve & Add to Calendar'));
    await tester.pumpAndSettle();
    expect(supervisorGateway.approveCalls, ['coach-proposal-1']);
    // The approved proposal leaves the pending queue, so the card unbinds.
    expect(find.text('Approve & Add to Calendar'), findsNothing);
    expect(find.text('Review in Today'), findsOneWidget);
  });

  testWidgets('bound proposal card disables its actions while busy', (
    tester,
  ) async {
    applyVariant(tester, goldenVariants.first, surface: const Size(390, 3000));
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      reply: sampleCoachReply(),
    );
    await tester.pumpWidget(
      _screen(
        gateway: gateway,
        supervisor: samplePopulated(
          proposals: [
            sampleProposal(
              id: 'coach-proposal-1',
              title: 'Shift deep work',
              sourceModule: 'ai_coach',
              start: DateTime(2026, 12, 17, 10),
              end: DateTime(2026, 12, 17, 11),
            ),
          ],
          actionInFlight: 'coach-proposal-1',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _sendCoachTurn(tester);

    final approve = tester.widget<LifeOsButton>(
      find.widgetWithText(LifeOsButton, 'Approve & Add to Calendar'),
    );
    expect(approve.onPressed, isNull);
    final shift = tester.widget<LifeOsTextButton>(
      find.widgetWithText(LifeOsTextButton, 'Shift Time'),
    );
    expect(shift.onPressed, isNull);
    final dismiss = tester.widget<LifeOsTextButton>(
      find.widgetWithText(LifeOsTextButton, 'Dismiss'),
    );
    expect(dismiss.onPressed, isNull);
  });

  testWidgets('bound proposal card failure keeps the card with calm error', (
    tester,
  ) async {
    applyVariant(tester, goldenVariants.first, surface: const Size(390, 3200));
    final store = await memoryScopedStore();
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      reply: sampleCoachReply(),
    );
    final supervisorGateway = FakeSupervisorGateway(
      pending: [
        sampleProposal(
          id: 'coach-proposal-1',
          title: 'Shift deep work',
          sourceModule: 'ai_coach',
          start: DateTime(2026, 12, 17, 10),
          end: DateTime(2026, 12, 17, 11),
        ),
      ],
    )..actionFailure = const SupervisorFailure('down');
    await tester.pumpWidget(
      _liveScreen(
        gateway: gateway,
        supervisorGateway: supervisorGateway,
        store: store,
      ),
    );
    await tester.pumpAndSettle();
    await _sendCoachTurn(tester);

    await tester.tap(find.text('Approve & Add to Calendar'));
    await tester.pumpAndSettle();
    expect(supervisorGateway.approveCalls, ['coach-proposal-1']);
    expect(
      find.text('That action didn’t go through. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Approve & Add to Calendar'), findsOneWidget);
  });

  testWidgets('bound proposal card renders Arabic action copy in RTL', (
    tester,
  ) async {
    applyVariant(
      tester,
      goldenVariants[2],
      surface: const Size(390, 3000),
    );
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      reply: sampleCoachReply(),
    );
    await tester.pumpWidget(
      _screen(
        gateway: gateway,
        supervisor: sampleCoachSupervisorState(),
        variant: goldenVariants[2],
      ),
    );
    await tester.pumpAndSettle();
    await _sendCoachTurn(tester);

    expect(find.text('موافقة وإضافة إلى التقويم'), findsOneWidget);
    expect(find.text('تغيير الوقت'), findsOneWidget);
    expect(find.text('تجاهل'), findsOneWidget);
    expect(find.text('Approve & Add to Calendar'), findsNothing);
  });

  testWidgets(
    'unbound card keeps the calm note and Review in Today opens the sheet',
    (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(390, 3000),
      );
      final gateway = FakeFutureSelfGateway(
        snapshot: sampleSnapshot(),
        reply: sampleCoachReply(),
      );
      await tester.pumpWidget(_screen(gateway: gateway));
      await tester.pumpAndSettle();
      await _sendCoachTurn(tester);

      expect(find.text('Shift deep work'), findsOneWidget);
      expect(
        find.text('Changes only apply after your approval.'),
        findsOneWidget,
      );
      expect(find.text('Review in Today'), findsOneWidget);
      expect(find.text('Approve & Add to Calendar'), findsNothing);

      await tester.tap(find.text('Review in Today'));
      await tester.pumpAndSettle();
      expect(find.text('Schedule proposals'), findsOneWidget);
      expect(find.text('No schedule proposals right now'), findsOneWidget);
    },
  );
}
