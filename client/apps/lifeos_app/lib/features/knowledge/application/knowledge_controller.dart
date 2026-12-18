/// Knowledge Library state (TASK-402B plan §7/D6; T-P3-02).
///
/// Sealed states keep the mandatory faces explicit (Doc 01 §8-9): loading
/// shimmer, error, populated, offline/cached — and the per-tab Empty face is
/// rendered from the populated/offline state when a tab's list is empty.
library;

import 'dart:async';

import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_repository.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'knowledge_controller.g.dart';

/// Deterministic clock for the 5-Day Renewal Audit Card; golden tests pin it.
@riverpod
DateTime knowledgeNow(Ref ref) => DateTime.now();

/// One of the Knowledge Library's library-level faces.
sealed class KnowledgeLibraryState {
  const KnowledgeLibraryState();
}

/// Calm obsidian shimmer skeletons matching the real card geometry.
final class KnowledgeLibraryLoading extends KnowledgeLibraryState {
  /// Creates the loading face.
  const KnowledgeLibraryLoading();
}

/// Nothing could be loaded and nothing was cached.
final class KnowledgeLibraryError extends KnowledgeLibraryState {
  /// Creates the error face.
  const KnowledgeLibraryError();
}

/// Shared data fields for the populated and offline faces.
sealed class KnowledgeLibraryData extends KnowledgeLibraryState {
  /// Creates the data face.
  const KnowledgeLibraryData({
    required this.items,
    required this.subscriptions,
    required this.experiments,
  });

  /// Owned resources ordered by Goal Relevance Score.
  final List<KnowledgeItemView> items;

  /// Active subscriptions with included-course counts and 30-day usage.
  final List<KnowledgeSubscriptionView> subscriptions;

  /// Extracted experiments linked to owned resources.
  final List<KnowledgeExperimentView> experiments;

  /// Returns the experiment created for [itemId], when one exists.
  KnowledgeExperimentView? experimentFor(String itemId) {
    for (final experiment in experiments) {
      if (experiment.knowledgeItemId == itemId) return experiment;
    }
    return null;
  }

  /// Returns every experiment created for [itemId].
  List<KnowledgeExperimentView> experimentsFor(String itemId) => [
    for (final experiment in experiments)
      if (experiment.knowledgeItemId == itemId) experiment,
  ];
}

/// The designed, online state.
final class KnowledgeLibraryPopulated extends KnowledgeLibraryData {
  /// Creates the populated face.
  const KnowledgeLibraryPopulated({
    required super.items,
    required super.subscriptions,
    required super.experiments,
  });
}

/// Cached data is serving while the network is unavailable.
final class KnowledgeLibraryOffline extends KnowledgeLibraryData {
  /// Creates the offline face.
  const KnowledgeLibraryOffline({
    required super.items,
    required super.subscriptions,
    required super.experiments,
  });
}

/// Loads and mutates the Knowledge Library.
@Riverpod(keepAlive: true)
class KnowledgeLibraryController extends _$KnowledgeLibraryController {
  KnowledgeItemView? _deletedItem;
  bool _deletedWhileOffline = false;

  @override
  Future<KnowledgeLibraryState> build() => _load();

  Future<KnowledgeLibraryState> _load() async {
    final repository = await ref.watch(knowledgeRepositoryProvider.future);
    try {
      final snapshot = await repository.loadSnapshot();
      return _stateFromSnapshot(snapshot);
    } on KnowledgeFailure {
      return const KnowledgeLibraryError();
    }
  }

  KnowledgeLibraryState _stateFromSnapshot(KnowledgeSnapshot snapshot) =>
      snapshot.offline
      ? KnowledgeLibraryOffline(
          items: snapshot.items,
          subscriptions: snapshot.subscriptions,
          experiments: snapshot.experiments,
        )
      : KnowledgeLibraryPopulated(
          items: snapshot.items,
          subscriptions: snapshot.subscriptions,
          experiments: snapshot.experiments,
        );

  KnowledgeLibraryData? get _data {
    final current = state.value;
    return current is KnowledgeLibraryData ? current : null;
  }

  bool get _isOffline => state.value is KnowledgeLibraryOffline;

  KnowledgeLibraryData _copyData(
    KnowledgeLibraryData data, {
    List<KnowledgeItemView>? items,
    List<KnowledgeSubscriptionView>? subscriptions,
    List<KnowledgeExperimentView>? experiments,
  }) {
    final nextItems = items ?? data.items;
    final nextSubscriptions = subscriptions ?? data.subscriptions;
    final nextExperiments = experiments ?? data.experiments;
    if (data is KnowledgeLibraryOffline) {
      return KnowledgeLibraryOffline(
        items: nextItems,
        subscriptions: nextSubscriptions,
        experiments: nextExperiments,
      );
    }
    return KnowledgeLibraryPopulated(
      items: nextItems,
      subscriptions: nextSubscriptions,
      experiments: nextExperiments,
    );
  }

