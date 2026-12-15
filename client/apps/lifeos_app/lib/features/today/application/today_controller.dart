/// Today Home's aggregate state (TASK-103B, plan §3 D3/D5/D14).
///
/// The four cards are driven from the encrypted cache; ritual controllers
/// invalidate this provider after a confirmed write. Sealed states + exhaustive
/// switch keep every one of the five mandatory faces explicit (Doc 01 §8-3).
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/today/application/pending_triage_controller.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'today_controller.g.dart';

/// One of Today Home's five mandated faces.
sealed class TodayHomeState {
  const TodayHomeState();
}

/// Calm obsidian shimmer skeletons matching the real card geometry.
final class TodayHomeLoading extends TodayHomeState {
  /// Creates the loading face.
  const TodayHomeLoading();
}

/// No Highlight planned yet — the hero offers "Plan today".
final class TodayHomeEmpty extends TodayHomeState {
  /// Creates the empty face.
  const TodayHomeEmpty({
    this.triage = const [],
    this.nextUp = const [],
    this.pills = const [],
  });

  /// Pending triage rows (usually empty in Phase 1).
  final List<TriageItem> triage;

  /// The next scheduled blocks (usually empty in Phase 1).
  final List<NextUpItem> nextUp;

  /// Active micro-habit pill labels.
  final List<String> pills;
}

/// The designed state: today's Highlight plus cards 1 and 3–4.
final class TodayHomePopulated extends TodayHomeState {
  /// Creates the populated face.
  const TodayHomePopulated({
    required this.highlight,
    this.triage = const [],
    this.nextUp = const [],
    this.pills = const [],
  });

  /// Today's locked Highlight.
  final HighlightDto highlight;

  /// Pending triage rows.
  final List<TriageItem> triage;

  /// The next scheduled blocks.
  final List<NextUpItem> nextUp;

  /// Active micro-habit pill labels.
  final List<String> pills;
}

/// Cached data is serving while a ritual write waits for the network.
final class TodayHomeOffline extends TodayHomeState {
  /// Creates the offline face.
  const TodayHomeOffline({
    this.highlight,
    this.triage = const [],
    this.nextUp = const [],
    this.pills = const [],
  });

  /// Today's cached Highlight, when one exists.
  final HighlightDto? highlight;

  /// Pending triage rows.
  final List<TriageItem> triage;

  /// The next scheduled blocks.
  final List<NextUpItem> nextUp;

  /// Active micro-habit pill labels.
  final List<String> pills;
}

/// The cache could not be read — calm copy plus a retry.
final class TodayHomeError extends TodayHomeState {
  /// Creates the error face.
  const TodayHomeError();
}

/// Builds Today Home's face from the cache.
@Riverpod(keepAlive: true)
class TodayHome extends _$TodayHome {
  /// Upper bound on the cache read before Today falls back to the calm error
  /// face instead of shimmering forever (TASK-012 AC3, Doc 01 §8-3).
  static const loadGuard = Duration(seconds: 5);

  @override
  Future<TodayHomeState> build() {
    final result = Completer<TodayHomeState>();
    final timer = Timer(loadGuard, () {
      if (!result.isCompleted) result.complete(const TodayHomeError());
    });
    ref.onDispose(timer.cancel);
    unawaited(
      _load().then(
        (state) {
          timer.cancel();
          if (!result.isCompleted) result.complete(state);
        },
        onError: (Object _) {
          timer.cancel();
          if (!result.isCompleted) result.complete(const TodayHomeError());
        },
      ),
    );
    return result.future;
  }

  Future<TodayHomeState> _load() async {
    final store = await ref.watch(todayCacheStoreProvider.future);
    final triage = await ref.watch(pendingTriageProvider.future);
    final now = DateTime.now();
    final highlight = await store.readHighlight(now);
    final nextUp = await store.readNextUp();
    final pills = await store.readPills();
    final pending = await store.readPendingSync(now);
    if (highlight == null) {
      if (pending) {
        return TodayHomeOffline(
          triage: triage,
          nextUp: nextUp,
          pills: pills,
        );
      }
      return TodayHomeEmpty(
        triage: triage,
        nextUp: nextUp,
        pills: pills,
      );
    }
    if (pending) {
      return TodayHomeOffline(
        highlight: highlight,
        triage: triage,
        nextUp: nextUp,
        pills: pills,
      );
    }
    return TodayHomePopulated(
      highlight: highlight,
      triage: triage,
      nextUp: nextUp,
      pills: pills,
    );
  }

  /// Re-reads the cache after a ritual write or a retry tap.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}
