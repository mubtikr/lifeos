import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/application/finance_triage_controller.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/finance/presentation/finance_triage_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/impulse_warning_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import 'finance_test_support.dart';

const _arabicVodafoneSms =
    'تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح. '
    'رصيدك الحالي 1,120 جنيه';

void main() {
  final now = DateTime.utc(2026, 12, 15);

  Future<void> pumpScene(
    WidgetTester tester,
    Widget home, {
    List<Object> overrides = const [],
    bool arabic = false,
    Size surface = const Size(390, 1600),
  }) async {
    tester.view
      ..physicalSize = surface
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final variant = goldenVariants[arabic ? 2 : 0];
    await tester.pumpWidget(
      goldenApp(home: home, variant: variant, overrides: overrides),
    );
    // Bounded pumping: the obsidian shimmer repeats forever, so
    // pumpAndSettle would time out on the Loading faces.
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  FinanceDashboardState populatedState({String query = ''}) =>
      FinanceDashboardPopulated(
        accounts: [
          sampleAccount(),
          sampleAccount(
            id: 'acc-bank',
            name: 'CIB Current',
            accountType: 'bank',
            balance: '12000.00',
          ),
        ],
        transactions: [
          sampleTransaction(
            id: 't1',
            merchant: 'ZAYED COFFEE',
            intentBucket: IntentBucket.lifestyleWant,
            amount: '185.00',
          ),
          sampleTransaction(
            id: 't2',
            merchant: 'Vodafone Cash',
            intentBucket: IntentBucket.essentialNeed,
          ),
          sampleTransaction(
            id: 't3',
            direction: 'credit',
            merchant: 'Retainer',
            amount: '4000.00',
            intentBucket: IntentBucket.businessInvestment,
          ),
        ],
        alerts: [
          RecurringBillAlert(
            id: 'rec-1',
            title: 'Netflix',
            direction: 'bill',
            amount: dec('165.00'),
            currency: 'EGP',
            cadence: 'monthly',
            nextDueDate: '2026-12-16',
            hoursUntilDue: 20,
          ),
        ],
        query: query,
        now: now,
      );

  TriageEntry pendingEntry({
    String id = 'tx-pending',
    String amount = '350.00',
    String merchant = 'Vodafone Cash',
    IntentBucket? bucket = IntentBucket.essentialNeed,
    bool flagged = false,
    String? walletLabel = 'Vodafone Cash',
    String? counterparty,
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

  group('Finance Deep View states', () {
    testWidgets('loading shows the obsidian shimmer skeletons', (tester) async {
      await pumpScene(
        tester,
        const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(
              const FinanceDashboardLoading(),
            ),
          ),
        ],
      );
      expect(find.byType(LoadingShimmer), findsWidgets);
      expect(find.text('Loading your money…'), findsOneWidget);
    });

    testWidgets('empty shows purposeful guidance and Add wallet CTA', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(
              const FinanceDashboardEmpty(),
            ),
          ),
        ],
      );
      expect(find.text('Add your first wallet'), findsOneWidget);
      expect(
        find.text('Add your first wallet to see your money at a glance.'),
        findsOneWidget,
      );
      expect(find.text('Add wallet'), findsOneWidget);
    });

    testWidgets('populated renders wallets, ring, cashflow, bills, ledger', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(populatedState()),
          ),
        ],
        surface: const Size(390, 2600),
      );
      expect(find.text('Vodafone Cash'), findsWidgets);
      expect(find.text('CIB Current'), findsWidgets);
      expect(find.text('Spending categories'), findsOneWidget);
      expect(find.text('This month & runway'), findsOneWidget);
      expect(find.text('Recurring bills'), findsOneWidget);
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('ZAYED COFFEE'), findsOneWidget);
      expect(find.text('Essential Needs'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('offline shows the muted cached-data banner', (tester) async {
      await pumpScene(
        tester,
        const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(
              FinanceDashboardOffline(
                accounts: [sampleAccount()],
                transactions: [sampleTransaction(merchant: 'ZAYED COFFEE')],
                alerts: const [],
                now: now,
              ),
            ),
          ),
        ],
      );
      expect(
        find.text('Showing cached data — will sync when online'),
        findsOneWidget,
      );
      expect(find.text('ZAYED COFFEE'), findsOneWidget);
    });

    testWidgets('error shows calm copy and a working retry button', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(
              const FinanceDashboardError(),
            ),
          ),
        ],
      );
      expect(find.text("Couldn't load your finance view"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load your finance view"), findsOneWidget);
    });

    testWidgets('search query with no matches shows the search empty state', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(
              populatedState(query: 'not a merchant'),
            ),
          ),
        ],
        surface: const Size(390, 2600),
      );
      expect(find.text('No matching transactions'), findsOneWidget);
    });

    testWidgets('tapping Log expense opens the quick expense sheet', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const FinanceDeepViewScreen(),
        overrides: [
          financeDashboardControllerProvider.overrideWith(
            () => FixedFinanceDashboardController(populatedState()),
          ),
        ],
        surface: const Size(390, 2400),
      );
      await tester.ensureVisible(find.text('Log expense'));
      await tester.pump();
      await tester.tap(find.text('Log expense'));
      await tester.pumpAndSettle();
      expect(find.text('Quick expense'), findsOneWidget);
      expect(find.text('e.g. 50 taxi cash'), findsOneWidget);
    });

    testWidgets(
      'iOS entry card opens the shortcuts wizard in one tap',
      (tester) async {
        await pumpScene(
          tester,
          const FinanceDeepViewScreen(),
          overrides: [
            platformCapabilitiesProvider.overrideWithValue(
              const PlatformCapabilities(platform: TargetPlatform.iOS),
            ),
            financeDashboardControllerProvider.overrideWith(
              () => FixedFinanceDashboardController(populatedState()),
            ),
            shortcutsWizardControllerProvider.overrideWith(
              () => FixedShortcutsWizardController(
                const ShortcutsWizardState(),
              ),
            ),
          ],
        );
        expect(find.text('Automatic capture'), findsOneWidget);
        await tester.tap(find.text('Automatic capture'));
        await tester.pumpAndSettle();
        expect(find.byType(ShortcutsWizardScreen), findsOneWidget);
        expect(find.text('Set up iOS Shortcuts'), findsOneWidget);
      },
    );

    testWidgets(
      'non-iOS entry card opens the honest unavailable wizard state',
      (tester) async {
        await pumpScene(
          tester,
          const FinanceDeepViewScreen(),
          overrides: [
            platformCapabilitiesProvider.overrideWithValue(
              const PlatformCapabilities(platform: TargetPlatform.macOS),
            ),
            financeDashboardControllerProvider.overrideWith(
              () => FixedFinanceDashboardController(populatedState()),
            ),
            shortcutsWizardControllerProvider.overrideWith(
              () => FixedShortcutsWizardController(
                const ShortcutsWizardState(),
              ),
            ),
          ],
        );
        expect(find.text('Automatic capture'), findsOneWidget);
        await tester.tap(find.text('Automatic capture'));
        await tester.pumpAndSettle();
        expect(
          find.text('Automatic capture is available on iPhone'),
          findsOneWidget,
        );
        expect(find.text('Personal Automation steps'), findsNothing);
        expect(find.byType(TextField), findsNothing);
      },
    );
  });

  group('Finance Triage sheet states', () {
    testWidgets('loading shows the card skeleton', (tester) async {
      await pumpScene(
        tester,
        const FinanceTriageSheet(),
        overrides: [
          financeTriageControllerProvider.overrideWith(
            () => FixedFinanceTriageController(const FinanceTriageLoading()),
          ),
        ],
      );
      expect(find.byType(LoadingShimmer), findsWidgets);
    });

    testWidgets('empty explains and offers the Open Finance action', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const FinanceTriageSheet(),
        overrides: [
          financeTriageControllerProvider.overrideWith(
            () => FixedFinanceTriageController(const FinanceTriageEmpty()),
          ),
        ],
      );
      expect(find.text('No transactions waiting for review'), findsOneWidget);
      expect(find.text('Open Finance'), findsOneWidget);
    });

    testWidgets('error shows calm copy and retry', (tester) async {
      await pumpScene(
        tester,
        const FinanceTriageSheet(),
        overrides: [
          financeTriageControllerProvider.overrideWith(
            () => FixedFinanceTriageController(const FinanceTriageError()),
          ),
        ],
      );
      expect(find.text("Couldn't load this transaction"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('offline shows the cached-triage banner', (tester) async {
      await pumpScene(
        tester,
        const FinanceTriageSheet(),
        overrides: [
          financeTriageControllerProvider.overrideWith(
            () => FixedFinanceTriageController(
              FinanceTriageOffline(entries: [pendingEntry()]),
            ),
          ),
        ],
      );
      expect(
        find.text(
          'Showing saved transactions — confirmations will send when online',
        ),
        findsOneWidget,
      );
      expect(find.text('350.00 EGP'), findsOneWidget);
    });

    testWidgets('flagged transactions mount the impulse warning pill', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const FinanceTriageSheet(),
        overrides: [
          financeTriageControllerProvider.overrideWith(
            () => FixedFinanceTriageController(
              FinanceTriagePopulated(entries: [pendingEntry(flagged: true)]),
            ),
          ),
        ],
      );
      expect(find.byType(ImpulseWarningPill), findsOneWidget);
      expect(
        find.text('Impulse purchase? Take a moment before confirming'),
        findsOneWidget,
      );
    });

    testWidgets('unflagged transactions show no impulse pill', (tester) async {
      await pumpScene(
        tester,
        const FinanceTriageSheet(),
        overrides: [
          financeTriageControllerProvider.overrideWith(
            () => FixedFinanceTriageController(
              FinanceTriagePopulated(entries: [pendingEntry()]),
            ),
          ),
        ],
      );
      expect(find.byType(ImpulseWarningPill), findsNothing);
    });

    testWidgets(
      'AC1 RTL: Arabic Vodafone Cash SMS card renders exact amount, wallet '
      'and predicted bucket without overflow',
      (tester) async {
        await pumpScene(
          tester,
          const FinanceTriageSheet(),
          arabic: true,
          overrides: [
            financeTriageControllerProvider.overrideWith(
              () => FixedFinanceTriageController(
                FinanceTriagePopulated(
                  entries: [
                    pendingEntry(
                      merchant: 'فودافون كاش',
                      walletLabel: 'فودافون كاش',
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        expect(find.text('350.00 EGP'), findsOneWidget);
        expect(find.text('فودافون كاش'), findsWidgets);
        expect(find.text('احتياجات أساسية'), findsWidgets);
        expect(find.text('تأكيد'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byType(FinanceTriageSheet))),
          TextDirection.rtl,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'confirming persists the label locally and empties the queue',
      (tester) async {
        final gateway = FakeFinanceGateway()
          ..accounts = [sampleAccount()]
          ..transactions = [
            sampleTransaction(
              id: 'tx-pending',
              amount: '185.00',
              triageStatus: TriageStatus.pendingReview,
              merchant: 'ZAYED COFFEE',
              intentBucket: IntentBucket.lifestyleWant,
            ),
          ];
        final cache = MemoryFinanceCache();
        final host = FakeFinanceCaptureHost();
        final repo = buildRepository(
          gateway: gateway,
          cache: cache,
          host: host,
        );
        await pumpScene(
          tester,
          const FinanceTriageSheet(),
          overrides: [
            financeRepositoryProvider.overrideWith((ref) async => repo),
          ],
        );
        expect(find.text('ZAYED COFFEE'), findsOneWidget);
        expect(find.text('185.00 EGP'), findsOneWidget);
        await tester.tap(find.text('Essential Needs'));
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        final confirmations = await repo.readConfirmations();
        expect(
          confirmations['tx-pending']!.bucket,
          IntentBucket.essentialNeed,
        );
        expect(gateway.updatedTransactions.single.id, 'tx-pending');
        expect(
          gateway.updatedTransactions.single.intentBucket,
          IntentBucket.essentialNeed.wireValue,
        );
        expect(find.text('All caught up'), findsOneWidget);
        expect(find.text('1 transaction categorized'), findsOneWidget);
        expect(find.text('By category'), findsOneWidget);
        expect(find.text('Back to Finance'), findsOneWidget);
        expect(host.requests, contains('drain'));
      },
    );
  });

  group('Shortcuts wizard + Test SMS Sandbox', () {
    List<Object> iosOverrides({
      ShortcutsWizardState? fixed,
      List<Object> extra = const [],
    }) => [
      platformCapabilitiesProvider.overrideWithValue(
        const PlatformCapabilities(platform: TargetPlatform.iOS),
      ),
      if (fixed != null)
        shortcutsWizardControllerProvider.overrideWith(
          () => FixedShortcutsWizardController(fixed),
        ),
      ...extra,
    ];

    Future<void> tapSource(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Future<void> scrollToAndTap(WidgetTester tester, String label) async {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    testWidgets('overview lists all sources, progress and honest copy', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(fixed: const ShortcutsWizardState()),
      );
      expect(find.text('Set up iOS Shortcuts'), findsOneWidget);
      expect(find.text('Choose a source'), findsOneWidget);
      expect(find.text('Apple Pay Tap-to-Pay'), findsOneWidget);
      expect(find.text('Banque Misr'), findsOneWidget);
      expect(find.text('CIB'), findsOneWidget);
      expect(find.text('NBE'), findsOneWidget);
      expect(find.text('QNB Alahli'), findsOneWidget);
      expect(find.text('InstaPay'), findsOneWidget);
      expect(find.text('Vodafone Cash'), findsOneWidget);
      expect(find.text('Source'), findsOneWidget);
      expect(find.text('Automation'), findsOneWidget);
      expect(find.text('Preview'), findsOneWidget);
      expect(find.bySemanticsLabel('Step 1 of 3: Source'), findsOneWidget);
      // The parser sandbox lives on the preview step, not the source list.
      expect(find.text('Preview SMS parser'), findsNothing);
    });

    testWidgets('automation step shows sender IDs, keywords and progress', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          fixed: const ShortcutsWizardState(
            step: WizardStep.automation,
            selectedSource: 'qnb',
          ),
        ),
      );
      expect(find.text('Sender IDs'), findsOneWidget);
      expect(find.text('QNBAhli'), findsOneWidget);
      expect(find.text('Message keywords'), findsOneWidget);
      expect(find.text('Personal Automation steps'), findsOneWidget);
      expect(find.text('Share template'), findsOneWidget);
      expect(find.text('Continue to preview'), findsOneWidget);
      expect(find.bySemanticsLabel('Step 2 of 3: Automation'), findsOneWidget);
    });

    testWidgets('Apple Pay step is instructions-only with no share action', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          fixed: const ShortcutsWizardState(
            step: WizardStep.automation,
            selectedSource: 'apple_pay',
          ),
        ),
      );
      expect(
        find.textContaining('Apple Pay needs no template'),
        findsOneWidget,
      );
      expect(find.text('Share template'), findsNothing);
      expect(find.text('Continue to preview'), findsOneWidget);
    });

    testWidgets(
      'template metadata failure keeps bundled sender IDs with retry',
      (tester) async {
        await pumpScene(
          tester,
          const ShortcutsWizardScreen(),
          overrides: iosOverrides(
            fixed: const ShortcutsWizardState(
              templatesPhase: TemplatesPhase.failed,
            ),
          ),
        );
        expect(
          find.text("Couldn't refresh template details"),
          findsOneWidget,
        );
        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('QNB Alahli'), findsOneWidget);
      },
    );

    testWidgets(
      'non-iOS platforms show the friendly unavailable state without iOS '
      'instructions',
      (tester) async {
        for (final platform in [
          TargetPlatform.android,
          TargetPlatform.macOS,
          TargetPlatform.windows,
        ]) {
          await pumpScene(
            tester,
            const ShortcutsWizardScreen(),
            overrides: [
              platformCapabilitiesProvider.overrideWithValue(
                PlatformCapabilities(platform: platform),
              ),
              shortcutsWizardControllerProvider.overrideWith(
                () => FixedShortcutsWizardController(
                  const ShortcutsWizardState(),
                ),
              ),
            ],
          );
          expect(
            find.text('Automatic capture is available on iPhone'),
            findsOneWidget,
          );
          expect(find.text('What works on this device'), findsOneWidget);
          expect(find.text('Choose a source'), findsNothing);
          expect(find.text('Personal Automation steps'), findsNothing);
          expect(find.text('Share template'), findsNothing);
          expect(find.byType(TextField), findsNothing);
        }
      },
    );

    testWidgets('preview step renders sandbox testing shimmer', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          fixed: const ShortcutsWizardState(
            step: WizardStep.test,
            selectedSource: 'vodafone_cash',
            sandboxPhase: SandboxPhase.testing,
          ),
        ),
      );
      expect(find.byType(LoadingShimmer), findsOneWidget);
      expect(find.text('Analyzing message…'), findsOneWidget);
      expect(
        find.text('Preview only — nothing is added to your transactions.'),
        findsOneWidget,
      );
    });

    testWidgets('sandbox offline face shows the honest offline copy', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          fixed: const ShortcutsWizardState(
            step: WizardStep.test,
            selectedSource: 'vodafone_cash',
            sandboxPhase: SandboxPhase.offline,
          ),
        ),
      );
      expect(
        find.text(
          "No internet connection — try again when you're back online.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('sandbox error face shows calm copy with retry', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          fixed: const ShortcutsWizardState(
            step: WizardStep.test,
            selectedSource: 'vodafone_cash',
            sandboxPhase: SandboxPhase.failed,
          ),
        ),
      );
      expect(
        find.text('Couldn’t analyze this message right now'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('empty sandbox submission shows inline validation', (
      tester,
    ) async {
      final repo = buildRepository(
        gateway: FakeFinanceGateway(),
        cache: MemoryFinanceCache(),
        host: FakeFinanceCaptureHost(),
      );
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          extra: [financeRepositoryProvider.overrideWith((ref) async => repo)],
        ),
      );
      await tapSource(tester, 'Vodafone Cash');
      await scrollToAndTap(tester, 'Continue to preview');
      await tester.tap(find.text('Analyze message'));
      await tester.pumpAndSettle();
      expect(find.text('Add a message first'), findsOneWidget);
    });

    testWidgets(
      'AC1: pasting an Arabic Vodafone Cash SMS runs dry-run only and renders '
      'the exact parsed EGP amount, wallet and predicted category',
      (tester) async {
        final gateway = FakeFinanceGateway()
          ..accounts = [sampleAccount()]
          ..dryRunPreview = CaptureDryRunPreview(
            direction: 'debit',
            amount: dec('350.00'),
            currency: 'EGP',
            merchant: 'Vodafone Cash',
            intentBucket: IntentBucket.essentialNeed,
            triageStatus: TriageStatus.pendingReview,
            accountId: 'acc-vf',
            institution: 'vodafone_cash',
          );
        final cache = MemoryFinanceCache();
        final host = FakeFinanceCaptureHost();
        final repo = buildRepository(
          gateway: gateway,
          cache: cache,
          host: host,
        );
        await pumpScene(
          tester,
          const ShortcutsWizardScreen(),
          overrides: iosOverrides(
            extra: [
              financeRepositoryProvider.overrideWith((ref) async => repo),
            ],
          ),
        );
        await tapSource(tester, 'Vodafone Cash');
        await scrollToAndTap(tester, 'Continue to preview');
        await tester.enterText(find.byType(TextField), _arabicVodafoneSms);
        await tester.tap(find.text('Analyze message'));
        await tester.pumpAndSettle();
        expect(find.text('350.00 EGP'), findsOneWidget);
        expect(find.text('Vodafone Cash'), findsWidgets);
        expect(find.text('Essential Needs'), findsOneWidget);
        expect(
          find.text('Preview only — nothing is added to your transactions.'),
          findsOneWidget,
        );
        expect(gateway.dryRunTexts.single, _arabicVodafoneSms);
        expect(find.text('Already captured'), findsNothing);
        expect(gateway.capturedTexts, isEmpty);
        expect(gateway.dryRunCalls.single.sourceKind, 'sms');
        expect(gateway.dryRunCalls.single.text, _arabicVodafoneSms);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AC1 RTL: the Arabic sandbox preview renders cleanly in Arabic locale',
      (tester) async {
        final gateway = FakeFinanceGateway()
          ..accounts = [sampleAccount()]
          ..dryRunPreview = CaptureDryRunPreview(
            direction: 'debit',
            amount: dec('350.00'),
            currency: 'EGP',
            merchant: 'Vodafone Cash',
            intentBucket: IntentBucket.essentialNeed,
            accountId: 'acc-vf',
            institution: 'vodafone_cash',
          );
        final repo = buildRepository(
          gateway: gateway,
          cache: MemoryFinanceCache(),
          host: FakeFinanceCaptureHost(),
        );
        await pumpScene(
          tester,
          const ShortcutsWizardScreen(),
          arabic: true,
          overrides: iosOverrides(
            extra: [
              financeRepositoryProvider.overrideWith((ref) async => repo),
            ],
          ),
        );
        await tapSource(tester, 'فودافون كاش');
        await scrollToAndTap(tester, 'المتابعة إلى المعاينة');
        await tester.enterText(find.byType(TextField), _arabicVodafoneSms);
        await tester.tap(find.text('تحليل الرسالة'));
        await tester.pumpAndSettle();
        expect(find.text('350.00 EGP'), findsOneWidget);
        expect(find.text('احتياجات أساسية'), findsOneWidget);
        expect(find.text('مصروف'), findsOneWidget);
        expect(
          find.text('معاينة فقط — لا نضيف شيئًا إلى سجل عملياتك.'),
          findsOneWidget,
        );
        expect(
          Directionality.of(tester.element(find.byType(ShortcutsWizardScreen))),
          TextDirection.rtl,
        );
        expect(find.text('تم التقاطها مسبقًا'), findsNothing);
        expect(gateway.capturedTexts, isEmpty);
        expect(gateway.dryRunCalls, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('1-tap template share calls the native host share seam', (
      tester,
    ) async {
      final host = FakeFinanceCaptureHost();
      final repo = buildRepository(
        gateway: FakeFinanceGateway(),
        cache: MemoryFinanceCache(),
        host: host,
      );
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          extra: [financeRepositoryProvider.overrideWith((ref) async => repo)],
        ),
      );
      await tapSource(tester, 'Vodafone Cash');
      await scrollToAndTap(tester, 'Share template');
      expect(host.sharedTypes, ['vodafone_cash']);
      expect(
        find.text('Opened share options for \u2068vodafone_cash.json\u2069'),
        findsOneWidget,
      );
    });

    testWidgets('share failure shows the calm export error copy', (
      tester,
    ) async {
      final host = FakeFinanceCaptureHost()..error = Exception('no host');
      final repo = buildRepository(
        gateway: FakeFinanceGateway(),
        cache: MemoryFinanceCache(),
        host: host,
      );
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          extra: [financeRepositoryProvider.overrideWith((ref) async => repo)],
        ),
      );
      await tapSource(tester, 'CIB');
      await scrollToAndTap(tester, 'Share template');
      expect(
        find.text(
          "Couldn't open the share sheet on this device. Try again after "
          'updating the app.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('dry-run server failure renders the calm failure face', (
      tester,
    ) async {
      final gateway = FakeFinanceGateway()
        ..failure = const FinanceFailure('bad request');
      final repo = buildRepository(
        gateway: gateway,
        cache: MemoryFinanceCache(),
        host: FakeFinanceCaptureHost(),
      );
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          extra: [financeRepositoryProvider.overrideWith((ref) async => repo)],
        ),
      );
      await tapSource(tester, 'CIB');
      await scrollToAndTap(tester, 'Continue to preview');
      await tester.enterText(find.byType(TextField), 'hello world');
      await tester.tap(find.text('Analyze message'));
      await tester.pumpAndSettle();
      expect(
        find.text('Couldn’t analyze this message right now'),
        findsOneWidget,
      );
      expect(gateway.capturedTexts, isEmpty);
    });

    testWidgets('dry-run 422 renders the unparseable SMS guidance', (
      tester,
    ) async {
      final gateway = FakeFinanceGateway()
        ..dryRunFailure = const FinanceFailure(
          'unparseable',
          statusCode: 422,
          code: 'unparseable_sms',
        );
      final repo = buildRepository(
        gateway: gateway,
        cache: MemoryFinanceCache(),
        host: FakeFinanceCaptureHost(),
      );
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          extra: [financeRepositoryProvider.overrideWith((ref) async => repo)],
        ),
      );
      await tapSource(tester, 'CIB');
      await scrollToAndTap(tester, 'Continue to preview');
      await tester.enterText(find.byType(TextField), 'hello world');
      await tester.tap(find.text('Analyze message'));
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t parse this message'), findsOneWidget);
      expect(gateway.capturedTexts, isEmpty);
    });

    testWidgets('dry-run offline failure renders the offline banner', (
      tester,
    ) async {
      final gateway = FakeFinanceGateway()
        ..failure = const FinanceFailure(
          'connection error',
          kind: FinanceFailureKind.offline,
        );
      final repo = buildRepository(
        gateway: gateway,
        cache: MemoryFinanceCache(),
        host: FakeFinanceCaptureHost(),
      );
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        overrides: iosOverrides(
          extra: [financeRepositoryProvider.overrideWith((ref) async => repo)],
        ),
      );
      await tapSource(tester, 'CIB');
      await scrollToAndTap(tester, 'Continue to preview');
      await tester.enterText(find.byType(TextField), 'hello world');
      await tester.tap(find.text('Analyze message'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          "No internet connection — try again when you're back online.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('desktop width renders the side explanation column', (
      tester,
    ) async {
      await pumpScene(
        tester,
        const ShortcutsWizardScreen(),
        surface: const Size(1200, 900),
        overrides: iosOverrides(fixed: const ShortcutsWizardState()),
      );
      expect(find.text('Before you start'), findsOneWidget);
      expect(
        find.text('An iPhone with the Shortcuts app'),
        findsOneWidget,
      );
      expect(find.text('Choose a source'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