  void _emit(KnowledgeLibraryData data) {
    state = AsyncData(data);
  }

  /// Re-loads the snapshot without flashing the loading face.
  Future<void> _reload() async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      final snapshot = await repository.loadSnapshot();
      if (!ref.mounted) return;
      state = AsyncData(_stateFromSnapshot(snapshot));
    } on Object {
      // Keep the current state on a failed silent reload; mutations report
      // their own failure to the caller.
    }
  }

  /// Re-loads the snapshot from the repository (retry / pull-to-refresh).
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Creates one owned resource and reloads; false on failure.
  Future<bool> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
    String? isbn,
    String? url,
    String? author,
    int? totalPages,
    String? estimatedHours,
  }) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.createItem(
        title: title,
        itemType: itemType,
        topics: topics,
        isbn: isbn,
        url: url,
        author: author,
        totalPages: totalPages,
        estimatedHours: estimatedHours,
      );
      await _reload();
      return true;
    } on Object {
      return false;
    }
  }

  /// Updates one owned resource with an optimistic local change (K7).
  Future<bool> updateItem(
    String itemId, {
    String? title,
    List<String>? topics,
    String? progressPct,
    String? primaryCategoryId,
    bool clearPrimaryCategory = false,
    String? author,
    String? url,
  }) async {
    final previous = _data;
    if (previous != null) {
      final updated = [
        for (final item in previous.items)
          if (item.id == itemId)
            item.copyWith(
              title: title,
              topics: topics,
              progressPct: progressPct,
              primaryCategoryId: primaryCategoryId,
              clearPrimaryCategory: clearPrimaryCategory,
              author: author,
              url: url,
            )
          else
            item,
      ];
      _emit(_copyData(previous, items: List.unmodifiable(updated)));
    }
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.updateItem(
        itemId,
        title: title,
        topics: topics,
        progressPct: progressPct,
        primaryCategoryId: primaryCategoryId,
        clearPrimaryCategory: clearPrimaryCategory,
        author: author,
        url: url,
      );
      await _reload();
      return true;
    } on Object {
      if (previous != null && ref.mounted) _emit(previous);
      return false;
    }
  }

  /// Updates reading progress for [itemId] to [pct] (0–100, K7).
  Future<bool> updateProgress(String itemId, int pct) {
    final clamped = pct < 0 ? 0 : (pct > 100 ? 100 : pct);
    return updateItem(itemId, progressPct: '$clamped');
  }

  /// Deletes one owned resource with an optimistic local removal (K7).
  Future<bool> deleteItem(String itemId) async {
    final previous = _data;
    if (previous == null) return false;
    final index = previous.items.indexWhere((item) => item.id == itemId);
    if (index < 0) return false;
    final removed = previous.items[index];
    final remaining = [...previous.items]..removeAt(index);
    _emit(_copyData(previous, items: List.unmodifiable(remaining)));
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.deleteItem(itemId);
      _deletedItem = removed;
      _deletedWhileOffline = _isOffline;
      await _reload();
      return true;
    } on Object {
      if (ref.mounted) _emit(previous);
      return false;
    }
  }

  /// Restores the most recently deleted resource by re-adding it (undo).
  Future<bool> undoDelete() async {
    final removed = _deletedItem;
    if (removed == null) return false;
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.createItem(
        title: removed.title,
        itemType: removed.itemType,
        topics: removed.topics,
        progressPct: removed.progressPct,
        isbn: removed.isbn,
        url: removed.url,
        author: removed.author,
        totalPages: removed.totalPages,
        estimatedHours: removed.estimatedHours,
      );
      _deletedItem = null;
      await _reload();
      return true;
    } on Object {
      return false;
    }
  }

  /// True after a delete that can still be undone.
  bool get canUndoDelete => _deletedItem != null;

  /// Clears any pending undo snapshot (e.g. when a new delete happens).
  void clearUndo() {
    _deletedItem = null;
    _deletedWhileOffline = false;
  }

  /// Whether the last delete happened while offline (diagnostic only).
  bool get deletedWhileOffline => _deletedWhileOffline;

  /// Loads indexed notes/chunks for [itemId], or null when the call fails.
  Future<List<KnowledgeChunkView>?> loadChunks(String itemId) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      return await repository.listChunks(itemId);
    } on Object {
      return null;
    }
  }

  /// Adds one note/chunk to [itemId] and reloads; false on failure.
  Future<bool> addChunk(String itemId, String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return false;
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.addChunk(itemId, trimmed);
      await _reload();
      return true;
    } on Object {
      return false;
    }
  }

  /// Converts one owned resource and reloads; false on failure.
  Future<bool> convertExperiment({
    required String knowledgeItemId,
    required ConvertTarget target,
    required String title,
    String? notes,
  }) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.convertExperiment(
        knowledgeItemId: knowledgeItemId,
        target: target,
        title: title,
        notes: notes,
      );
      await _reload();
      return true;
    } on Object {
      return false;
    }
  }

  /// Registers one manual subscription and reloads; false on failure.
  Future<bool> registerSubscription({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  }) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.registerSubscription(
        providerName: providerName,
        billingCycle: billingCycle,
        cost: cost,
        currency: currency,
        nextRenewalDate: nextRenewalDate,
      );
      await _reload();
      return true;
    } on Object {
      return false;
    }
  }

  /// Edits or cancels one subscription with an optimistic local change (K9).
  Future<bool> updateSubscription(
    String subscriptionId, {
    String? providerName,
    String? cost,
    String? currency,
    BillingCycle? billingCycle,
    String? nextRenewalDate,
    bool clearNextRenewalDate = false,
    bool? active,
  }) async {
    final previous = _data;
    if (previous != null) {
      final updated = [
        for (final subscription in previous.subscriptions)
          if (subscription.id == subscriptionId)
            subscription.copyWith(
              providerName: providerName,
              cost: cost,
              currency: currency,
              billingCycle: billingCycle,
              nextRenewalDate: nextRenewalDate,
              clearNextRenewalDate: clearNextRenewalDate,
              active: active,
            )
          else
            subscription,
      ];
      _emit(_copyData(previous, subscriptions: List.unmodifiable(updated)));
    }
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.updateSubscription(
        subscriptionId,
        providerName: providerName,
        cost: cost,
        currency: currency,
        billingCycle: billingCycle,
        nextRenewalDate: nextRenewalDate,
        clearNextRenewalDate: clearNextRenewalDate,
        active: active,
      );
      await _reload();
      return true;
    } on Object {
      if (previous != null && ref.mounted) _emit(previous);
      return false;
    }
  }

  /// Marks a subscription as cancelled after the user cancels with the
  /// provider (K9) — the app never cancels on the user's behalf.
  Future<bool> cancelSubscription(String subscriptionId) =>
      updateSubscription(subscriptionId, active: false);

  /// Pulls subscriptions detected in Finance into Knowledge (K1).
  ///
  /// Returns the sync counts, or null when the call fails.
  Future<SubscriptionSyncResult?> syncSubscriptions() async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      final result = await repository.syncSubscriptions();
      await _reload();
      return result;
    } on Object {
      return null;
    }
  }

  /// Loads the indexed included-course catalog for [subscriptionId], or null
  /// when the call fails.
  Future<List<CatalogCourseView>?> loadCatalog(String subscriptionId) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      return await repository.subscriptionCatalog(subscriptionId);
    } on Object {
      return null;
    }
  }

  /// Queues an included course from the subscription's indexed catalog onto
  /// the Owned shelf (Doc 03 §5.2-9).
  ///
  /// When the backend exposes Goal Relevance on catalog rows (K11), the
  /// highest-scored course is picked; otherwise the first course is added and
  /// the copy says "included course" rather than claiming a goal-ranked "top"
  /// pick. Pass [course] to add one specific chosen course.
  Future<bool> queueIncludedCourse(
    KnowledgeSubscriptionView subscription, {
    CatalogCourseView? course,
  }) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      final catalog = course != null
          ? [course]
          : await repository.subscriptionCatalog(subscription.id);
      if (catalog.isEmpty) return false;
      final ranked = [...catalog]..sort(_rankCatalogCourses);
      final pick = ranked.first;
      await repository.createItem(
        title: pick.courseTitle,
        itemType: KnowledgeItemType.course,
        topics: pick.topics,
        url: pick.url,
      );
      await _reload();
      return true;
    } on Object {
      return false;
    }
  }

  int _rankCatalogCourses(CatalogCourseView a, CatalogCourseView b) {
    final scoreA = _scoreValue(a.goalRelevanceScore);
    final scoreB = _scoreValue(b.goalRelevanceScore);
    if (scoreA == null && scoreB != null) return 1;
    if (scoreA != null && scoreB == null) return -1;
    if (scoreA != null && scoreB != null) {
      final byScore = scoreB.compareTo(scoreA);
      if (byScore != 0) return byScore;
    }
    final byTitle = a.courseTitle.compareTo(b.courseTitle);
    if (byTitle != 0) return byTitle;
    return a.id.compareTo(b.id);
  }

  double? _scoreValue(String? raw) {
    if (raw == null) return null;
    return double.tryParse(raw.replaceAll(',', ''));
  }
}

