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
    this.convertFailure,
    this.registerFailure,
    this.catalog = const [],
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

  /// Recorded [convertExperiment] calls.
  final List<Map<String, Object?>> convertCalls = [];

  /// When set, [convertExperiment] throws it.
  KnowledgeFailure? convertFailure;

  /// Recorded [registerSubscription] calls.
  final List<Map<String, Object?>> registerCalls = [];

  /// When set, [registerSubscription] throws it.
  KnowledgeFailure? registerFailure;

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
  Future<KnowledgeItemView> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
  }) async {
    createCalls.add({
      'title': title,
      'item_type': itemType.wireValue,
      'topics': topics ?? const <String>[],
    });
    final failure = createFailure;
    if (failure != null) throw failure;
    final created = KnowledgeItemView(
      id: 'item-new-${createCalls.length}',
      title: title,
      itemType: itemType,
      topics: topics ?? const [],
      progressPct: '0',
      goalRelevanceScore: '0.1000',
      primaryCategoryId: null,
      createdAt: '2026-12-16T10:00:00Z',
      updatedAt: '2026-12-16T10:00:00Z',
    );
    items = [...items, created];
    return created;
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

  /// When set, every read throws it.
  KnowledgeFailure? readFailure;

  /// Recorded calls.
  final List<String> calls = [];

  void _maybeFail() {
    final failure = readFailure;
    if (failure != null) throw failure;
  }

  @override
  Future<List<KnowledgeItemView>> listItems({
    KnowledgeItemType? itemType,
  }) async {
    calls.add('list_items:${itemType?.wireValue ?? ''}');
    _maybeFail();
    return items;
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
    return const [];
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
  }) async {
    calls.add('create_item:$title:${itemType.wireValue}');
    _maybeFail();
    return sampleItems().first;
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
}
