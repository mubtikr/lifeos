@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/goal_binding_wizard.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/live_goal_progress_card.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/mcp_hub_panel.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'future_self/future_self_support.dart';
import 'golden_shared.dart';
import 'mcp_hub/mcp_hub_support.dart';

FakeFutureSelfGateway _coach() => FakeFutureSelfGateway(
  snapshot: const FutureSelfSnapshot(
    antiVision: '',
    visionStatements: [],
    goals: [],
  ),
);

List<Object> _overrides(FakeMcpHubGateway gateway) => [
  mcpHubGatewayProvider.overrideWithValue(gateway),
  futureSelfGatewayProvider.overrideWithValue(_coach()),
];

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i += 1) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

void _noop() {}

void main() {
  setUpAll(loadAppFonts);

  Future<void> expectPanel(
    WidgetTester tester,
    GoldenVariant variant,
  ) async {
    applyVariant(tester, variant, surface: const Size(390, 2400));
    await tester.pumpWidget(
      goldenApp(
        variant: variant,
        overrides: _overrides(FakeMcpHubGateway()),
        home: Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
              children: const [McpHubPanel()],
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/mcp_hub_panel_${variant.name}.png'),
    );
  }

  Future<void> expectWizard(
    WidgetTester tester,
    GoldenVariant variant, {
    required bool analysis,
  }) async {
    applyVariant(tester, variant, surface: const Size(390, 1400));
    await tester.pumpWidget(
      goldenApp(
        variant: variant,
        overrides: _overrides(FakeMcpHubGateway()),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: McpGoalBindingWizard(initialServerId: remoteServerId),
          ),
        ),
      ),
    );
    await _settle(tester);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-goal-$chessGoalId')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-wizard-next')),
    );
    if (analysis) {
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('mcp-wizard-next')),
      );
    }
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        'goldens/mcp_hub_wizard_${analysis ? 'analysis' : 'preview'}_'
        '${variant.name}.png',
      ),
    );
  }

  Future<void> expectProgressCard(
    WidgetTester tester,
    GoldenVariant variant,
  ) async {
    applyVariant(tester, variant);
    await tester.pumpWidget(
      goldenApp(
        variant: variant,
        overrides: _overrides(FakeMcpHubGateway()),
        home: Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
              children: [
                McpGoalProgressCard(
                  progress: sampleChessProgress(),
                  onRemove: _noop,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/mcp_hub_progress_card_${variant.name}.png'),
    );
  }

  for (final variant in goldenVariants) {
    testWidgets(
      'golden mcp_hub_panel_${variant.name}',
      (tester) => expectPanel(tester, variant),
    );
    testWidgets(
      'golden mcp_hub_wizard_preview_${variant.name}',
      (tester) => expectWizard(tester, variant, analysis: false),
    );
    testWidgets(
      'golden mcp_hub_wizard_analysis_${variant.name}',
      (tester) => expectWizard(tester, variant, analysis: true),
    );
    testWidgets(
      'golden mcp_hub_progress_card_${variant.name}',
      (tester) => expectProgressCard(tester, variant),
    );
  }
}
