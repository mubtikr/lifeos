/// Future Self tab state (TASK-404; Doc 01 §8-9).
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
  });

  /// North Star + Goal Tree payload.
  final FutureSelfSnapshot snapshot;

  /// Cached coach chat thread.
  final List<CoachMessageView> thread;

  /// True when the cached payload is being served while offline.
  final bool offline;
}

/// The designed, online state.
final class FutureSelfPopulated extends FutureSelfData {
  /// Creates the populated face.
  const FutureSelfPopulated({
    required super.snapshot,
    required super.thread,
    super.offline = false,
  });
}

/// Cached data is serving while the network is unavailable.
final class FutureSelfOffline extends FutureSelfData {
  /// Creates the offline face.
  const FutureSelfOffline({
    required super.snapshot,
    required super.thread,
  }) : super(offline: true);
}

/// Nothing could be loaded and nothing was cached.
final class FutureSelfError extends FutureSelfState {
  /// Creates the error face.
  const FutureSelfError();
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
      final snapshot = await ref
          .read(futureSelfGatewayProvider)
          .fetchSnapshot();
      final thread = cached?.thread ?? const <CoachMessageView>[];
      await _writeCache(cache, snapshot, thread);
      if (snapshot.isEmpty) return const FutureSelfEmpty();
      return FutureSelfPopulated(snapshot: snapshot, thread: thread);
    } on FutureSelfFailure catch (failure) {
      if (failure.kind != FutureSelfFailureKind.offline) {
        return const FutureSelfError();
      }
      if (cached == null) return const FutureSelfError();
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
}
