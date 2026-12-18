/// Future Self tab state (TASK-404; Doc 01 §8-9; T-P2-02 / T-W5-02).
///
/// Sealed states keep the mandatory faces explicit: loading obsidian shimmer,
/// empty, populated, offline/cached and calm error.
library;

import 'dart:convert';

import 'package:lifeos_app/features/future_self/data/future_self_cache_store.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'future_self_controller.g.dart';

/// One of the Future Self tab's five faces.
sealed class FutureSelfState {
  const FutureSelfState();
}

/// Calm obsidian shimmer skeletons matching the real geometry.
final class FutureSelfLoading extends FutureSelfState {
  /// Creates the loading face.
  const FutureSelfLoading();
}

/// Nothing has been written yet and nothing is cached.
final class FutureSelfEmpty extends FutureSelfState {
  /// Creates the empty face.
  const FutureSelfEmpty({this.offline = false});

  /// True when the empty state was served from cache while offline.
  final bool offline;
}

/// Shared data fields for the populated and offline faces.
sealed class FutureSelfData extends FutureSelfState {
  const FutureSelfData({
    required this.snapshot,
    required this.thread,
    required this.offline,
    this.threadId,
    this.nextCursor,
  });

  /// North Star + Goal Tree payload.
  final FutureSelfSnapshot snapshot;

  /// Cached or loaded coach chat thread.
  final List<CoachMessageView> thread;

  /// True when the cached payload is being served while offline.
  final bool offline;

  /// Server thread id of [thread], when known.
  final String? threadId;

  /// Pagination cursor for older messages, when more exist.
  final String? nextCursor;
}

/// The designed, online state.
final class FutureSelfPopulated extends FutureSelfData {
  /// Creates the populated face.
  const FutureSelfPopulated({
    required super.snapshot,
    required super.thread,
    super.offline = false,
    super.threadId,
    super.nextCursor,
  });
}

/// Cached data is serving while the network is unavailable.
final class FutureSelfOffline extends FutureSelfData {
  /// Creates the offline face.
  const FutureSelfOffline({
    required super.snapshot,
    required super.thread,
    super.threadId,
    super.nextCursor,
  }) : super(offline: true);
}

/// Nothing could be loaded and nothing was cached.
final class FutureSelfError extends FutureSelfState {
  /// Creates the error face.
  const FutureSelfError({
    this.kind = FutureSelfFailureKind.server,
    this.retryAfterSeconds,
    this.resetsAt,
  });

  /// Classified failure used to pick distinct calm copy.
  final FutureSelfFailureKind kind;

  /// Seconds until a quota-limited request may be retried.
  final int? retryAfterSeconds;

  /// Instant when quota resets, when supplied by the server.
  final DateTime? resetsAt;
}

class _CachedFutureSelf {
  const _CachedFutureSelf(this.snapshot, this.thread);

  final FutureSelfSnapshot snapshot;
  final List<CoachMessageView> thread;
}

/// Loads the Future Self snapshot online-first with encrypted cache fallback.
@Riverpod(keepAlive: true)
class FutureSelfController extends _$FutureSelfController {
  static const _snapshotKey = 'snapshot';
  static const _threadKey = 'thread';

  @override
  Future<FutureSelfState> build() => _load();

  Future<FutureSelfState> _load() async {
    final cache = await ref.watch(futureSelfCacheStoreProvider.future);
    final cached = await _readCache(cache);
    try {
      final gateway = ref.read(futureSelfGatewayProvider);
      final snapshot = await gateway.fetchSnapshot();
      var thread = cached?.thread ?? const <CoachMessageView>[];
      String? threadId;
      String? nextCursor;
      try {
        final latest = await gateway.fetchLatestThread();
        if (latest != null) {
          threadId = latest.threadId;
          nextCursor = latest.nextCursor;
          if (latest.messages.isNotEmpty) {
            thread = List.unmodifiable(latest.messages);
          }
        }
      } on FutureSelfFailure {
        // History endpoints roll out with T-P2-01; a missing/failed thread
        // fetch must never block the North Star + Goal Tree face.
      }
      await _writeCache(cache, snapshot, thread);
      if (snapshot.isEmpty) return const FutureSelfEmpty();
      return FutureSelfPopulated(
        snapshot: snapshot,
        thread: thread,
        threadId: threadId,
        nextCursor: nextCursor,
      );
    } on FutureSelfFailure catch (failure) {
      if (failure.kind != FutureSelfFailureKind.offline) {
        return FutureSelfError(
          kind: failure.kind,
          retryAfterSeconds: failure.retryAfterSeconds,
          resetsAt: failure.resetsAt,
        );
      }
      if (cached == null) {
        return const FutureSelfError(kind: FutureSelfFailureKind.offline);
      }
      if (cached.snapshot.isEmpty) return const FutureSelfEmpty(offline: true);
      return FutureSelfOffline(
        snapshot: cached.snapshot,
        thread: cached.thread,
      );
    }
  }

  Future<_CachedFutureSelf?> _readCache(FutureSelfCache cache) async {
    final rawSnapshot = await cache.read(_snapshotKey);
    if (rawSnapshot == null) return null;
    try {
      final decoded = jsonDecode(rawSnapshot);
      if (decoded is! Map) return null;
      final snapshot = FutureSelfSnapshot.fromJson(
        decoded.cast<String, Object?>(),
      );
      final rawThread = await cache.read(_threadKey);
      final thread = <CoachMessageView>[];
      if (rawThread != null) {
        final decodedThread = jsonDecode(rawThread);
        if (decodedThread is List) {
          for (final item in decodedThread) {
            if (item is Map) {
              thread.add(
                CoachMessageView.fromJson(item.cast<String, Object?>()),
              );
            }
          }
        }
      }
      return _CachedFutureSelf(snapshot, List.unmodifiable(thread));
    } on Object {
      return null;
    }
  }

  Future<void> _writeCache(
    FutureSelfCache cache,
    FutureSelfSnapshot snapshot,
    List<CoachMessageView> thread,
  ) async {
    try {
      await cache.write(_snapshotKey, jsonEncode(snapshot.toJson()));
      await cache.write(
        _threadKey,
        jsonEncode([for (final message in thread) message.toJson()]),
      );
    } on Object {
      // Cache writes are best-effort: a cache failure must never turn a
      // successful online load into an error face.
    }
  }

  /// Re-runs the load (Retry / Refresh actions).
  void refresh() => ref.invalidateSelf();

  /// Saves North Star edits through `PUT /identity/profile`.
  ///
  /// Returns null on success (and refreshes the snapshot) or the classified
  /// failure so the editor can show calm inline copy without losing input.
  Future<FutureSelfFailure?> saveProfile(ProfileUpdate update) async {
    try {
      await ref.read(futureSelfGatewayProvider).saveProfile(update);
      ref.invalidateSelf();
      return null;
    } on FutureSelfFailure catch (failure) {
      return failure;
    }
  }

  /// Replaces the season goal tree through `PUT /identity/goals`.
  Future<FutureSelfFailure?> saveGoals(GoalsUpdate update) async {
    try {
      await ref.read(futureSelfGatewayProvider).saveGoals(update);
      ref.invalidateSelf();
      return null;
    } on FutureSelfFailure catch (failure) {
      return failure;
    }
  }
}
