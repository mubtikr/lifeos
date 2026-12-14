/// Laser Mode Live Activity controller (TASK-104, Doc 07 §3.2-7).
///
/// One path owns the Laser backend toggle, the App Group widget snapshot and
/// the iOS Live Activity, so the widgets and the Live Activity always observe
/// the same deterministic state (AC-2). Failures stay calm and never throw
/// into the widget tree (Doc 06 §3.2).
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/highlight_snapshot.dart';
import 'package:lifeos_app/features/today/data/native_widget_host.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'laser_live_activity_controller.g.dart';

/// The observable Laser Live Activity state.
sealed class LaserLiveState {
  /// Creates a state.
  const LaserLiveState();
}

/// No active Laser session.
final class LaserLiveIdle extends LaserLiveState {
  /// Creates the idle state.
  const LaserLiveIdle();
}

/// An active Laser session mirrored to the Live Activity.
final class LaserLiveActive extends LaserLiveState {
  /// Creates the active state.
  const LaserLiveActive({
    required this.title,
    required this.startedAt,
    required this.endsAt,
    this.paused = false,
  });

  /// Today's Highlight title.
  final String title;

  /// When the session started.
  final DateTime startedAt;

  /// When the session ends.
  final DateTime endsAt;

  /// True after a pause was applied.
  final bool paused;
}

/// Fallback session length when the Highlight has no scheduled end
/// (Doc 01 §5-16: the morning ritual picks a 60–90m slot).
const defaultLaserSessionDuration = Duration(minutes: 90);

/// Derives the Live Activity end instant: the Highlight's scheduled end when
/// it lies ahead of [startedAt], otherwise [startedAt] + 90 minutes (D3).
DateTime deriveLaserEndsAt({
  required HighlightDto highlight,
  required DateTime startedAt,
}) {
  final scheduledEnd = highlight.scheduledEnd;
  if (scheduledEnd != null) {
    final parsed = DateTime.tryParse(scheduledEnd);
    if (parsed != null && parsed.isAfter(startedAt)) {
      return parsed;
    }
  }
  return startedAt.add(defaultLaserSessionDuration);
}

/// Owns the Laser toggle, the widget snapshot and the Live Activity.
@Riverpod(keepAlive: true)
class LaserLiveActivity extends _$LaserLiveActivity {
  @override
  LaserLiveState build() => const LaserLiveIdle();

  /// Starts (or pauses) today's Laser session and mirrors the state to the
  /// native host: App Group snapshot + Live Activity.
  ///
  /// [now] fixes the snapshot clock for deterministic tests/goldens.
  Future<void> start({DateTime? now}) async {
    final highlight = _highlightFrom(ref.read(todayHomeProvider).value);
    if (highlight == null) return;
    final gateway = ref.read(timeFocusGatewayProvider);
    final host = ref.read(nativeWidgetHostProvider);
    try {
      final result = await gateway.toggleLaser(
        idempotencyKey: newIdempotencyKey(),
      );
      if (result.active) {
        final startedAt =
            _parseUtc(result.session.startedAt) ?? DateTime.now().toUtc();
        final endsAt = deriveLaserEndsAt(
          highlight: highlight,
          startedAt: startedAt,
        );
        state = LaserLiveActive(
          title: highlight.title,
          startedAt: startedAt,
          endsAt: endsAt,
        );
        await host.startLaserLiveActivity(
          highlight.title,
          endsAt.toUtc().toIso8601String(),
        );
        await syncSnapshot(highlightOverride: highlight, now: now);
      } else {
        state = const LaserLiveIdle();
        await host.endLaserLiveActivity();
        await syncSnapshot(highlightOverride: highlight, now: now);
      }
    } on GatewayFailure {
      // Calm failure: leave the current state and never throw.
    }
  }

  /// Replays the Pause/Complete AppIntents queued by the widget extension.
  ///
  /// Each failed replay re-queues its flag in the next snapshot so the sync
  /// is retried on the following foreground instead of being lost.
  Future<void> replayPendingIntents({DateTime? now}) async {
    final host = ref.read(nativeWidgetHostProvider);
    final actions = await host.drainPendingIntents();
    if (actions.isEmpty) {
      await syncSnapshot(now: now);
      return;
    }
    final requeued = <PendingWidgetIntent>[];
    for (final action in actions) {
      final pending = switch (action) {
        'pause' => await _replayPause(now: now),
        'complete' => await _replayComplete(host, now: now),
        _ => null,
      };
      if (pending != null) {
        requeued.add(pending);
      }
    }
    if (requeued.isNotEmpty) {
      await syncSnapshot(now: now, pendingIntents: requeued);
    }
  }

