/// Shared fakes and fixtures for the TASK-402B Knowledge Library suites.
///
/// Test-only: no production code imports this file.
library;

import 'dart:async';

import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_cache_store.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_repository.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';

/// Fixed-state controller used by goldens and screen-state widget tests.
class FixedKnowledgeLibraryController extends KnowledgeLibraryController {
  /// Creates a controller always resolving to [value].
  FixedKnowledgeLibraryController(this.value);

  /// The fixed state.
  final KnowledgeLibraryState value;

  @override
  Future<KnowledgeLibraryState> build() async => value;
}

/// In-memory [KnowledgeCache].
class MemoryKnowledgeCache implements KnowledgeCache {
  /// Stored payloads.
  final Map<String, String> values = {};

  @override
  Future<String?> read(String suffix) async => values[suffix];

  @override
  Future<void> write(String suffix, String payload) async {
    values[suffix] = payload;
  }
}

/// In-memory [KnowledgeCache] whose writes always fail (best-effort cache).
class ThrowingKnowledgeCache implements KnowledgeCache {
  @override
  Future<String?> read(String suffix) async => null;

  @override
  Future<void> write(String suffix, String payload) async {
    throw StateError('cache write failed');
  }
}

/// Gated repository whose research calls complete on explicit completers
/// (out-of-order response tests).
class GatedKnowledgeRepository extends FakeKnowledgeRepository {
  /// Creates the gated fake.
  GatedKnowledgeRepository({super.roi});

  /// One completer per [acquireResearch] call, in call order.
  final List<Completer<AcquisitionRoiView>> gates = [];

  @override
  Future<AcquisitionRoiView> acquireResearch(String queryTopic) {
    researchQueries.add(queryTopic);
    final gate = Completer<AcquisitionRoiView>();
    gates.add(gate);
    return gate.future;
  }
}

/// Deterministic "today" for the 5-day audit tests (a Wednesday).
DateTime sampleToday() => DateTime(2026, 12, 16);

/// Sample owned resources: one high score, one mid, one unscored.
List<KnowledgeItemView> sampleItems() => const [
  KnowledgeItemView(
    id: 'item-lean',
    title: 'The Lean Startup',
    itemType: KnowledgeItemType.book,
    topics: ['pricing', 'experiments'],
    progressPct: '40.00',
    goalRelevanceScore: '0.8500',
    primaryCategoryId: null,
    createdAt: '2026-12-01T10:00:00Z',
    updatedAt: '2026-12-12T10:00:00Z',
  ),
  KnowledgeItemView(
    id: 'item-persuasion',
    title: 'Executive Presence & Persuasion',
    itemType: KnowledgeItemType.course,
    topics: ['persuasion', 'presence'],
    progressPct: '10.00',
    goalRelevanceScore: '0.6000',
    primaryCategoryId: null,
    createdAt: '2026-12-02T10:00:00Z',
    updatedAt: '2026-12-14T10:00:00Z',
  ),
  KnowledgeItemView(
    id: 'item-chess',
    title: 'Chess Endgame Patterns',
    itemType: KnowledgeItemType.skill,
    topics: ['chess'],
    progressPct: '0.00',
    goalRelevanceScore: null,
    primaryCategoryId: null,
    createdAt: '2026-12-03T10:00:00Z',
    updatedAt: '2026-12-10T10:00:00Z',
  ),
];

/// Sample subscriptions: one due for audit, one healthy, one out of window.
List<KnowledgeSubscriptionView> sampleSubscriptions() => const [
  KnowledgeSubscriptionView(
    id: 'sub-almentor',
    providerName: 'almentor.net',
    billingCycle: BillingCycle.monthly,
    cost: '299.0000',
    currency: 'EGP',
    active: true,
    last30dUsageMin: '0',
    nextRenewalDate: '2026-12-21',
    catalogItemCount: 12,
  ),
  KnowledgeSubscriptionView(
    id: 'sub-coursera',
    providerName: 'Coursera',
    billingCycle: BillingCycle.monthly,
    cost: '45.0000',
    currency: 'USD',
    active: true,
    last30dUsageMin: '240.00',
    nextRenewalDate: '2026-12-20',
    catalogItemCount: 4,
  ),
  KnowledgeSubscriptionView(
    id: 'sub-opencode',
    providerName: 'OpenCode Go',
    billingCycle: BillingCycle.yearly,
    cost: '1200.0000',
    currency: 'USD',
    active: true,
    last30dUsageMin: null,
    nextRenewalDate: '2027-01-10',
    catalogItemCount: 0,
  ),
];