/// One of the "Before you buy" (acquisition waterfall) faces.
sealed class AcquireSearchState {
  const AcquireSearchState();
}

/// Before the first query — calm guidance under the search field.
final class AcquireSearchIdle extends AcquireSearchState {
  /// Creates the idle face, optionally restoring the [lastQuery] draft.
  const AcquireSearchIdle({this.lastQuery = ''});

  /// Last saved query draft restored from the encrypted cache.
  final String lastQuery;
}

/// The live waterfall is running (staged progress in the UI).
final class AcquireSearchLoading extends AcquireSearchState {
  /// Creates the searching face for [query].
  const AcquireSearchLoading({this.query = ''});

  /// Query currently in flight.
  final String query;
}

/// The 4-Tier ROI card is ready.
final class AcquireSearchReady extends AcquireSearchState {
  /// Creates the ready face.
  const AcquireSearchReady(this.roi);

  /// 4-Tier Acquisition ROI payload.
  final AcquisitionRoiView roi;
}

/// The waterfall completed with no matching option (HTTP 200 `no_results`).
final class AcquireSearchNoResults extends AcquireSearchState {
  /// Creates the no-results face for [query].
  const AcquireSearchNoResults(this.query);

  /// Query that returned nothing.
  final String query;
}

/// The search failed with a calm, kind-specific retryable error.
final class AcquireSearchError extends AcquireSearchState {
  /// Creates the error face classified by [kind].
  const AcquireSearchError({this.kind = KnowledgeFailureKind.server});

