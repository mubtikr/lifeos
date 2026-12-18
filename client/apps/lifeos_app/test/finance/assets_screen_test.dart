import 'package:api_client/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/data/assets_gateway.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/horizon/data/external_url_launcher.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import 'assets_test_support.dart';
import 'finance_test_support.dart';

class _FakeExternalUrlLauncher implements ExternalUrlLauncher {
  final List<Uri> launched = [];
  bool result = true;

  @override
  Future<bool> launchExternal(Uri url) async {
    launched.add(url);
    return result;
  }

  @override
  Future<bool> openAppSettings() async => true;
}

void main() {
  Future<void> pumpFrames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  FinanceDashboardPopulated dashboardState() => FinanceDashboardPopulated(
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

  Future<void> pumpScreen(
    WidgetTester tester, {
    FakeAssetsGateway? gateway,
    AssetsController? fixedAssets,
    _FakeExternalUrlLauncher? launcher,
    bool arabic = false,
    Size surface = const Size(390, 2000),
  }) async {
    tester.view
      ..physicalSize = surface
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final overrides = <Object>[
      financeDashboardControllerProvider.overrideWith(
        () => FixedFinanceDashboardController(dashboardState()),
      ),
      if (fixedAssets != null)
        assetsControllerProvider.overrideWith(() => fixedAssets)
      else
        assetsGatewayProvider.overrideWithValue(gateway ?? FakeAssetsGateway()),
      if (launcher != null)
        externalUrlLauncherProvider.overrideWithValue(launcher),
    ];
    await tester.pumpWidget(
      KeyedSubtree(
        key: UniqueKey(),
        child: goldenApp(
          home: const FinanceDeepViewScreen(),
          variant: goldenVariants[arabic ? 2 : 0],
          overrides: overrides,
        ),
      ),
    );
    await pumpFrames(tester);
  }

  Future<void> openAssets(WidgetTester tester, {bool arabic = false}) async {
    await tester.tap(
      find.text(arabic ? 'الأصول وصافي الثروة' : 'Assets & Net Worth'),
    );
    await pumpFrames(tester);
  }

  group('Assets sub-tab', () {
    testWidgets('switch opens allocation, cards, goals and returns', (
      tester,
    ) async {
      await pumpScreen(tester, gateway: FakeAssetsGateway());
      expect(find.text('Spending categories'), findsOneWidget);
      await openAssets(tester);
      expect(
        find.byKey(const ValueKey<String>('assets-section')),
        findsOneWidget,
      );
      expect(find.text('Net Worth Allocation'), findsOneWidget);
      expect(find.text('2020 Hyundai Elantra'), findsOneWidget);
      expect(find.text('2018 Nasr City Family Apartment'), findsOneWidget);
      expect(find.text('2023 Kia Sportage'), findsOneWidget);
      expect(find.text('Money Pit alert'), findsOneWidget);
      expect(find.text('Dubizzle'), findsWidgets);
      expect(find.text('FB Marketplace'), findsOneWidget);
      expect(find.text('Blocked — Overextended'), findsOneWidget);
      expect(find.text('6-month cash floor'), findsOneWidget);
      expect(find.text('Single-asset net-worth cap'), findsOneWidget);
      expect(find.text('Monthly TCO vs income'), findsOneWidget);
      expect(find.text('Trade-in swap gap'), findsOneWidget);
      expect(find.text('Monthly TCO'), findsWidgets);
      expect(find.text('Oil & filter · 10 Jan 2027'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Overview'));
      await pumpFrames(tester);
      expect(find.text('Spending categories'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('assets-section')),
        findsNothing,
      );
    });

    testWidgets('loading, empty, offline and error faces render calmly', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        fixedAssets: FixedAssetsController(const AssetsLoading()),
      );
      await openAssets(tester);
      expect(find.text('Loading your assets…'), findsOneWidget);
      expect(find.byType(LoadingShimmer), findsWidgets);

      await pumpScreen(
        tester,
        gateway: FakeAssetsGateway(
          AssetOverviewDto(
            allocation: sampleAllocation(
              liquidCash: '0',
              businessRunway: '0',
              appreciatingAssets: '0',
              depreciatingAssets: '0',
              totalNetWorth: '0',
            ),
          ),
        ),
      );
      await openAssets(tester);
      expect(find.text('No assets tracked yet'), findsOneWidget);
      expect(find.text('Add Asset'), findsOneWidget);

      await pumpScreen(
        tester,
        fixedAssets: FixedAssetsController(
          AssetsOffline(sampleOverview()),
        ),
      );
      await openAssets(tester);
      expect(
        find.text('You are offline — showing your last saved snapshot.'),
        findsOneWidget,
      );
      expect(find.text('Net Worth Allocation'), findsOneWidget);

      final failing = FakeAssetsGateway()
        ..fetchFailure = const AssetsFailure('server');
      await pumpScreen(tester, gateway: failing);
      await openAssets(tester);
      expect(find.text('Couldn’t load your assets'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      failing.fetchFailure = null;
      await tester.tap(find.text('Try again'));
      await pumpFrames(tester);
      expect(find.text('Net Worth Allocation'), findsOneWidget);
      expect(failing.fetchCalls, 2);
    });

    testWidgets('source pill launches the listing externally', (tester) async {
      final launcher = _FakeExternalUrlLauncher();
      await pumpScreen(
        tester,
        gateway: FakeAssetsGateway(),
        launcher: launcher,
      );
      await openAssets(tester);
      final pill = find.text('Dubizzle').first;
      await tester.ensureVisible(pill);
      await tester.pump();
      await tester.tap(pill);
      await tester.pump();
      expect(launcher.launched, hasLength(1));
      expect(
        launcher.launched.single.toString(),
        'https://www.dubizzle.com.eg/motors/used-cars/hyundai/elantra',
      );
    });

    testWidgets('refresh live value updates the band and surfaces cooldown', (
      tester,
    ) async {
      final gateway = FakeAssetsGateway();
      await pumpScreen(tester, gateway: gateway);
      await openAssets(tester);
      final refresh = find.byKey(
        const ValueKey<String>('asset-refresh-asset-vehicle'),
      );
      await tester.ensureVisible(refresh);
      await tester.pump();
      await tester.tap(refresh);
      await pumpFrames(tester);
      expect(gateway.revalueCalls, ['asset-vehicle']);
      expect(find.text('Live market band updated'), findsOneWidget);

      gateway.refreshValuationFailure = const AssetsFailure(
        'cooldown',
        kind: AssetsFailureKind.cooldown,
        statusCode: 429,
        code: 'valuation_cooldown',
      );
      await tester.tap(refresh);
      await pumpFrames(tester);
      expect(
        find.text(
          'A valuation was refreshed recently. Try again in a few days.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('link recent expenses reports the linked count', (
      tester,
    ) async {
      final gateway = FakeAssetsGateway();
      await pumpScreen(tester, gateway: gateway);
      await openAssets(tester);
      final link = find.byKey(
        const ValueKey<String>('asset-link-asset-vehicle'),
      );
      await tester.ensureVisible(link);
      await tester.pump();
      await tester.tap(link);
      await pumpFrames(tester);
      expect(gateway.autoLinkCalls, ['asset-vehicle']);
      expect(find.text('Linked 2 expenses to TCO'), findsOneWidget);
    });

    testWidgets('add asset sheet validates and creates the asset', (
      tester,
    ) async {
      final gateway = FakeAssetsGateway();
      await pumpScreen(tester, gateway: gateway);
      await openAssets(tester);
      final add = find.byKey(const ValueKey<String>('assets-add-asset'));
      await tester.ensureVisible(add);
      await tester.pump();
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.text('Add a tangible asset'), findsOneWidget);

      final save = find.byKey(const ValueKey<String>('asset-form-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();
      expect(find.text('Enter a make or issuer'), findsOneWidget);
      expect(find.text('Enter a model or title'), findsOneWidget);
      expect(find.text('Enter a valid number'), findsOneWidget);
      expect(gateway.createAssetRequests, isEmpty);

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
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(gateway.createAssetRequests, hasLength(1));
      final request = gateway.createAssetRequests.single;
      expect(request.assetClass, 'vehicle');
      expect(request.make, 'Porsche');
      expect(request.model, '911');
      expect(request.year, 2024);
      expect(request.purchasePrice, '900000');
      expect(find.text('Asset added to your net worth'), findsOneWidget);
      expect(find.text('2024 Porsche 911'), findsOneWidget);
    });

    testWidgets('add goal sheet validates and saves with trade-in', (
      tester,
    ) async {
      final gateway = FakeAssetsGateway();
      await pumpScreen(tester, gateway: gateway);
      await openAssets(tester);
      final add = find.byKey(const ValueKey<String>('assets-add-goal'));
      await tester.ensureVisible(add);
      await tester.pump();
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.text('Plan an upgrade safely'), findsOneWidget);

      final save = find.byKey(const ValueKey<String>('goal-form-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();
      expect(find.text('Enter a name'), findsOneWidget);
      expect(find.text('Enter a valid number'), findsNWidgets(4));
      expect(gateway.createGoalRequests, isEmpty);

      await tester.enterText(
        find.byKey(const ValueKey<String>('goal-form-name')),
        'Studio camera kit',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('goal-form-target')),
        '120000',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('goal-form-essentials')),
        '20000',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('goal-form-income')),
        '40000',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('goal-form-operating')),
        '1500',
      );
      final dropdown = find.byKey(
        const ValueKey<String>('goal-form-tradein'),
      );
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('2020 Hyundai Elantra').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(gateway.createGoalRequests, hasLength(1));
      final request = gateway.createGoalRequests.single;
      expect(request.targetTitle, 'Studio camera kit');
      expect(request.targetMedianPrice, '120000');
      expect(request.monthlyEssentialExpenses, '20000');
      expect(request.monthlyIncome, '40000');
      expect(request.newMonthlyOperatingCost, '1500');
      expect(request.tradeInAssetId, 'asset-vehicle');
      expect(find.text('Upgrade goal saved'), findsOneWidget);
      expect(find.text('Studio camera kit'), findsOneWidget);
    });

    testWidgets('ready goal shows pass gates and buy-now copy', (
      tester,
    ) async {
      final readyGoal = sampleGoal(
        id: 'goal-ready',
        title: 'Studio camera kit',
        targetMedianPrice: '120000',
        tradeInAssetId: null,
        report: sampleGuardrailReport(ready: true, withTradeIn: false),
      );
      await pumpScreen(
        tester,
        fixedAssets: FixedAssetsController(
          AssetsPopulated(sampleOverview(goals: [readyGoal])),
        ),
      );
      await openAssets(tester);
      expect(find.text('Ready to buy'), findsOneWidget);
      expect(find.text('You can buy now'), findsOneWidget);
      expect(find.text('Within limit'), findsNWidgets(3));
      expect(
        find.text('No trade-in asset selected for this goal.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Targets: net worth 1,600,000 EGP'),
        findsOneWidget,
      );
    });

    testWidgets('Arabic locale renders RTL copy and switch labels', (
      tester,
    ) async {
      await pumpScreen(tester, gateway: FakeAssetsGateway(), arabic: true);
      expect(find.text('الأصول وصافي الثروة'), findsOneWidget);
      await openAssets(tester, arabic: true);
      expect(find.text('توزيع صافي الثروة'), findsOneWidget);
      expect(find.text('نطاق السوق الحالي'), findsWidgets);
      expect(find.text('تنبيه بئر المصاريف'), findsOneWidget);
      expect(find.text('متوقف — تجاوز القدرة'), findsOneWidget);
      expect(find.text('أصولك'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
