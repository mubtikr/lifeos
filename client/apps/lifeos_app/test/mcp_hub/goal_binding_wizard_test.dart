import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/goal_binding_wizard.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../future_self/future_self_support.dart';
import '../golden_shared.dart';
import 'mcp_hub_support.dart';

const _strings = McpHubStrings.forLanguage(isArabic: false);

Key _key(String value) => ValueKey<String>(value);

FakeFutureSelfGateway _coach() => FakeFutureSelfGateway(
  snapshot: const FutureSelfSnapshot(
    antiVision: '',
    visionStatements: [],
    goals: [],
  ),
);

class _WizardHost extends StatelessWidget {
  const _WizardHost({required this.onResult, this.initialServerId});

  final ValueChanged<bool?> onResult;
  final String? initialServerId;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: LifeOsButton(
        key: const ValueKey<String>('open-wizard'),
        label: 'Open wizard',
        expanded: false,
        onPressed: () async {
          final result = await showMcpGoalBindingWizard(
            context,
            initialServerId: initialServerId,
          );
          onResult(result);
        },
      ),
    ),
  );
}

Widget _wizardApp({
  required FakeMcpHubGateway gateway,
  required ValueChanged<bool?> onResult,
  String? initialServerId,
}) => goldenApp(
  home: _WizardHost(
    onResult: onResult,
    initialServerId: initialServerId,
  ),
  variant: goldenVariants.first,
  overrides: [
    mcpHubGatewayProvider.overrideWithValue(gateway),
    futureSelfGatewayProvider.overrideWithValue(_coach()),
  ],
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openWizard(
  WidgetTester tester, {
  required FakeMcpHubGateway gateway,
  required List<bool?> results,
  String? initialServerId,
}) async {
  applyVariant(tester, goldenVariants.first, surface: const Size(430, 1400));
  await tester.pumpWidget(
    _wizardApp(
      gateway: gateway,
      onResult: results.add,
      initialServerId: initialServerId,
    ),
  );
  await tester.pump();
  await _tap(tester, find.byKey(_key('open-wizard')));
}

Future<void> _pickGoalAndAdvance(WidgetTester tester) async {
  await _tap(tester, find.byKey(_key('mcp-goal-$chessGoalId')));
  await _tap(tester, find.byKey(_key('mcp-wizard-next')));
}

Future<void> _advanceToAnalysis(WidgetTester tester) async {
  await _pickGoalAndAdvance(tester);
  await _tap(tester, find.byKey(_key('mcp-wizard-next')));
}

void main() {
  group('McpGoalBindingWizard', () {
    testWidgets('binds a goal end-to-end with preview, analysis and poll', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway();
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);

      expect(find.text(_strings.wizardTitle), findsOneWidget);
      expect(find.text(_strings.pickGoalTitle), findsOneWidget);
      expect(find.text('Reach 1800 Elo'), findsOneWidget);
      expect(find.text(_strings.goalMetrics('1640', '1800')), findsOneWidget);

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.validationGoal,
      );
      expect(results, isEmpty);

      await _pickGoalAndAdvance(tester);

      expect(find.text(_strings.pickMetricTitle), findsOneWidget);
      expect(
        tester
            .widget<LifeOsChip>(
              find.byKey(_key('mcp-wizard-server-$remoteServerId')),
            )
            .selected,
        isTrue,
      );
      expect(
        find.byKey(_key('mcp-metric-tool-get_rating')),
        findsOneWidget,
      );
      expect(
        find.byKey(_key('mcp-metric-tool-get_recent_games')),
        findsOneWidget,
      );
      expect(find.byKey(_key('mcp-metric-tool-log_game')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-preview-value'))).data,
        _strings.previewValue('1640'),
      );
      expect(gateway.invokedTools, [(remoteServerId, 'get_rating')]);

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));

      expect(find.text(_strings.analysisTitle), findsOneWidget);
      expect(find.text('Chess coach · get_rating'), findsOneWidget);
      expect(
        find.byKey(_key('mcp-analysis-tool-get_recent_games')),
        findsOneWidget,
      );
      expect(
        find.byKey(_key('mcp-analysis-tool-get_rating')),
        findsNothing,
      );
      expect(find.byKey(_key('mcp-analysis-tool-log_game')), findsNothing);

      await _tap(
        tester,
        find.byKey(_key('mcp-analysis-tool-get_recent_games')),
      );
      await _tap(tester, find.byKey(_key('mcp-habit-toggle')));
      await _tap(tester, find.byKey(_key('mcp-wizard-save')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.habitRequired,
      );
      expect(gateway.createdBindings, isEmpty);

      await _tap(tester, find.byKey(_key('mcp-habit-$chessHabitId')));
      await _tap(tester, find.byKey(_key('mcp-poll-six-hours')));
      await _tap(tester, find.byKey(_key('mcp-wizard-save')));

      expect(find.byKey(_key('mcp-wizard-save')), findsNothing);
      expect(results, [true]);
      expect(gateway.createdBindings, hasLength(1));
      final request = gateway.createdBindings.single;
      expect(request.goalId, chessGoalId);
      expect(request.serverId, remoteServerId);
      expect(request.metricTool, 'get_rating');
      expect(request.jsonpathExpr, r'$');
      expect(request.analysisTools, ['get_recent_games']);
      expect(request.habitId, chessHabitId);
      expect(request.pollIntervalMin, 360);
      expect(gateway.progressRequests, isNotEmpty);
    });

    testWidgets('honors initialServerId and switches servers with preview', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway();
      final results = <bool?>[];
      await _openWizard(
        tester,
        gateway: gateway,
        results: results,
        initialServerId: macServerId,
      );

      await _pickGoalAndAdvance(tester);

      expect(
        tester
            .widget<LifeOsChip>(
              find.byKey(_key('mcp-wizard-server-$macServerId')),
            )
            .selected,
        isTrue,
      );
      expect(
        find.byKey(_key('mcp-metric-tool-read_screen_time')),
        findsOneWidget,
      );
      expect(
        find.byKey(_key('mcp-metric-tool-open_focus_session')),
        findsNothing,
      );
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-preview-value'))).data,
        _strings.previewValue('1640'),
      );
      expect(gateway.invokedTools.last, (macServerId, 'read_screen_time'));

      await _tap(
        tester,
        find.byKey(_key('mcp-wizard-server-$remoteServerId')),
      );

      expect(
        find.byKey(_key('mcp-metric-tool-read_screen_time')),
        findsNothing,
      );
      expect(
        find.byKey(_key('mcp-metric-tool-get_rating')),
        findsOneWidget,
      );
      expect(gateway.invokedTools.last, (remoteServerId, 'get_rating'));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-preview-value'))).data,
        _strings.previewValue('1640'),
      );
    });

    testWidgets('validates JSONPath preview, malformed and missing paths', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway()
        ..invokeResults['get_rating'] = {
          'content': [
            {
              'type': 'text',
              'text': '{"rating":1640,"opening":"Sicilian"}',
            },
          ],
        };
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);
      await _pickGoalAndAdvance(tester);

      await tester.enterText(find.byKey(_key('mcp-jsonpath-field')), r'$.');
      await tester.pump();
      await _tap(tester, find.byKey(_key('mcp-preview-button')));
      expect(find.text(_strings.previewFailed), findsOneWidget);

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.previewRequired,
      );
      expect(find.text(_strings.analysisTitle), findsNothing);

      await tester.enterText(
        find.byKey(_key('mcp-jsonpath-field')),
        r'$.missing',
      );
      await tester.pump();
      await _tap(tester, find.byKey(_key('mcp-preview-button')));
      expect(find.text(_strings.previewEmpty), findsOneWidget);

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.previewRequired,
      );

      await tester.enterText(
        find.byKey(_key('mcp-jsonpath-field')),
        r'$.rating',
      );
      await tester.pump();
      await _tap(tester, find.byKey(_key('mcp-preview-button')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-preview-value'))).data,
        _strings.previewValue('1640'),
      );

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(find.text(_strings.analysisTitle), findsOneWidget);
      expect(find.byKey(_key('mcp-wizard-validation')), findsNothing);
    });

    testWidgets('surfaces preview transport failures and recovers', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway()
        ..invokeFailure = const McpHubFailure(
          'offline',
          kind: McpHubFailureKind.offline,
        );
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);
      await _pickGoalAndAdvance(tester);

      expect(find.text(_strings.previewFailed), findsOneWidget);
      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.previewRequired,
      );

      gateway.invokeFailure = null;
      await _tap(tester, find.byKey(_key('mcp-preview-button')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-preview-value'))).data,
        _strings.previewValue('1640'),
      );
      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(find.text(_strings.analysisTitle), findsOneWidget);
    });

    testWidgets('omits empty JSONPath and optional habit and poll', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway();
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);
      await _pickGoalAndAdvance(tester);

      await tester.enterText(find.byKey(_key('mcp-jsonpath-field')), '');
      await tester.pump();
      await _tap(tester, find.byKey(_key('mcp-preview-button')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-preview-value'))).data,
        _strings.previewValue('1640'),
      );

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      await _tap(tester, find.byKey(_key('mcp-wizard-save')));

      expect(results, [true]);
      final request = gateway.createdBindings.single;
      expect(request.jsonpathExpr, isNull);
      expect(request.analysisTools, isEmpty);
      expect(request.habitId, isNull);
      expect(request.pollIntervalMin, isNull);
    });

    testWidgets('shows empty analysis and habit states and clears validation', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway(
        toolsByServer: {
          remoteServerId: [sampleChessTools().first],
          macServerId: sampleMacTools(),
        },
        habits: [],
      );
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);
      await _advanceToAnalysis(tester);

      expect(find.text(_strings.analysisEmpty), findsOneWidget);
      await _tap(tester, find.byKey(_key('mcp-habit-toggle')));
      expect(find.text(_strings.noHabits), findsOneWidget);

      await _tap(tester, find.byKey(_key('mcp-wizard-save')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.habitRequired,
      );
      expect(gateway.createdBindings, isEmpty);

      await _tap(tester, find.byKey(_key('mcp-habit-toggle')));
      expect(find.byKey(_key('mcp-wizard-validation')), findsNothing);
      await _tap(tester, find.byKey(_key('mcp-wizard-save')));

      expect(results, [true]);
      expect(gateway.createdBindings.single.habitId, isNull);
      expect(gateway.createdBindings.single.analysisTools, isEmpty);
    });

    testWidgets('blocks step two when the server exposes no read-only tools', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway(
        toolsByServer: {
          remoteServerId: [sampleChessTools().last],
          macServerId: sampleMacTools(),
        },
      );
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);
      await _pickGoalAndAdvance(tester);

      expect(find.text(_strings.noMetricTools), findsOneWidget);
      expect(find.byKey(_key('mcp-metric-tool-log_game')), findsNothing);
      expect(
        tester
            .widget<LifeOsTextButton>(
              find.byKey(_key('mcp-preview-button')),
            )
            .onPressed,
        isNull,
      );
      expect(gateway.invokedTools, isEmpty);

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.validationTool,
      );
      expect(find.text(_strings.analysisTitle), findsNothing);
    });

    testWidgets('shows no-goals guidance and keeps next blocked', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway(goals: []);
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);

      expect(find.text(_strings.noGoalsTitle), findsOneWidget);
      expect(find.text(_strings.noGoalsMessage), findsOneWidget);

      await _tap(tester, find.byKey(_key('mcp-wizard-next')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-validation'))).data,
        _strings.validationGoal,
      );
      expect(find.text(_strings.pickGoalTitle), findsNothing);
    });

    testWidgets('back keeps selections and cancel closes without saving', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway();
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);
      await _advanceToAnalysis(tester);

      await _tap(
        tester,
        find.byKey(_key('mcp-analysis-tool-get_recent_games')),
      );
      await _tap(tester, find.byKey(_key('mcp-wizard-back')));
      expect(find.text(_strings.pickMetricTitle), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-preview-value'))).data,
        _strings.previewValue('1640'),
      );

      await _tap(tester, find.byKey(_key('mcp-wizard-back')));
      expect(find.text(_strings.pickGoalTitle), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(_key('mcp-goal-$chessGoalId')),
          matching: find.byIcon(Icons.radio_button_checked),
        ),
        findsOneWidget,
      );

      await _tap(tester, find.byKey(_key('mcp-wizard-cancel')));
      expect(find.byKey(_key('mcp-wizard-cancel')), findsNothing);
      expect(results, [false]);
      expect(gateway.createdBindings, isEmpty);
    });

    testWidgets('save failure keeps the sheet open and retries cleanly', (
      tester,
    ) async {
      final gateway = FakeMcpHubGateway()
        ..createBindingFailure = const McpHubFailure('binding down');
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);
      await _advanceToAnalysis(tester);

      await _tap(tester, find.byKey(_key('mcp-wizard-save')));
      expect(
        tester.widget<Text>(find.byKey(_key('mcp-wizard-failure'))).data,
        _strings.bindingSaveFailed,
      );
      expect(find.byKey(_key('mcp-wizard-save')), findsOneWidget);
      expect(gateway.createdBindings, isEmpty);
      expect(results, isEmpty);

      gateway.createBindingFailure = null;
      await _tap(tester, find.byKey(_key('mcp-wizard-save')));
      expect(find.byKey(_key('mcp-wizard-save')), findsNothing);
      expect(results, [true]);
      expect(gateway.createdBindings, hasLength(1));
    });

    testWidgets('hub load failure disables the wizard', (tester) async {
      final gateway = FakeMcpHubGateway()
        ..fetchServersFailure = const McpHubFailure(
          'offline',
          kind: McpHubFailureKind.offline,
        );
      final results = <bool?>[];
      await _openWizard(tester, gateway: gateway, results: results);

      expect(find.text(_strings.errorMessage), findsOneWidget);
      expect(
        tester
            .widget<LifeOsButton>(find.byKey(_key('mcp-wizard-next')))
            .onPressed,
        isNull,
      );
    });
  });
}