  Future<PendingWidgetIntent?> _replayPause({DateTime? now}) async {
    final gateway = ref.read(timeFocusGatewayProvider);
    final current = state;
    try {
      var result = await gateway.toggleLaser(
        idempotencyKey: newIdempotencyKey(),
      );
      if (result.active) {
        // The toggle found no active session and started one instead of
        // pausing: immediately toggle again to stop it so a stale pause can
        // never leave an active backend session without a Live Activity.
        result = await gateway.toggleLaser(
          idempotencyKey: newIdempotencyKey(),
        );
      }
      if (current is LaserLiveActive && !result.active) {
        state = LaserLiveActive(
          title: current.title,
          startedAt: current.startedAt,
          endsAt: current.endsAt,
          paused: true,
        );
      } else if (result.active) {
        state = const LaserLiveIdle();
      }
      await syncSnapshot(now: now);
      return null;
    } on GatewayFailure {
      return _pendingIntent('pause', now: now);
    }
  }

  Future<PendingWidgetIntent?> _replayComplete(
    NativeWidgetHost host, {
    DateTime? now,
  }) async {
    final gateway = ref.read(timeFocusGatewayProvider);
    final highlight = _highlightFrom(ref.read(todayHomeProvider).value);
    if (highlight == null) {
      state = const LaserLiveIdle();
      await host.endLaserLiveActivity();
      await syncSnapshot(now: now);
      return null;
    }
    try {
      final updated = await gateway.updateHighlight(
        UpdateHighlightRequest(
          category: highlight.category,
          title: highlight.title,
          version: highlight.version,
          status: 'completed',
        ),
        idempotencyKey: newIdempotencyKey(),
      );
      state = const LaserLiveIdle();
      await host.endLaserLiveActivity();
      await ref.read(todayHomeProvider.notifier).refresh();
      await syncSnapshot(highlightOverride: updated, now: now);
      return null;
    } on GatewayVersionConflict catch (conflict) {
      state = const LaserLiveIdle();
      await host.endLaserLiveActivity();
      await ref.read(todayHomeProvider.notifier).refresh();
      if (conflict.latest != null) {
        await syncSnapshot(highlightOverride: conflict.latest, now: now);
      }
      return null;
    } on GatewayFailure {
      return _pendingIntent('complete', now: now);
    }
  }

  PendingWidgetIntent _pendingIntent(String action, {DateTime? now}) =>
      PendingWidgetIntent(
        action: action,
        atIso: (now ?? DateTime.now()).toUtc().toIso8601String(),
      );

  /// Publishes the current day + Laser state to the App Group snapshot.
  Future<void> syncSnapshot({
    HighlightDto? highlightOverride,
    DateTime? now,
    List<PendingWidgetIntent> pendingIntents = const [],
  }) async {
    final clock = now ?? DateTime.now();
    final highlight =
        highlightOverride ?? _highlightFrom(ref.read(todayHomeProvider).value);
    final horizon = ref.read(prayerHorizonProvider).value;
    var clockTimes = const <String, DateTime>{};
    DateTime? sleepAt;
    if (horizon is PrayerHorizonPopulated) {
      clockTimes = horizon.snapshot.clockTimes;
      sleepAt = horizon.snapshot.sleepAt;
    }
    final next = nextPrayerEntry(now: clock, clockTimes: clockTimes);
    final percent = sleepAt == null
        ? null
        : computeDayRemainingPercent(
            now: clock,
            clockTimes: clockTimes,
            sleepAt: sleepAt,
          );
    final current = state;
    final json = buildHighlightSnapshotJson(
      now: clock,
      highlight: highlight,
      dayRemainingPercent: percent,
      nextPrayer: next == null
          ? null
          : (name: prayerDisplayName(next.key), startsAt: next.at),
      laser: current is LaserLiveActive
          ? LaserSnapshot(
              title: current.title,
              startedAt: current.startedAt,
              endsAt: current.endsAt,
              paused: current.paused,
            )
          : null,
      pendingIntents: pendingIntents,
    );
    await ref.read(nativeWidgetHostProvider).updateHighlightSnapshot(json);
  }

  static DateTime? _parseUtc(String? value) =>
      value == null ? null : DateTime.tryParse(value)?.toUtc();

  static HighlightDto? _highlightFrom(TodayHomeState? today) => switch (today) {
    TodayHomePopulated(:final highlight) => highlight,
    TodayHomeOffline(:final highlight) => highlight,
    _ => null,
  };
}
