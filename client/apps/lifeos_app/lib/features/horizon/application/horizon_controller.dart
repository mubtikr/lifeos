/// Horizon tab controller (TASK-205B; Doc 02 §2.4, Doc 01 §8-3).
///
/// Composes the read-through calendar window (`/calendar/busy`), the ClickUp
/// Work/Private queues, today's Highlight and the Google/Apple connection
/// flags into one timeline snapshot. Sealed states + exhaustive switch keep
/// every one of the five mandatory faces explicit; failures never escape into
/// the widget tree (Doc 06 §3.2).
library;

import 'dart:async';

import 'package:lifeos_app/features/horizon/data/calendar_write_host.dart';
import 'package:lifeos_app/features/horizon/data/horizon_cache_store.dart';
import 'package:lifeos_app/features/horizon/data/horizon_gateway.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'horizon_controller.g.dart';

/// One of the Horizon tab's five mandated faces.
sealed class HorizonState {
  /// Creates a state.
  const HorizonState();
}

/// Calm obsidian shimmer skeletons matching the timeline geometry.
final class HorizonLoading extends HorizonState {
  /// Creates the loading face.
  const HorizonLoading();
}

/// No calendar connected / no data yet — purposeful guidance + connect CTA.
final class HorizonEmpty extends HorizonState {
  /// Creates the empty face.
  const HorizonEmpty();
}

/// The designed state: timeline, prayer anchors, Highlight and queues.
final class HorizonPopulated extends HorizonState {
  /// Creates the populated face.
  const HorizonPopulated(this.timeline);

  /// The composed timeline snapshot.
  final HorizonTimeline timeline;
}

/// The last cached timeline is serving while the network is unavailable.
final class HorizonOffline extends HorizonState {
  /// Creates the offline face.
  const HorizonOffline(this.timeline);

  /// The cached timeline snapshot.
  final HorizonTimeline timeline;
}

/// The window could not be loaded and nothing is cached — calm retry.
final class HorizonError extends HorizonState {
  /// Creates the error face.
  const HorizonError();
}

/// Builds the Horizon timeline from the backend and the offline cache.
@Riverpod(keepAlive: true)
class HorizonController extends _$HorizonController {
  /// Upper bound on the network/cache load before Horizon falls back to the
  /// calm retryable error face instead of shimmering forever (TASK-012 AC3).
  static const loadGuard = Duration(seconds: 5);

  bool _appleCalendarAllowed = false;

  @override
  Future<HorizonState> build() {
    final gateway = ref.watch(horizonGatewayProvider);
    final cacheFuture = ref.watch(horizonCacheStoreProvider.future);
    final todayFuture = ref.watch(todayCacheStoreProvider.future);
    final result = Completer<HorizonState>();
    final timer = Timer(loadGuard, () {
      if (!result.isCompleted) result.complete(const HorizonError());
    });
    ref.onDispose(timer.cancel);
    unawaited(
      _load(gateway, cacheFuture, todayFuture).then(
        (state) {
          timer.cancel();
          if (!result.isCompleted) result.complete(state);
        },
        onError: (Object _) {
          timer.cancel();
          if (!result.isCompleted) result.complete(const HorizonError());
        },
      ),
    );
    return result.future;
  }

  Future<HorizonState> _load(
    HorizonGateway gateway,
    Future<HorizonCacheStore> cacheFuture,
    Future<TodayCacheStore> todayFuture,
  ) async {
    final cache = await cacheFuture;
    final todayStore = await todayFuture;
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    try {
      // A user without Google connected gets 409 `calendar_not_connected`;
      // that is the calm Empty state (connect CTA), not a failure — the
      // timeline still composes the Highlight, prayer anchors and ClickUp
      // queues around an empty calendar window.
      HorizonWindowResult window;
      try {
        window = await gateway.fetchWindow(start: dayStart, end: dayEnd);
      } on HorizonServerFailure catch (failure) {
        if (failure.statusCode != 409) rethrow;
        window = const HorizonWindowResult(events: [], busy: []);
      }
      final tasks = await gateway.fetchExternalTasks();
      final googleConnected = await gateway.googleConnected();
      final highlight = await todayStore.readHighlight(now);
      final timeline = HorizonTimeline(
        events: window.events,
        busy: window.busy,
        tasks: tasks,
        highlightTitle: highlight?.title,
        googleConnected: googleConnected,
        appleCalendarAllowed: _appleCalendarAllowed,
      );
      await cache.write(timeline);
      return _faceFor(timeline);
    } on HorizonGatewayFailure {
      final cached = await cache.read();
      if (cached != null) {
        return HorizonOffline(cached);
      }
      return const HorizonError();
    }
  }

  HorizonState _faceFor(HorizonTimeline timeline) {
    if (!timeline.hasAnyData) return const HorizonEmpty();
    return HorizonPopulated(timeline);
  }

  /// Re-reads the window after a connect action or a retry tap.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  /// Requests Apple EventKit calendar access; refreshes the window on a grant.
  Future<bool> allowAppleCalendar() async {
    final granted = await ref
        .read(calendarWriteHostProvider)
        .requestCalendarAccess();
    _appleCalendarAllowed = granted;
    if (granted) await refresh();
    return granted;
  }

  /// Fetches the Google Calendar consent URL, or null when unavailable.
  Future<String?> googleAuthorizeUrl() async {
    try {
      return await ref.read(horizonGatewayProvider).googleAuthorizeUrl();
    } on HorizonGatewayFailure {
      return null;
    }
  }
}
