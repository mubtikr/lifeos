import 'package:api_client/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_cards/mcp_approval_card.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/live_goal_progress_card.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/mcp_hub_panel.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../future_self/future_self_support.dart';
import '../golden_shared.dart';
import 'mcp_hub_support.dart';

const _strings = McpHubStrings.forLanguage(isArabic: false);

Key _key(String value) => ValueKey<String>(value);

FakeFutureSelfGateway _coach({
  CoachMessageView? reply,
  FutureSelfFailure? failure,
  FutureSelfFailure? mcpFailure,
}) => FakeFutureSelfGateway(
  snapshot: const FutureSelfSnapshot(
    antiVision: '',
    visionStatements: [],
    goals: [],
  ),
  reply: reply,
  failure: failure,
  mcpFailure: mcpFailure,
);

Widget _panelApp({
  required FakeMcpHubGateway gateway,
  FakeFutureSelfGateway? coach,
}) => goldenApp(
  home: Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
        children: const [McpHubPanel()],
      ),
    ),
  ),
  variant: goldenVariants.first,
  overrides: [
    mcpHubGatewayProvider.overrideWithValue(gateway),
    futureSelfGatewayProvider.overrideWithValue(coach ?? _coach()),
  ],
);

Widget _cardApp(Widget child, {List<Object> overrides = const []}) => goldenApp(
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
      child: child,
    ),
  ),
  variant: goldenVariants.first,
  overrides: overrides,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('McpHubPanel', () {
    testWidgets('renders servers, health pills, tools and live progress', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2600),
      );
      await tester.pumpWidget(_panelApp(gateway: FakeMcpHubGateway()));
      await tester.pumpAndSettle();

      expect(find.text(_strings.title), findsOneWidget);
      expect(
        find.byKey(_key('mcp-server-card-$remoteServerId')),
        findsOneWidget,
      );
      expect(find.byKey(_key('mcp-server-card-$macServerId')), findsOneWidget);

      expect(
        find.descendant(
          of: find.byKey(_key('mcp-status-$remoteServerId')),
          matching: find.text(_strings.statusOnline),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(_key('mcp-status-$macServerId')),
          matching: find.text(_strings.statusMacAsleep),
        ),
        findsOneWidget,
      );

      expect(
        find.text(_strings.toolsCount(3)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(_key('mcp-tool-badge-$remoteServerId-get_rating')),
          matching: find.text(_strings.badgeReadOnly),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(_key('mcp-tool-badge-$remoteServerId-log_game')),
          matching: find.text(_strings.badgeApprovalGated),
        ),
        findsOneWidget,
      );

      expect(
        find.byKey(_key('mcp-progress-card-$chessBindingId')),
        findsOneWidget,
      );
      expect(find.text('Reach 1800 Elo'), findsOneWidget);
      expect(find.text('91%'), findsOneWidget);
      expect(find.byKey(_key('mcp-progress-sparkline')), findsOneWidget);
      expect(find.text(_strings.diagBuildingTitle), findsOneWidget);
      expect(find.text(_strings.updatedToday), findsOneWidget);
    });

    testWidgets('empty hub shows empty state and keeps goal binding disabled', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1000),
      );
      await tester.pumpWidget(_panelApp(gateway: FakeMcpHubGateway.empty()));
      await tester.pumpAndSettle();

      expect(find.byKey(_key('mcp-hub-empty')), findsOneWidget);
      expect(find.text(_strings.emptyTitle), findsOneWidget);
      expect(find.byKey(_key('mcp-add-server')), findsNothing);
      final bind = tester.widget<OutlinedButton>(
        find.byKey(_key('mcp-bind-goal')),
      );
      expect(bind.onPressed, isNull);
      expect(find.byKey(_key('mcp-bindings-empty')), findsOneWidget);
    });

    testWidgets('initial load failure shows error and retries', (tester) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1200),
      );
      final gateway = FakeMcpHubGateway()
        ..fetchServersFailure = const McpHubFailure(
          'offline',
          kind: McpHubFailureKind.offline,
        );
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      expect(find.byKey(_key('mcp-hub-error')), findsOneWidget);
      expect(find.text(_strings.errorTitle), findsOneWidget);

      gateway.fetchServersFailure = null;
      await _tap(tester, find.text(_strings.retry));
      expect(find.byKey(_key('mcp-hub-error')), findsNothing);
      expect(
        find.byKey(_key('mcp-server-card-$remoteServerId')),
        findsOneWidget,
      );
    });

    testWidgets('header refresh reloads servers', (tester) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2200),
      );
      final gateway = FakeMcpHubGateway();
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();
      expect(gateway.fetchServersCalls, 1);

      await _tap(tester, find.byKey(_key('mcp-hub-refresh')));
      expect(gateway.fetchServersCalls, 2);
    });

    testWidgets(
      'toggles opt-in subscriptions with success and failure snacks',
      (
        tester,
      ) async {
        applyVariant(
          tester,
          goldenVariants.first,
          surface: const Size(430, 2600),
        );
        final gateway = FakeMcpHubGateway();
        await tester.pumpWidget(_panelApp(gateway: gateway));
        await tester.pumpAndSettle();

        await _tap(
          tester,
          find.byKey(_key('mcp-subscriptions-$remoteServerId')),
        );
        expect(gateway.subscriptionUpdates, [(remoteServerId, true)]);
        expect(find.text(_strings.subscriptionsEnabled), findsOneWidget);

        gateway.subscriptionsFailure = const McpHubFailure(
          'down',
          kind: McpHubFailureKind.unavailable,
        );
        await _tap(tester, find.byKey(_key('mcp-subscriptions-$macServerId')));
        expect(find.text(_strings.subscriptionsFailed), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(_key('mcp-status-$macServerId')),
            matching: find.text(_strings.statusMacAsleep),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('refreshes tools and surfaces success and offline failure', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2800),
      );
      final gateway = FakeMcpHubGateway(
        discoveredToolsByServer: {
          remoteServerId: [
            McpToolDto(
              name: 'get_win_rate',
              description: 'Read win rate.',
              inputSchema: const {'type': 'object'},
              readOnlyHint: true,
            ),
          ],
        },
      );
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(_key('mcp-discover-$remoteServerId')));
      expect(gateway.discoveredServers, [remoteServerId]);
      expect(find.text(_strings.toolsRefreshed), findsOneWidget);
      expect(
        find.byKey(_key('mcp-tool-$remoteServerId-get_win_rate')),
        findsOneWidget,
      );

      gateway.discoverFailure = const McpHubFailure(
        'offline',
        kind: McpHubFailureKind.offline,
      );
      await _tap(tester, find.byKey(_key('mcp-discover-$remoteServerId')));
      expect(find.text(_strings.toolsRefreshFailed), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(_key('mcp-status-$remoteServerId')),
          matching: find.text(_strings.statusOffline),
        ),
        findsOneWidget,
      );
    });

    testWidgets('delete server requires confirmation then removes bindings', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2600),
      );
      final gateway = FakeMcpHubGateway();
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(_key('mcp-delete-server-$remoteServerId')));
      expect(find.text(_strings.deleteServerTitle), findsOneWidget);
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(_strings.deleteServerConfirm),
        ),
      );
      expect(gateway.deletedServers, [remoteServerId]);
      expect(
        find.byKey(_key('mcp-server-card-$remoteServerId')),
        findsNothing,
      );
      expect(find.byKey(_key('mcp-bindings-empty')), findsOneWidget);
      expect(find.text(_strings.serverDeleted), findsOneWidget);
    });

    testWidgets('delete binding cancellations are safe and confirm unbinds', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2600),
      );
      final gateway = FakeMcpHubGateway();
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      await _tap(
        tester,
        find.byKey(_key('mcp-delete-binding-$chessBindingId')),
      );
      expect(find.text(_strings.deleteBindingTitle), findsOneWidget);
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(_strings.cancel),
        ),
      );
      expect(gateway.deletedBindings, isEmpty);
      expect(
        find.byKey(_key('mcp-progress-card-$chessBindingId')),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(_key('mcp-delete-binding-$chessBindingId')),
      );
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(_strings.deleteBindingConfirm),
        ),
      );
      expect(gateway.deletedBindings, [chessBindingId]);
      expect(find.byKey(_key('mcp-bindings-empty')), findsOneWidget);
      expect(find.text(_strings.bindingDeleted), findsOneWidget);
    });

    testWidgets('failed progress shows retry that loads the live card', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2600),
      );
      final gateway = FakeMcpHubGateway()
        ..progressFailure = const McpHubFailure('progress down');
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      expect(
        find.byKey(_key('mcp-progress-error-$chessBindingId')),
        findsOneWidget,
      );
      expect(find.text(_strings.progressLoadFailed), findsOneWidget);

      gateway.progressFailure = null;
      await _tap(
        tester,
        find.byKey(_key('mcp-retry-progress-$chessBindingId')),
      );
      expect(
        find.byKey(_key('mcp-progress-card-$chessBindingId')),
        findsOneWidget,
      );
    });

    testWidgets('deep analysis on the panel card calls the coach', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2800),
      );
      final coach = _coach(
        reply: const CoachMessageView(
          id: 'coach-1',
          role: CoachRole.coach,
          text: 'Protect two evening puzzle sessions this week.',
        ),
      );
      await tester.pumpWidget(
        _panelApp(gateway: FakeMcpHubGateway(), coach: coach),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(_key('mcp-run-deep-analysis')));
      expect(coach.sendCalls, 1);
      expect(coach.sentMessages.single, contains('Reach 1800 Elo'));
      expect(find.byKey(_key('mcp-analysis-result')), findsOneWidget);
      expect(
        find.text('Protect two evening puzzle sessions this week.'),
        findsOneWidget,
      );
    });

    testWidgets('deep analysis failure shows calm inline error', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 2800),
      );
      final coach = _coach(failure: const FutureSelfFailure('offline'));
      await tester.pumpWidget(
        _panelApp(gateway: FakeMcpHubGateway(), coach: coach),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(_key('mcp-run-deep-analysis')));
      expect(find.byKey(_key('mcp-analysis-error')), findsOneWidget);
      expect(find.text(_strings.analysisFailed), findsOneWidget);
    });
  });

  group('AddMcpServerSheet', () {
    testWidgets('validates fields and registers a remote server', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1400),
      );
      final gateway = FakeMcpHubGateway();
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(_key('mcp-add-server')));
      expect(find.text(_strings.addServerTitle), findsOneWidget);

      await _tap(tester, find.byKey(_key('mcp-server-save')));
      expect(find.text(_strings.serverNameRequired), findsOneWidget);
      expect(find.text(_strings.endpointRequired), findsOneWidget);
      expect(gateway.registeredRequests, isEmpty);

      await tester.enterText(
        find.byKey(_key('mcp-server-name')),
        'Writing coach',
      );
      await tester.enterText(
        find.byKey(_key('mcp-server-endpoint')),
        'https://writing.example/mcp',
      );
      await tester.enterText(
        find.byKey(_key('mcp-server-token')),
        'secret-tok',
      );
      await _tap(tester, find.byKey(_key('mcp-server-subscriptions')));
      await _tap(tester, find.byKey(_key('mcp-server-trusted-local')));
      await _tap(tester, find.byKey(_key('mcp-server-save')));

      expect(gateway.registeredRequests, hasLength(1));
      final request = gateway.registeredRequests.single;
      expect(request.name, 'Writing coach');
      expect(request.transport, 'streamable_http');
      expect(request.endpointOrCmd, 'https://writing.example/mcp');
      expect(request.subscriptionsEnabled, isTrue);
      expect(request.trustedLocal, isTrue);
      expect(request.auth?.toJson()['bearer_token'], 'secret-tok');

      final serverId = gateway.servers.last.id;
      expect(find.byKey(_key('mcp-server-card-$serverId')), findsOneWidget);
      expect(find.text(_strings.serverAdded), findsOneWidget);
    });

    testWidgets('registers Mac-local bridge without requiring a command', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1400),
      );
      final gateway = FakeMcpHubGateway();
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(_key('mcp-add-server')));
      await tester.enterText(
        find.byKey(_key('mcp-server-name')),
        'Mac bridge new',
      );
      await _tap(tester, find.byKey(_key('mcp-transport-mac')));
      expect(find.byKey(_key('mcp-server-command')), findsOneWidget);
      expect(find.byKey(_key('mcp-server-endpoint')), findsNothing);
      await _tap(tester, find.byKey(_key('mcp-server-trusted-local')));
      await _tap(tester, find.byKey(_key('mcp-server-save')));

      final request = gateway.registeredRequests.single;
      expect(request.transport, 'mac_stdio');
      expect(request.endpointOrCmd, isNull);
      expect(request.trustedLocal, isTrue);
      final serverId = gateway.servers.last.id;
      expect(
        find.descendant(
          of: find.byKey(_key('mcp-status-$serverId')),
          matching: find.text(_strings.statusMacAsleep),
        ),
        findsOneWidget,
      );
    });

    testWidgets('keeps the sheet open with copy when registration fails', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1400),
      );
      final gateway = FakeMcpHubGateway()
        ..registerFailure = const McpHubFailure(
          'bad',
          kind: McpHubFailureKind.validation,
        );
      await tester.pumpWidget(_panelApp(gateway: gateway));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(_key('mcp-add-server')));
      await tester.enterText(
        find.byKey(_key('mcp-server-name')),
        'Broken server',
      );
      await tester.enterText(
        find.byKey(_key('mcp-server-endpoint')),
        'https://broken.example/mcp',
      );
      await _tap(tester, find.byKey(_key('mcp-server-save')));
      expect(find.text(_strings.addServerFailed), findsOneWidget);
      expect(find.text(_strings.addServerTitle), findsOneWidget);
    });
  });

  group('McpGoalProgressCard', () {
    testWidgets('renders every diagnostic title and message', (tester) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1400),
      );
      final expectations = {
        'no_data': _strings.diagNoDataTitle,
        'target_reached': _strings.diagTargetReachedTitle,
        'regressing': _strings.diagRegressingTitle,
        'stalled': _strings.diagStalledTitle,
        'building': _strings.diagBuildingTitle,
        'awaiting_poll': _strings.diagAwaitingPollTitle,
        'on_track': _strings.diagOnTrackTitle,
      };
      for (final entry in expectations.entries) {
        await tester.pumpWidget(
          _cardApp(
            McpGoalProgressCard(
              key: ValueKey(entry.key),
              progress: sampleChessProgress(diagnostic: entry.key),
            ),
            overrides: [
              futureSelfGatewayProvider.overrideWithValue(_coach()),
            ],
          ),
        );
        await tester.pump();
        expect(
          find.text(entry.value),
          findsOneWidget,
          reason: entry.key,
        );
        expect(find.text(_strings.diagnosticTitle), findsOneWidget);
      }
    });

    testWidgets('handles missing history, target and delta gracefully', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1200),
      );
      final progress = sampleChessProgress(
        metricCurrent: null,
        metricTarget: null,
        delta7d: null,
        daysSinceLastPoll: 3,
        snapshots: [
          McpMetricSnapshotDto(
            recordedAt: DateTime.utc(2026, 12, 18, 9),
            value: '1640',
          ),
        ],
      );
      await tester.pumpWidget(
        _cardApp(
          McpGoalProgressCard(progress: progress),
          overrides: [futureSelfGatewayProvider.overrideWithValue(_coach())],
        ),
      );
      await tester.pump();

      expect(find.text('0%'), findsOneWidget);
      expect(find.text(_strings.noTarget), findsOneWidget);
      expect(find.text(_strings.historyEmpty), findsOneWidget);
      expect(find.byKey(_key('mcp-progress-sparkline')), findsNothing);
      expect(find.text(_strings.updatedDaysAgo(3)), findsOneWidget);
      expect(find.textContaining(_strings.delta7d('')), findsNothing);
    });

    testWidgets('runs and displays deep analysis result or failure', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1200),
      );
      final progress = sampleChessProgress();

      await tester.pumpWidget(
        _cardApp(
          McpGoalProgressCard(
            progress: progress,
            onRunDeepAnalysis: () async => 'Practice tactics for 20 minutes.',
          ),
          overrides: [futureSelfGatewayProvider.overrideWithValue(_coach())],
        ),
      );
      await _tap(tester, find.byKey(_key('mcp-run-deep-analysis')));
      expect(find.byKey(_key('mcp-analysis-result')), findsOneWidget);
      expect(
        find.text('Practice tactics for 20 minutes.'),
        findsOneWidget,
      );
      expect(find.text(_strings.analysisResultTitle), findsOneWidget);

      await tester.pumpWidget(
        _cardApp(
          McpGoalProgressCard(
            key: const ValueKey('failing-card'),
            progress: progress,
            onRunDeepAnalysis: () async => throw StateError('down'),
          ),
          overrides: [futureSelfGatewayProvider.overrideWithValue(_coach())],
        ),
      );
      await tester.pump();
      await _tap(tester, find.byKey(_key('mcp-run-deep-analysis')));
      expect(find.byKey(_key('mcp-analysis-error')), findsOneWidget);
      expect(find.text(_strings.analysisFailed), findsOneWidget);
    });

    testWidgets('placeholder supports loading, retry and remove actions', (
      tester,
    ) async {
      applyVariant(tester, goldenVariants.first, surface: const Size(430, 900));
      var retried = 0;
      var removed = 0;
      final binding = sampleChessBinding();

      await tester.pumpWidget(
        _cardApp(
          McpGoalProgressPlaceholder(
            binding: binding,
            loading: true,
            onRemove: () => removed += 1,
          ),
          overrides: [futureSelfGatewayProvider.overrideWithValue(_coach())],
        ),
      );
      await tester.pump();
      expect(
        find.byKey(_key('mcp-progress-loading-${binding.id}')),
        findsOneWidget,
      );
      expect(find.text(_strings.progressLoading), findsOneWidget);

      await tester.pumpWidget(
        _cardApp(
          McpGoalProgressPlaceholder(
            key: const ValueKey('failed-placeholder'),
            binding: binding,
            failed: true,
            onRetry: () => retried += 1,
            onRemove: () => removed += 1,
          ),
          overrides: [futureSelfGatewayProvider.overrideWithValue(_coach())],
        ),
      );
      await tester.pump();
      expect(
        find.byKey(_key('mcp-progress-error-${binding.id}')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(_key('mcp-retry-progress-${binding.id}')));
      await tester.tap(find.byKey(_key('mcp-delete-binding-${binding.id}')));
      expect(retried, 1);
      expect(removed, 1);
    });
  });

  group('McpApprovalCard', () {
    McpApprovalCardView card({
      bool readOnly = false,
      String status = 'pending',
      DateTime? expiresAt,
      String? approvalId = 'approval-1',
    }) => McpApprovalCardView(
      server: 'Chess coach',
      tool: 'log_game',
      arguments: const {'result': 'win'},
      readOnly: readOnly,
      approvalId: approvalId,
      expiresAt: expiresAt,
      status: status,
    );

    testWidgets('read-only card hides decision actions', (tester) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1000),
      );
      await tester.pumpWidget(
        _cardApp(
          McpApprovalCard(card: card(readOnly: true)),
          overrides: [futureSelfGatewayProvider.overrideWithValue(_coach())],
        ),
      );
      await tester.pump();
      final context = tester.element(find.byType(McpApprovalCard));
      final strings = FutureSelfStrings.of(context);
      expect(find.text(strings.mcpReadOnlyBadge), findsOneWidget);
      expect(find.text(strings.mcpReadOnlyNote), findsOneWidget);
      expect(
        find.byKey(_key('mcp-confirm-approval-1')),
        findsNothing,
      );
      expect(find.byKey(_key('mcp-deny-approval-1')), findsNothing);
    });

    testWidgets('confirm and deny call the gateway and update outcome', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1200),
      );
      final firstCoach = _coach();
      await tester.pumpWidget(
        _cardApp(
          McpApprovalCard(card: card()),
          overrides: [futureSelfGatewayProvider.overrideWithValue(firstCoach)],
        ),
      );
      await tester.pump();
      final context = tester.element(find.byType(McpApprovalCard));
      final strings = FutureSelfStrings.of(context);
      await _tap(tester, find.byKey(_key('mcp-confirm-approval-1')));
      expect(firstCoach.confirmedApprovals, ['approval-1']);
      expect(find.text(strings.mcpConfirmed), findsOneWidget);
      expect(find.byKey(_key('mcp-confirm-approval-1')), findsNothing);

      final secondCoach = _coach();
      await tester.pumpWidget(
        _cardApp(
          McpApprovalCard(
            key: const ValueKey('deny-card'),
            card: card(approvalId: 'approval-2'),
          ),
          overrides: [futureSelfGatewayProvider.overrideWithValue(secondCoach)],
        ),
      );
      await tester.pump();
      await _tap(tester, find.byKey(_key('mcp-deny-approval-2')));
      expect(secondCoach.deniedApprovals, ['approval-2']);
      expect(find.text(strings.mcpDenied), findsOneWidget);
    });

    testWidgets('shows failure copy and expired state without actions', (
      tester,
    ) async {
      applyVariant(
        tester,
        goldenVariants.first,
        surface: const Size(430, 1400),
      );
      final coach = _coach(mcpFailure: const FutureSelfFailure('down'));
      await tester.pumpWidget(
        _cardApp(
          McpApprovalCard(card: card()),
          overrides: [futureSelfGatewayProvider.overrideWithValue(coach)],
        ),
      );
      await tester.pump();
      final context = tester.element(find.byType(McpApprovalCard));
      final strings = FutureSelfStrings.of(context);
      await _tap(tester, find.byKey(_key('mcp-confirm-approval-1')));
      expect(find.text(strings.actionFailed), findsOneWidget);

      await tester.pumpWidget(
        _cardApp(
          McpApprovalCard(
            key: const ValueKey('expired-card'),
            card: card(
              expiresAt: DateTime.now().subtract(const Duration(hours: 1)),
            ),
          ),
          overrides: [futureSelfGatewayProvider.overrideWithValue(_coach())],
        ),
      );
      await tester.pump();
      expect(find.text(strings.mcpExpired), findsOneWidget);
      expect(find.byKey(_key('mcp-confirm-approval-1')), findsNothing);
    });
  });
}
