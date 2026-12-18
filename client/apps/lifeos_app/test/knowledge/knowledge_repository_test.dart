import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_repository.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';

import 'knowledge_support.dart';

void main() {
  late FakeKnowledgeGateway gateway;
  late MemoryKnowledgeCache cache;
  late CachedKnowledgeRepository repository;

  setUp(() {
    gateway = FakeKnowledgeGateway();
    cache = MemoryKnowledgeCache();
    repository = CachedKnowledgeRepository(gateway: gateway, cache: cache);
  });

  test(
    'online snapshot ranks items, loads all three lists and writes cache',
    () async {
      final snapshot = await repository.loadSnapshot();
      expect(gateway.calls, [
        'list_items:',
        'list_subscriptions',
        'list_experiments',
      ]);
      expect(snapshot.offline, isFalse);
      expect(snapshot.items.map((item) => item.id).toList(), [
        'item-lean',
        'item-persuasion',
        'item-chess',
      ]);
      expect(snapshot.subscriptions, hasLength(3));
      expect(snapshot.experiments.single.id, 'exp-1');
      final cached = cache.values['snapshot'];
      expect(cached, isNotNull);
      expect(cached, contains('The Lean Startup'));
      expect(cached, contains('almentor.net'));
      expect(cached, contains('seven_day_experiment'));
    },
  );

  test(
    'network failure falls back to the cached snapshot with offline flag',
    () async {
      // Prime the cache with one good online load.
      await repository.loadSnapshot();
      gateway.readFailure = const KnowledgeFailure(
        'connectionError',
        kind: KnowledgeFailureKind.offline,
      );
      final snapshot = await repository.loadSnapshot();
      expect(snapshot.offline, isTrue);
      expect(snapshot.items.first.title, 'The Lean Startup');
      expect(snapshot.subscriptions.first.providerName, 'almentor.net');
      expect(
        snapshot.experiments.single.experimentType,
        'seven_day_experiment',
      );
    },
  );

  test(
    'no network and no cache surfaces KnowledgeFailure for the error face',
    () async {
      gateway.readFailure = const KnowledgeFailure(
        'connectionError',
        kind: KnowledgeFailureKind.offline,
      );
      await expectLater(
        repository.loadSnapshot(),
        throwsA(isA<KnowledgeFailure>()),
      );
    },
  );

  test('malformed cached payload surfaces KnowledgeFailure', () async {
    cache.values['snapshot'] = '{not-json';
    gateway.readFailure = const KnowledgeFailure('offline');
    await expectLater(
      repository.loadSnapshot(),
      throwsA(isA<KnowledgeFailure>()),
    );
    cache.values['snapshot'] = '[]';
    await expectLater(
      repository.loadSnapshot(),
      throwsA(isA<KnowledgeFailure>()),
    );
  });

  test('a failing cache write does not fail an online load', () async {
    final offlineable = CachedKnowledgeRepository(
      gateway: gateway,
      cache: ThrowingKnowledgeCache(),
    );
    final snapshot = await offlineable.loadSnapshot();
    expect(snapshot.offline, isFalse);
    expect(snapshot.items.first.title, 'The Lean Startup');
  });

  test('last query draft round-trips through the cache', () async {
    expect(await repository.readLastQuery(), isNull);
    await repository.writeLastQuery('pricing');
    expect(cache.values['last_query'], 'pricing');
    expect(await repository.readLastQuery(), 'pricing');
  });

  test('last query draft failures are swallowed as best-effort', () async {
    final offlineable = CachedKnowledgeRepository(
      gateway: gateway,
      cache: ThrowingKnowledgeCache(),
    );
    expect(await offlineable.readLastQuery(), isNull);
    await expectLater(offlineable.writeLastQuery('pricing'), completes);
  });

  test('acquireResearch and mutations pass through to the gateway', () async {
    final roi = await repository.acquireResearch('persuasion');
    expect(roi.queryTopic, 'persuasion and pricing');
    expect(gateway.calls.last, 'acquire:persuasion');

    await repository.createItem(
      title: 'New Book',
      itemType: KnowledgeItemType.book,
      topics: const ['isbn:123'],
    );
    expect(gateway.calls.last, 'create_item:New Book:book');

    final conversion = await repository.convertExperiment(
      knowledgeItemId: 'item-lean',
      target: ConvertTarget.microHabit,
      title: 'The Lean Startup',
    );
    expect(gateway.calls.last, 'convert:item-lean:micro_habit');
    expect(conversion.experiment.target, ConvertTarget.microHabit);

    final registered = await repository.registerSubscription(
      providerName: 'Coursera',
      billingCycle: BillingCycle.yearly,
      cost: '399.0000',
      currency: 'USD',
    );
    expect(gateway.calls.last, 'register:Coursera:yearly:399.0000');
    expect(registered.providerName, 'almentor.net');
  });

  test(
    'createItem forwards P3-01 fields and defaults topics to empty',
    () async {
      await repository.createItem(
        title: 'Rich Book',
        itemType: KnowledgeItemType.book,
        progressPct: '10.00',
        isbn: '9781591840610',
        url: 'https://example.com/rich',
        author: 'Eric Ries',
        totalPages: 280,
        estimatedHours: '4.50',
      );
      expect(gateway.lastCreateArgs, {
        'title': 'Rich Book',
        'item_type': 'book',
        'topics': const <String>[],
        'primary_category_id': null,
        'progress_pct': '10.00',
        'isbn': '9781591840610',
        'url': 'https://example.com/rich',
        'author': 'Eric Ries',
        'total_pages': 280,
        'estimated_hours': '4.50',
        'cover_url': null,
      });
    },
  );

  test('updateItem and deleteItem pass through to the gateway', () async {
    await repository.updateItem(
      'item-lean',
      title: 'Lean Updated',
      topics: const ['habits'],
      progressPct: '50',
      primaryCategoryId: 'cat-1',
      clearPrimaryCategory: true,
      author: 'Eric Ries',
      url: 'https://example.com/lean',
    );
    expect(gateway.calls.last, 'update_item:item-lean');
    expect(gateway.lastUpdateArgs, {
      'title': 'Lean Updated',
      'topics': const ['habits'],
      'progress_pct': '50',
      'primary_category_id': 'cat-1',
      'clear_primary_category': true,
      'author': 'Eric Ries',
      'isbn': null,
      'url': 'https://example.com/lean',
      'total_pages': null,
      'estimated_hours': null,
    });

    await repository.deleteItem('item-lean');
    expect(gateway.calls.last, 'delete_item:item-lean');
  });

  test('chunk, subscription and catalog calls pass through', () async {
    expect(await repository.listChunks('item-lean'), isEmpty);
    expect(gateway.calls.last, 'list_chunks:item-lean');

    final chunk = await repository.addChunk('item-lean', 'Fresh note');
    expect(gateway.calls.last, 'add_chunk:item-lean');
    expect(chunk.content, 'Fresh note');

    await repository.updateSubscription(
      'sub-almentor',
      providerName: 'almentor.net',
      cost: '19.9900',
      currency: 'USD',
      billingCycle: BillingCycle.yearly,
      nextRenewalDate: '2027-01-15',
      clearNextRenewalDate: true,
      active: false,
    );
    expect(gateway.calls.last, 'update_subscription:sub-almentor');
    expect(gateway.lastUpdateSubscriptionArgs, {
      'provider_name': 'almentor.net',
      'cost': '19.9900',
      'currency': 'USD',
      'billing_cycle': 'yearly',
      'next_renewal_date': '2027-01-15',
      'clear_next_renewal_date': true,
      'active': false,
    });

    final sync = await repository.syncSubscriptions();
    expect(gateway.calls.last, 'sync_subscriptions');
    expect(sync.detected, 2);
    expect(sync.created, 1);

    expect(await repository.subscriptionCatalog('sub-almentor'), isEmpty);
    expect(gateway.calls.last, 'catalog:sub-almentor');
  });
}
