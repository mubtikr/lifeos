import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_repository.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/acquisition_roi_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/renewal_audit_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/subscription_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import 'knowledge_support.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _pumpFixed(
  WidgetTester tester,
  KnowledgeLibraryState state, {
  KnowledgeTab? tab,
  AcquireSearchState search = const AcquireSearchIdle(),
  DateTime? today,
  GoldenVariant? variant,
  Size surface = const Size(390, 2600),
}) async {
  applyVariant(tester, variant ?? goldenVariants[0], surface: surface);
  await tester.pumpWidget(
    goldenApp(
      home: const KnowledgeDeepViewScreen(),
      variant: variant ?? goldenVariants[0],
      overrides: [
        knowledgeLibraryControllerProvider.overrideWith(
          () => FixedKnowledgeLibraryController(state),
        ),
        acquireSearchControllerProvider.overrideWithValue(search),
        knowledgeNowProvider.overrideWithValue(today ?? sampleToday()),
      ],
    ),
  );
  await _settle(tester);
  if (tab != null) {
    await tester.tap(find.byKey(ValueKey<String>('knowledge-tab-${tab.name}')));
    await _settle(tester);
  }
}

Future<void> _pumpWithRepository(
  WidgetTester tester,
  FakeKnowledgeRepository repository, {
  GoldenVariant? variant,
  DateTime? today,
  Size surface = const Size(390, 2600),
  TargetPlatform? platform,
}) async {
  applyVariant(tester, variant ?? goldenVariants[0], surface: surface);
  await tester.pumpWidget(
    goldenApp(
      home: const KnowledgeDeepViewScreen(),
      variant: variant ?? goldenVariants[0],
      overrides: [
        knowledgeRepositoryProvider.overrideWith((ref) => repository),
        knowledgeNowProvider.overrideWithValue(today ?? sampleToday()),
        if (platform != null)
          platformCapabilitiesProvider.overrideWithValue(
            PlatformCapabilities(platform: platform),
          ),
      ],
    ),
  );
  await _settle(tester);
}

Future<void> _tapTab(WidgetTester tester, KnowledgeTab tab) async {
  await tester.tap(find.byKey(ValueKey<String>('knowledge-tab-${tab.name}')));
  await _settle(tester);
}

AcquisitionRoiView _roiCoveredByTier2() => const AcquisitionRoiView(
  queryTopic: 'persuasion',
  recommendationId: 'rec-2',
  tierResolved: 'tier_2_active_subscription',
  ownedHits: [],
  subscriptionHits: [
    CatalogHitView(
      providerName: 'almentor.net',
      cost: '299.0000',
      currency: 'EGP',
      courseTitle: 'Executive Presence & Persuasion',
      topics: ['persuasion'],
      url: null,
    ),
  ],
  freeOption: null,
  paidOption: null,
  budgetRemaining: null,
  budgetCurrency: null,
  budgetOk: null,
);

AcquisitionRoiView _roiTitled(String title) => AcquisitionRoiView(
  queryTopic: title,
  recommendationId: 'rec-$title',
  tierResolved: 'tier_4_cheapest_paid',
  ownedHits: const [],
  subscriptionHits: const [],
  freeOption: null,
  paidOption: PaidOptionView(
    title: title,
    url: 'https://example.com/$title',
    price: 'EGP 100',
    snippet: 'A paid option.',
  ),
  budgetRemaining: '500.0000',
  budgetCurrency: 'EGP',
  budgetOk: true,
);

