/// Horizon tab controller (TASK-205B; T-W6-01; T-P4-02; Doc 02 §2.4).
///
/// Composes the read-through calendar window (`/calendar/timeline`,
/// `/calendar/busy` or the T-API-05 `/horizon/dashboard` aggregate), the
/// ClickUp Work/Private queues, today's Highlight, screen-time telemetry, the
/// rich Google connector status and the Apple EventKit busy blocks into one
/// timeline snapshot. Sealed states + exhaustive switch keep every one of the
/// five mandatory faces explicit; failures never escape into the widget tree
/// (Doc 06 §3.2).
library;

import 'dart:async';

import 'package:lifeos_app/features/horizon/data/calendar_write_host.dart';
import 'package:lifeos_app/features/horizon/data/external_url_launcher.dart';
import 'package:lifeos_app/features/horizon/data/horizon_cache_store.dart';
import 'package:lifeos_app/features/horizon/data/horizon_gateway.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_oauth_return_link.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'horizon_controller.g.dart';

/// One of the Horizon tab's five mandated faces.
sealed class HorizonState {
  /// Creates a state.
  const HorizonState();

  /// The Google connector status known for this face (drives the header pill
  /// in every state, H-P0-1/H-P0-4).
  HorizonGoogleStatus get googleStatus;
}

/// Calm obsidian shimmer skeletons matching the timeline geometry.
final class HorizonLoading extends HorizonState {
  /// Creates the loading face.
  const HorizonLoading({this.googleStatus = const HorizonGoogleStatus()});

  @override
  final HorizonGoogleStatus googleStatus;
}

/// No calendar connected yet, or connected with a clear day — purposeful
/// guidance plus the local Highlight, prayer anchors and queues.
final class HorizonEmpty extends HorizonState {
  /// Creates the empty face.
  const HorizonEmpty({this.timeline = const HorizonTimeline()});

  /// Snapshot carrying the local context (Highlight, prayer, queues) and
  /// whether a calendar is connected (disconnected vs connected-clear).
  final HorizonTimeline timeline;

  @override
  HorizonGoogleStatus get googleStatus => timeline.googleStatus;
}

/// The designed state: timeline, prayer anchors, Highlight and queues.
final class HorizonPopulated extends HorizonState {
  /// Creates the populated face.
  const HorizonPopulated(this.timeline);

  /// The composed timeline snapshot.
  final HorizonTimeline timeline;

  @override
  HorizonGoogleStatus get googleStatus => timeline.googleStatus;
}

/// The last cached timeline is serving while the network is unavailable.
final class HorizonOffline extends HorizonState {
  /// Creates the offline face.
  const HorizonOffline(this.timeline);

  /// The cached timeline snapshot.
  final HorizonTimeline timeline;

  @override
  HorizonGoogleStatus get googleStatus => timeline.googleStatus;
}

/// The window could not be loaded and nothing is cached — calm retry.
final class HorizonError extends HorizonState {
  /// Creates the error face.
  const HorizonError({this.googleStatus = const HorizonGoogleStatus()});

  @override
  final HorizonGoogleStatus googleStatus;
}

/// Outcome of starting the Google OAuth browser consent flow (T-P4-02).
sealed class HorizonConnectStart {
  /// Creates an outcome.
  const HorizonConnectStart();
}

/// The consent page was handed off to the external browser.
final class HorizonConnectLaunched extends HorizonConnectStart {
  /// Creates the launched outcome.
  const HorizonConnectLaunched();
}

/// The flow could not start; [code] is a structured connector error code
/// (`access_denied`, `invalid_state`, `state_expired`, `config_missing`,
/// `oauth_exchange_failed`, `network`, `launch_failed`, `unknown`).
final class HorizonConnectFailed extends HorizonConnectStart {
  /// Creates the failure outcome.
  const HorizonConnectFailed(this.code);

  /// Structured error code mapped to calm copy by the sheet.
  final String code;
}

