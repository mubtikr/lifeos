import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_repository.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/acquisition_roi_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_skeleton.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/renewal_audit_card.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/subscription_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import 'knowledge_support.dart';

Finder _key(String value) => find.byKey(ValueKey<String>(value));

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

/// Lets any SnackBar dismiss timer fire before the test binding checks for
/// pending timers.
Future<void> _drainSnack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await _settle(tester);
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
        knowledgeRepositoryProvider.overrideWith(
          (ref) => FakeKnowledgeRepository(),
        ),
        knowledgeNowProvider.overrideWithValue(today ?? sampleToday()),
      ],
    ),
  );
  await _settle(tester);
  if (tab != null) {
    await tester.tap(_key('knowledge-tab-${tab.name}'));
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
  await tester.tap(_key('knowledge-tab-${tab.name}'));
  await _settle(tester);
}

Future<void> _openMenu(
  WidgetTester tester,
  String menuKey,
  String actionKey,
) async {
  await tester.tap(_key(menuKey));
  await _settle(tester);
  await tester.tap(_key(actionKey));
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

KnowledgeLibraryPopulated _populatedWith({
  List<KnowledgeItemView> items = const [],
  List<KnowledgeSubscriptionView> subscriptions = const [],
  List<KnowledgeExperimentView> experiments = const [],
}) => KnowledgeLibraryPopulated(
  items: items,
  subscriptions: subscriptions,
  experiments: experiments,
);

void main() {
  setUpAll(loadAppFonts);

  final copiedLinks = <String>[];

  setUp(() {
    copiedLinks.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final arguments = call.arguments as Map<Object?, Object?>?;
            final text = arguments?['text'];
            if (text is String) copiedLinks.add(text);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('five mandatory faces (Doc 01 §8-9)', () {
    testWidgets('loading face renders calm skeleton blocks', (tester) async {
      await _pumpFixed(tester, const KnowledgeLibraryLoading());
      expect(find.byType(KnowledgeSkeleton), findsWidgets);
      expect(find.text('Loading your library…'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error face carries calm copy, retry, and re-runs load', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        loadFailure: const KnowledgeFailure('server down'),
      );
      await _pumpWithRepository(tester, repository);
      expect(find.text("We couldn't load your library."), findsOneWidget);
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
      expect(
        find.byKey(const ValueKey<String>('owned-detail-pane')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty face carries guidance and the intake CTA', (
      tester,
    ) async {
      await _pumpFixed(tester, _populatedWith());
      expect(find.text('Start your library'), findsOneWidget);
      expect(
        find.textContaining('rank them against your current season'),
        findsOneWidget,
      );
      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(find.byType(LifeOsButton), findsOneWidget);
      expect(find.text('Add a book or course'), findsOneWidget);
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      expect(find.text('Add to your library'), findsOneWidget);
    });

    testWidgets('library search, type filter, sort and no-matches work', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      expect(find.text('The Lean Startup'), findsOneWidget);

      await tester.enterText(_key('library-search-field'), 'persuasion');
      await _settle(tester);
      expect(find.text('Executive Presence & Persuasion'), findsOneWidget);
      expect(find.text('The Lean Startup'), findsNothing);

      await tester.tap(_key('library-search-clear'));
      await _settle(tester);
      expect(find.text('The Lean Startup'), findsOneWidget);

      await tester.tap(_key('library-filter-skill'));
      await _settle(tester);
      expect(find.text('Chess Endgame Patterns'), findsOneWidget);
      expect(find.text('The Lean Startup'), findsNothing);

      await tester.enterText(_key('library-search-field'), 'zzz');
      await _settle(tester);
      expect(_key('owned-no-matches'), findsOneWidget);
      expect(find.text('No matches in your library'), findsOneWidget);
      expect(
        find.text('Try a different search or clear the filters.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Clear filters'));
      await _settle(tester);
      expect(find.text('The Lean Startup'), findsOneWidget);

      await tester.tap(_key('library-sort-menu'));
      await _settle(tester);
      await tester.tap(_key('library-sort-title'));
      await _settle(tester);
      final chessY = tester.getTopLeft(find.text('Chess Endgame Patterns')).dy;
      final execY = tester
          .getTopLeft(find.text('Executive Presence & Persuasion'))
          .dy;
      final leanY = tester.getTopLeft(find.text('The Lean Startup')).dy;
      expect(chessY, lessThan(execY));
      expect(execY, lessThan(leanY));
      expect(find.text('Sort: Title (A–Z)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('progress stepper updates and reports failures calmly', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      expect(find.text('Progress 40%'), findsOneWidget);

      await tester.tap(_key('item-progress-up-item-lean'));
      await _settle(tester);
      expect(repository.updateCalls.single['progress_pct'], '50');
      expect(find.text('Progress 50%'), findsOneWidget);

      repository.updateFailure = const KnowledgeFailure('server down');
      await tester.tap(_key('item-progress-up-item-lean'));
      await _settle(tester);
      expect(repository.updateCalls, hasLength(2));
      expect(
        find.text("We couldn't update your progress. Try again."),
        findsOneWidget,
      );
      expect(find.text('Progress 50%'), findsOneWidget);
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edit sheet validates a blank title and saves changes', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _openMenu(
        tester,
        'item-menu-item-lean',
        'item-menu-edit-item-lean',
      );
      expect(find.text('Edit item'), findsOneWidget);
      final titleField = _key('edit-item-title');
      expect(
        tester.widget<TextField>(titleField).controller!.text,
        'The Lean Startup',
      );

      await tester.enterText(titleField, '   ');
      await tester.tap(_key('edit-item-save'));
      await _settle(tester);
      expect(
        find.text('Add a title so you can find it later.'),
        findsOneWidget,
      );
      expect(repository.updateCalls, isEmpty);

      await tester.enterText(titleField, 'Lean Updated');
      await tester.enterText(_key('edit-item-author'), 'Eric Ries');
      await tester.enterText(_key('edit-item-topics'), 'habits, focus');
      await tester.tap(_key('edit-item-save'));
      await _settle(tester);
      expect(repository.updateCalls.single, {
        'item_id': 'item-lean',
        'title': 'Lean Updated',
        'topics': ['habits', 'focus'],
        'progress_pct': null,
        'primary_category_id': null,
        'clear_primary_category': false,
        'author': 'Eric Ries',
        'url': null,
      });
      expect(find.text('Lean Updated'), findsOneWidget);
      expect(find.text('Saved.'), findsOneWidget);
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edit failure keeps the sheet open with calm copy', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        updateFailure: const KnowledgeFailure('server down'),
      );
      await _pumpWithRepository(tester, repository);
      await _openMenu(
        tester,
        'item-menu-item-lean',
        'item-menu-edit-item-lean',
      );
      await tester.enterText(_key('edit-item-title'), 'Lean Updated');
      await tester.tap(_key('edit-item-save'));
      await _settle(tester);
      expect(
        find.text("We couldn't save that. Try again."),
        findsOneWidget,
      );
      expect(find.text('Edit item'), findsOneWidget);
      expect(
        tester.widget<TextField>(_key('edit-item-title')).controller!.text,
        'Lean Updated',
      );
      expect(
        repository.items.firstWhere((item) => item.id == 'item-lean').title,
        'The Lean Startup',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('delete confirms, removes the item and Undo restores it', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _openMenu(
        tester,
        'item-menu-item-lean',
        'item-menu-delete-item-lean',
      );
      expect(find.text('Delete “The Lean Startup”?'), findsOneWidget);
      expect(
        find.text(
          'It will be removed from your library. You can undo right after.',
        ),
        findsOneWidget,
      );
      await tester.tap(_key('delete-confirm-cancel'));
      await _settle(tester);
      expect(repository.deleteCalls, isEmpty);
      expect(find.text('The Lean Startup'), findsOneWidget);

      await _openMenu(
        tester,
        'item-menu-item-lean',
        'item-menu-delete-item-lean',
      );
      await tester.tap(_key('delete-confirm-action'));
      await _settle(tester);
      expect(repository.deleteCalls, ['item-lean']);
      expect(find.text('The Lean Startup'), findsNothing);
      expect(find.text('Removed from your library.'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await _settle(tester);
      expect(repository.createCalls.single['title'], 'The Lean Startup');
      expect(repository.createCalls.single['item_type'], 'book');
      expect(repository.createCalls.single['topics'], [
        'pricing',
        'experiments',
      ]);
      expect(repository.createCalls.single['progress_pct'], '40.00');
      expect(find.text('The Lean Startup'), findsOneWidget);
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail sheet loads notes and adds a new note', (tester) async {
      final repository = FakeKnowledgeRepository(
        chunks: const [
          KnowledgeChunkView(
            id: 'chunk-1',
            content: 'Existing insight',
            createdAt: '2026-12-15T10:00:00Z',
          ),
        ],
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(_key('item-open-item-lean'));
      await _settle(tester);
      expect(repository.listChunksCount, 1);
      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Existing insight'), findsOneWidget);

      await tester.enterText(
        _key('note-field'),
        'New note from chapter 2',
      );
      await tester.tap(_key('note-save'));
      await _settle(tester);
      expect(repository.addChunkCalls.single, {
        'item_id': 'item-lean',
        'content': 'New note from chapter 2',
      });
      expect(find.text('New note from chapter 2'), findsOneWidget);
      expect(find.text('Existing insight'), findsOneWidget);

      await tester.tap(_key('detail-close'));
      await _settle(tester);
      expect(find.byKey(const ValueKey<String>('detail-close')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail notes load failure offers retry', (tester) async {
      final repository = FakeKnowledgeRepository(
        chunksFailure: const KnowledgeFailure('server down'),
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(_key('item-open-item-lean'));
      await _settle(tester);
      expect(find.text("We couldn't load the notes."), findsOneWidget);
      repository.chunksFailure = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(
        find.text(
          'No notes yet. Add the first insight you want to remember.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail edit and convert actions open their sheets', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await tester.tap(_key('item-open-item-lean'));
      await _settle(tester);
      await tester.tap(_key('detail-edit'));
      await _settle(tester);
      expect(find.text('Edit item'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await _settle(tester);

      await tester.tap(_key('item-open-item-lean'));
      await _settle(tester);
      await tester.tap(_key('detail-convert'));
      await _settle(tester);
      expect(_key('convert-action-title'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('desktop width uses the list + detail split and dialogs', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(
        tester,
        repository,
        surface: const Size(1280, 1800),
      );
      expect(_key('owned-detail-pane'), findsOneWidget);
      expect(_key('owned-detail-item-lean'), findsOneWidget);
      expect(repository.listChunksCount, greaterThanOrEqualTo(1));

      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await _settle(tester);
      expect(_key('value-idle'), findsOneWidget);
      expect(_key('value-search-field'), findsOneWidget);

      await _tapTab(tester, KnowledgeTab.owned);
      await tester.tap(_key('item-open-item-persuasion'));
      await _settle(tester);
      expect(_key('owned-detail-item-persuasion'), findsOneWidget);
      expect(repository.listChunksCount, greaterThanOrEqualTo(2));

      await tester.ensureVisible(_key('add-item-action'));
      await _settle(tester);
      await tester.tap(_key('add-item-action'));
      await _settle(tester);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Add to your library'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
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
      expect(
        find.text("No included courses yet — we're still looking."),
        findsOneWidget,
      );
      expect(find.text('0 min used in 30 days'), findsNWidgets(2));
      expect(find.text('240 min used in 30 days'), findsOneWidget);
      expect(find.text('Renews 21 Dec 2026'), findsOneWidget);
      expect(find.text('Renews 20 Dec 2026'), findsOneWidget);
      expect(find.text('Renews 10 Jan 2027'), findsOneWidget);
      expect(find.text('EGP 299.00 · monthly'), findsOneWidget);
      expect(find.text('USD 45.00 · monthly'), findsOneWidget);
      expect(find.text('USD 1,200.00 · yearly'), findsOneWidget);
      expect(
        find.text(
          'Your almentor.net subscription renews in 5 days (EGP 299.00).',
        ),
        findsOneWidget,
      );
      expect(find.text('Used 0 min in the last 30 days.'), findsOneWidget);
      expect(find.text('Queue included course'), findsOneWidget);
      expect(
        find.text('Cancelling saves you EGP 3,588.00 a year.'),
        findsOneWidget,
      );
      expect(find.text('How to cancel'), findsOneWidget);
      expect(find.byType(MomentumRing), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows pending catalog status and last-sync metadata', (
      tester,
    ) async {
      const pending = KnowledgeSubscriptionView(
        id: 'sub-pending',
        providerName: 'Pending Platform',
        billingCycle: BillingCycle.monthly,
        cost: '199.0000',
        currency: 'EGP',
        active: true,
        last30dUsageMin: '60.00',
        nextRenewalDate: null,
        catalogItemCount: 0,
        lastSyncedAt: '2026-12-15T10:00:00Z',
        catalogStatus: CatalogIndexStatus.pending,
      );
      await _pumpFixed(
        tester,
        _populatedWith(subscriptions: [pending]),
        tab: KnowledgeTab.activeSubscriptions,
      );
      expect(find.text('Indexing included courses…'), findsOneWidget);
      expect(find.text('Last synced 15 Dec 2026'), findsOneWidget);
      expect(find.text('Renewal date unknown'), findsOneWidget);
      expect(find.text('60 min used in 30 days'), findsOneWidget);
      expect(find.byType(RenewalAuditCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows empty catalog copy', (tester) async {
      const empty = KnowledgeSubscriptionView(
        id: 'sub-empty',
        providerName: 'Pending Platform',
        billingCycle: BillingCycle.monthly,
        cost: '199.0000',
        currency: 'EGP',
        active: true,
        last30dUsageMin: '60.00',
        nextRenewalDate: null,
        catalogItemCount: 0,
        lastSyncedAt: '2026-12-15T10:00:00Z',
        catalogStatus: CatalogIndexStatus.empty,
      );
      await _pumpFixed(
        tester,
        _populatedWith(subscriptions: [empty]),
        tab: KnowledgeTab.activeSubscriptions,
      );
      expect(
        find.text('No included courses found for this subscription.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty face carries guidance and the register CTA', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        _populatedWith(),
        tab: KnowledgeTab.activeSubscriptions,
      );
      expect(find.text('Your subscriptions will appear here'), findsOneWidget);
      expect(
        find.textContaining('detect them from your Finance transactions'),
        findsOneWidget,
      );
      expect(find.text('Register a subscription'), findsOneWidget);
      expect(_key('subscriptions-sync'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('how-to-cancel opens calm guidance with the exact savings', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.activeSubscriptions,
      );
      await tester.tap(_key('audit-how-to-cancel'));
      await _settle(tester);
      expect(find.text('How to cancel almentor.net'), findsOneWidget);
      expect(
        find.textContaining('To cancel, open the almentor.net app or website.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.textContaining(
            'Cancelling saves you EGP 3,588.00 a year.',
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await _settle(tester);
      expect(find.text('How to cancel almentor.net'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sync from Finance reports success and failure', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);

      await tester.tap(_key('subscriptions-sync'));
      await _settle(tester);
      expect(repository.syncCount, 1);
      expect(
        find.text('Finance checked — 2 detected, 1 new.'),
        findsOneWidget,
      );
      await _drainSnack(tester);

      repository.syncFailure = const KnowledgeFailure('server down');
      await tester.tap(_key('subscriptions-sync'));
      await _settle(tester);
      expect(repository.syncCount, 2);
      expect(
        find.text("We couldn't sync with Finance. Try again."),
        findsOneWidget,
      );
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edit sheet updates cost, currency and billing cycle', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await _openMenu(
        tester,
        'subscription-menu-sub-almentor',
        'subscription-menu-edit-sub-almentor',
      );
      expect(find.text('Edit subscription'), findsOneWidget);
      final providerField = _key('subscription-provider-field');
      expect(
        tester.widget<TextField>(providerField).controller!.text,
        'almentor.net',
      );
      final costField = _key('subscription-cost-field');
      expect(
        tester.widget<TextField>(costField).controller!.text,
        '299.00',
      );

      await tester.enterText(costField, '19.99');
      await tester.tap(_key('currency-USD'));
      await _settle(tester);
      await tester.tap(_key('billing-cycle-yearly'));
      await _settle(tester);
      await tester.tap(_key('subscription-save'));
      await _settle(tester);
      expect(repository.updateSubscriptionCalls.single, {
        'subscription_id': 'sub-almentor',
        'provider_name': 'almentor.net',
        'cost': '19.9900',
        'currency': 'USD',
        'billing_cycle': 'yearly',
        'next_renewal_date': '2026-12-21',
        'clear_next_renewal_date': false,
        'active': null,
      });
      expect(find.text('Subscription updated.'), findsOneWidget);
      expect(find.text('USD 19.99 · yearly'), findsOneWidget);
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edit sheet can clear the renewal date', (tester) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await _openMenu(
        tester,
        'subscription-menu-sub-coursera',
        'subscription-menu-edit-sub-coursera',
      );
      await tester.tap(_key('renewal-date-clear'));
      await _settle(tester);
      await tester.tap(_key('subscription-save'));
      await _settle(tester);
      expect(
        repository.updateSubscriptionCalls.single['next_renewal_date'],
        isNull,
      );
      expect(
        repository.updateSubscriptionCalls.single['clear_next_renewal_date'],
        isTrue,
      );
      expect(find.text('Renewal date unknown'), findsOneWidget);
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mark as cancelled confirms then updates the card', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await _openMenu(
        tester,
        'subscription-menu-sub-coursera',
        'subscription-menu-cancel-sub-coursera',
      );
      expect(find.text('Mark Coursera as cancelled?'), findsOneWidget);
      expect(
        find.text(
          'This only updates your library after you cancel with the provider.',
        ),
        findsOneWidget,
      );
      await tester.tap(_key('cancel-subscription-dismiss'));
      await _settle(tester);
      expect(repository.updateSubscriptionCalls, isEmpty);

      await _openMenu(
        tester,
        'subscription-menu-sub-coursera',
        'subscription-menu-cancel-sub-coursera',
      );
      await tester.tap(_key('cancel-subscription-confirm'));
      await _settle(tester);
      expect(
        repository.updateSubscriptionCalls.single['subscription_id'],
        'sub-coursera',
      );
      expect(repository.updateSubscriptionCalls.single['active'], isFalse);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('Subscription updated.'), findsOneWidget);
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('catalog expands, adds a course and copies its link', (
      tester,
    ) async {
      const course = CatalogCourseView(
        id: 'cat-1',
        courseTitle: 'Executive Presence & Persuasion',
        topics: ['persuasion'],
        url: 'https://almentor.net/courses/persuasion',
        goalRelevanceScore: '0.7000',
        durationMin: 45,
      );
      final repository = FakeKnowledgeRepository(catalog: const [course]);
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(_key('subscription-catalog-toggle-sub-almentor'));
      await _settle(tester);
      expect(
        find.text('Executive Presence & Persuasion'),
        findsOneWidget,
      );
      expect(find.text('45 min · Goal relevance 70%'), findsOneWidget);

      await tester.tap(_key('add-course-cat-1'));
      await _settle(tester);
      expect(repository.createCalls.single, {
        'title': 'Executive Presence & Persuasion',
        'item_type': 'course',
        'topics': ['persuasion'],
        'progress_pct': null,
        'isbn': null,
        'url': 'https://almentor.net/courses/persuasion',
        'author': null,
        'total_pages': null,
        'estimated_hours': null,
      });
      expect(find.text('Course added to your Owned shelf.'), findsOneWidget);
      await _drainSnack(tester);

      await tester.tap(_key('copy-course-link-cat-1'));
      await _settle(tester);
      expect(copiedLinks, ['https://almentor.net/courses/persuasion']);
      expect(find.text('Link copied.'), findsOneWidget);
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('catalog load failure keeps a retry in place', (tester) async {
      const course = CatalogCourseView(
        id: 'cat-1',
        courseTitle: 'Executive Presence & Persuasion',
        topics: ['persuasion'],
        url: 'https://almentor.net/courses/persuasion',
      );
      final repository = FakeKnowledgeRepository(
        catalogFailure: const KnowledgeFailure('server down'),
        catalog: const [course],
      );
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(_key('subscription-catalog-toggle-sub-almentor'));
      await _settle(tester);
      expect(
        find.text("We couldn't load the included courses."),
        findsOneWidget,
      );
      repository.catalogFailure = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.text('Executive Presence & Persuasion'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('failed catalog status offers a retry action', (
      tester,
    ) async {
      const course = CatalogCourseView(
        id: 'cat-1',
        courseTitle: 'Executive Presence & Persuasion',
        topics: ['persuasion'],
        url: 'https://almentor.net/courses/persuasion',
      );
      final failed = sampleSubscriptions().first.copyWith(
        catalogStatus: CatalogIndexStatus.failed,
        catalogItemCount: 0,
      );
      final repository = FakeKnowledgeRepository(
        subscriptions: [failed],
        catalog: const [course],
      );
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      expect(
        find.text("We couldn't load the included courses."),
        findsOneWidget,
      );
      await tester.tap(_key('subscription-catalog-retry-sub-almentor'));
      await _settle(tester);
      expect(find.text('Executive Presence & Persuasion'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('queue included course adds the catalog course to Owned', (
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
      await tester.tap(_key('audit-queue-course'));
      await _settle(tester);
      expect(repository.createCalls.single, {
        'title': 'Executive Presence & Persuasion',
        'item_type': 'course',
        'topics': ['persuasion'],
        'progress_pct': null,
        'isbn': null,
        'url': 'https://almentor.net/courses/persuasion',
        'author': null,
        'total_pages': null,
        'estimated_hours': null,
      });
      expect(
        find.text('Included course added to your Owned shelf.'),
        findsOneWidget,
      );
      await _tapTab(tester, KnowledgeTab.owned);
      expect(
        find.text('Executive Presence & Persuasion'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('queue included course failure stays calm and inline', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(_key('audit-queue-course'));
      await _settle(tester);
      expect(
        find.text("Couldn't queue the course. Try again."),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Value Search sub-tab and 4-Tier ROI card (Doc 07 §6.3-46)', () {
    testWidgets(
      'idle face shows entry guidance, waterfall steps and examples',
      (
        tester,
      ) async {
        await _pumpFixed(
          tester,
          samplePopulated(),
          tab: KnowledgeTab.valueSearch,
        );
        expect(_key('value-search-field'), findsOneWidget);
        expect(find.text('e.g. persuasion, pricing, chess'), findsOneWidget);
        expect(
          find.textContaining(
            'What do you need to learn or buy? We check what you own',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'We check your library first, then your subscriptions, then free '
            'web options — and only then paid options.',
          ),
          findsOneWidget,
        );
        expect(find.text('Your owned library'), findsOneWidget);
        expect(find.text('Your active subscriptions'), findsOneWidget);
        expect(find.text('Free options on the web'), findsOneWidget);
        expect(find.text('Best-value paid option'), findsOneWidget);
        expect(find.text('Try'), findsOneWidget);
        expect(find.text('persuasion'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Search & compare entry opens the value search tab', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      expect(_key('knowledge-search-entry'), findsOneWidget);
      expect(find.text('Search & compare'), findsOneWidget);
      await tester.tap(_key('knowledge-search-entry'));
      await _settle(tester);
      expect(_key('value-idle'), findsOneWidget);
      expect(_key('value-search-field'), findsOneWidget);
      expect(_key('knowledge-search-entry'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('searching face shows staged progress and skeletons', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: const AcquireSearchLoading(query: 'pricing'),
      );
      expect(
        find.text('Searching your library, subscriptions, and the web…'),
        findsOneWidget,
      );
      expect(find.text('Checking what you own…'), findsOneWidget);
      expect(find.text('Checking your subscriptions…'), findsOneWidget);
      expect(find.text('Searching free options…'), findsOneWidget);
      expect(find.text('Comparing paid options…'), findsOneWidget);
      expect(find.byType(KnowledgeSkeleton), findsWidgets);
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
        find.text('Included in almentor.net (you already pay EGP 299.00)'),
        findsOneWidget,
      );
      expect(find.text('Price: EGP 1,200'), findsOneWidget);
      expect(
        find.text('Self-Growth budget remaining: EGP 3,500.00'),
        findsOneWidget,
      );
      expect(find.text("Within this month's budget"), findsOneWidget);
      expect(find.text('Free pricing guide'), findsOneWidget);
      expect(find.text('Pricing Strategy Course'), findsOneWidget);
      expect(find.text('Copy link'), findsWidgets);
      expect(find.text('Add to library'), findsNWidgets(2));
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
          url: '',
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
      expect(find.text('No link available'), findsOneWidget);
      expect(find.textContaining('No purchase needed'), findsNothing);
    });

    testWidgets('degraded notice and resolution reason render on the card', (
      tester,
    ) async {
      const degraded = AcquisitionRoiView(
        queryTopic: 'persuasion',
        recommendationId: 'rec-d',
        tierResolved: 'tier_3_free_alternatives',
        ownedHits: [],
        subscriptionHits: [],
        freeOption: FreeOptionView(
          title: 'Free guide',
          url: 'https://example.org/free',
          snippet: 'Free.',
        ),
        paidOption: null,
        budgetRemaining: null,
        budgetCurrency: null,
        budgetOk: null,
        searchDegraded: true,
        resolutionReason: 'Owned library had no match.',
      );
      await _pumpFixed(
        tester,
        samplePopulated(),
        tab: KnowledgeTab.valueSearch,
        search: const AcquireSearchReady(degraded),
      );
      expect(_key('roi-degraded-notice'), findsOneWidget);
      expect(
        find.text(
          'Web results are limited right now — showing what we could check.',
        ),
        findsOneWidget,
      );
      expect(find.text('Owned library had no match.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search error faces use kind-specific calm copy', (
      tester,
    ) async {
      const cases = <(KnowledgeFailureKind, String, String)>[
        (
          KnowledgeFailureKind.searchUnavailable,
          'Search is unavailable right now.',
          'The web search service is temporarily down. Your library and '
              'subscriptions still work — try again later.',
        ),
        (
          KnowledgeFailureKind.offline,
          "You're offline.",
          'Reconnect, then try the search again.',
        ),
        (
          KnowledgeFailureKind.quota,
          "You've reached today's search limit.",
          'Try again tomorrow, or check your library directly.',
        ),
        (
          KnowledgeFailureKind.server,
          "We couldn't finish that search.",
          'Check your connection and try again.',
        ),
      ];
      for (final (kind, title, message) in cases) {
        await _pumpFixed(
          tester,
          samplePopulated(),
          tab: KnowledgeTab.valueSearch,
          search: AcquireSearchError(kind: kind),
        );
        expect(_key('value-error-${kind.name}'), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('candidate actions copy links and add to the library', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(
        _key('value-search-field'),
        'persuasion and pricing',
      );
      await tester.tap(_key('value-search-submit'));
      await _settle(tester);
      expect(repository.researchQueries, ['persuasion and pricing']);
      expect(repository.lastQueryWrites, ['persuasion and pricing']);
      expect(find.byType(AcquisitionRoiCard), findsOneWidget);

      await tester.tap(_key('roi-free-copy-0'));
      await _settle(tester);
      expect(copiedLinks, ['https://example.org/pricing-guide']);
      expect(find.text('Link copied.'), findsOneWidget);
      await _drainSnack(tester);

      await tester.tap(_key('roi-free-add-0'));
      await _settle(tester);
      expect(repository.createCalls.single['title'], 'Free pricing guide');
      expect(repository.createCalls.single['item_type'], 'article');
      expect(
        repository.createCalls.single['url'],
        'https://example.org/pricing-guide',
      );
      expect(repository.createCalls.single['topics'], [
        'persuasion and pricing',
      ]);
      expect(find.text('Added to your library.'), findsOneWidget);
      await _drainSnack(tester);

      await tester.tap(_key('roi-paid-add-0'));
      await _settle(tester);
      expect(repository.createCalls, hasLength(2));
      expect(repository.createCalls.last['title'], 'Pricing Strategy Course');
      expect(repository.createCalls.last['item_type'], 'course');
      expect(find.text('Added to your library.'), findsOneWidget);
      await _drainSnack(tester);

      repository.createFailure = const KnowledgeFailure('server down');
      await tester.tap(_key('roi-free-add-0'));
      await _settle(tester);
      expect(
        find.text("Couldn't add that to your library. Try again."),
        findsOneWidget,
      );
      await _drainSnack(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('example chips run the search', (tester) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.tap(_key('value-example-0'));
      await _settle(tester);
      expect(repository.researchQueries, ['persuasion']);
      expect(
        tester.widget<TextField>(_key('value-search-field')).controller!.text,
        'persuasion',
      );
      expect(find.byType(AcquisitionRoiCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no-results face names the query and Clear returns to idle', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        roi: AcquisitionRoiView.noResults('ignored'),
      );
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(_key('value-search-field'), 'pricing');
      await tester.tap(_key('value-search-submit'));
      await _settle(tester);
      expect(_key('value-no-results'), findsOneWidget);
      expect(find.text('Nothing matched “pricing” yet.'), findsOneWidget);
      expect(find.text("Try a broader topic like 'pricing'."), findsOneWidget);
      expect(_key('value-example-0'), findsOneWidget);

      await tester.tap(find.text('Clear search'));
      await _settle(tester);
      expect(_key('value-idle'), findsOneWidget);
      expect(
        tester.widget<TextField>(_key('value-search-field')).controller!.text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('last query draft is restored into the idle search field', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(lastQuery: 'pricing');
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await _settle(tester);
      expect(
        tester.widget<TextField>(_key('value-search-field')).controller!.text,
        'pricing',
      );
      expect(_key('value-idle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('validation failure skips retry and offers Clear search', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository();
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(_key('value-search-field'), 'a' * 201);
      await tester.tap(_key('value-search-submit'));
      await _settle(tester);
      expect(repository.researchQueries, isEmpty);
      expect(_key('value-error-validation'), findsOneWidget);
      expect(find.text('That search is too long.'), findsOneWidget);
      expect(
        find.text('Shorten it to 200 characters or fewer.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);
      expect(_key('value-error-clear'), findsOneWidget);

      await tester.tap(_key('value-error-clear'));
      await _settle(tester);
      expect(_key('value-idle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('value search runs the real controller and retries after '
        'failure', (tester) async {
      final repository = FakeKnowledgeRepository(
        researchFailure: const KnowledgeFailure(
          'down',
          kind: KnowledgeFailureKind.searchUnavailable,
        ),
      );
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.valueSearch);
      await tester.enterText(
        _key('value-search-field'),
        'persuasion and pricing',
      );
      await tester.tap(_key('value-search-submit'));
      await _settle(tester);
      expect(repository.researchQueries, ['persuasion and pricing']);
      expect(_key('value-error-searchUnavailable'), findsOneWidget);
      expect(find.text('Search is unavailable right now.'), findsOneWidget);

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
      await tester.enterText(_key('value-search-field'), 'persuasion');
      await tester.tap(_key('value-search-submit'));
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
      await tester.enterText(_key('value-search-field'), 'pricing');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await _settle(tester);
      await tester.enterText(_key('value-search-field'), 'persuasion');
      await tester.testTextInput.receiveAction(TextInputAction.search);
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
      await tester.enterText(_key('value-search-field'), 'pricing');
      await tester.tap(_key('value-search-submit'));
      await _settle(tester);
      repository.gates.single.completeError(StateError('contract drift'));
      await _settle(tester);
      expect(find.text("We couldn't finish that search."), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('end-to-end intake and convert interactions', () {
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

      await tester.enterText(_key('intake-title-field'), 'Atomic Habits');
      await tester.enterText(_key('intake-topics-field'), 'habits, focus');
      await tester.tap(find.widgetWithText(LifeOsButton, 'Add to library'));
      await _settle(tester);
      expect(repository.createCalls.single, {
        'title': 'Atomic Habits',
        'item_type': 'book',
        'topics': ['habits', 'focus'],
        'progress_pct': null,
        'isbn': null,
        'url': null,
        'author': null,
        'total_pages': null,
        'estimated_hours': null,
      });
      expect(find.text('Atomic Habits'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('intake explains a missing title instead of doing nothing', (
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
      await tester.tap(find.widgetWithText(LifeOsButton, 'Add to library'));
      await _settle(tester);
      expect(
        find.text('Add a title so you can find it later.'),
        findsOneWidget,
      );
      expect(repository.createCalls, isEmpty);
      expect(find.text('Add to your library'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('intake sends scanned ISBN as its own field', (tester) async {
      final repository = FakeKnowledgeRepository(
        items: const [],
        subscriptions: const [],
        experiments: const [],
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      await tester.tap(_key('intake-mode-isbn'));
      await _settle(tester);
      await tester.enterText(_key('intake-isbn-field'), '9781591840610');
      await tester.enterText(_key('intake-title-field'), 'The Lean Startup');
      await tester.tap(find.widgetWithText(LifeOsButton, 'Add to library'));
      await _settle(tester);
      expect(repository.createCalls.single['isbn'], '9781591840610');
      expect(repository.createCalls.single['topics'], isEmpty);
      expect(repository.createCalls.single['item_type'], 'book');
      expect(find.text('The Lean Startup'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('intake sends URL mode and author as their own fields', (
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
      await tester.tap(_key('intake-mode-url'));
      await _settle(tester);
      await tester.enterText(
        _key('intake-url-field'),
        'https://example.com/article',
      );
      await tester.enterText(_key('intake-title-field'), 'Great Article');
      await tester.enterText(_key('intake-author-field'), 'Jane Doe');
      await tester.tap(_key('intake-type-article'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(LifeOsButton, 'Add to library'));
      await _settle(tester);
      expect(repository.createCalls.single['title'], 'Great Article');
      expect(repository.createCalls.single['item_type'], 'article');
      expect(
        repository.createCalls.single['url'],
        'https://example.com/article',
      );
      expect(repository.createCalls.single['author'], 'Jane Doe');
      expect(repository.createCalls.single['isbn'], isNull);
      expect(find.text('Great Article'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('intake failure stays in the sheet with calm copy', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        items: const [],
        subscriptions: const [],
        experiments: const [],
        createFailure: const KnowledgeFailure('server down'),
      );
      await _pumpWithRepository(tester, repository);
      await tester.tap(find.text('Add a book or course'));
      await _settle(tester);
      await tester.enterText(_key('intake-title-field'), 'Atomic Habits');
      await tester.tap(find.widgetWithText(LifeOsButton, 'Add to library'));
      await _settle(tester);
      expect(
        find.text(
          "We couldn't add that. Check your connection and try again.",
        ),
        findsOneWidget,
      );
      expect(find.text('Add to your library'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('convert to action posts the chosen target and shows the '
        'experiment status', (tester) async {
      final repository = FakeKnowledgeRepository(experiments: const []);
      await _pumpWithRepository(tester, repository);
      await tester.tap(find.text('Convert to action').first);
      await _settle(tester);
      expect(find.text('7-day experiment'), findsOneWidget);
      expect(
        find.text(
          'Choose how to turn “The Lean Startup” into a concrete step.',
        ),
        findsOneWidget,
      );
      await tester.tap(_key('convert-target-microHabit'));
      await _settle(tester);
      expect(
        find.text('A small daily habit in Health & Habits.'),
        findsOneWidget,
      );
      await tester.enterText(
        _key('convert-action-title'),
        'Practice one pitch daily',
      );
      await tester.enterText(_key('convert-notes'), 'Chapter 2');
      await tester.tap(find.widgetWithText(LifeOsButton, 'Convert'));
      await _settle(tester);
      expect(repository.convertCalls.single, {
        'knowledge_item_id': 'item-lean',
        'target': 'micro_habit',
        'title': 'Practice one pitch daily',
        'notes': 'Chapter 2',
      });
      expect(find.text('Saved as a micro-habit'), findsOneWidget);
      expect(tester.takeException(), isNull);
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
      expect(
        find.text(
          "We couldn't convert that. Check your connection and try again.",
        ),
        findsOneWidget,
      );
      expect(find.text('Add to your library'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('register subscription posts exact decimal cost and date', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(subscriptions: const []);
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(find.text('Register a subscription'));
      await _settle(tester);
      await tester.enterText(_key('subscription-provider-field'), 'Udemy');
      await tester.enterText(_key('subscription-cost-field'), '19.99');
      await tester.tap(_key('renewal-date-pick'));
      await _settle(tester);
      await tester.tap(find.text('OK'));
      await _settle(tester);
      expect(find.text('15 Jan 2027'), findsOneWidget);
      await tester.tap(_key('subscription-save'));
      await _settle(tester);
      expect(repository.registerCalls.single, {
        'provider_name': 'Udemy',
        'billing_cycle': 'monthly',
        'cost': '19.9900',
        'currency': 'EGP',
        'next_renewal_date': '2027-01-15',
      });
      expect(find.text('Udemy'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('register subscription explains missing or invalid input', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(subscriptions: const []);
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(find.text('Register a subscription'));
      await _settle(tester);
      await tester.tap(_key('subscription-save'));
      await _settle(tester);
      expect(find.text('Add a platform name.'), findsOneWidget);
      expect(
        find.text('Enter a valid cost (e.g. 299.00).'),
        findsOneWidget,
      );
      expect(repository.registerCalls, isEmpty);

      await tester.enterText(_key('subscription-provider-field'), 'Udemy');
      await tester.enterText(_key('subscription-cost-field'), 'abc');
      await tester.tap(_key('subscription-save'));
      await _settle(tester);
      expect(find.text('Add a platform name.'), findsNothing);
      expect(
        find.text('Enter a valid cost (e.g. 299.00).'),
        findsOneWidget,
      );
      expect(repository.registerCalls, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('register failure keeps the sheet open with calm copy', (
      tester,
    ) async {
      final repository = FakeKnowledgeRepository(
        subscriptions: const [],
        registerFailure: const KnowledgeFailure('server down'),
      );
      await _pumpWithRepository(tester, repository);
      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      await tester.tap(find.text('Register a subscription'));
      await _settle(tester);
      await tester.enterText(_key('subscription-provider-field'), 'Udemy');
      await tester.enterText(_key('subscription-cost-field'), '19.99');
      await tester.tap(_key('subscription-save'));
      await _settle(tester);
      expect(
        find.text(
          "We couldn't register that. Check your connection and try again.",
        ),
        findsOneWidget,
      );
      expect(find.text('Register a subscription'), findsWidgets);
      expect(tester.takeException(), isNull);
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
      await tester.tap(_key('intake-mode-isbn'));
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
      await tester.tap(_key('intake-mode-isbn'));
      await _settle(tester);
      expect(find.text('Scan barcode'), findsOneWidget);
    });
  });

  group('RTL and Dynamic Type survive without overflow', () {
    testWidgets('Arabic copy renders RTL shell, cards, plurals and dates', (
      tester,
    ) async {
      await _pumpFixed(
        tester,
        samplePopulated(),
        variant: goldenVariants[2],
      );
      expect(find.text('مكتبة المعرفة'), findsOneWidget);
      expect(find.text('مكتبتي'), findsOneWidget);
      expect(find.text('اشتراكاتي'), findsOneWidget);
      expect(find.text('قبل أن تشتري'), findsOneWidget);
      expect(find.textContaining('ملاءمة هدفك'), findsWidgets);
      expect(tester.takeException(), isNull);

      await _tapTab(tester, KnowledgeTab.activeSubscriptions);
      expect(find.text('يشمل \u206612\u2069 دورة'), findsOneWidget);
      expect(find.text('يشمل \u20664\u2069 دورات'), findsOneWidget);
      expect(find.textContaining('ديسمبر'), findsWidgets);
      expect(find.textContaining('جنيهًا مصريًا'), findsWidgets);
      expect(find.textContaining('يتجدّد'), findsWidgets);
      expect(find.text('كيف تلغي الاشتراك'), findsOneWidget);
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
}