void main() {
  setUpAll(loadAppFonts);

  group('five mandatory faces (Doc 01 §8-9)', () {
    testWidgets('loading face renders obsidian shimmer skeletons', (
      tester,
    ) async {
      await _pumpFixed(tester, const KnowledgeLibraryLoading());
      expect(find.byType(LoadingShimmer), findsWidgets);
      expect(find.text('Loading your Knowledge Library…'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error face carries calm copy, retry, and re-runs load', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        loadFailure: const KnowledgeFailure('server down'),
      );
      await _pumpWithRepository(tester, repository);
      expect(
        find.text('Something went wrong loading your Knowledge Library.'),
        findsOneWidget,
      );
      expect(find.text('Check your connection and try again.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(tester.takeException(), isNull);

      repository.loadFailure = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(repository.loadCount, greaterThanOrEqualTo(2));
      expect(find.text('The Lean Startup'), findsOneWidget);
    });

    testWidgets('offline face shows the cached banner above populated cards', (
      tester,
    ) async {
      await _pumpFixed(tester, sampleOffline());
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(
        find.textContaining("You're offline — showing your cached library."),
        findsOneWidget,
      );
      expect(find.text('The Lean Startup'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Owned sub-tab (Doc 07 §6.3-44)', () {
    testWidgets('sorts cards by Goal Relevance Score and shows experiment '
        'status', (tester) async {
      await _pumpFixed(tester, samplePopulated());
      expect(find.text('Owned'), findsWidgets);
      final lean = tester.getTopLeft(find.text('The Lean Startup')).dy;
      final persuasion = tester
          .getTopLeft(find.text('Executive Presence & Persuasion'))
          .dy;
      final chess = tester.getTopLeft(find.text('Chess Endgame Patterns')).dy;
      expect(lean, lessThan(persuasion));
      expect(persuasion, lessThan(chess));
      expect(find.text('Goal relevance 85%'), findsOneWidget);
      expect(find.text('Goal relevance 60%'), findsOneWidget);
      expect(find.text('Not scored yet'), findsOneWidget);
      expect(find.text('Progress 40%'), findsOneWidget);
      expect(find.text('Saved as a 7-day experiment'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty face carries guidance and the intake CTA', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        const KnowledgeLibraryPopulated(
          items: [],
          subscriptions: [],
          experiments: [],
        ),
      );
      expect(find.text('Start your library'), findsOneWidget);
      expect(
        find.textContaining('ranked against your Active Season'),
        findsOneWidget,
      );
      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(find.byType(LifeOsButton), findsOneWidget);
      expect(find.text('Add a book or course'), findsOneWidget);
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      expect(find.text('Add to your library'), findsOneWidget);
    });
  });

  group('Active Subscriptions sub-tab (Doc 07 §6.3-45)', () {
    testWidgets('shows badges, 30-day usage meter, renewal dates and the '
        '5-day audit card only for the due subscription', (tester) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.activeSubscriptions,
      );
      expect(find.byType(SubscriptionCard), findsNWidgets(3));
      expect(find.byType(RenewalAuditCard), findsOneWidget);
      expect(find.text('12 courses included'), findsOneWidget);
      expect(find.text('4 courses included'), findsOneWidget);
      expect(find.text('No included courses indexed yet'), findsOneWidget);
      expect(find.text('0 min used in 30 days'), findsNWidgets(2));
      expect(find.text('240 min used in 30 days'), findsOneWidget);
      expect(find.text('Renews 2026-12-21'), findsOneWidget);
      expect(
        find.text(
          'Your almentor.net subscription renews in 5 days (299.00 EGP).',
        ),
        findsOneWidget,
      );
      expect(find.text('You logged 0 min this month.'), findsOneWidget);
      expect(find.text('Queue included course'), findsOneWidget);
      expect(
        find.text('Cancel & save 3,588.00 EGP/year'),
        findsOneWidget,
      );
      expect(find.byType(MomentumRing), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty face carries guidance and the register CTA', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        const KnowledgeLibraryPopulated(
          items: [],
          subscriptions: [],
          experiments: [],
        ),
        tab: KnowledgeTab.activeSubscriptions,
      );
      expect(find.text('No subscriptions yet'), findsOneWidget);
      expect(
        find.textContaining('Subscriptions detected from Finance appear here'),
        findsOneWidget,
      );
      expect(find.text('Register a subscription'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cancel & save opens calm guidance with the exact savings', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.activeSubscriptions,
      );
      await tester.tap(find.text('Cancel & save 3,588.00 EGP/year'));
      await _settle(tester);
      expect(find.text('Cancel almentor.net'), findsOneWidget);
      expect(
        find.textContaining('Cancelling saves you 3,588.00 EGP a year.'),
        findsOneWidget,
      );
    });
  });

  group('Value Search sub-tab and 4-Tier ROI card (Doc 07 §6.3-46)', () {
    testWidgets('idle face shows the interactive search and calm guidance', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('e.g. persuasion, pricing, chess'), findsOneWidget);
      expect(
        find.textContaining(
          'What do you need to learn or buy? We check what you own',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('searching face shows searching copy and shimmers', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: const AcquireSearchLoading(),
      );
      expect(find.text('Searching what you already own…'), findsOneWidget);
      expect(find.byType(LoadingShimmer), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ready face renders all four tiers with the resolved tier '
        'emphasized and the budget indicator', (tester) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: AcquireSearchReady(sampleRoi()),
      );
      expect(find.byType(AcquisitionRoiCard), findsOneWidget);
      expect(find.text('Value-first result'), findsOneWidget);
      expect(
        find.text('Start here — best-value paid option'),
        findsOneWidget,
      );
      expect(find.text('Owned'), findsWidgets);
      expect(find.text('Included in your subscriptions'), findsOneWidget);
      expect(find.text('Best free alternative'), findsOneWidget);
      expect(find.text('Best paid option'), findsOneWidget);
      expect(
        find.text('Included in almentor.net (you already pay 299.00 EGP)'),
        findsOneWidget,
      );
      expect(find.text('Price: EGP 1,200'), findsOneWidget);
      expect(
        find.text('Self-Growth budget remaining: 3,500.00 EGP'),
        findsOneWidget,
      );
      expect(find.text("Within this month's budget"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('over-budget verdict and no-purchase-needed tier-2 case', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: AcquireSearchReady(sampleRoi(budgetOk: false)),
      );
      expect(
        find.text("This would exceed this month's budget"),
        findsOneWidget,
      );

      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: AcquireSearchReady(_roiCoveredByTier2()),
      );
      expect(
        find.text(
          'No purchase needed — your library and subscriptions already '
          'cover this.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Self-Growth budget remaining'), findsNothing);
      expect(
        find.text('Start here — included in your subscriptions'),
        findsOneWidget,
      );
    });

    testWidgets('tier 3 free alternative does not claim already covered', (
      tester,
    ) async {
      const roi = AcquisitionRoiView(
        queryTopic: 'chess openings',
        recommendationId: 'rec-3',
        tierResolved: 'tier_3_free_alternatives',
        ownedHits: [],
        subscriptionHits: [],
        freeOption: FreeOptionView(
          title: 'Free chess curriculum',
          url: 'https://example.org/chess',
          snippet: 'A complete free curriculum.',
        ),
        paidOption: null,
        budgetRemaining: null,
        budgetCurrency: null,
        budgetOk: null,
      );
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: const AcquireSearchReady(roi),
      );
      expect(find.text('Best free alternative'), findsOneWidget);
      expect(find.text('Free chess curriculum'), findsOneWidget);
      expect(find.text('Start here — best free alternative'), findsOneWidget);
      expect(find.textContaining('No purchase needed'), findsNothing);
    });

    testWidgets('error face shows calm copy with retry', (tester) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: const AcquireSearchError(),
      );
      expect(find.text("Couldn't finish that value search."), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('RTL and Dynamic Type survive without overflow', () {
    testWidgets('Arabic copy renders RTL shell and cards', (tester) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        variant: goldenVariants[2],
      );
      expect(find.text('المكتبة المعرفية'), findsOneWidget);
      expect(find.text('المملوك'), findsWidgets);
      expect(find.text('الاشتراكات النشطة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1.3x text scale has zero overflow across all three tabs', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        variant: goldenVariants[3],
      );
      expect(tester.takeException(), isNull);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      expect(tester.takeException(), isNull);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      expect(tester.takeException(), isNull);
    });
  });

  group('end-to-end interactions with the real controllers', () {
    testWidgets('quick intake creates an owned item and refreshes the shelf', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        items: const [],
        subscriptions: const [],
        experiments: const [],
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      expect(find.text('Add to your library'), findsOneWidget);

      // Manual mode: title field then topics field.
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.hintText == 'Title',
        ),
        'Atomic Habits',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText ==
                  'Topics, comma separated (optional)',
        ),
        'habits, focus',
      );
      await tester.tap(find.widgetWithText(LifeOsButton, 'Add'));
      await _settle(tester);
      expect(repository.createCalls, [
        {
          'title': 'Atomic Habits',
          'item_type': 'book',
          'topics': ['habits', 'focus'],
        },
      ]);
      expect(find.text('Atomic Habits'), findsOneWidget);
    });

    testWidgets(
      'intake Add explains a missing title instead of doing nothing',
      (
        tester,
      ) async {
        final repository = FakeKnowledgeRepository(
          items: const [],
          subscriptions: const [],
          experiments: const [],
        );
        await _pumpWithRepository(tester, repository);
        await tester.tap(find.text('Add a book or course'));
        await _settle(tester);
        await tester.tap(find.widgetWithText(LifeOsButton, 'Add'));
        await _settle(tester);
        expect(
          find.text('Add a title so you can find it later.'),
          findsOneWidget,
        );
        expect(repository.createCalls, isEmpty);
        expect(find.text('Add to your library'), findsOneWidget);
      },
    );

    testWidgets('intake keeps a scanned ISBN as a source topic tag', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        items: const [],
        subscriptions: const [],
        experiments: const [],
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('intake-mode-isbn')));
      await _settle(tester);
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'ISBN (type or scan)',
        ),
        '9781591840610',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.hintText == 'Title',
        ),
        'The Lean Startup',
      );
      await tester.tap(find.widgetWithText(LifeOsButton, 'Add'));
      await _settle(tester);
      expect(repository.createCalls.single['topics'], [
        'isbn:9781591840610',
      ]);
      expect(find.text('The Lean Startup'), findsOneWidget);
    });

    testWidgets('convert to action posts the chosen target and shows the '
        'experiment status', (tester) async {
      final repository = FakeKnowledgeRepository(
        experiments: const [],
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(find.text('Convert to action').first);
      await _settle(tester);
      expect(find.text('7-day experiment'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('convert-target-microHabit')),
      );
      await _settle(tester);
      await tester.tap(find.widgetWithText(LifeOsButton, 'Convert'));
      await _settle(tester);
      expect(repository.convertCalls.single, {
        'knowledge_item_id': 'item-lean',
        'target': 'micro_habit',
        'title': 'The Lean Startup',
        'notes': null,
      });
      expect(find.text('Saved as a micro-habit'), findsOneWidget);
    });

    testWidgets('convert failure stays in the sheet with calm copy', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        experiments: const [],
        convertFailure: const KnowledgeFailure(
          'knowledge.clickup_export_unavailable',
        ),
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(find.text('Convert to action').first);
      await _settle(tester);
      await tester.tap(find.widgetWithText(LifeOsButton, 'Convert'));
      await _settle(tester);
      expect(find.text("Couldn't convert that. Try again."), findsOneWidget);
      expect(find.text('Add to your library'), findsNothing);
    });

    testWidgets('register subscription posts exact decimal cost and date', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(subscriptions: const []);
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(find.text('Register a subscription'));
      await _settle(tester);
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Platform name (e.g. Coursera)',
        ),
        'Udemy',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Cost per cycle (e.g. 299.00)',
        ),
        '19.99',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText ==
                  'Next renewal date YYYY-MM-DD (optional)',
        ),
        '2027-01-05',
      );
      await tester.tap(find.widgetWithText(LifeOsButton, 'Register'));
      await _settle(tester);
      expect(repository.registerCalls.single, {
        'provider_name': 'Udemy',
        'billing_cycle': 'monthly',
        'cost': '19.9900',
        'currency': 'EGP',
        'next_renewal_date': '2027-01-05',
      });
      expect(find.text('Udemy'), findsOneWidget);
    });

    testWidgets('register subscription explains missing or invalid input', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(subscriptions: const []);
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(find.text('Register a subscription'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(LifeOsButton, 'Register'));
      await _settle(tester);
      expect(
        find.text('Add a platform name and a valid cost (e.g. 299.00).'),
        findsOneWidget,
      );
      expect(repository.registerCalls, isEmpty);

      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Platform name (e.g. Coursera)',
        ),
        'Udemy',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Cost per cycle (e.g. 299.00)',
        ),
        'abc',
      );
      await tester.tap(find.widgetWithText(LifeOsButton, 'Register'));
      await _settle(tester);
      expect(
        find.text('Add a platform name and a valid cost (e.g. 299.00).'),
        findsOneWidget,
      );
      expect(repository.registerCalls, isEmpty);
    });

    testWidgets('ISBN barcode scan action is hidden on desktop platforms', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        items: const [],
        subscriptions: const [],
        experiments: const [],
      );
      await _pumpWithRepository(
        tester,
        repository,
        platform: TargetPlatform.macOS,
      );
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('intake-mode-isbn')),
      );
      await _settle(tester);
      expect(find.text('Scan barcode'), findsNothing);
      expect(find.text('ISBN (type or scan)'), findsOneWidget);
    });

    testWidgets('ISBN barcode scan action is shown on mobile platforms', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        items: const [],
        subscriptions: const [],
        experiments: const [],
      );
      await _pumpWithRepository(
        tester,
        repository,
        platform: TargetPlatform.android,
      );
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('intake-mode-isbn')),
      );
      await _settle(tester);
      expect(find.text('Scan barcode'), findsOneWidget);
    });

    testWidgets(
      'queue included course adds the catalog course to the owned shelf',
      (
        tester,
      ) async {
        final repository = FakeKnowledgeRepository(
          items: const [],
          catalog: const [
            CatalogCourseView(
              id: 'cat-1',
              courseTitle: 'Executive Presence & Persuasion',
              topics: ['persuasion'],
              url: 'https://almentor.net/courses/persuasion',
            ),
          ],
        );
        await _pumpWithRepository(tester, repository);
        await _tapTab(tester, KnowledgeTab.activeSubscriptions);
        await tester.tap(find.text('Queue included course'));
        await _settle(tester);
        expect(repository.createCalls.single, {
          'title': 'Executive Presence & Persuasion',
          'item_type': 'course',
          'topics': ['persuasion'],
        });
        expect(
          find.text('Included course added to your Owned shelf.'),
          findsOneWidget,
        );
        await _tapTab(tester, KnowledgeTab.owned);
        expect(find.text('Executive Presence & Persuasion'), findsWidgets);
      },
    );

    testWidgets('queue included course failure stays calm and inline', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(find.text('Queue included course'));
      await _settle(tester);
      expect(
        find.text("Couldn't queue the course. Try again."),
        findsOneWidget,
      );
    });

    testWidgets('value search runs the real controller and retries after '
        'failure', (tester) async {
      final repository = FakeKnowledgeRepository(
        researchFailure: const KnowledgeFailure('server down'),
      );
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(find.byType(TextField), 'persuasion and pricing');
      await tester.tap(find.byIcon(Icons.search));
      await _settle(tester);
      expect(repository.researchQueries, ['persuasion and pricing']);
      expect(find.text("Couldn't finish that value search."), findsOneWidget);

      repository.researchFailure = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(repository.researchQueries, [
        'persuasion and pricing',
        'persuasion and pricing',
      ]);
      expect(find.byType(AcquisitionRoiCard), findsOneWidget);
    });

    testWidgets('value search result survives tab switches (keep-alive)', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(find.byType(TextField), 'persuasion');
      await tester.tap(find.byIcon(Icons.search));
      await _settle(tester);
      expect(find.byType(AcquisitionRoiCard), findsOneWidget);
      await _tapTab(tester, KnowledgeTab.owned);
      expect(find.byType(AcquisitionRoiCard), findsNothing);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      expect(find.byType(AcquisitionRoiCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('out-of-order search responses keep the latest query', (
      tester,
    ) async {
      final repository = GatedKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(find.byType(TextField), 'pricing');
      await tester.tap(find.byIcon(Icons.search));
      await _settle(tester);
      await tester.enterText(find.byType(TextField), 'persuasion');
      await tester.tap(find.byIcon(Icons.search));
      await _settle(tester);
      expect(repository.gates, hasLength(2));
      repository.gates[1].complete(_roiTitled('Newer result'));
      await _settle(tester);
      expect(find.text('Newer result'), findsOneWidget);
      repository.gates[0].complete(_roiTitled('Stale result'));
      await _settle(tester);
      expect(find.text('Newer result'), findsOneWidget);
      expect(find.text('Stale result'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('unexpected search failures land on the calm error face', (
      tester,
    ) async {
      final repository = GatedKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(find.byType(TextField), 'pricing');
      await tester.tap(find.byIcon(Icons.search));
      await _settle(tester);
      repository.gates.single.completeError(StateError('contract drift'));
      await _settle(tester);
      expect(find.text("Couldn't finish that value search."), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