/// Sample extracted experiments (one per convertible target).
List<KnowledgeExperimentView> sampleExperiments() => const [
  KnowledgeExperimentView(
    id: 'exp-1',
    knowledgeItemId: 'item-lean',
    experimentType: 'seven_day_experiment',
    status: 'active',
    linkedEntityId: null,
  ),
];

/// Sample Tier-4 resolved ROI payload with the Module 4 budget indicator.
AcquisitionRoiView sampleRoi({bool budgetOk = true}) => AcquisitionRoiView(
  queryTopic: 'persuasion and pricing',
  recommendationId: 'rec-1',
  tierResolved: 'tier_4_cheapest_paid',
  ownedHits: const [
    OwnedHitView(
      item: KnowledgeItemView(
        id: 'item-lean',
        title: 'The Lean Startup',
        itemType: KnowledgeItemType.book,
        topics: ['pricing'],
        progressPct: '40.00',
        goalRelevanceScore: '0.8500',
        primaryCategoryId: null,
        createdAt: '2026-12-01T10:00:00Z',
        updatedAt: '2026-12-12T10:00:00Z',
      ),
      snippet: 'Chapter 4 covers validated pricing experiments.',
    ),
  ],
  subscriptionHits: const [
    CatalogHitView(
      providerName: 'almentor.net',
      cost: '299.0000',
      currency: 'EGP',
      courseTitle: 'Executive Presence & Persuasion',
      topics: ['persuasion'],
      url: 'https://almentor.net/courses/persuasion',
    ),
  ],
  freeOption: const FreeOptionView(
    title: 'Free pricing guide',
    url: 'https://example.org/pricing-guide',
    snippet: 'A structured free curriculum with worked examples.',
  ),
  paidOption: const PaidOptionView(
    title: 'Pricing Strategy Course',
    url: 'https://example.com/pricing-strategy',
    price: 'EGP 1,200',
    snippet: 'Cheapest quality option with regional pricing.',
  ),
  budgetRemaining: '3500.0000',
  budgetCurrency: 'EGP',
  budgetOk: budgetOk,
);

/// Sample populated face.
KnowledgeLibraryPopulated samplePopulated() => KnowledgeLibraryPopulated(
  items: sortByGoalRelevance(sampleItems()),
  subscriptions: sampleSubscriptions(),
  experiments: sampleExperiments(),
);

/// Sample offline face.
KnowledgeLibraryOffline sampleOffline() => KnowledgeLibraryOffline(
  items: sortByGoalRelevance(sampleItems()),
  subscriptions: sampleSubscriptions(),
  experiments: sampleExperiments(),
);

/// In-memory [KnowledgeRepository] with recorded calls and failure switches.
class FakeKnowledgeRepository implements KnowledgeRepository {
  /// Creates the fake.
  FakeKnowledgeRepository({
    List<KnowledgeItemView>? items,
    List<KnowledgeSubscriptionView>? subscriptions,
    List<KnowledgeExperimentView>? experiments,
    this.offline = false,
    this.loadFailure,
    this.roi,
    this.researchFailure,
    this.catalogFailure,
    this.createFailure,
    this.updateFailure,
    this.deleteFailure,
    this.chunksFailure,
    this.addChunkFailure,
    this.convertFailure,
    this.registerFailure,
    this.updateSubscriptionFailure,
    this.syncFailure,
    this.catalog = const [],
    this.chunks = const [],
    this.lastQuery,
    this.syncResult = const SubscriptionSyncResult(detected: 2, created: 1),
  }) : items = items ?? sampleItems(),
       subscriptions = subscriptions ?? sampleSubscriptions(),
       experiments = experiments ?? sampleExperiments();

  /// Owned resources returned by [loadSnapshot].
  List<KnowledgeItemView> items;

  /// Subscriptions returned by [loadSnapshot].
  List<KnowledgeSubscriptionView> subscriptions;

