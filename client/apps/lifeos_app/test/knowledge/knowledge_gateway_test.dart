import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';

/// Records requests and serves canned JSON responses through Dio's adapter.
class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int statusCode = 200;
  Object? payload;
  DioExceptionType? throwType;
  Object? errorPayload;
  int? errorStatus;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final failure = throwType;
    if (failure != null) {
      final status = errorStatus;
      throw DioException(
        requestOptions: options,
        type: failure,
        response: status == null
            ? null
            : Response<Object>(
                requestOptions: options,
                statusCode: status,
                data: errorPayload,
              ),
      );
    }
    return ResponseBody.fromString(
      jsonEncode(payload),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _itemJson({
  String id = 'item-lean',
  String type = 'book',
  String title = 'The Lean Startup',
  String? score = '0.8500',
}) => {
  'id': id,
  'item_type': type,
  'title': title,
  'topics': ['pricing'],
  'progress_pct': '40.00',
  'goal_relevance_score': score,
  'created_at': '2026-12-01T10:00:00Z',
  'updated_at': '2026-12-12T10:00:00Z',
};

Map<String, Object?> _subscriptionJson() => {
  'id': 'sub-almentor',
  'provider_name': 'almentor.net',
  'billing_cycle': 'monthly',
  'cost': '299.0000',
  'currency': 'EGP',
  'active': true,
  'last_30d_usage_min': '0.00',
  'next_renewal_date': '2026-12-21',
  'created_at': '2026-12-01T10:00:00Z',
  'updated_at': '2026-12-01T10:00:00Z',
};

Map<String, Object?> _chunkJson({
  String id = 'chunk-1',
  String content = 'Chapter 4 experiment',
}) => {
  'id': id,
  'content': content,
  'created_at': '2026-12-15T10:00:00Z',
};

Matcher _failureKind(
  KnowledgeFailureKind kind, {
  int? statusCode,
  String? code,
}) => isA<KnowledgeFailure>()
    .having((failure) => failure.kind, 'kind', kind)
    .having((failure) => failure.statusCode, 'statusCode', statusCode)
    .having((failure) => failure.code, 'code', code);

void main() {
  late _FakeAdapter adapter;
  late Dio dio;
  late DioKnowledgeGateway gateway;

  setUp(() {
    adapter = _FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    gateway = DioKnowledgeGateway(dio);
  });

  group('owned items', () {
    test('listItems gets /knowledge/items and maps extended fields', () async {
      adapter.payload = [
        _itemJson(),
        {
          ..._itemJson(id: 'i2', type: 'course', title: 'Pricing Course'),
          'author': 'Ada Lovelace',
          'isbn': '9781591840610',
          'source_url': 'https://example.com/course',
          'cover_url': 'https://example.com/cover.png',
          'category_name': 'Self-Growth',
          'total_pages': 328,
          'estimated_hours': '6.50',
          'chunks_count': 14,
          'experiments_count': 2,
        },
        _itemJson(id: 'i3', type: 'skill', score: null),
      ];
      final items = await gateway.listItems();
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/knowledge/items');
      expect(request.queryParameters, isEmpty);
      expect(items, hasLength(3));
      expect(items.first.title, 'The Lean Startup');
      expect(items.first.itemType, KnowledgeItemType.book);
      expect(items.first.goalRelevanceScore, '0.8500');
      expect(items.first.topics, ['pricing']);
      final extended = items[1];
      expect(extended.itemType, KnowledgeItemType.course);
      expect(extended.author, 'Ada Lovelace');
      expect(extended.isbn, '9781591840610');
      expect(extended.url, 'https://example.com/course');
      expect(extended.coverUrl, 'https://example.com/cover.png');
      expect(extended.categoryName, 'Self-Growth');
      expect(extended.totalPages, 328);
      expect(extended.estimatedHours, '6.50');
      expect(extended.chunksCount, 14);
      expect(extended.experimentsCount, 2);
      expect(items.last.itemType, KnowledgeItemType.skill);
      expect(items.last.goalRelevanceScore, isNull);
    });

    test('listItems sends only the filters the user asked for', () async {
      adapter.payload = const <Object?>[];
      await gateway.listItems(itemType: KnowledgeItemType.course);
      expect(adapter.requests.last.queryParameters, {'item_type': 'course'});

      await gateway.listItems(
        itemType: KnowledgeItemType.book,
        query: '  pricing  ',
        primaryCategoryId: 'cat-1',
        sort: KnowledgeSort.progress,
        limit: 5,
      );
      expect(adapter.requests.last.queryParameters, {
        'item_type': 'book',
        'q': 'pricing',
        'primary_category_id': 'cat-1',
        'sort': 'progress',
        'limit': 5,
      });

      await gateway.listItems(query: '   ');
      expect(adapter.requests.last.queryParameters, isEmpty);
    });

    test('listItems accepts an envelope with an items array', () async {
      adapter.payload = {
        'items': [_itemJson()],
      };
      final items = await gateway.listItems();
      expect(items.single.id, 'item-lean');
    });

    test('getItem reads the single item endpoint', () async {
      adapter.payload = _itemJson();
      final item = await gateway.getItem('item-lean');
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/knowledge/items/item-lean');
      expect(item.id, 'item-lean');
      expect(item.title, 'The Lean Startup');

      adapter.payload = {
        'item': _itemJson(id: 'item-nested', title: 'Nested Item'),
      };
      final nested = await gateway.getItem('item-nested');
      expect(nested.title, 'Nested Item');
    });

    test(
      'createItem posts the contract body and maps the created item',
      () async {
        adapter.payload = _itemJson(id: 'item-new', title: 'New Book');
        final created = await gateway.createItem(
          title: 'New Book',
          itemType: KnowledgeItemType.book,
          topics: const ['isbn:9781591840610'],
        );
        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/v1/knowledge/items');
        expect(request.data, {
          'title': 'New Book',
          'item_type': 'book',
          'topics': ['isbn:9781591840610'],
          'progress_pct': null,
          'primary_category_id': null,
        });
        expect(created.id, 'item-new');
        expect(created.title, 'New Book');
      },
    );

    test('createItem sends extended P3-01 fields only when present', () async {
      adapter.payload = {
        'item': _itemJson(id: 'item-rich', title: 'Rich Book'),
      };
      final created = await gateway.createItem(
        title: 'Rich Book',
        itemType: KnowledgeItemType.book,
        topics: const ['habits'],
        primaryCategoryId: 'cat-1',
        progressPct: '12.50',
        isbn: '9781591840610',
        url: 'https://example.com/rich',
        author: 'Eric Ries',
        totalPages: 280,
        estimatedHours: '4.50',
        coverUrl: 'https://example.com/cover.png',
      );
      final body = adapter.requests.single.data as Map<String, dynamic>;
      expect(body, {
        'title': 'Rich Book',
        'item_type': 'book',
        'topics': ['habits'],
        'progress_pct': '12.50',
        'primary_category_id': 'cat-1',
        'isbn': '9781591840610',
        'url': 'https://example.com/rich',
        'author': 'Eric Ries',
        'total_pages': 280,
        'estimated_hours': '4.50',
        'cover_url': 'https://example.com/cover.png',
      });
      expect(created.title, 'Rich Book');
    });

    test('updateItem patches only the fields that changed', () async {
      adapter.payload = {
        'item': {
          ..._itemJson(),
          'title': 'Lean Updated',
          'author': 'Eric Ries',
        },
      };
      final updated = await gateway.updateItem(
        'item-lean',
        title: 'Lean Updated',
        topics: const ['habits', 'focus'],
        author: 'Eric Ries',
      );
      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.path, '/api/v1/knowledge/items/item-lean');
      expect(request.data, {
        'title': 'Lean Updated',
        'topics': ['habits', 'focus'],
        'author': 'Eric Ries',
      });
      expect(updated.title, 'Lean Updated');
      expect(updated.author, 'Eric Ries');
    });

    test(
      'updateItem forwards category, progress and bibliographic fields',
      () async {
        adapter.payload = _itemJson();
        await gateway.updateItem(
          'item-lean',
          progressPct: '50',
          primaryCategoryId: 'cat-9',
          isbn: '9781591840610',
          url: 'https://example.com/lean',
          totalPages: 300,
          estimatedHours: '5.00',
        );
        expect(adapter.requests.single.data, {
          'progress_pct': '50',
          'primary_category_id': 'cat-9',
          'isbn': '9781591840610',
          'url': 'https://example.com/lean',
          'total_pages': 300,
          'estimated_hours': '5.00',
        });

        await gateway.updateItem('item-lean', clearPrimaryCategory: true);
        expect(adapter.requests.last.data, {'clear_primary_category': true});
      },
    );

    test('updateItem without fields fails locally as validation', () async {
      await expectLater(
        gateway.updateItem('item-lean'),
        throwsA(
          _failureKind(KnowledgeFailureKind.validation),
        ),
      );
      expect(adapter.requests, isEmpty);
    });

    test('deleteItem calls DELETE on the item path', () async {
      adapter.payload = null;
      await gateway.deleteItem('item-lean');
      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(request.path, '/api/v1/knowledge/items/item-lean');
    });
  });

  group('subscriptions', () {
    test('listSubscriptions maps the summary envelope and metadata', () async {
      adapter.payload = [
        {
          'subscription': _subscriptionJson(),
          'catalog_items': 12,
          'last_synced_at': '2026-12-15T10:00:00Z',
          'catalog_status': 'indexed',
          'catalog_indexed_at': '2026-12-14T08:30:00Z',
          'usage_source': 'finance',
        },
      ];
      final subscriptions = await gateway.listSubscriptions();
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/knowledge/subscriptions');
      final view = subscriptions.single;
      expect(view.id, 'sub-almentor');
      expect(view.providerName, 'almentor.net');
      expect(view.billingCycle, BillingCycle.monthly);
      expect(view.cost, '299.0000');
      expect(view.currency, 'EGP');
      expect(view.last30dUsageMin, '0.00');
      expect(view.nextRenewalDate, '2026-12-21');
      expect(view.catalogItemCount, 12);
      expect(view.lastSyncedAt, '2026-12-15T10:00:00Z');
      expect(view.catalogStatus, CatalogIndexStatus.indexed);
      expect(view.catalogIndexedAt, '2026-12-14T08:30:00Z');
      expect(view.usageSource, 'finance');
    });

    test('listSubscriptions accepts envelopes and legacy flat rows', () async {
      adapter.payload = {
        'subscriptions': [
          {
            ..._subscriptionJson(),
            'catalog_items': 3,
            'catalog_status': 'pending',
          },
        ],
      };
      final wrapped = await gateway.listSubscriptions();
      expect(wrapped.single.catalogItemCount, 3);
      expect(wrapped.single.catalogStatus, CatalogIndexStatus.pending);

      adapter.payload = {
        'items': [
          {
            ..._subscriptionJson(),
            'catalog_items': 4,
            'catalog_status': 'empty',
          },
        ],
      };
      final itemsEnvelope = await gateway.listSubscriptions();
      expect(itemsEnvelope.single.catalogItemCount, 4);
      expect(itemsEnvelope.single.catalogStatus, CatalogIndexStatus.empty);

      adapter.payload = [_subscriptionJson()];
      final flat = await gateway.listSubscriptions();
      expect(flat.single.id, 'sub-almentor');
      expect(flat.single.catalogItemCount, 0);
      expect(flat.single.catalogStatus, isNull);
    });

    test('subscriptionCatalog maps P3-01 catalog metadata', () async {
      adapter.payload = [
        {
          'id': 'cat-1',
          'subscription_id': 'sub-almentor',
          'course_title': 'Executive Presence & Persuasion',
          'url': 'https://almentor.net/courses/persuasion',
          'topics': ['persuasion'],
          'goal_relevance_score': '0.7000',
          'duration_min': 45,
          'indexed_at': '2026-12-10T10:00:00Z',
          'is_stale': false,
          'created_at': '2026-12-10T10:00:00Z',
        },
        {
          'id': 'cat-2',
          'course_title': 'Provider URL Course',
          'provider_url': 'https://almentor.net/courses/provider',
          'is_stale': true,
        },
      ];
      final catalog = await gateway.subscriptionCatalog('sub-almentor');
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(
        request.path,
        '/api/v1/knowledge/subscriptions/sub-almentor/catalog',
      );
      final first = catalog.first;
      expect(first.courseTitle, 'Executive Presence & Persuasion');
      expect(first.url, 'https://almentor.net/courses/persuasion');
      expect(first.topics, ['persuasion']);
      expect(first.goalRelevanceScore, '0.7000');
      expect(first.durationMin, 45);
      expect(first.indexedAt, '2026-12-10T10:00:00Z');
      expect(first.isStale, isFalse);
      expect(catalog.last.url, 'https://almentor.net/courses/provider');
      expect(catalog.last.bestUrl, 'https://almentor.net/courses/provider');
      expect(catalog.last.isStale, isTrue);
    });

    test('registerSubscription posts the contract body', () async {
      adapter.payload = _subscriptionJson();
      final created = await gateway.registerSubscription(
        providerName: 'almentor.net',
        billingCycle: BillingCycle.monthly,
        cost: '299.0000',
        currency: 'EGP',
        nextRenewalDate: '2026-12-21',
      );
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/knowledge/subscriptions');
      expect(request.data, {
        'provider_name': 'almentor.net',
        'billing_cycle': 'monthly',
        'cost': '299.0000',
        'currency': 'EGP',
        'next_renewal_date': '2026-12-21',
      });
      expect(created.providerName, 'almentor.net');
      expect(created.catalogItemCount, 0);
    });

    test(
      'updateSubscription patches only changed fields and maps summary',
      () async {
        adapter.payload = {
          'subscription': {
            ..._subscriptionJson(),
            'active': false,
            'cost': '19.9900',
            'currency': 'USD',
            'billing_cycle': 'yearly',
          },
          'catalog_items': 7,
          'last_synced_at': '2026-12-15T10:00:00Z',
          'catalog_status': 'indexed',
        };
        final updated = await gateway.updateSubscription(
          'sub-almentor',
          providerName: 'almentor.net',
          cost: '19.9900',
          currency: 'USD',
          billingCycle: BillingCycle.yearly,
          nextRenewalDate: '2027-01-15',
          active: false,
        );
        final request = adapter.requests.single;
        expect(request.method, 'PATCH');
        expect(request.path, '/api/v1/knowledge/subscriptions/sub-almentor');
        expect(request.data, {
          'provider_name': 'almentor.net',
          'cost': '19.9900',
          'currency': 'USD',
          'billing_cycle': 'yearly',
          'next_renewal_date': '2027-01-15',
          'active': false,
        });
        expect(updated.id, 'sub-almentor');
        expect(updated.cost, '19.9900');
        expect(updated.billingCycle, BillingCycle.yearly);
        expect(updated.active, isFalse);
        expect(updated.catalogItemCount, 7);
        expect(updated.lastSyncedAt, '2026-12-15T10:00:00Z');
        expect(updated.catalogStatus, CatalogIndexStatus.indexed);
      },
    );

    test('updateSubscription supports clearing the renewal date', () async {
      adapter.payload = _subscriptionJson();
      await gateway.updateSubscription(
        'sub-almentor',
        clearNextRenewalDate: true,
      );
      expect(adapter.requests.single.data, {'next_renewal_date': null});
    });

    test(
      'updateSubscription without fields fails locally as validation',
      () async {
        await expectLater(
          gateway.updateSubscription('sub-almentor'),
          throwsA(
            _failureKind(KnowledgeFailureKind.validation),
          ),
        );
        expect(adapter.requests, isEmpty);
      },
    );

    test('syncSubscriptions posts to the sync endpoint', () async {
      adapter.payload = {'detected': 3, 'created': 2};
      final result = await gateway.syncSubscriptions();
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/knowledge/subscriptions/sync');
      expect(result.detected, 3);
      expect(result.created, 2);

      adapter.payload = const <String, Object?>{};
      final empty = await gateway.syncSubscriptions();
      expect(empty.detected, 0);
      expect(empty.created, 0);
    });
  });

  group('chunks and experiments', () {
    test('listChunks maps the chunks envelope', () async {
      adapter.payload = {
        'chunks': [_chunkJson()],
      };
      final chunks = await gateway.listChunks('item-lean');
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/v1/knowledge/items/item-lean/chunks');
      expect(chunks.single.id, 'chunk-1');
      expect(chunks.single.content, 'Chapter 4 experiment');
      expect(chunks.single.createdAt, '2026-12-15T10:00:00Z');

      adapter.payload = {
        'items': [_chunkJson(id: 'chunk-2')],
      };
      final itemsEnvelope = await gateway.listChunks('item-lean');
      expect(itemsEnvelope.single.id, 'chunk-2');
    });

    test('listChunks tolerates legacy 404 and 405 as an empty list', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorPayload = {'detail': 'not found'}
        ..errorStatus = 404;
      expect(await gateway.listChunks('item-lean'), isEmpty);

      adapter
        ..errorPayload = {'detail': 'method not allowed'}
        ..errorStatus = 405;
      expect(await gateway.listChunks('item-lean'), isEmpty);
    });

    test('listChunks surfaces other failures', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorPayload = {'detail': 'boom'}
        ..errorStatus = 500;
      await expectLater(
        gateway.listChunks('item-lean'),
        throwsA(_failureKind(KnowledgeFailureKind.server, statusCode: 500)),
      );
    });

    test('addChunk posts content and maps nested chunk', () async {
      adapter.payload = {'chunk': _chunkJson(content: 'Fresh note')};
      final chunk = await gateway.addChunk('item-lean', 'Fresh note');
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/knowledge/items/item-lean/chunks');
      expect(request.data, {'content': 'Fresh note'});
      expect(chunk.id, 'chunk-1');
      expect(chunk.content, 'Fresh note');

      adapter.payload = _chunkJson(id: 'chunk-3', content: 'Flat note');
      final flat = await gateway.addChunk('item-lean', 'Flat note');
      expect(flat.id, 'chunk-3');
    });

    test('listExperiments maps the extracted experiments', () async {
      adapter.payload = [
        {
          'id': 'exp-1',
          'knowledge_item_id': 'item-lean',
          'experiment_type': 'micro_habit',
          'status': 'active',
          'linked_entity_id': 'habit-1',
          'created_at': '2026-12-15T10:00:00Z',
          'updated_at': '2026-12-15T10:00:00Z',
        },
      ];
      final experiments = await gateway.listExperiments();
      expect(adapter.requests.single.path, '/api/v1/knowledge/experiments');
      final view = experiments.single;
      expect(view.target, ConvertTarget.microHabit);
      expect(view.linkedEntityId, 'habit-1');
      expect(view.status, 'active');

      adapter.payload = {
        'experiments': [
          {
            'id': 'exp-2',
            'knowledge_item_id': 'item-lean',
            'experiment_type': 'seven_day_experiment',
            'status': 'active',
          },
        ],
      };
      final envelope = await gateway.listExperiments();
      expect(envelope.single.id, 'exp-2');
    });

    test('convertExperiment posts the target and maps the result', () async {
      adapter.payload = {
        'experiment': {
          'id': 'exp-1',
          'knowledge_item_id': 'item-lean',
          'experiment_type': 'clickup_task',
          'status': 'active',
          'linked_entity_id': 'task-9',
          'created_at': '2026-12-16T10:00:00Z',
          'updated_at': '2026-12-16T10:00:00Z',
        },
        'linked_entity_id': 'task-9',
      };
      final result = await gateway.convertExperiment(
        knowledgeItemId: 'item-lean',
        target: ConvertTarget.clickUpTask,
        title: 'The Lean Startup',
        notes: 'Ch. 4 experiment',
      );
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/knowledge/experiments');
      expect(request.data, {
        'knowledge_item_id': 'item-lean',
        'target': 'clickup_task',
        'title': 'The Lean Startup',
        'notes': 'Ch. 4 experiment',
      });
      expect(result.experiment.target, ConvertTarget.clickUpTask);
      expect(result.linkedEntityId, 'task-9');
    });

    test(
      'convertExperiment without a note sends an empty string, never null',
      () async {
        adapter.payload = {
          'experiment': {
            'id': 'exp-2',
            'knowledge_item_id': 'item-lean',
            'experiment_type': 'seven_day_experiment',
            'status': 'active',
            'linked_entity_id': null,
            'created_at': '2026-12-16T10:00:00Z',
            'updated_at': '2026-12-16T10:00:00Z',
          },
          'linked_entity_id': null,
        };
        await gateway.convertExperiment(
          knowledgeItemId: 'item-lean',
          target: ConvertTarget.sevenDayExperiment,
          title: 'The Lean Startup',
        );
        final body = adapter.requests.single.data as Map<String, dynamic>;
        // The Rust DTO declares `notes: String` with #[serde(default)];
        // explicit null would fail deserialization (local review finding 1).
        expect(body['notes'], '');
      },
    );
  });

  group('acquireResearch', () {
    test('posts query_topic and maps the 4-tier ROI card', () async {
      adapter.payload = {
        'query_topic': 'persuasion and pricing',
        'recommendation_id': 'rec-1',
        'tier_resolved': 'tier_4_cheapest_paid',
        'owned_hits': [
          {
            'item': _itemJson(),
            'lex_rank': '0.91',
            'snippet': 'Chapter 4 covers validated pricing experiments.',
          },
        ],
        'subscription_hits': [
          {
            'provider_name': 'almentor.net',
            'cost': '299.0000',
            'currency': 'EGP',
            'item': {
              'id': 'cat-1',
              'subscription_id': 'sub-almentor',
              'course_title': 'Executive Presence & Persuasion',
              'topics': ['persuasion'],
              'provider_url': 'https://almentor.net/courses/persuasion',
              'created_at': '2026-12-10T10:00:00Z',
            },
          },
        ],
        'free_option': {
          'title': 'Free pricing guide',
          'url': 'https://example.org/pricing-guide',
          'snippet': 'A structured free curriculum.',
        },
        'paid_option': {
          'title': 'Pricing Strategy Course',
          'url': 'https://example.com/pricing-strategy',
          'price': 'EGP 1,200',
          'snippet': 'Cheapest quality option.',
        },
        'budget': {'currency': 'EGP', 'remaining': '3500.0000'},
        'budget_ok': true,
      };
      final roi = await gateway.acquireResearch('persuasion and pricing');
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/knowledge/acquire-research');
      expect(request.data, {'query_topic': 'persuasion and pricing'});
      expect(roi.resolvedTier, KnowledgeTier.tier4CheapestPaid);
      expect(roi.ownedHits.single.item.title, 'The Lean Startup');
      expect(
        roi.ownedHits.single.snippet,
        'Chapter 4 covers validated pricing experiments.',
      );
      expect(
        roi.subscriptionHits.single.courseTitle,
        'Executive Presence & Persuasion',
      );
      expect(
        roi.subscriptionHits.single.url,
        'https://almentor.net/courses/persuasion',
      );
      expect(roi.freeOption!.url, 'https://example.org/pricing-guide');
      expect(roi.paidOption!.price, 'EGP 1,200');
      expect(roi.budgetRemaining, '3500.0000');
      expect(roi.budgetCurrency, 'EGP');
      expect(roi.budgetOk, isTrue);
      expect(roi.searchDegraded, isFalse);
    });

    test(
      'maps top-N candidates, degraded mode, skipped tiers and reason',
      () async {
        adapter.payload = {
          'status': 'resolved',
          'query_topic': 'pricing',
          'recommendation_id': 'rec-2',
          'tier_resolved': 'tier_3_free_alternatives',
          'search_degraded': true,
          'owned_hits': const <Object?>[],
          'subscription_hits': const <Object?>[],
          'free_options': [
            {
              'title': 'First free guide',
              'url': 'https://example.org/first',
              'snippet': 'Primary free option.',
            },
            {
              'title': 'Second free guide',
              'url': 'https://example.org/second',
              'snippet': 'Backup free option.',
            },
            {'title': '', 'url': ''},
          ],
          'paid_options': [
            {
              'title': 'First paid course',
              'url': 'https://example.com/first',
              'price': 'EGP 900',
            },
            {
              'title': 'Second paid course',
              'url': 'https://example.com/second',
              'price': 'EGP 1,500',
            },
          ],
          'skipped_tiers': [
            'tier_1_owned',
            {'tier': 'tier_2_active_subscription', 'reason': 'no usage'},
            {'tier': '', 'reason': ''},
          ],
          'budget_remaining': '1200.0000',
          'budget_currency': 'EGP',
          'budget_ok': false,
          'resolution_reason': 'Owned library had no match.',
        };
        final roi = await gateway.acquireResearch('pricing');
        expect(roi.resolvedTier, KnowledgeTier.tier3FreeAlternatives);
        expect(roi.searchDegraded, isTrue);
        expect(roi.freeOption!.title, 'First free guide');
        expect(roi.freeCandidates.single.title, 'Second free guide');
        expect(roi.paidOption!.title, 'First paid course');
        expect(roi.paidCandidates.single.title, 'Second paid course');
        expect(roi.skippedTiers, [
          'tier_1_owned',
          'tier_2_active_subscription — no usage',
        ]);
        expect(roi.budgetRemaining, '1200.0000');
        expect(roi.budgetCurrency, 'EGP');
        expect(roi.budgetOk, isFalse);
        expect(roi.resolutionReason, 'Owned library had no match.');
      },
    );

    test(
      'falls back to the first candidate when free_option is absent',
      () async {
        adapter.payload = {
          'query_topic': 'pricing',
          'tier_resolved': 'tier_3_free_alternatives',
          'free_options': [
            {
              'title': 'First free guide',
              'url': 'https://example.org/first',
            },
          ],
        };
        final roi = await gateway.acquireResearch('pricing');
        expect(roi.freeOption!.title, 'First free guide');
        expect(roi.freeCandidates, isEmpty);
      },
    );

    test(
      'structured no_results status maps to the empty waterfall face',
      () async {
        adapter.payload = {
          'status': 'no_results',
          'query_topic': 'quantum basket weaving',
          'recommendation_id': 'rec-none',
          'search_degraded': true,
        };
        final roi = await gateway.acquireResearch('quantum basket weaving');
        expect(roi.isNoResults, isTrue);
        expect(roi.queryTopic, 'quantum basket weaving');
        expect(roi.recommendationId, 'rec-none');
        expect(roi.searchDegraded, isTrue);
      },
    );

    test(
      'empty body with no options maps to no-results with fallback query',
      () async {
        adapter.payload = const <String, Object?>{};
        final roi = await gateway.acquireResearch('pricing');
        expect(roi.isNoResults, isTrue);
        expect(roi.queryTopic, 'pricing');
      },
    );

    test('HTTP 404 maps to no-results, never a connection error', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorStatus = 404
        ..errorPayload = {'detail': 'no acquisition option yet'};
      final roi = await gateway.acquireResearch('pricing');
      expect(roi.isNoResults, isTrue);
      expect(roi.queryTopic, 'pricing');
    });

    test('structured code or detail no_results maps to no-results', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorStatus = 422
        ..errorPayload = {'code': 'no_results'};
      expect((await gateway.acquireResearch('pricing')).isNoResults, isTrue);

      adapter.errorPayload = {'detail': 'acquisition returned no_results'};
      expect((await gateway.acquireResearch('pricing')).isNoResults, isTrue);
    });

    test('HTTP 503 and search_unavailable become searchUnavailable', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorStatus = 503
        ..errorPayload = {'detail': 'search backend down'};
      await expectLater(
        gateway.acquireResearch('pricing'),
        throwsA(
          _failureKind(
            KnowledgeFailureKind.searchUnavailable,
            statusCode: 503,
            code: 'search_unavailable',
          ),
        ),
      );

      adapter
        ..errorStatus = 422
        ..errorPayload = {'code': 'search_unavailable'};
      await expectLater(
        gateway.acquireResearch('pricing'),
        throwsA(
          _failureKind(
            KnowledgeFailureKind.searchUnavailable,
            statusCode: 422,
            code: 'search_unavailable',
          ),
        ),
      );

      adapter
        ..errorStatus = 500
        ..errorPayload = {'detail': 'search_unavailable'};
      await expectLater(
        gateway.acquireResearch('pricing'),
        throwsA(
          _failureKind(
            KnowledgeFailureKind.searchUnavailable,
            statusCode: 500,
            code: 'search_unavailable',
          ),
        ),
      );
    });

    test('HTTP 429 maps to the quota face', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorStatus = 429
        ..errorPayload = {'detail': 'search quota exhausted'};
      await expectLater(
        gateway.acquireResearch('pricing'),
        throwsA(
          _failureKind(KnowledgeFailureKind.quota, statusCode: 429),
        ),
      );
    });

    test('HTTP 400 maps to the validation face', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorStatus = 400
        ..errorPayload = {'detail': 'query_topic too long'};
      await expectLater(
        gateway.acquireResearch('pricing'),
        throwsA(
          _failureKind(KnowledgeFailureKind.validation, statusCode: 400),
        ),
      );
    });
  });

  group('failure classification and malformed payloads', () {
    test('transport failures pick offline vs server', () async {
      adapter.throwType = DioExceptionType.connectionTimeout;
      await expectLater(
        gateway.listItems(),
        throwsA(_failureKind(KnowledgeFailureKind.offline)),
      );

      adapter.throwType = DioExceptionType.receiveTimeout;
      await expectLater(
        gateway.getItem('item-lean'),
        throwsA(_failureKind(KnowledgeFailureKind.offline)),
      );

      adapter.throwType = DioExceptionType.unknown;
      await expectLater(
        gateway.listItems(),
        throwsA(_failureKind(KnowledgeFailureKind.offline)),
      );

      adapter.throwType = DioExceptionType.badResponse;
      await expectLater(
        gateway.listSubscriptions(),
        throwsA(_failureKind(KnowledgeFailureKind.server)),
      );
    });

    test('response status codes classify server-side failures', () async {
      adapter
        ..throwType = DioExceptionType.badResponse
        ..errorStatus = 500
        ..errorPayload = {'detail': 'boom'};
      await expectLater(
        gateway.listItems(),
        throwsA(_failureKind(KnowledgeFailureKind.server, statusCode: 500)),
      );

      adapter.errorStatus = 429;
      await expectLater(
        gateway.listItems(),
        throwsA(_failureKind(KnowledgeFailureKind.quota, statusCode: 429)),
      );

      adapter.errorStatus = 422;
      await expectLater(
        gateway.listItems(),
        throwsA(
          _failureKind(KnowledgeFailureKind.validation, statusCode: 422),
        ),
      );

      adapter
        ..errorStatus = 503
        ..errorPayload = {'code': 'search_unavailable'};
      await expectLater(
        gateway.listItems(),
        throwsA(
          _failureKind(
            KnowledgeFailureKind.searchUnavailable,
            statusCode: 503,
            code: 'search_unavailable',
          ),
        ),
      );
    });

    test('malformed 200 responses become KnowledgeFailure', () async {
      adapter.payload = [
        {'unexpected': true},
      ];
      await expectLater(
        gateway.listItems(),
        throwsA(isA<KnowledgeFailure>()),
      );

      adapter.payload = 'not-a-map';
      await expectLater(
        gateway.acquireResearch('pricing'),
        throwsA(isA<KnowledgeFailure>()),
      );

      adapter.payload = {'title': 'missing id'};
      await expectLater(
        gateway.getItem('item-lean'),
        throwsA(isA<KnowledgeFailure>()),
      );

      adapter.payload = {'provider_name': 'no id'};
      await expectLater(
        gateway.registerSubscription(
          providerName: 'x',
          billingCycle: BillingCycle.monthly,
          cost: '1.0000',
          currency: 'EGP',
        ),
        throwsA(isA<KnowledgeFailure>()),
      );

      adapter.payload = {'id': '', 'content': ''};
      await expectLater(
        gateway.addChunk('item-lean', 'note'),
        throwsA(isA<KnowledgeFailure>()),
      );

      adapter.payload = {'id': '', 'course_title': ''};
      await expectLater(
        gateway.subscriptionCatalog('sub-almentor'),
        throwsA(isA<KnowledgeFailure>()),
      );

      adapter.payload = {'id': ''};
      await expectLater(
        gateway.listExperiments(),
        throwsA(isA<KnowledgeFailure>()),
      );
    });
  });
}
