@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/assets/presentation/widgets/asset_goal_card.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'finance/assets_test_support.dart';
import 'finance/finance_test_support.dart';
import 'golden_shared.dart';

void main() {
  setUpAll(loadAppFonts);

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

  Widget assetsTabScene(GoldenVariant variant) => goldenApp(
    variant: variant,
    overrides: [
      financeDashboardControllerProvider.overrideWith(
        () => FixedFinanceDashboardController(dashboardState()),
      ),
      assetsControllerProvider.overrideWith(
        () => FixedAssetsController(AssetsPopulated(sampleOverview())),
      ),
    ],
    home: const FinanceDeepViewScreen(),
  );

  Widget goalScene(GoldenVariant variant, {required bool ready}) {
    final strings = AssetsStrings.forLanguage(
      isArabic: variant.locale.languageCode == 'ar',
    );
    final goal = sampleGoal(
      id: ready ? 'goal-ready' : 'goal-blocked',
      report: sampleGuardrailReport(ready: ready),
    );
    return goldenApp(
      variant: variant,
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            children: [AssetGoalCard(goal: goal, strings: strings)],
          ),
        ),
      ),
    );
  }

  final scenes = <String, Widget Function(GoldenVariant)>{
    'guardrail_blocked': (variant) => goalScene(variant, ready: false),
    'guardrail_ready': (variant) => goalScene(variant, ready: true),
  };

  for (final variant in goldenVariants) {
    testWidgets('golden assets_subtab_${variant.name}', (tester) async {
      applyVariant(tester, variant, surface: const Size(390, 2800));
      await tester.pumpWidget(assetsTabScene(variant));
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      final strings = AssetsStrings.forLanguage(
        isArabic: variant.locale.languageCode == 'ar',
      );
      await tester.tap(find.text(strings.sectionAssets));
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/finance_assets_subtab_${variant.name}.png'),
      );
    });
  }

  for (final scene in scenes.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${scene.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant, surface: const Size(390, 1000));
        await tester.pumpWidget(scene.value(variant));
        await tester.pump();
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/finance_${scene.key}_${variant.name}.png',
          ),
        );
      });
    }
  }
}