  /// Experiments returned by [loadSnapshot].
  List<KnowledgeExperimentView> experiments;

  /// Whether the snapshot resolves as the offline/cached face.
  bool offline;

  /// When set, [loadSnapshot] throws it.
  KnowledgeFailure? loadFailure;

  /// Number of [loadSnapshot] calls.
  int loadCount = 0;

  /// ROI returned by [acquireResearch].
  AcquisitionRoiView? roi;

  /// When set, [acquireResearch] throws it.
  KnowledgeFailure? researchFailure;

  /// Queries passed to [acquireResearch].
  final List<String> researchQueries = [];

  /// Catalog returned by [subscriptionCatalog].
  List<CatalogCourseView> catalog = const [];

  /// When set, [subscriptionCatalog] throws it.
  KnowledgeFailure? catalogFailure;

  /// Recorded [createItem] calls.
  final List<Map<String, Object?>> createCalls = [];

  /// When set, [createItem] throws it.
  KnowledgeFailure? createFailure;

  /// Recorded [updateItem] calls.
  final List<Map<String, Object?>> updateCalls = [];

  /// When set, [updateItem] throws it.
  KnowledgeFailure? updateFailure;

  /// Recorded [deleteItem] ids.
  final List<String> deleteCalls = [];

  /// When set, [deleteItem] throws it.
  KnowledgeFailure? deleteFailure;

  /// Chunks returned by [listChunks].
  List<KnowledgeChunkView> chunks = const [];

  /// Number of [listChunks] calls.
  int listChunksCount = 0;

  /// When set, [listChunks] throws it.
  KnowledgeFailure? chunksFailure;

  /// Recorded [addChunk] calls.
  final List<Map<String, Object?>> addChunkCalls = [];

  /// When set, [addChunk] throws it.
  KnowledgeFailure? addChunkFailure;

  /// Recorded [convertExperiment] calls.
  final List<Map<String, Object?>> convertCalls = [];

  /// When set, [convertExperiment] throws it.
  KnowledgeFailure? convertFailure;

  /// Recorded [registerSubscription] calls.
  final List<Map<String, Object?>> registerCalls = [];

  /// When set, [registerSubscription] throws it.
  KnowledgeFailure? registerFailure;

  /// Recorded [updateSubscription] calls.
  final List<Map<String, Object?>> updateSubscriptionCalls = [];

  /// When set, [updateSubscription] throws it.
  KnowledgeFailure? updateSubscriptionFailure;

  /// Number of [syncSubscriptions] calls.
  int syncCount = 0;

  /// Value returned by [syncSubscriptions].
  SubscriptionSyncResult syncResult;

  /// When set, [syncSubscriptions] throws it.
  KnowledgeFailure? syncFailure;

  /// Value returned by [readLastQuery].
  String? lastQuery;

  /// Recorded [writeLastQuery] values.
  final List<String> lastQueryWrites = [];

  @override
  Future<KnowledgeSnapshot> loadSnapshot() async {
    loadCount += 1;
    final failure = loadFailure;
    if (failure != null) throw failure;
    return KnowledgeSnapshot(
      items: sortByGoalRelevance(items),
      subscriptions: subscriptions,
      experiments: experiments,
      offline: offline,
    );
  }

  @override
  Future<AcquisitionRoiView> acquireResearch(String queryTopic) async {
    researchQueries.add(queryTopic);
    final failure = researchFailure;
    if (failure != null) throw failure;
    return roi ?? sampleRoi();
  }

  @override
  Future<String?> readLastQuery() async => lastQuery;

  @override
  Future<void> writeLastQuery(String query) async {
    lastQueryWrites.add(query);
    lastQuery = query;
  }

