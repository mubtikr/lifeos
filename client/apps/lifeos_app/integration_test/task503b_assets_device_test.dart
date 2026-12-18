// Device walkthrough for TASK-503B: Assets, Net Worth Allocation Ring and
// Upgrade Guardrail UI — rendered from the app's own pixels on Android
// (Genymotion), iOS Simulator and macOS (Doc 09 Guard 2), in Dark EN, Light EN
// and Dark RTL AR, covering the Assets sub-tab, guarded goal states and the
// live refresh/link/save flow against the gateway.
//
// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/data/assets_gateway.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/assets/presentation/widgets/asset_goal_card.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../test/finance/assets_test_support.dart';
import '../test/finance/finance_test_support.dart';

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
  final dir = Directory('${Directory.systemTemp.path}/task503b_shots')
    ..createSync(recursive: true);
  final file = File('${dir.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK503B_SHOT ${file.path} ${bytes.length}');
}

Widget _app({
  required Widget home,
  List<Object> overrides = const [],
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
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

FinanceDashboardPopulated _dashboard() => FinanceDashboardPopulated(
  accounts: [sampleAccount()],
  transactions: [
    sampleTransaction(
      id: 't1',
      merchant: 'ZAYED COFFEE',
      intentBucket: IntentBucket.lifestyleWant,
    ),
  ],
  alerts: const [],
  now: DateTime.utc(2026, 12, 15),
);

List<Object> _assetsOverrides(AssetsState state) => [
  financeDashboardControllerProvider.overrideWith(
    () => FixedFinanceDashboardController(_dashboard()),
  ),
  assetsControllerProvider.overrideWith(() => FixedAssetsController(state)),
];

Future<void> _renderAssetsTab(
  WidgetTester tester,
  String name, {
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  AssetsState? state,
}) async {
  tester.view
    ..physicalSize = const Size(390, 2400)
    ..devicePixelRatio = 1;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: const FinanceDeepViewScreen(),
      overrides: _assetsOverrides(
        state ?? AssetsPopulated(sampleOverview()),
      ),
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  final label = locale.languageCode == 'ar'
      ? 'الأصول وصافي الثروة'
      : 'Assets & Net Worth';
  await tester.tap(find.text(label));
  await _settle(tester);
  expect(tester.takeException(), isNull, reason: name);
  expect(
    find.text(
      locale.languageCode == 'ar'
          ? 'توزيع صافي الثروة'
          : 'Net Worth Allocation',
    ),
    findsOneWidget,
  );
  await _capture(name);
}

Widget _goalScene({required bool ready, required Locale locale}) {
  final strings = AssetsStrings.forLanguage(
    isArabic: locale.languageCode == 'ar',
  );
  final goal = sampleGoal(
    id: ready ? 'goal-ready' : 'goal-blocked',
    report: sampleGuardrailReport(ready: ready),
  );
  return Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        children: [AssetGoalCard(goal: goal, strings: strings)],
      ),
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('assets sub-tab renders Dark EN, Light EN and Dark RTL AR', (
    tester,
  ) async {
    await _renderAssetsTab(tester, 'assets_subtab_dark_en');
    await _renderAssetsTab(
      tester,
      'assets_subtab_light_en',
      brightness: Brightness.light,
    );
    await _renderAssetsTab(
      tester,
      'assets_subtab_dark_rtl_ar',
      locale: const Locale('ar'),
    );
  });

  testWidgets('guardrail meter renders blocked and ready states', (
    tester,
  ) async {
    for (final entry in <(String, bool, Brightness, Locale)>[
      ('guardrail_blocked_dark_en', false, Brightness.dark, const Locale('en')),
      ('guardrail_ready_light_en', true, Brightness.light, const Locale('en')),
      (
        'guardrail_blocked_dark_rtl_ar',
        false,
        Brightness.dark,
        const Locale('ar'),
      ),
      (
        'guardrail_ready_dark_rtl_ar',
        true,
        Brightness.dark,
        const Locale('ar'),
      ),
    ]) {
      tester.view
        ..physicalSize = const Size(390, 1000)
        ..devicePixelRatio = 1;
      _rootKey = GlobalKey();
      await tester.pumpWidget(
        _app(
          home: _goalScene(ready: entry.$2, locale: entry.$4),
          brightness: entry.$3,
          locale: entry.$4,
        ),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull, reason: entry.$1);
      await _capture(entry.$1);
    }
  });

  testWidgets('assets actions refresh, link and add asset/goal', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    final gateway = FakeAssetsGateway();
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(_dashboard()),
          ),
          assetsGatewayProvider.overrideWithValue(gateway),
        ],
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('Assets & Net Worth'));
    await _settle(tester);
    expect(find.text('Net Worth Allocation'), findsOneWidget);
    expect(find.text('2020 Hyundai Elantra'), findsOneWidget);
    expect(find.text('Money Pit alert'), findsOneWidget);

    final refresh = find.byKey(
      const ValueKey<String>('asset-refresh-asset-vehicle'),
    );
    await tester.ensureVisible(refresh);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(refresh);
    await _settle(tester);
    expect(gateway.revalueCalls, ['asset-vehicle']);
    expect(find.text('Live market band updated'), findsOneWidget);

    final link = find.byKey(
      const ValueKey<String>('asset-link-asset-vehicle'),
    );
    await tester.ensureVisible(link);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(link);
    await _settle(tester);
    expect(gateway.autoLinkCalls, ['asset-vehicle']);
    expect(find.text('Linked 2 expenses to TCO'), findsOneWidget);

    final addAsset = find.byKey(const ValueKey<String>('assets-add-asset'));
    await tester.ensureVisible(addAsset);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(addAsset);
    await _settle(tester);
    expect(find.text('Add a tangible asset'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey<String>('asset-form-make')),
      'Porsche',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('asset-form-model')),
      '911',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('asset-form-year')),
      '2024',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('asset-form-price')),
      '900000',
    );
    final saveAsset = find.byKey(const ValueKey<String>('asset-form-save'));
    await tester.ensureVisible(saveAsset);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(saveAsset);
    await _settle(tester);
    expect(gateway.createAssetRequests, hasLength(1));
    expect(find.text('2024 Porsche 911'), findsOneWidget);
    await _capture('assets_after_add_dark_en');
  });
}
