import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:lifeos_app/features/today/presentation/widgets/supervisor_triage_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

Widget _sheetHome() => const Scaffold(
  body: Align(
    alignment: AlignmentDirectional.bottomCenter,
    child: SupervisorTriageSheet(),
  ),
);

Widget _fixed(SupervisorProposalsState state) => goldenApp(
  variant: goldenVariants.first,
  overrides: [
    supervisorProposalsProvider.overrideWith(
      () => FixedSupervisorProposals(state),
    ),
  ],
  home: _sheetHome(),
);

Widget _live(
  FakeSupervisorGateway gateway,
  ScopedCacheStore store,
) => goldenApp(
  variant: goldenVariants.first,
  overrides: [
    supervisorGatewayProvider.overrideWithValue(gateway),
    scopedCacheStoreProvider.overrideWith((ref) async => store),
  ],
  home: _sheetHome(),
);

void main() {
  testWidgets('loading face renders a calm obsidian shimmer', (tester) async {
    await tester.pumpWidget(
      goldenApp(
        variant: goldenVariants.first,
        overrides: [
          supervisorProposalsProvider.overrideWith(
            PendingSupervisorProposals.new,
          ),
        ],
        home: _sheetHome(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(LoadingShimmer), findsWidgets);
    expect(find.text('Loading schedule proposals…'), findsOneWidget);
  });

  testWidgets('empty face renders guidance and the single gold Rebalance CTA', (
    tester,
  ) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway(
      pending: [],
      rebalanceResult: const RebalancePlanView(triggered: false),
    );
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    expect(find.text('No schedule proposals right now'), findsOneWidget);
    expect(
      find.text(
        'The Supervisor proposes times when your actions need a slot — '
        'nothing is waiting on you.',
      ),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(LifeOsButton, 'Rebalance my day'),
      findsOneWidget,
    );
    expect(find.byType(LifeOsButton), findsOneWidget);

    await tester.tap(find.text('Rebalance my day'));
    await tester.pumpAndSettle();
    expect(gateway.rebalanceCalls, 1);
    expect(
      find.text('Nothing to rebalance — today still fits.'),
      findsOneWidget,
    );
  });

  testWidgets('populated face shows one card at a time and one gold CTA', (
    tester,
  ) async {
    await tester.pumpWidget(_fixed(samplePopulated()));
    await tester.pumpAndSettle();
    expect(find.text('Schedule Car Oil Change & Inspection'), findsOneWidget);
    expect(find.text('Deep work: draft the Q1 plan'), findsNothing);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.textContaining('16:15–17:15'), findsOneWidget);
    expect(
      find.text('Post-Asr free gap · low cognitive energy needed.'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(LifeOsButton, 'Approve & Add to Calendar'),
      findsOneWidget,
    );
    expect(find.byType(LifeOsButton), findsOneWidget);
    expect(find.text('Shift Time'), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);
    expect(find.text('1-tap Rebalance'), findsOneWidget);
  });

  testWidgets('approve removes the card and advances to the next proposal', (
    tester,
  ) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve & Add to Calendar'));
    await tester.pumpAndSettle();
    expect(gateway.approveCalls, ['proposal-1']);
    expect(find.text('Deep work: draft the Q1 plan'), findsOneWidget);
    expect(find.text('Schedule Car Oil Change & Inspection'), findsNothing);
    expect(find.text('1 of 1'), findsOneWidget);
  });

  testWidgets('shift and dismiss call the shared controller from the sheet', (
    tester,
  ) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shift Time'));
    await tester.pumpAndSettle();
    expect(gateway.shiftCalls, ['proposal-1']);

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(gateway.dismissCalls, hasLength(1));
  });

  testWidgets('swiping a card away dismisses the proposal', (tester) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('supervisor-dismiss-proposal-1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(gateway.dismissCalls, ['proposal-1']);
    expect(find.text('Deep work: draft the Q1 plan'), findsOneWidget);
  });

  testWidgets('card cannot be swiped away while an action is in flight', (
    tester,
  ) async {
    await tester.pumpWidget(
      _fixed(samplePopulated(actionInFlight: 'proposal-1')),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('supervisor-dismiss-proposal-1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Schedule Car Oil Change & Inspection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline face shows cached proposals with the muted banner', (
    tester,
  ) async {
    await tester.pumpWidget(_fixed(samplePopulated(offline: true)));
    await tester.pumpAndSettle();
    expect(
      find.text('Showing cached proposals — you’re offline'),
      findsOneWidget,
    );
    expect(find.text('Schedule Car Oil Change & Inspection'), findsOneWidget);
  });

  testWidgets('error face renders calm copy and Retry reloads', (tester) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway(
      listFailure: const SupervisorFailure('down'),
    );
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load proposals'), findsOneWidget);
    expect(
      find.text(
        'Your schedule proposals didn’t load. Your calendar is unchanged — '
        'try again.',
      ),
      findsOneWidget,
    );
    gateway.listFailure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Schedule Car Oil Change & Inspection'), findsOneWidget);
  });

  testWidgets('action failure keeps the card with calm inline copy', (
    tester,
  ) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway()
      ..actionFailure = const SupervisorFailure('nope');
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve & Add to Calendar'));
    await tester.pumpAndSettle();
    expect(
      find.text('That action didn’t go through. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Schedule Car Oil Change & Inspection'), findsOneWidget);
  });

  testWidgets('1-tap Rebalance opens the plan view and Back returns', (
    tester,
  ) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1-tap Rebalance'));
    await tester.pumpAndSettle();
    expect(gateway.rebalanceCalls, 1);
    expect(find.text('Day Rebalance Plan'), findsOneWidget);
    expect(
      find.text('An urgent meeting collided with your slot.'),
      findsOneWidget,
    );
    expect(
      find.text('Approve a shifted slot to add it to your calendar.'),
      findsOneWidget,
    );
    expect(find.text('Approve'), findsOneWidget);
    expect(find.byType(LifeOsButton), findsNothing);

    await tester.tap(find.text('Back to proposals'));
    await tester.pumpAndSettle();
    expect(find.text('Day Rebalance Plan'), findsNothing);
    expect(find.byType(LifeOsButton), findsOneWidget);
  });

  testWidgets('approving the last proposal leaves one rebalance CTA', (
    tester,
  ) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway(pending: [sampleProposal()]);
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve & Add to Calendar'));
    await tester.pumpAndSettle();
    expect(gateway.approveCalls, ['proposal-1']);
    expect(find.text('No schedule proposals right now'), findsOneWidget);
    expect(find.text('1-tap Rebalance'), findsNothing);
    expect(
      find.widgetWithText(LifeOsButton, 'Rebalance my day'),
      findsOneWidget,
    );
  });

  testWidgets('header rebalance disables while a card action is in flight', (
    tester,
  ) async {
    await tester.pumpWidget(
      _fixed(samplePopulated(actionInFlight: 'proposal-1')),
    );
    await tester.pumpAndSettle();
    final rebalance = tester.widget<LifeOsTextButton>(
      find.widgetWithText(LifeOsTextButton, '1-tap Rebalance'),
    );
    expect(rebalance.onPressed, isNull);
    final approve = tester.widget<LifeOsButton>(
      find.widgetWithText(LifeOsButton, 'Approve & Add to Calendar'),
    );
    expect(approve.onPressed, isNull);
  });

  testWidgets('rebalance failure shows calm copy and stays usable', (
    tester,
  ) async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway()
      ..rebalanceFailure = const SupervisorFailure('down');
    await tester.pumpWidget(_live(gateway, store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1-tap Rebalance'));
    await tester.pumpAndSettle();
    expect(
      find.text('Rebalance couldn’t run right now. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Approve & Add to Calendar'), findsOneWidget);
  });
}
