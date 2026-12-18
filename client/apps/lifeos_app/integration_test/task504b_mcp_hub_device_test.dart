// Device walkthrough for TASK-504B: Universal MCP Client Hub UI — rendered
// from the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2), in Dark EN, Light EN and Dark RTL AR, covering the MCP Hub
// panel, Goal Binding Wizard preview/analysis steps, Live Goal Progress Card
// and the end-to-end bind-goal flow against the gateway fake.
//
// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/goal_binding_wizard.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/live_goal_progress_card.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/mcp_hub_panel.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../test/future_self/future_self_support.dart';
import '../test/mcp_hub/mcp_hub_support.dart';

GlobalKey _rootKey = GlobalKey();

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 1.5);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final bytes = data.buffer.asUint8List();
  final dir = Directory('${Directory.systemTemp.path}/task504b_shots')
    ..createSync(recursive: true);
  final file = File('${dir.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK504B_SHOT ${file.path} ${bytes.length}');
}

Widget _app({
  required Widget home,
  required List<Object> overrides,
  required Brightness brightness,
  required Locale locale,
}) => ProviderScope(
  key: UniqueKey(),
  overrides: overrides.cast(),
  child: RepaintBoundary(
    key: _rootKey,
    child: MaterialApp(
      theme: LifeOsTheme.build(brightness),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
      debugShowCheckedModeBanner: false,
    ),
  ),
);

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

Widget _panelScene() => Scaffold(
  body: SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
      children: const [McpHubPanel()],
    ),
  ),
);

Widget _wizardScene() => const Scaffold(
  body: SingleChildScrollView(
    child: McpGoalBindingWizard(initialServerId: remoteServerId),
  ),
);

Widget _progressScene() => Scaffold(
  body: SafeArea(
    child: ListView(
      padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
      children: [
        McpGoalProgressCard(progress: sampleChessProgress(), onRemove: _noop),
      ],
    ),
  ),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 120));
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _renderPanel(
  WidgetTester tester,
  String name, {
  required Brightness brightness,
  required Locale locale,
}) async {
  tester.view
    ..physicalSize = const Size(390, 2000)
    ..devicePixelRatio = 1;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: _panelScene(),
      overrides: _overrides(FakeMcpHubGateway()),
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  final strings = McpHubStrings.forLanguage(
    isArabic: locale.languageCode == 'ar',
  );
  expect(tester.takeException(), isNull, reason: name);
  expect(find.text(strings.title), findsOneWidget, reason: name);
  expect(
    find.byKey(
      const ValueKey<String>('mcp-server-card-$remoteServerId'),
    ),
    findsOneWidget,
    reason: name,
  );
  expect(find.text(strings.diagBuildingTitle), findsOneWidget, reason: name);
  await _capture(name);
}

Future<void> _renderWizard(
  WidgetTester tester,
  String name, {
  required Brightness brightness,
  required Locale locale,
  required bool analysis,
}) async {
  tester.view
    ..physicalSize = const Size(390, 1400)
    ..devicePixelRatio = 1;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: _wizardScene(),
      overrides: _overrides(FakeMcpHubGateway()),
      brightness: brightness,
      locale: locale,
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
    expect(
      find.byKey(const ValueKey<String>('mcp-wizard-save')),
      findsOneWidget,
      reason: name,
    );
  } else {
    expect(
      find.byKey(const ValueKey<String>('mcp-preview-value')),
      findsOneWidget,
      reason: name,
    );
  }
  expect(tester.takeException(), isNull, reason: name);
  await _capture(name);
}

Future<void> _renderProgress(
  WidgetTester tester,
  String name, {
  required Brightness brightness,
  required Locale locale,
}) async {
  tester.view
    ..physicalSize = const Size(390, 900)
    ..devicePixelRatio = 1;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: _progressScene(),
      overrides: _overrides(FakeMcpHubGateway()),
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  final strings = McpHubStrings.forLanguage(
    isArabic: locale.languageCode == 'ar',
  );
  expect(tester.takeException(), isNull, reason: name);
  expect(find.text(strings.diagBuildingTitle), findsOneWidget, reason: name);
  await _capture(name);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('MCP hub panel renders Dark EN, Light EN and Dark RTL AR', (
    tester,
  ) async {
    await _renderPanel(
      tester,
      'mcp_hub_panel_dark_en',
      brightness: Brightness.dark,
      locale: const Locale('en'),
    );
    await _renderPanel(
      tester,
      'mcp_hub_panel_light_en',
      brightness: Brightness.light,
      locale: const Locale('en'),
    );
    await _renderPanel(
      tester,
      'mcp_hub_panel_dark_rtl_ar',
      brightness: Brightness.dark,
      locale: const Locale('ar'),
    );
  });

  testWidgets('goal binding wizard and progress card render all variants', (
    tester,
  ) async {
    for (final entry in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('light_en', Brightness.light, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _renderWizard(
        tester,
        'mcp_hub_wizard_preview_${entry.$1}',
        brightness: entry.$2,
        locale: entry.$3,
        analysis: false,
      );
      await _renderWizard(
        tester,
        'mcp_hub_wizard_analysis_${entry.$1}',
        brightness: entry.$2,
        locale: entry.$3,
        analysis: true,
      );
      await _renderProgress(
        tester,
        'mcp_hub_progress_card_${entry.$1}',
        brightness: entry.$2,
        locale: entry.$3,
      );
    }
  });

  testWidgets('bind a goal end-to-end from the MCP hub panel', (tester) async {
    final gateway = FakeMcpHubGateway();
    const strings = McpHubStrings.forLanguage(isArabic: false);
    tester.view
      ..physicalSize = const Size(390, 2000)
      ..devicePixelRatio = 1;
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: _panelScene(),
        overrides: _overrides(gateway),
        brightness: Brightness.dark,
        locale: const Locale('en'),
      ),
    );
    await _settle(tester);
    expect(find.text(strings.title), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey<String>('mcp-bind-goal')));
    expect(find.text(strings.wizardTitle), findsOneWidget);

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-goal-$chessGoalId')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-wizard-next')),
    );
    expect(
      find.text(strings.previewValue('1640')),
      findsOneWidget,
    );

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-wizard-next')),
    );
    expect(
      find.descendant(
        of: find.byType(McpGoalBindingWizard),
        matching: find.text('Chess coach · get_rating'),
      ),
      findsOneWidget,
    );

    await _tap(
      tester,
      find.byKey(
        const ValueKey<String>('mcp-analysis-tool-get_recent_games'),
      ),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-habit-toggle')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-habit-$chessHabitId')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-poll-six-hours')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('mcp-wizard-save')),
    );

    expect(find.byKey(const ValueKey<String>('mcp-wizard-save')), findsNothing);
    expect(gateway.createdBindings, hasLength(1));
    final request = gateway.createdBindings.single;
    expect(request.goalId, chessGoalId);
    expect(request.serverId, remoteServerId);
    expect(request.metricTool, 'get_rating');
    expect(request.jsonpathExpr, r'$');
    expect(request.analysisTools, ['get_recent_games']);
    expect(request.habitId, chessHabitId);
    expect(request.pollIntervalMin, 360);
    expect(find.text(strings.bindingSaved), findsOneWidget);
    final hub = gateway.bindings.last;
    expect(
      find.byKey(ValueKey<String>('mcp-progress-card-${hub.id}')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await _capture('mcp_hub_bind_flow_saved');
  });
}

void _noop() {}