/// Builds the Horizon timeline from the backend and the offline cache.
@Riverpod(keepAlive: true)
class HorizonController extends _$HorizonController {
  /// Upper bound on the network/cache load before Horizon falls back to the
  /// calm retryable error face instead of shimmering forever (TASK-012 AC3).
  static const loadGuard = Duration(seconds: 5);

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
    final appleGranted = await cache.readAppleCalendarAllowed();
    try {
      // T-API-05 aggregate first; older backends answer null/404 and fall back
      // to the per-source calls below (tolerant parsing).
      final dashboard = await _tryDashboard(gateway, now);

      // A user without Google connected gets 409 `calendar_not_connected`;
      // that is the calm local-content state, not a failure — the timeline
      // still composes the Highlight, prayer anchors and ClickUp queues.
      var window = dashboard?.window;
      if (window == null) {
        try {
          window = await gateway.fetchWindow(start: dayStart, end: dayEnd);
        } on HorizonServerFailure catch (failure) {
          if (failure.statusCode != 409) rethrow;
          window = const HorizonWindowResult(events: [], busy: []);
        }
      }
      final tasks = dashboard?.tasks ?? await gateway.fetchExternalTasks();
      final googleStatus =
          dashboard?.googleStatus ?? await _fetchStatus(gateway);
      final highlight = await _resolveHighlight(
        gateway,
        todayStore,
        dashboard,
        now,
      );
      final telemetry = await _resolveTelemetry(gateway, dashboard, now);
      final busy = [
        ...window.busy,
        if (appleGranted) ...await _appleBusy(dayStart, dayEnd),
      ];
      final timeline = HorizonTimeline(
        events: window.events,
        busy: busy,
        tasks: tasks,
        highlightTitle: highlight?.title,
        highlightStart: highlight?.start,
        highlightEnd: highlight?.end,
        highlightCategory: highlight?.category,
        googleStatus: googleStatus,
        appleCalendarAllowed: appleGranted,
        telemetry: telemetry,
        cachedAt: DateTime.now(),
      );
      await cache.write(timeline);
      return _faceFor(timeline);
    } on HorizonGatewayFailure {
      final cached = await cache.read();
      if (cached != null) return HorizonOffline(cached);
      return const HorizonError();
    }
  }

  Future<HorizonDashboardResult?> _tryDashboard(
    HorizonGateway gateway,
    DateTime now,
  ) async {
    try {
      return await gateway.fetchDashboard(
        date: now,
        tzOffsetMinutes: now.timeZoneOffset.inMinutes,
      );
    } on HorizonNetworkFailure {
      rethrow;
    } on HorizonGatewayFailure {
      // Endpoint absent or unusable — use the legacy per-source calls.
      return null;
    }
  }

  Future<HorizonGoogleStatus> _fetchStatus(HorizonGateway gateway) async {
    try {
      return await gateway.googleStatus();
    } on HorizonUnknownFailure {
      // Older backends / fakes only expose the connected flag.
      return HorizonGoogleStatus(connected: await gateway.googleConnected());
    } on HorizonServerFailure catch (failure) {
      final status = failure.statusCode;
      if (status == 404 || status == 405 || status == 501) {
        return HorizonGoogleStatus(connected: await gateway.googleConnected());
      }
      rethrow;
    }
  }

  Future<HorizonHighlightSummary?> _resolveHighlight(
    HorizonGateway gateway,
    TodayCacheStore todayStore,
    HorizonDashboardResult? dashboard,
    DateTime now,
  ) async {
    final local = await todayStore.readHighlight(now);
    if (local != null) {
      return HorizonHighlightSummary(
        title: local.title,
        start: parseHorizonInstant(local.scheduledStart),
        end: parseHorizonInstant(local.scheduledEnd),
        category: local.category,
      );
    }
    if (dashboard?.highlightTitle != null) {
      return HorizonHighlightSummary(
        title: dashboard!.highlightTitle!,
        start: dashboard.highlightStart,
        end: dashboard.highlightEnd,
        category: dashboard.highlightCategory,
      );
    }
    try {
      return await gateway.fetchTodayHighlight(date: now);
    } on HorizonGatewayFailure {
      return null;
    }
  }

  Future<HorizonTelemetry?> _resolveTelemetry(
    HorizonGateway gateway,
    HorizonDashboardResult? dashboard,
    DateTime now,
  ) async {
    if (dashboard?.telemetry != null) return dashboard!.telemetry;
    try {
      return await gateway.fetchTelemetry(date: now);
    } on HorizonGatewayFailure {
      return null;
    }
  }

  Future<List<HorizonBusyBlock>> _appleBusy(
    DateTime dayStart,
    DateTime dayEnd,
  ) async {
    try {
      final intervals = await ref
          .read(calendarWriteHostProvider)
          .listBusyIntervals(
            dayStart.toUtc().toIso8601String(),
            dayEnd.toUtc().toIso8601String(),
          );
      final blocks = <HorizonBusyBlock>[];
      for (final interval in intervals) {
        final start = parseHorizonInstant(interval.startIso);
        final end = parseHorizonInstant(interval.endIso);
        if (start == null || end == null || !end.isAfter(start)) continue;
        blocks.add(
          HorizonBusyBlock(
            start: start,
            end: end,
            calendarId: interval.calendarId,
            title: interval.sourceTitle,
          ),
        );
      }
      return blocks;
    } on Object {
      return const [];
    }
  }

  HorizonState _faceFor(HorizonTimeline timeline) {
    if (!timeline.hasAnyData) return HorizonEmpty(timeline: timeline);
    return HorizonPopulated(timeline);
  }

  HorizonTimeline? get _latestTimeline {
    final current = state.value;
    return switch (current) {
      HorizonPopulated(:final timeline) ||
      HorizonOffline(:final timeline) ||
      HorizonEmpty(:final timeline) => timeline,
      _ => null,
    };
  }

  HorizonGoogleStatus get _latestStatus {
    final current = state.value;
    return current is HorizonState
        ? current.googleStatus
        : const HorizonGoogleStatus();
  }

  Future<HorizonState> _resolve() {
    final gateway = ref.read(horizonGatewayProvider);
    final cacheFuture = ref.read(horizonCacheStoreProvider.future);
    final todayFuture = ref.read(todayCacheStoreProvider.future);
    return _load(gateway, cacheFuture, todayFuture);
  }

  /// Re-reads the window after a connect action or a retry tap.
  Future<void> refresh() async {
    final status = _latestStatus;
    state = AsyncData(HorizonLoading(googleStatus: status));
    try {
      state = AsyncData(await _resolve());
    } on Object {
      state = AsyncData(HorizonError(googleStatus: status));
    }
  }

  /// Applies [status] to the live snapshot without a full reload.
  void _applyGoogleStatus(HorizonGoogleStatus status) {
    final current = state.value;
    final timeline = _latestTimeline;
    if (timeline == null || current is! HorizonState) return;
    final updated = timeline.copyWith(googleStatus: status);
    state = AsyncData(
      switch (current) {
        HorizonOffline() => HorizonOffline(updated),
        HorizonEmpty() => HorizonEmpty(timeline: updated),
        _ => HorizonPopulated(updated),
      },
    );
  }

  /// Replaces the live snapshot in place (optimistic task updates).
  void _replaceTimeline(HorizonTimeline timeline) {
    final current = state.value;
    if (current is! HorizonState) return;
    state = AsyncData(
      switch (current) {
        HorizonOffline() => HorizonOffline(timeline),
        HorizonEmpty() => HorizonEmpty(timeline: timeline),
        _ => HorizonPopulated(timeline),
      },
    );
  }

  Future<void> _persistTimeline(HorizonTimeline timeline) async {
    try {
      final cache = await ref.read(horizonCacheStoreProvider.future);
      await cache.write(timeline);
    } on Object {
      // Best-effort cache refresh; the live snapshot is already updated.
    }
  }

  /// Polls `GET /connectors/google-calendar/status` and applies the result.
  ///
  /// Returns the fresh status, or null when the server could not be reached.
  /// A connected status triggers a full [refresh] so the window and queues
  /// catch up with the newly granted connector.
  Future<HorizonGoogleStatus?> refreshGoogleStatus() async {
    final gateway = ref.read(horizonGatewayProvider);
    try {
      final status = await _fetchStatus(gateway);
      _applyGoogleStatus(status);
      if (status.connected && !status.needsReconnect) {
        await refresh();
        return _latestStatus;
      }
      return status;
    } on HorizonGatewayFailure {
      return null;
    }
  }

  /// Starts the Google OAuth flow: fetches the consent session and hands the
  /// URL to the external browser. The URL is never logged or returned to UI.
  Future<HorizonConnectStart> startGoogleConnect() async {
    final gateway = ref.read(horizonGatewayProvider);
    HorizonGoogleAuthSession session;
    try {
      session = await gateway.googleAuthorizeSession();
    } on HorizonNetworkFailure {
      return const HorizonConnectFailed('network');
    } on HorizonServerFailure catch (failure) {
      return HorizonConnectFailed(failure.code ?? 'unknown');
    } on HorizonGatewayFailure {
      // Fallback for backends/test doubles exposing only the legacy method.
      try {
        final url = await gateway.googleAuthorizeUrl();
        if (url.isEmpty) return const HorizonConnectFailed('config_missing');
        session = HorizonGoogleAuthSession(url: url);
      } on HorizonNetworkFailure {
        return const HorizonConnectFailed('network');
      } on HorizonServerFailure catch (failure) {
        return HorizonConnectFailed(failure.code ?? 'unknown');
      } on HorizonGatewayFailure {
        return const HorizonConnectFailed('unknown');
      }
    }
    final uri = Uri.tryParse(session.url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return const HorizonConnectFailed('config_missing');
    }
    final launched = await ref
        .read(externalUrlLauncherProvider)
        .launchExternal(uri);
    if (!launched) return const HorizonConnectFailed('launch_failed');
    return const HorizonConnectLaunched();
  }

  /// Handles an OAuth return deep link (`lifeos://oauth/google-calendar...`).
  ///
  /// Returns null when [uri] does not belong to the Google Calendar flow.
  Future<HorizonOAuthReturnLink?> handleOAuthReturn(Uri uri) async {
    final link = HorizonOAuthReturnLink.tryParse(uri);
    if (link == null) return null;
    if (link.status == HorizonOAuthReturnStatus.connected) {
      await refreshGoogleStatus();
    }
    return link;
  }

  /// Disconnects Google Calendar (`DELETE /connectors/google-calendar`).
  ///
  /// Clears the cached window so stale Google blocks never linger, then
  /// refreshes from the server. Returns false when the delete failed.
  Future<bool> disconnectGoogle() async {
    try {
      await ref.read(horizonGatewayProvider).disconnectGoogle();
    } on HorizonGatewayFailure {
      return false;
    }
    const disconnected = HorizonGoogleStatus();
    _applyGoogleStatus(disconnected);
    try {
      final cache = await ref.read(horizonCacheStoreProvider.future);
      final cached = await cache.read();
      if (cached != null) {
        await cache.write(
          cached.copyWith(
            googleStatus: disconnected,
            events: const [],
            busy: const [],
          ),
        );
      }
    } on Object {
      // Cache cleanup is best-effort; the live state is already updated.
    }
    await refresh();
    return true;
  }

  /// Optimistically marks task [taskId] done, reverting when the server fails.
  Future<bool> completeTask(String taskId) async {
    final timeline = _latestTimeline;
    if (timeline == null) return false;
    final index = timeline.tasks.indexWhere((task) => task.id == taskId);
    if (index < 0) return false;
    final previous = timeline;
    final tasks = [...timeline.tasks];
    tasks[index] = tasks[index].copyWith(status: 'done');
    _replaceTimeline(previous.copyWith(tasks: tasks));
    try {
      await ref.read(horizonGatewayProvider).completeTask(taskId);
      await _persistTimeline(_latestTimeline ?? previous);
      return true;
    } on HorizonGatewayFailure {
      _replaceTimeline(previous);
      return false;
    }
  }

  /// Logs a focus session against task [taskId]
  /// (`POST /connectors/external-tasks/{id}/focus-time`).
  Future<bool> logFocusTime(
    String taskId, {
    Duration duration = const Duration(minutes: 25),
  }) async {
    try {
      await ref
          .read(horizonGatewayProvider)
          .logTaskFocus(
            taskId,
            durationSeconds: duration.inSeconds,
            startedAt: DateTime.now(),
          );
      return true;
    } on HorizonGatewayFailure {
      return false;
    }
  }

  /// Requests Apple EventKit calendar access, persists the grant and merges
  /// the local busy intervals into the timeline on a grant (H-P0-3).
  Future<bool> allowAppleCalendar() async {
    final granted = await ref
        .read(calendarWriteHostProvider)
        .requestCalendarAccess();
    try {
      final cache = await ref.read(horizonCacheStoreProvider.future);
      await cache.writeAppleCalendarAllowed(granted);
    } on Object {
      // Persisting the grant is best-effort; the in-memory refresh still runs.
    }
    final timeline = _latestTimeline;
    final wasAllowed = timeline?.appleCalendarAllowed ?? false;
    if (timeline != null && wasAllowed != granted) {
      _replaceTimeline(timeline.copyWith(appleCalendarAllowed: granted));
    }
    if (granted || wasAllowed != granted) await refresh();
    return granted;
  }

  /// Fetches the Google Calendar consent URL, or null when unavailable.
  ///
  /// Kept for backward compatibility; the UI uses [startGoogleConnect].
  Future<String?> googleAuthorizeUrl() async {
    try {
      return await ref.read(horizonGatewayProvider).googleAuthorizeUrl();
    } on HorizonGatewayFailure {
      return null;
    }
  }
}
