@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/application/finance_triage_controller.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/finance/presentation/finance_triage_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/widgets/sms_sandbox_box.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'finance/finance_test_support.dart';
import 'golden_shared.dart';

const _arabicVodafoneSms =
    'تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح. '
    'رصيدك الحالي 1,120 جنيه';

void main() {
  setUpAll(loadAppFonts);

  final now = DateTime.utc(2026, 12, 15);

  TriageEntry entry({
    String id = 'tx-pending',
    String amount = '185.00',
    String? merchant = 'ZAYED COFFEE',
    String? counterparty,
    IntentBucket? bucket = IntentBucket.lifestyleWant,
    bool flagged = false,
    String? walletLabel = 'CIB Card',
  }) => TriageEntry(
    transaction: sampleTransaction(
      id: id,
      amount: amount,
      merchant: merchant,
      counterparty: counterparty,
      intentBucket: bucket,
      triageStatus: TriageStatus.pendingReview,
      impulseFlagged: flagged,
    ),
    walletLabel: walletLabel,
  );

  Widget triageScene(GoldenVariant variant, FinanceTriageState state) =>
      goldenApp(
        variant: variant,
        overrides: [
          financeTriageControllerProvider.overrideWith(
            () => FixedFinanceTriageController(state),
          ),
        ],
        home: const Scaffold(
          body: SafeArea(
            child: Align(
              alignment: AlignmentDirectional.bottomCenter,
              child: FinanceTriageSheet(),
            ),
          ),
        ),
      );

  FinanceDashboardPopulated dashboardState({String query = ''}) {
    final accounts = [
      sampleAccount(),
      sampleAccount(
        id: 'acc-bank',
        name: 'CIB Current',
        accountType: 'bank',
        balance: '12000.00',
      ),
    ];
    final transactions = [
      sampleTransaction(
        id: 't1',
        merchant: 'ZAYED COFFEE',
        intentBucket: IntentBucket.lifestyleWant,
        amount: '185.00',
        createdAt: DateTime.utc(2026, 12, 10),
      ),
      sampleTransaction(
        id: 't2',
        merchant: 'Vodafone Cash',
        intentBucket: IntentBucket.essentialNeed,
        createdAt: DateTime.utc(2026, 12, 9),
      ),
      sampleTransaction(
        id: 't3',
        direction: 'credit',
        merchant: 'Studio retainer',
        intentBucket: IntentBucket.businessInvestment,
        amount: '4000.00',
        createdAt: DateTime.utc(2026, 12),
      ),
      sampleTransaction(
        id: 't4',
        merchant: 'Home rent',
        intentBucket: IntentBucket.essentialNeed,
        amount: '3000.00',
        createdAt: DateTime.utc(2026, 11, 20),
      ),
    ];
    final alerts = [
      RecurringBillAlert(
        title: 'Netflix',
        direction: 'bill',
        amount: dec('165.00'),
        currency: 'EGP',
        cadence: 'monthly',
        nextDueDate: '2026-12-16',
        hoursUntilDue: 20,
      ),
    ];
    return FinanceDashboardPopulated(
      accounts: accounts,
      transactions: transactions,
      alerts: alerts,
      query: query,
      now: now,
    );
  }

  Widget dashboardScene(
    GoldenVariant variant,
    FinanceDashboardState state,
  ) => goldenApp(
    variant: variant,
    overrides: [
      financeDashboardControllerProvider.overrideWith(
        () => FixedFinanceDashboardController(state),
      ),
    ],
    home: const FinanceDeepViewScreen(),
  );

  Widget wizardScene(
    GoldenVariant variant,
    ShortcutsWizardState state, {
    bool ios = true,
  }) => goldenApp(
    variant: variant,
    overrides: [
      platformCapabilitiesProvider.overrideWithValue(
        PlatformCapabilities(
          platform: ios ? TargetPlatform.iOS : TargetPlatform.macOS,
        ),
      ),
      shortcutsWizardControllerProvider.overrideWith(
        () => FixedShortcutsWizardController(state),
      ),
    ],
    home: const ShortcutsWizardScreen(),
  );

  Widget sandboxScene(GoldenVariant variant, ShortcutsWizardState state) =>
      goldenApp(
        variant: variant,
        overrides: [
          shortcutsWizardControllerProvider.overrideWith(
            () => FixedShortcutsWizardController(state),
          ),
        ],
        home: const Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: SmsSandboxBox(),
            ),
          ),
        ),
      );

  final parsedPreview = CaptureDryRunPreview(
    direction: 'debit',
    amount: dec('350.00'),
    currency: 'EGP',
    merchant: 'Vodafone Cash',
    intentBucket: IntentBucket.essentialNeed,
    triageStatus: TriageStatus.pendingReview,
    accountId: 'acc-vf',
    accountName: 'Vodafone Cash',
    institution: 'vodafone_cash',
  );

  final scenes = <String, Widget Function(GoldenVariant)>{
    'triage_populated': (variant) =>
        triageScene(variant, FinanceTriagePopulated(entries: [entry()])),
    'triage_flagged': (variant) => triageScene(
      variant,
      FinanceTriagePopulated(entries: [entry(flagged: true)]),
    ),
    'triage_needs_review': (variant) => triageScene(
      variant,
      FinanceTriagePopulated(
        entries: [
          entry(
            amount: '1,500.00',
            merchant: null,
            counterparty: 'ahmed.ali@instapay',
            bucket: null,
            walletLabel: null,
          ),
        ],
      ),
    ),
    'triage_loading': (variant) =>
        triageScene(variant, const FinanceTriageLoading()),
    'triage_empty': (variant) =>
        triageScene(variant, const FinanceTriageEmpty()),
    'triage_error': (variant) =>
        triageScene(variant, const FinanceTriageError()),
    'triage_offline': (variant) =>
        triageScene(variant, FinanceTriageOffline(entries: [entry()])),
    'dashboard_populated': (variant) =>
        dashboardScene(variant, dashboardState()),
    'dashboard_search_results': (variant) =>
        dashboardScene(variant, dashboardState(query: 'zayed')),
    'dashboard_loading': (variant) =>
        dashboardScene(variant, const FinanceDashboardLoading()),
    'dashboard_empty': (variant) =>
        dashboardScene(variant, const FinanceDashboardEmpty()),
    'dashboard_error': (variant) =>
        dashboardScene(variant, const FinanceDashboardError()),
    'dashboard_offline': (variant) => dashboardScene(
      variant,
      FinanceDashboardOffline(
        accounts: dashboardState().accounts,
        transactions: dashboardState().transactions,
        alerts: dashboardState().alerts,
        now: now,
      ),
    ),
    'wizard_sources': (variant) =>
        wizardScene(variant, const ShortcutsWizardState()),
    'wizard_step_vodafone_cash': (variant) => wizardScene(
      variant,
      const ShortcutsWizardState(
        step: WizardStep.automation,
        selectedSource: 'vodafone_cash',
      ),
    ),
    'wizard_unavailable': (variant) => wizardScene(
      variant,
      const ShortcutsWizardState(),
      ios: false,
    ),
    'sandbox_empty': (variant) =>
        sandboxScene(variant, const ShortcutsWizardState()),
    'sandbox_populated_ar': (variant) => sandboxScene(
      variant,
      ShortcutsWizardState(
        step: WizardStep.test,
        selectedSource: 'vodafone_cash',
        sandboxPhase: SandboxPhase.parsed,
        sandboxText: _arabicVodafoneSms,
        sandboxPreview: parsedPreview,
      ),
    ),
    'sandbox_unparseable': (variant) => sandboxScene(
      variant,
      const ShortcutsWizardState(
        step: WizardStep.test,
        selectedSource: 'vodafone_cash',
        sandboxPhase: SandboxPhase.unparseable,
        sandboxText: 'not a bank sms',
      ),
    ),
    'sandbox_loading': (variant) => sandboxScene(
      variant,
      const ShortcutsWizardState(
        selectedSource: 'vodafone_cash',
        sandboxPhase: SandboxPhase.testing,
        sandboxText: _arabicVodafoneSms,
      ),
    ),
    'sandbox_error': (variant) => sandboxScene(
      variant,
      const ShortcutsWizardState(
        selectedSource: 'vodafone_cash',
        sandboxPhase: SandboxPhase.failed,
        sandboxText: 'not a bank sms',
      ),
    ),
    'sandbox_offline': (variant) => sandboxScene(
      variant,
      const ShortcutsWizardState(
        selectedSource: 'vodafone_cash',
        sandboxPhase: SandboxPhase.offline,
        sandboxText: _arabicVodafoneSms,
      ),
    ),
  };

  for (final scene in scenes.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${scene.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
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