  /// Structured failure kind used to pick distinct copy.
  final KnowledgeFailureKind kind;
}

/// Runs the live 4-Tier acquisition waterfall for "Before you buy".
///
/// Kept alive for the session so the ROI card survives sub-tab switches;
/// the last query draft is persisted through the repository cache and
/// restored into the idle face on the next launch. A request generation token
/// ignores out-of-order completions (TASK-402B local review findings 2/5).
@Riverpod(keepAlive: true)
class AcquireSearchController extends _$AcquireSearchController {
  /// Maximum allowed query length (backend validates ≤ 200 chars, K3).
  static const int maxQueryLength = 200;

  String _lastQuery = '';
  int _requestId = 0;

  /// The last query typed or restored this session.
  String get lastQuery => _lastQuery;

  @override
  AcquireSearchState build() {
    Future.microtask(_restoreLastQuery);
    return const AcquireSearchIdle();
  }

  Future<void> _restoreLastQuery() async {
    if (!ref.mounted || _lastQuery.isNotEmpty) return;
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      final stored = (await repository.readLastQuery())?.trim() ?? '';
      if (!ref.mounted || _lastQuery.isNotEmpty || stored.isEmpty) return;
      _lastQuery = stored;
      if (state is AcquireSearchIdle) {
        state = AcquireSearchIdle(lastQuery: stored);
      }
    } on Object {
      // Draft restore is best-effort; a cache failure stays silent.
    }
  }

  /// Searches [queryTopic]; blank input is ignored.
  Future<void> search(String queryTopic) async {
    final topic = queryTopic.trim();
    if (topic.isEmpty) return;
    _lastQuery = topic;
    final requestId = ++_requestId;
    if (topic.length > maxQueryLength) {
      state = const AcquireSearchError(kind: KnowledgeFailureKind.validation);
      return;
    }
    state = AcquireSearchLoading(query: topic);
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      unawaited(_persistLastQuery(repository, topic));
      final roi = await repository.acquireResearch(topic);
      if (!ref.mounted || requestId != _requestId) return;
      if (roi.isNoResults) {
        state = AcquireSearchNoResults(topic);
      } else {
        state = AcquireSearchReady(roi);
      }
    } on KnowledgeFailure catch (failure) {
      if (!ref.mounted || requestId != _requestId) return;
      state = AcquireSearchError(kind: failure.kind);
    } on Object {
      // Transport, contract drift and any unexpected failure all land on the
      // calm retryable error face — never an unhandled async exception.
      if (!ref.mounted || requestId != _requestId) return;
      state = const AcquireSearchError();
    }
  }

  Future<void> _persistLastQuery(
    KnowledgeRepository repository,
    String topic,
  ) async {
    try {
      await repository.writeLastQuery(topic);
    } on Object {
      // Best-effort draft persistence.
    }
  }

  /// Returns to the idle guidance face (e.g. after clearing a no-results or
  /// error face). The saved last-query draft is kept for [retry].
  void resetToIdle() {
    _requestId++;
    state = const AcquireSearchIdle();
  }

  /// Re-runs the last query after an error face.
  Future<void> retry() => search(_lastQuery);
}
