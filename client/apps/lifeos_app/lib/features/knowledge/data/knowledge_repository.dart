/// Knowledge Library repository: online snapshot with encrypted offline cache
/// fallback and mutation pass-throughs (TASK-402B plan D6; T-P3-02).
library;

import 'dart:convert';

import 'package:lifeos_app/features/knowledge/data/knowledge_cache_store.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'knowledge_repository.g.dart';

/// A Knowledge Library snapshot, online or served from the encrypted cache.
class KnowledgeSnapshot {
  /// Creates a snapshot.
  const KnowledgeSnapshot({
    required this.items,
    required this.subscriptions,
    required this.experiments,
    required this.offline,
  });

  /// Owned resources ordered by Goal Relevance Score.
  final List<KnowledgeItemView> items;

  /// Active subscriptions with included-course counts and 30-day usage.
  final List<KnowledgeSubscriptionView> subscriptions;

  /// Extracted experiments linked to owned resources.
  final List<KnowledgeExperimentView> experiments;

  /// True when the snapshot came from the Offline/Cached face.
  final bool offline;

  /// True when the whole library is empty (no items, no subscriptions).
  bool get isEmpty => items.isEmpty && subscriptions.isEmpty;
}

/// The Knowledge repository contract consumed by the controllers.
abstract interface class KnowledgeRepository {
  /// Loads the snapshot: online first, then the encrypted cache when offline.
  ///
  /// Throws [KnowledgeFailure] when neither the network nor a cache is
  /// available (the Error face).
  Future<KnowledgeSnapshot> loadSnapshot();

  /// Runs the live 4-Tier acquisition waterfall for [queryTopic].
  Future<AcquisitionRoiView> acquireResearch(String queryTopic);

  /// Reads the last saved "Before you buy" query draft, or null.
  Future<String?> readLastQuery();

  /// Saves the last "Before you buy" query draft (best-effort).
  Future<void> writeLastQuery(String query);

  /// Creates one owned resource (K5).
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
  });

  /// Updates one owned resource (K7).
  Future<KnowledgeItemView> updateItem(
    String itemId, {
    String? title,
    List<String>? topics,
    String? progressPct,
    String? primaryCategoryId,
    bool clearPrimaryCategory = false,
    String? author,
    String? url,
  });

  /// Deletes one owned resource (K7).
  Future<void> deleteItem(String itemId);

  /// Lists indexed notes/chunks for [itemId] (K8).
  Future<List<KnowledgeChunkView>> listChunks(String itemId);

  /// Adds one note/chunk to [itemId] (K8).
  Future<KnowledgeChunkView> addChunk(String itemId, String content);

  /// Converts one owned resource into an experiment/habit/ClickUp task.
  Future<ConversionResultView> convertExperiment({
    required String knowledgeItemId,
    required ConvertTarget target,
    required String title,
    String? notes,
  });

  /// Registers one manual subscription.
  Future<KnowledgeSubscriptionView> registerSubscription({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  });

  /// Edits or cancels one subscription (K9).
  Future<KnowledgeSubscriptionView> updateSubscription(
    String subscriptionId, {
    String? providerName,
    String? cost,
    String? currency,
    BillingCycle? billingCycle,
    String? nextRenewalDate,
    bool clearNextRenewalDate = false,
    bool? active,
  });

  /// Pulls recurring subscriptions from Finance into Knowledge (K1).
  Future<SubscriptionSyncResult> syncSubscriptions();

  /// Lists the indexed included courses for [subscriptionId].
  Future<List<CatalogCourseView>> subscriptionCatalog(String subscriptionId);
}

/// Default repository implementation.
class CachedKnowledgeRepository implements KnowledgeRepository {
  /// Creates the repository.
  CachedKnowledgeRepository({required this.gateway, required this.cache});

  /// Knowledge API gateway.
  final KnowledgeGateway gateway;

  /// Encrypted offline cache port.
  final KnowledgeCache cache;

  static const _snapshotKey = 'snapshot';
  static const _lastQueryKey = 'last_query';

  @override
  Future<KnowledgeSnapshot> loadSnapshot() async {
    try {
      final results = await Future.wait<Object>([
        gateway.listItems(),
        gateway.listSubscriptions(),
        gateway.listExperiments(),
      ]);
      final items = results[0] as List<KnowledgeItemView>;
      final subscriptions = results[1] as List<KnowledgeSubscriptionView>;
      final experiments = results[2] as List<KnowledgeExperimentView>;
      final ordered = sortByGoalRelevance(items);
      try {
        await cache.write(
          _snapshotKey,
          jsonEncode({
            'items': [for (final item in ordered) item.toJson()],
            'subscriptions': [
              for (final subscription in subscriptions) subscription.toJson(),
            ],
            'experiments': [
              for (final experiment in experiments) experiment.toJson(),
            ],
          }),
        );
      } on Object {
        // The encrypted cache write is best-effort: a cache failure must not
        // turn a successful online load into an error face (local review 3).
      }
      return KnowledgeSnapshot(
        items: ordered,
        subscriptions: List.unmodifiable(subscriptions),
        experiments: List.unmodifiable(experiments),
        offline: false,
      );
    } on KnowledgeFailure {
      return _cachedSnapshot();
    }
  }

