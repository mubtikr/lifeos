import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_center_canvas.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_inspector.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_left_rail.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_min_width_notice.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';
import 'war_room_support.dart';

const _desktop = Size(WarRoomLayout.goldenWidth, WarRoomLayout.goldenHeight);

Future<void> _pump(
  WidgetTester tester,
  WarRoomState state, {
  Size surface = _desktop,
  bool arabic = false,
  bool pending = false,
  WarRoomModuleHandler? onOpenModule,
  SupervisorProposalsState? supervisor,
}) async {
  // Dispose any previous scope so keep-alive providers pick fresh overrides.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view
    ..physicalSize = surface
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    goldenApp(
      home: WarRoomScreen(onOpenModule: onOpenModule),
      variant: goldenVariants[arabic ? 2 : 0],
      overrides: [
        platformCapabilitiesProvider.overrideWithValue(
          const PlatformCapabilities(platform: TargetPlatform.macOS),
        ),
        warRoomControllerProvider.overrideWith(
          () => pending
              ? PendingWarRoomController()
              : FixedWarRoomController(state),
        ),
        supervisorProposalsProvider.overrideWith(
          () => FixedSupervisorProposals(supervisor ?? warRoomSupervisor()),
        ),
      ],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  testWidgets('renders the 3-column geometry at 1440x900', (tester) async {
    await _pump(tester, warRoomPopulated());

    expect(
      tester.getSize(find.byType(WarRoomLeftRail)).width,
      WarRoomLayout.leftRailWidth,
    );
    expect(
      tester.getSize(find.byType(WarRoomInspector)).width,
      WarRoomLayout.inspectorWidth,
    );
    expect(
      tester.getSize(find.byType(WarRoomCenterCanvas)).width,
      WarRoomLayout.goldenWidth -
          WarRoomLayout.leftRailWidth -
          WarRoomLayout.inspectorWidth,
    );
  });

  testWidgets('left rail lists the Doc 01 sections in order', (tester) async {
    await _pump(tester, warRoomPopulated());
    const ordered = [
      'Today',
      'Weekly War Room',
      'Memory Timeline',
      'ClickUp Workspaces',
      'Finance Ledger',
      'Health & Habits',
      'Knowledge Library',
      'Connectors & Settings',
      'Grace Mode',
      'Memory Inspector',
      'Export data',
      'Delete account',
    ];
    final railTop = tester.getTopLeft(find.byType(WarRoomLeftRail)).dy;
    var previousY = -1.0;
    for (final label in ordered) {
      final finder = find.descendant(
        of: find.byType(WarRoomLeftRail),
        matching: find.text(label),
      );
      expect(finder, findsOneWidget, reason: 'rail item $label');
      final y = tester.getTopLeft(finder).dy;
      expect(
        y,
        greaterThanOrEqualTo(previousY - 12),
        reason: '$label keeps rail order',
      );
      previousY = y;
      expect(
        tester.getTopLeft(finder).dy,
        greaterThanOrEqualTo(railTop - 1),
      );
    }
  });

  testWidgets('rail rows have hover states and selection switches section', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated());
    // Week face shows weekday headers.
    expect(find.text('Mon'), findsWidgets);

    final todayRow = find.ancestor(
      of: find.descendant(
        of: find.byType(WarRoomLeftRail),
        matching: find.text('Today'),
      ),
      matching: find.byType(AnimatedContainer),
    );
    final before = tester.widget<AnimatedContainer>(todayRow);
    final beforeColor = (before.decoration! as BoxDecoration).color;

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(todayRow));
    await tester.pumpAndSettle();

    final after = tester.widget<AnimatedContainer>(todayRow);
    final afterColor = (after.decoration! as BoxDecoration).color;
    expect(
      afterColor,
      isNot(beforeColor),
      reason: 'hover paints the elevated surface token',
    );

    await tester.tap(todayRow);
    await tester.pumpAndSettle();
    // Day face replaces the week columns.
    expect(find.text('Mon'), findsNothing);
    expect(find.text('Deep Work'), findsWidgets);
  });

  testWidgets('Cmd+K opens the palette, Esc closes it, Enter opens a section', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated());
    expect(find.text('Command Palette'), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.text('Command Palette'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Command Palette'), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.text('Command Palette'), findsOneWidget);

    // First action is Today; Enter selects it and closes the palette.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Command Palette'), findsNothing);
    expect(find.text('Mon'), findsNothing);
  });

  testWidgets('palette searches and routes to a module action', (tester) async {
    WarRoomModule? opened;
    await _pump(
      tester,
      warRoomPopulated(),
      onOpenModule: (context, module) => opened = module,
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Finance');
    await tester.pumpAndSettle();
    expect(find.text('Open Finance Ledger'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(opened, WarRoomModule.finance);
    expect(find.text('Command Palette'), findsNothing);
  });

  testWidgets('rail module link reports the chosen module', (tester) async {
    WarRoomModule? opened;
    await _pump(
      tester,
      warRoomPopulated(),
      onOpenModule: (context, module) => opened = module,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(WarRoomLeftRail),
        matching: find.text('Finance Ledger'),
      ),
    );
    await tester.pumpAndSettle();
    expect(opened, WarRoomModule.finance);
  });

  testWidgets('Loading face renders shimmers in canvas and inspector', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated(), pending: true);
    expect(find.byType(LoadingShimmer), findsWidgets);
    expect(find.byType(ErrorStateView), findsNothing);
    expect(find.byType(WarRoomLeftRail), findsOneWidget);
  });

  testWidgets('Empty face offers the single Dawn Gold CTA', (tester) async {
    WarRoomModule? opened;
    await _pump(
      tester,
      const WarRoomEmpty(),
      onOpenModule: (context, module) => opened = module,
    );
    expect(find.byType(EmptyStateView), findsNWidgets(2));
    expect(
      find.text(
        'The Strategy War Room begins with your first locked-in Highlight.',
      ),
      findsOneWidget,
    );
    expect(find.text('Lock today’s Highlight'), findsOneWidget);
    expect(find.byType(LifeOsButton), findsOneWidget);
    await tester.tap(find.byType(LifeOsButton));
    await tester.pumpAndSettle();
    expect(opened, WarRoomModule.today);
  });

  testWidgets('Error face shows calm copy plus mandatory retry', (
    tester,
  ) async {
    await _pump(tester, const WarRoomError());
    expect(find.byType(ErrorStateView), findsNWidgets(2));
    expect(find.text('The Strategy War Room couldn’t load'), findsNWidgets(2));
    expect(
      find.text('Try again — your data is safely stored.'),
      findsNWidgets(2),
    );
    expect(find.text('Retry'), findsNWidgets(2));
  });

  testWidgets('Offline face shows the cached-data banner on both panes', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated(offline: true));
    expect(find.byType(OfflineBanner), findsNWidgets(2));
    expect(
      find.textContaining('Offline — showing the last cached data.'),
      findsNWidgets(2),
    );
  });

  testWidgets('Populated face renders telemetry, anchors and review studio', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated());
    expect(find.text('Actual · Mac telemetry'), findsOneWidget);
    expect(find.text('System 2 Context Assistant'), findsOneWidget);
    expect(find.text('Priority breakdown'), findsOneWidget);
    expect(find.text('Linked books & notes'), findsOneWidget);
    expect(find.text('The Effective Executive'), findsOneWidget);
    expect(find.text('Ship Shelvo Auth'), findsNothing);
    // The review studio lives on the Review tab.
    await tester.tap(
      find.byKey(const ValueKey('war_room_inspector_tab_review')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Weekly Strategy Review Studio'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(WarRoomLeftRail),
        matching: find.text('Today'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Planned'), findsWidgets);
    expect(find.text('Ship Shelvo Auth'), findsWidgets);
  });

  testWidgets('Memory timeline and ClickUp sections render their own lists', (
    tester,
  ) async {
    await _pump(
      tester,
      warRoomPopulated(section: WarRoomSection.memoryTimeline),
    );
    expect(
      find.text('User prefers focused mornings before 10:00'),
      findsNWidgets(2),
    );
    // Knowledge items/books appear alongside memory facts in the timeline.
    expect(find.text('The Effective Executive'), findsNWidgets(2));

    await _pump(
      tester,
      warRoomPopulated(section: WarRoomSection.clickupWorkspaces),
    );
    expect(find.text('Review Q1 budget'), findsOneWidget);
    expect(find.textContaining('Work'), findsWidgets);
  });

  testWidgets('empty Memory timeline and ClickUp sections show calm empties', (
    tester,
  ) async {
    await _pump(
      tester,
      warRoomPopulated(
        section: WarRoomSection.memoryTimeline,
        inspector: emptyWarRoomInspector,
      ),
    );
    expect(find.text('Your notes will appear here'), findsOneWidget);

    await _pump(
      tester,
      warRoomPopulated(
        section: WarRoomSection.clickupWorkspaces,
        inspector: emptyWarRoomInspector,
      ),
    );
    expect(find.text('No ClickUp workspace connected yet'), findsOneWidget);
  });

  testWidgets('review studio shows in-flight and failure faces', (
    tester,
  ) async {
    await _pump(
      tester,
      warRoomPopulated(
        reviewRunning: true,
        inspectorTab: WarRoomInspectorTab.review,
      ),
    );
    expect(find.text('Preparing your weekly review…'), findsOneWidget);

    await _pump(
      tester,
      warRoomPopulated(
        reviewFailed: true,
        inspectorTab: WarRoomInspectorTab.review,
      ),
    );
    expect(
      find.text(
        'The weekly review couldn’t be prepared right now. Try again shortly.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('below 1024px the calm min-width notice replaces the columns', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated(), surface: const Size(900, 900));
    expect(find.byType(WarRoomMinWidthNotice), findsOneWidget);
    expect(find.byType(WarRoomLeftRail), findsNothing);
    expect(
      find.text(
        'Widen the window to 1024px or more to open the Strategy War Room.',
      ),
      findsOneWidget,
    );

    await _pump(tester, warRoomPopulated(), surface: const Size(1024, 900));
    expect(find.byType(WarRoomMinWidthNotice), findsNothing);
    expect(find.byType(WarRoomLeftRail), findsOneWidget);
  });

  testWidgets('week Actual telemetry bars have a real non-zero width', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated());
    final bars = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          (widget.decoration as BoxDecoration?)?.color ==
              LifeOSTokens.pillarHighlight,
    );
    final widths = [
      for (final element in bars.evaluate()) element.size!.width,
    ];
    expect(widths.where((width) => width > 0).length, greaterThanOrEqualTo(7));
  });

  testWidgets('RTL Arabic renders with directional layout and no overflow', (
    tester,
  ) async {
    await _pump(tester, warRoomPopulated(), arabic: true);
    expect(tester.takeException(), isNull);
    expect(find.text('غرفة الاستراتيجية'), findsOneWidget);
    expect(
      tester.getSize(find.byType(WarRoomLeftRail)).width,
      WarRoomLayout.leftRailWidth,
    );
    expect(
      tester.getSize(find.byType(WarRoomInspector)).width,
      WarRoomLayout.inspectorWidth,
    );
  });

  testWidgets('supervisor queue renders pending proposals with hover states', (
    tester,
  ) async {
    await _pump(
      tester,
      warRoomPopulated(
        section: WarRoomSection.today,
        inspectorTab: WarRoomInspectorTab.proposals,
      ),
      supervisor: samplePopulated(proposals: [sampleProposal()]),
    );
    expect(find.text('Supervisor Schedule Queue'), findsOneWidget);
    expect(find.text('Schedule Car Oil Change & Inspection'), findsWidgets);
    expect(
      find.widgetWithText(LifeOsButton, '1-tap Rebalance'),
      findsOneWidget,
    );
    // Single Dawn Gold CTA per viewport.
    expect(find.byType(LifeOsButton), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Shift'), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);

    final row = find
        .ancestor(
          of: find.descendant(
            of: find.byType(WarRoomInspector),
            matching: find.text('Schedule Car Oil Change & Inspection'),
          ),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    final before = tester.widget<AnimatedContainer>(row);
    final beforeColor = (before.decoration! as BoxDecoration).color;
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(row));
    await tester.pumpAndSettle();
    final after = tester.widget<AnimatedContainer>(row);
    final afterColor = (after.decoration! as BoxDecoration).color;
    expect(afterColor, isNot(beforeColor));
  });

  testWidgets(
    'supervisor queue renders its calm loading, empty and error sub-states',
    (
      tester,
    ) async {
      await _pump(
        tester,
        warRoomPopulated(inspectorTab: WarRoomInspectorTab.proposals),
        supervisor: const SupervisorProposalsLoading(),
      );
      expect(
        find.descendant(
          of: find.byType(WarRoomInspector),
          matching: find.byType(LoadingShimmer),
        ),
        findsWidgets,
      );

      await _pump(
        tester,
        warRoomPopulated(inspectorTab: WarRoomInspectorTab.proposals),
        supervisor: const SupervisorProposalsEmpty(),
      );
      expect(
        find.text('Queue clear — the Supervisor is quiet.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(LifeOsButton, '1-tap Rebalance'),
        findsOneWidget,
      );

      await _pump(
        tester,
        warRoomPopulated(inspectorTab: WarRoomInspectorTab.proposals),
        supervisor: const SupervisorProposalsError(),
      );
      expect(
        find.text(
          'Your schedule proposals didn’t load. Your calendar is unchanged — '
          'try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      await _pump(
        tester,
        warRoomPopulated(inspectorTab: WarRoomInspectorTab.proposals),
        supervisor: samplePopulated(offline: true),
      );
      expect(
        find.text('Showing cached proposals — you’re offline'),
        findsOneWidget,
      );
    },
  );

  testWidgets('supervisor queue actions call the shared controller', (
    tester,
  ) async {
    applyVariant(tester, goldenVariants.first, surface: _desktop);
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    await tester.pumpWidget(
      goldenApp(
        home: const WarRoomScreen(),
        variant: goldenVariants.first,
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(platform: TargetPlatform.macOS),
          ),
          warRoomControllerProvider.overrideWith(
            () => FixedWarRoomController(
              warRoomPopulated(
                section: WarRoomSection.today,
                inspectorTab: WarRoomInspectorTab.proposals,
              ),
            ),
          ),
          supervisorGatewayProvider.overrideWithValue(gateway),
          scopedCacheStoreProvider.overrideWith((ref) async => store),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Schedule Car Oil Change & Inspection'), findsWidgets);

    await tester.ensureVisible(find.text('Approve').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve').first);
    await tester.pumpAndSettle();
    expect(gateway.approveCalls, ['proposal-1']);
    expect(find.text('Schedule Car Oil Change & Inspection'), findsOneWidget);
  });

  testWidgets(
    '1-tap Rebalance from the queue opens the plan view and approves a shift',
    (
      tester,
    ) async {
      applyVariant(tester, goldenVariants.first, surface: _desktop);
      final store = await memoryScopedStore();
      final gateway = FakeSupervisorGateway();
      await tester.pumpWidget(
        goldenApp(
          home: const WarRoomScreen(),
          variant: goldenVariants.first,
          overrides: [
            platformCapabilitiesProvider.overrideWithValue(
              const PlatformCapabilities(platform: TargetPlatform.macOS),
            ),
            warRoomControllerProvider.overrideWith(
              () => FixedWarRoomController(
                warRoomPopulated(
                  section: WarRoomSection.today,
                  inspectorTab: WarRoomInspectorTab.proposals,
                ),
              ),
            ),
            supervisorGatewayProvider.overrideWithValue(gateway),
            scopedCacheStoreProvider.overrideWith((ref) async => store),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('1-tap Rebalance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1-tap Rebalance'));
      await tester.pumpAndSettle();
      expect(gateway.rebalanceCalls, 1);
      expect(find.text('Day Rebalance Plan'), findsOneWidget);
      expect(
        find.text('An urgent meeting collided with your slot.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Approve').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve').first);
      await tester.pumpAndSettle();
      expect(gateway.approveCalls, ['rebalance-proposal-1']);
      expect(find.text('Day Rebalance Plan'), findsNothing);
    },
  );

  testWidgets('queue actions are keyboard operable', (tester) async {
    applyVariant(tester, goldenVariants.first, surface: _desktop);
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    await tester.pumpWidget(
      goldenApp(
        home: const WarRoomScreen(),
        variant: goldenVariants.first,
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(platform: TargetPlatform.macOS),
          ),
          warRoomControllerProvider.overrideWith(
            () => FixedWarRoomController(
              warRoomPopulated(
                section: WarRoomSection.today,
                inspectorTab: WarRoomInspectorTab.proposals,
              ),
            ),
          ),
          supervisorGatewayProvider.overrideWithValue(gateway),
          scopedCacheStoreProvider.overrideWith((ref) async => store),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final approve = find.widgetWithText(TextButton, 'Approve').first;
    Focus.of(
      tester.element(
        find.descendant(of: approve, matching: find.text('Approve')),
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(gateway.approveCalls, ['proposal-1']);
  });

  testWidgets('canvas shows proposed slot chips and tints approved ones', (
    tester,
  ) async {
    await _pump(
      tester,
      warRoomPopulated(
        section: WarRoomSection.today,
        inspectorTab: WarRoomInspectorTab.proposals,
      ),
      supervisor: samplePopulated(
        proposals: [sampleProposal()],
        scheduled: [
          sampleProposal(
            id: 'scheduled-1',
            title: 'Morning run',
            status: 'approved',
            start: DateTime(2026, 12, 17, 7),
            end: DateTime(2026, 12, 17, 7, 30),
          ),
        ],
      ),
    );
    expect(find.text('Proposed slots'), findsOneWidget);
    // Pending title renders in the inspector queue and on the canvas chip.
    expect(find.text('Schedule Car Oil Change & Inspection'), findsNWidgets(2));
    // Approved title renders only as the tinted canvas chip.
    expect(find.text('Morning run'), findsOneWidget);
  });
}