  @override
  Future<KnowledgeItemView> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
    String? progressPct,
    String? isbn,
    String? url,
    String? author,
    int? totalPages,
    String? estimatedHours,
  }) async {
    createCalls.add({
      'title': title,
      'item_type': itemType.wireValue,
      'topics': topics ?? const <String>[],
      'progress_pct': progressPct,
      'isbn': isbn,
      'url': url,
      'author': author,
      'total_pages': totalPages,
      'estimated_hours': estimatedHours,
    });
    final failure = createFailure;
    if (failure != null) throw failure;
    final created = KnowledgeItemView(
      id: 'item-new-${createCalls.length}',
      title: title,
      itemType: itemType,
      topics: topics ?? const [],
      progressPct: progressPct ?? '0',
      goalRelevanceScore: '0.1000',
      primaryCategoryId: null,
      createdAt: '2026-12-16T10:00:00Z',
      updatedAt: '2026-12-16T10:00:00Z',
      author: author,
      isbn: isbn,
      url: url,
      totalPages: totalPages,
      estimatedHours: estimatedHours,
    );
    items = [...items, created];
    return created;
  }

  @override
  Future<KnowledgeItemView> updateItem(
    String itemId, {
    String? title,
    List<String>? topics,
    String? progressPct,
    String? primaryCategoryId,
    bool clearPrimaryCategory = false,
    String? author,
    String? url,
  }) async {
    updateCalls.add({
      'item_id': itemId,
      'title': title,
      'topics': topics,
      'progress_pct': progressPct,
      'primary_category_id': primaryCategoryId,
      'clear_primary_category': clearPrimaryCategory,
      'author': author,
      'url': url,
    });
    final failure = updateFailure;
    if (failure != null) throw failure;
    final index = items.indexWhere((item) => item.id == itemId);
    if (index < 0) throw StateError('unknown item $itemId');
    final updated = items[index].copyWith(
      title: title,
      topics: topics,
      progressPct: progressPct,
      primaryCategoryId: primaryCategoryId,
      clearPrimaryCategory: clearPrimaryCategory,
      author: author,
      url: url,
      updatedAt: '2026-12-16T10:00:00Z',
    );
    items = [...items]..[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteItem(String itemId) async {
    deleteCalls.add(itemId);
    final failure = deleteFailure;
    if (failure != null) throw failure;
    items = [
      for (final item in items)
        if (item.id != itemId) item,
    ];
  }

  @override
  Future<List<KnowledgeChunkView>> listChunks(String itemId) async {
    listChunksCount += 1;
    final failure = chunksFailure;
    if (failure != null) throw failure;
    return chunks;
  }

  @override
  Future<KnowledgeChunkView> addChunk(String itemId, String content) async {
    addChunkCalls.add({'item_id': itemId, 'content': content});
    final failure = addChunkFailure;
    if (failure != null) throw failure;
    final chunk = KnowledgeChunkView(
      id: 'chunk-new-${addChunkCalls.length}',
      content: content,
      createdAt: '2026-12-16T10:00:00Z',
    );
    chunks = [...chunks, chunk];
    return chunk;
  }

  @override
  Future<ConversionResultView> convertExperiment({
    required String knowledgeItemId,
    required ConvertTarget target,
    required String title,
    String? notes,
  }) async {
    convertCalls.add({
      'knowledge_item_id': knowledgeItemId,
      'target': target.wireValue,
      'title': title,
      'notes': notes,
    });
    final failure = convertFailure;
    if (failure != null) throw failure;
    final experiment = KnowledgeExperimentView(
      id: 'exp-new-${convertCalls.length}',
      knowledgeItemId: knowledgeItemId,
      experimentType: target.wireValue,
      status: 'active',
      linkedEntityId: target == ConvertTarget.microHabit ? 'habit-1' : null,
    );
    experiments = [...experiments, experiment];
    return ConversionResultView(
      experiment: experiment,
      linkedEntityId: experiment.linkedEntityId,
    );
  }

  @override
  Future<KnowledgeSubscriptionView> registerSubscription({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  }) async {
    registerCalls.add({
      'provider_name': providerName,
      'billing_cycle': billingCycle.wireValue,
      'cost': cost,
      'currency': currency,
      'next_renewal_date': nextRenewalDate,
    });
    final failure = registerFailure;
    if (failure != null) throw failure;
    final created = KnowledgeSubscriptionView(
      id: 'sub-new-${registerCalls.length}',
      providerName: providerName,
      billingCycle: billingCycle,
      cost: cost,
      currency: currency,
      active: true,
      last30dUsageMin: null,
      nextRenewalDate: nextRenewalDate,
      catalogItemCount: 0,
    );
    subscriptions = [...subscriptions, created];
    return created;
  }

  @override
  Future<KnowledgeSubscriptionView> updateSubscription(
    String subscriptionId, {
    String? providerName,
    String? cost,
    String? currency,
    BillingCycle? billingCycle,
    String? nextRenewalDate,
    bool clearNextRenewalDate = false,
    bool? active,
  }) async {
    updateSubscriptionCalls.add({
      'subscription_id': subscriptionId,
      'provider_name': providerName,
      'cost': cost,
      'currency': currency,
      'billing_cycle': billingCycle?.wireValue,
      'next_renewal_date': nextRenewalDate,
      'clear_next_renewal_date': clearNextRenewalDate,
      'active': active,
    });
    final failure = updateSubscriptionFailure;
    if (failure != null) throw failure;
    final index = subscriptions.indexWhere((sub) => sub.id == subscriptionId);
    if (index < 0) throw StateError('unknown subscription $subscriptionId');
    final updated = subscriptions[index].copyWith(
      providerName: providerName,
      cost: cost,
      currency: currency,
      billingCycle: billingCycle,
      nextRenewalDate: nextRenewalDate,
      clearNextRenewalDate: clearNextRenewalDate,
      active: active,
    );
    subscriptions = [...subscriptions]..[index] = updated;
    return updated;
  }

  @override
  Future<SubscriptionSyncResult> syncSubscriptions() async {
    syncCount += 1;
    final failure = syncFailure;
    if (failure != null) throw failure;
    return syncResult;
  }

  @override
  Future<List<CatalogCourseView>> subscriptionCatalog(
    String subscriptionId,
  ) async {
    final failure = catalogFailure;
    if (failure != null) throw failure;
    return catalog;
  }
}

/// In-memory [KnowledgeGateway] recording every call (repository tests).
class FakeKnowledgeGateway implements KnowledgeGateway {
  /// Creates the fake gateway.
  FakeKnowledgeGateway({
    List<KnowledgeItemView>? items,
    List<KnowledgeSubscriptionView>? subscriptions,
    List<KnowledgeExperimentView>? experiments,
  }) : items = items ?? sampleItems(),
       subscriptions = subscriptions ?? sampleSubscriptions(),
       experiments = experiments ?? sampleExperiments();

  /// Items returned by [listItems].
  List<KnowledgeItemView> items;

  /// Subscriptions returned by [listSubscriptions].
  List<KnowledgeSubscriptionView> subscriptions;

  /// Experiments returned by [listExperiments].
  List<KnowledgeExperimentView> experiments;

  /// Catalog returned by [subscriptionCatalog].
  List<CatalogCourseView> catalog = const [];

  /// Chunks returned by [listChunks].
  List<KnowledgeChunkView> chunks = const [];

  /// Result returned by [syncSubscriptions].
  SubscriptionSyncResult syncResult = const SubscriptionSyncResult(
    detected: 2,
    created: 1,
  );

  /// When set, every read throws it.
  KnowledgeFailure? readFailure;

  /// Recorded calls.
  final List<String> calls = [];

  /// Last recorded [createItem] arguments.
  Map<String, Object?>? lastCreateArgs;

  /// Last recorded [updateItem] arguments.
  Map<String, Object?>? lastUpdateArgs;

  /// Last recorded [updateSubscription] arguments.
  Map<String, Object?>? lastUpdateSubscriptionArgs;

  void _maybeFail() {
    final failure = readFailure;
    if (failure != null) throw failure;
  }

  @override
  Future<List<KnowledgeItemView>> listItems({
    KnowledgeItemType? itemType,
    String? query,
    String? primaryCategoryId,
    KnowledgeSort? sort,
    int? limit,
  }) async {
    calls.add('list_items:${itemType?.wireValue ?? ''}');
    _maybeFail();
    return items;
  }

  @override
  Future<KnowledgeItemView> getItem(String itemId) async {
    calls.add('get_item:$itemId');
    _maybeFail();
    return items.firstWhere(
      (item) => item.id == itemId,
      orElse: () => items.first,
    );
  }

  @override
  Future<List<KnowledgeSubscriptionView>> listSubscriptions() async {
    calls.add('list_subscriptions');
    _maybeFail();
    return subscriptions;
  }

  @override
  Future<List<CatalogCourseView>> subscriptionCatalog(
    String subscriptionId,
  ) async {
    calls.add('catalog:$subscriptionId');
    _maybeFail();
    return catalog;
  }

  @override
  Future<List<KnowledgeExperimentView>> listExperiments() async {
    calls.add('list_experiments');
    _maybeFail();
    return experiments;
  }

  @override
  Future<AcquisitionRoiView> acquireResearch(String queryTopic) async {
    calls.add('acquire:$queryTopic');
    _maybeFail();
    return sampleRoi();
  }

  @override
  Future<KnowledgeItemView> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
    String? primaryCategoryId,
    String? progressPct,
    String? isbn,
    String? url,
    String? author,
    int? totalPages,
    String? estimatedHours,
    String? coverUrl,
  }) async {
    calls.add('create_item:$title:${itemType.wireValue}');
    lastCreateArgs = {
      'title': title,
      'item_type': itemType.wireValue,
      'topics': topics,
      'primary_category_id': primaryCategoryId,
      'progress_pct': progressPct,
      'isbn': isbn,
      'url': url,
      'author': author,
      'total_pages': totalPages,
      'estimated_hours': estimatedHours,
      'cover_url': coverUrl,
    };
    _maybeFail();
    return sampleItems().first;
  }

  @override
  Future<KnowledgeItemView> updateItem(
    String itemId, {
    String? title,
    List<String>? topics,
    String? progressPct,
    String? primaryCategoryId,
    bool clearPrimaryCategory = false,
    String? author,
    String? isbn,
    String? url,
    int? totalPages,
    String? estimatedHours,
  }) async {
    calls.add('update_item:$itemId');
    lastUpdateArgs = {
      'title': title,
      'topics': topics,
      'progress_pct': progressPct,
      'primary_category_id': primaryCategoryId,
      'clear_primary_category': clearPrimaryCategory,
      'author': author,
      'isbn': isbn,
      'url': url,
      'total_pages': totalPages,
      'estimated_hours': estimatedHours,
    };
    _maybeFail();
    return sampleItems().first;
  }

  @override
  Future<void> deleteItem(String itemId) async {
    calls.add('delete_item:$itemId');
    _maybeFail();
  }

  @override
  Future<List<KnowledgeChunkView>> listChunks(String itemId) async {
    calls.add('list_chunks:$itemId');
    _maybeFail();
    return chunks;
  }

  @override
  Future<KnowledgeChunkView> addChunk(String itemId, String content) async {
    calls.add('add_chunk:$itemId');
    _maybeFail();
    return KnowledgeChunkView(
      id: 'chunk-new',
      content: content,
      createdAt: '2026-12-16T10:00:00Z',
    );
  }

  @override
  Future<ConversionResultView> convertExperiment({
    required String knowledgeItemId,
    required ConvertTarget target,
    required String title,
    String? notes,
  }) async {
    calls.add('convert:$knowledgeItemId:${target.wireValue}');
    _maybeFail();
    return ConversionResultView(
      experiment: KnowledgeExperimentView(
        id: 'exp-1',
        knowledgeItemId: knowledgeItemId,
        experimentType: target.wireValue,
        status: 'active',
        linkedEntityId: null,
      ),
    );
  }

  @override
  Future<KnowledgeSubscriptionView> registerSubscription({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  }) async {
    calls.add('register:$providerName:${billingCycle.wireValue}:$cost');
    _maybeFail();
    return sampleSubscriptions().first;
  }

  @override
  Future<KnowledgeSubscriptionView> updateSubscription(
    String subscriptionId, {
    String? providerName,
    String? cost,
    String? currency,
    BillingCycle? billingCycle,
    String? nextRenewalDate,
    bool clearNextRenewalDate = false,
    bool? active,
  }) async {
    calls.add('update_subscription:$subscriptionId');
    lastUpdateSubscriptionArgs = {
      'provider_name': providerName,
      'cost': cost,
      'currency': currency,
      'billing_cycle': billingCycle?.wireValue,
      'next_renewal_date': nextRenewalDate,
      'clear_next_renewal_date': clearNextRenewalDate,
      'active': active,
    };
    _maybeFail();
    return sampleSubscriptions().first;
  }

  @override
  Future<SubscriptionSyncResult> syncSubscriptions() async {
    calls.add('sync_subscriptions');
    _maybeFail();
    return syncResult;
  }
}
