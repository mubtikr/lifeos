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

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final failure = throwType;
    if (failure != null) {
      throw DioException(requestOptions: options, type: failure);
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

void main() {
  late _FakeAdapter adapter;
  late Dio dio;
  late DioKnowledgeGateway gateway;

  setUp(() {
    adapter = _FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    gateway = DioKnowledgeGateway(dio);
  });

  test('listItems gets /knowledge/items and maps the owned shelf', () async {
    adapter.payload = [_itemJson(), _itemJson(id: 'i2', type: 'skill')];
    final items = await gateway.listItems();
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/v1/knowledge/items');
    expect(request.queryParameters, isEmpty);
    expect(items, hasLength(2));
    expect(items.first.title, 'The Lean Startup');
    expect(items.first.itemType, KnowledgeItemType.book);
    expect(items.first.goalRelevanceScore, '0.8500');
    expect(items.first.topics, ['pricing']);
    expect(items.last.itemType, KnowledgeItemType.skill);

    await gateway.listItems(itemType: KnowledgeItemType.course);
    expect(adapter.requests.last.queryParameters, {'item_type': 'course'});
  });

  test('listSubscriptions maps catalog count and 30-day usage', () async {
    adapter.payload = [
      {'subscription': _subscriptionJson(), 'catalog_items': 12},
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
  });

  test('subscriptionCatalog gets the included-courses catalog', () async {
    adapter.payload = [
      {
        'id': 'cat-1',
        'subscription_id': 'sub-almentor',
        'course_title': 'Executive Presence & Persuasion',
        'url': 'https://almentor.net/courses/persuasion',
        'topics': ['persuasion'],
        'created_at': '2026-12-10T10:00:00Z',
      },
    ];
    final catalog = await gateway.subscriptionCatalog('sub-almentor');
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(
      request.path,
      '/api/v1/knowledge/subscriptions/sub-almentor/catalog',
    );
    expect(catalog.single.courseTitle, 'Executive Presence & Persuasion');
    expect(catalog.single.url, 'https://almentor.net/courses/persuasion');
    expect(catalog.single.topics, ['persuasion']);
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
  });

  test(
    'acquireResearch posts query_topic and maps the 4-tier ROI card',
    () async {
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
        roi.subscriptionHits.single.courseTitle,
        'Executive Presence & Persuasion',
      );
      expect(roi.freeOption!.url, 'https://example.org/pricing-guide');
      expect(roi.paidOption!.price, 'EGP 1,200');
      expect(roi.budgetRemaining, '3500.0000');
      expect(roi.budgetCurrency, 'EGP');
      expect(roi.budgetOk, isTrue);
    },
  );

  test(
    'createItem posts the contract body and maps the created item',
    () async {
      adapter.payload = _itemJson(
        id: 'item-new',
        title: 'New Book',
        score: null,
      );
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
      // The Rust DTO declares `notes: String` with #[serde(default)]; explicit
      // null would fail deserialization (local review finding 1).
      expect(body['notes'], '');
    },
  );

  test(
    'malformed 200 responses become KnowledgeFailure (calm error face)',
    () async {
      adapter.payload = [
        {'unexpected': true},
      ];
      await expectLater(
        gateway.listItems(),
        throwsA(
          isA<KnowledgeFailure>().having(
            (failure) => failure.kind,
            'kind',
            KnowledgeFailureKind.unexpected,
          ),
        ),
      );
      adapter.payload = 'not-a-map';
      await expectLater(
        gateway.acquireResearch('pricing'),
        throwsA(isA<KnowledgeFailure>()),
      );
    },
  );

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

  test('classifies transport failures for the offline vs error face', () async {
    adapter.throwType = DioExceptionType.connectionTimeout;
    await expectLater(
      gateway.listItems(),
      throwsA(
        isA<KnowledgeFailure>().having(
          (failure) => failure.kind,
          'kind',
          KnowledgeFailureKind.offline,
        ),
      ),
    );
    adapter.throwType = DioExceptionType.badResponse;
    await expectLater(
      gateway.listSubscriptions(),
      throwsA(
        isA<KnowledgeFailure>().having(
          (failure) => failure.kind,
          'kind',
          KnowledgeFailureKind.server,
        ),
      ),
    );
  });
}