  Future<KnowledgeSnapshot> _cachedSnapshot() async {
    final raw = await cache.read(_snapshotKey);
    if (raw == null || raw.isEmpty) {
      throw const KnowledgeFailure('no network and no cached library');
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const KnowledgeFailure('cached library is unreadable');
      }
      final json = decoded.cast<String, Object?>();
      final items = [
        for (final item in (json['items'] as List?) ?? const [])
          if (item is Map)
            KnowledgeItemView.fromJson(item.cast<String, Object?>()),
      ];
      final subscriptions = [
        for (final item in (json['subscriptions'] as List?) ?? const [])
          if (item is Map)
            KnowledgeSubscriptionView.fromJson(item.cast<String, Object?>()),
      ];
      final experiments = [
        for (final item in (json['experiments'] as List?) ?? const [])
          if (item is Map)
            KnowledgeExperimentView.fromJson(item.cast<String, Object?>()),
      ];
      return KnowledgeSnapshot(
        items: sortByGoalRelevance(items),
        subscriptions: List.unmodifiable(subscriptions),
        experiments: List.unmodifiable(experiments),
        offline: true,
      );
    } on KnowledgeFailure {
      rethrow;
    } on Object {
      // Malformed JSON or drifted payload shapes are one calm failure class.
      throw const KnowledgeFailure('cached library is unreadable');
    }
  }

  @override
  Future<AcquisitionRoiView> acquireResearch(String queryTopic) =>
      gateway.acquireResearch(queryTopic);

  @override
  Future<String?> readLastQuery() async {
    try {
      return await cache.read(_lastQueryKey);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> writeLastQuery(String query) async {
    try {
      await cache.write(_lastQueryKey, query);
    } on Object {
      // Draft persistence is best-effort; a cache failure never blocks search.
    }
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
  }) => gateway.createItem(
    title: title,
    itemType: itemType,
    topics: topics ?? const [],
    progressPct: progressPct,
    isbn: isbn,
    url: url,
    author: author,
    totalPages: totalPages,
    estimatedHours: estimatedHours,
  );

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
  }) => gateway.updateItem(
    itemId,
    title: title,
    topics: topics,
    progressPct: progressPct,
    primaryCategoryId: primaryCategoryId,
    clearPrimaryCategory: clearPrimaryCategory,
    author: author,
    url: url,
  );

  @override
  Future<void> deleteItem(String itemId) => gateway.deleteItem(itemId);

  @override
  Future<List<KnowledgeChunkView>> listChunks(String itemId) =>
      gateway.listChunks(itemId);

  @override
  Future<KnowledgeChunkView> addChunk(String itemId, String content) =>
      gateway.addChunk(itemId, content);

  @override
  Future<ConversionResultView> convertExperiment({
    required String knowledgeItemId,
    required ConvertTarget target,
    required String title,
    String? notes,
  }) => gateway.convertExperiment(
    knowledgeItemId: knowledgeItemId,
    target: target,
    title: title,
    notes: notes,
  );

  @override
  Future<KnowledgeSubscriptionView> registerSubscription({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  }) => gateway.registerSubscription(
    providerName: providerName,
    billingCycle: billingCycle,
    cost: cost,
    currency: currency,
    nextRenewalDate: nextRenewalDate,
  );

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
  }) => gateway.updateSubscription(
    subscriptionId,
    providerName: providerName,
    cost: cost,
    currency: currency,
    billingCycle: billingCycle,
    nextRenewalDate: nextRenewalDate,
    clearNextRenewalDate: clearNextRenewalDate,
    active: active,
  );

  @override
  Future<SubscriptionSyncResult> syncSubscriptions() =>
      gateway.syncSubscriptions();

  @override
  Future<List<CatalogCourseView>> subscriptionCatalog(String subscriptionId) =>
      gateway.subscriptionCatalog(subscriptionId);
}

/// Application-wide Knowledge repository.
@Riverpod(keepAlive: true)
Future<KnowledgeRepository> knowledgeRepository(Ref ref) async {
  final cache = await ref.watch(knowledgeCacheStoreProvider.future);
  return CachedKnowledgeRepository(
    gateway: ref.watch(knowledgeGatewayProvider),
    cache: cache,
  );
}
