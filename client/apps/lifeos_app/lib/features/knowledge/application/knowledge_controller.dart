/// Knowledge Library state (TASK-402B plan §7/D6).
///
/// Sealed states keep the mandatory faces explicit (Doc 01 §8-9): loading
/// shimmer, error, populated, offline/cached — and the per-tab Empty face is
/// rendered from the populated/offline state when a tab's list is empty.
library;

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
  @override
  Future<KnowledgeLibraryState> build() => _load();

  Future<KnowledgeLibraryState> _load() async {
    final repository = await ref.watch(knowledgeRepositoryProvider.future);
    try {
      final snapshot = await repository.loadSnapshot();
      if (snapshot.offline) {
        return KnowledgeLibraryOffline(
          items: snapshot.items,
          subscriptions: snapshot.subscriptions,
          experiments: snapshot.experiments,
        );
      }
      return KnowledgeLibraryPopulated(
        items: snapshot.items,
        subscriptions: snapshot.subscriptions,
        experiments: snapshot.experiments,
      );
    } on KnowledgeFailure {
      return const KnowledgeLibraryError();
    }
  }

  /// Re-loads the snapshot from the repository.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Creates one owned resource and refreshes; false on failure.
  Future<bool> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
  }) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      await repository.createItem(
        title: title,
        itemType: itemType,
        topics: topics,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Converts one owned resource and refreshes; false on failure.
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
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Registers one manual subscription and refreshes; false on failure.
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
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Queues an included course from the subscription's indexed catalog onto
  /// the Owned shelf (Doc 03 §5.2-9 lists subscription-unlocked courses in
  /// the Goal-Aligned Learning Queue).
  ///
  /// The merged catalog endpoint orders by creation and exposes no Goal
  /// Relevance Score, so the first indexed course is added and the copy says
  /// "included course" rather than claiming a goal-ranked "top" pick
  /// (TASK-402B local review finding 6). False when the catalog is empty or
  /// the call fails.
  Future<bool> queueIncludedCourse(
    KnowledgeSubscriptionView subscription,
  ) async {
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      final catalog = await repository.subscriptionCatalog(subscription.id);
      if (catalog.isEmpty) return false;
      final course = catalog.first;
      await repository.createItem(
        title: course.courseTitle,
        itemType: KnowledgeItemType.course,
        topics: course.topics,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }
}

/// One of the Value Search faces.
sealed class AcquireSearchState {
  const AcquireSearchState();
}

/// Before the first query — calm guidance under the search field.
final class AcquireSearchIdle extends AcquireSearchState {
  /// Creates the idle face.
  const AcquireSearchIdle();
}

/// The live waterfall is running.
final class AcquireSearchLoading extends AcquireSearchState {
  /// Creates the searching face.
  const AcquireSearchLoading();
}

/// The 4-Tier ROI card is ready.
final class AcquireSearchReady extends AcquireSearchState {
  /// Creates the ready face.
  const AcquireSearchReady(this.roi);

  /// 4-Tier Acquisition ROI payload.
  final AcquisitionRoiView roi;
}

/// The search failed with a calm, retryable error.
final class AcquireSearchError extends AcquireSearchState {
  /// Creates the error face.
  const AcquireSearchError();
}

/// Runs the live 4-Tier acquisition waterfall for the Value Search tab.
///
/// Kept alive for the session so the ROI card survives sub-tab switches, and
/// a request generation token ignores out-of-order completions (TASK-402B
/// local review findings 2 and 5).
@Riverpod(keepAlive: true)
class AcquireSearchController extends _$AcquireSearchController {
  String _lastQuery = '';
  int _requestId = 0;

  @override
  AcquireSearchState build() => const AcquireSearchIdle();

  /// Searches [queryTopic]; blank input is ignored.
  Future<void> search(String queryTopic) async {
    final topic = queryTopic.trim();
    if (topic.isEmpty) return;
    final requestId = ++_requestId;
    _lastQuery = topic;
    state = const AcquireSearchLoading();
    try {
      final repository = await ref.read(knowledgeRepositoryProvider.future);
      final roi = await repository.acquireResearch(topic);
      if (!ref.mounted || requestId != _requestId) return;
      state = AcquireSearchReady(roi);
    } on Object {
      // Transport, contract drift and any unexpected failure all land on the
      // calm retryable error face — never an unhandled async exception.
      if (!ref.mounted || requestId != _requestId) return;
      state = const AcquireSearchError();
    }
  }

  /// Re-runs the last query after an error face.
  Future<void> retry() => search(_lastQuery);
}
