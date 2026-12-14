/// The Menu Bar Popover controller (TASK-106, Doc 01 §6A.23).
///
/// Sealed states + exhaustive switch keep all five mandatory faces explicit
/// (Doc 01 §8-3): Loading (shimmer), Empty (no Highlight today), Populated,
/// Offline (daemon buffering locally with the pending count) and Error.
library;

import 'dart:async';

import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/macos_menubar/data/menubar_providers.dart';
import 'package:lifeos_app/features/macos_menubar/data/telemetry_gateway.dart';
import 'package:lifeos_app/features/macos_menubar/domain/focus_breakdown.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'menubar_controller.g.dart';

/// One of the popover's five mandated faces.
sealed class MenubarState {
  const MenubarState();
}

/// Shimmer skeletons matching the real card geometry.
final class MenubarLoading extends MenubarState {
  /// Creates the loading face.
  const MenubarLoading();
}

/// No Highlight locked today — "Plan today's Highlight" CTA.
final class MenubarEmpty extends MenubarState {
  /// Creates the empty face.
  const MenubarEmpty();
}

/// The designed state: Highlight, Laser toggle and live breakdown.
final class MenubarPopulated extends MenubarState {
  /// Creates the populated face.
  const MenubarPopulated({
    required this.summary,
    required this.laserActive,
    this.elapsedMinutes = 0,
    this.busy = false,
  });

  /// The summary response.
  final MenubarSummary summary;

  /// Whether a Laser session is currently active.
  final bool laserActive;

  /// Minutes elapsed on the active Laser session.
  final int elapsedMinutes;

  /// True while a Laser toggle request is in flight (disables the CTA).
  final bool busy;

  /// Returns a copy with the Laser state replaced.
  MenubarPopulated copyWith({
    required bool laserActive,
    int? elapsedMinutes,
    bool? busy,
  }) => MenubarPopulated(
    summary: summary,
    laserActive: laserActive,
    elapsedMinutes: elapsedMinutes ?? this.elapsedMinutes,
    busy: busy ?? this.busy,
  );
}

/// Network unreachable: the daemon buffers locally while showing pending rows.
final class MenubarOffline extends MenubarState {
  /// Creates the offline face.
  const MenubarOffline({required this.pendingSessions});

  /// Buffered 1-minute blocks waiting to flush.
  final int pendingSessions;
}

/// The summary could not be loaded — calm copy plus retry.
final class MenubarError extends MenubarState {
  /// Creates the error face.
  const MenubarError();
}

/// Next prayer anchor for the pill's teal state.
typedef NextPrayer = ({
  String nameEn,
  String nameAr,
  DateTime at,
});

const _prayerNames = <String, (String, String)>{
  'fajr': ('Fajr', 'الفجر'),
  'dhuhr': ('Dhuhr', 'الظهر'),
  'asr': ('Asr', 'العصر'),
  'maghrib': ('Maghrib', 'المغرب'),
  'isha': ('Isha', 'العشاء'),
};

/// Loads the summary, drives the Laser toggle and refreshes while visible.
@Riverpod(keepAlive: true)
class MenubarController extends _$MenubarController {
  /// Refresh cadence while the popover is visible (Doc 01 §6A.23-2 "live").
  static const refreshInterval = Duration(seconds: 60);

  Timer? _poller;

  @override
  Future<MenubarState> build() async {
    ref.onDispose(() => _poller?.cancel());
    await _pushSessionToken();
    final state = await _load();
    _poller = Timer.periodic(refreshInterval, (_) {
      unawaited(_refreshQuietly());
    });
    return state;
  }

  Future<MenubarState> _load() async {
    final gateway = ref.read(telemetryGatewayProvider);
    try {
      final summary = await gateway.fetchSummary();
      final highlight = summary.highlight;
      if (highlight == null) {
        await _publishPill(highlightTitle: null, laserActive: false);
        return const MenubarEmpty();
      }
      final active = summary.laser != null;
      final elapsed = _elapsedMinutes(summary.laser?.startedAt);
      final state = MenubarPopulated(
        summary: summary,
        laserActive: active,
        elapsedMinutes: elapsed,
      );
      await _publishPill(
        highlightTitle: highlight.title,
        laserActive: active,
        laserStartedAt: summary.laser?.startedAt,
      );
      return state;
    } on GatewayNetwork {
      return MenubarOffline(pendingSessions: await _pendingSessions());
    } on GatewayFailure {
      return const MenubarError();
    } on Object {
      return const MenubarError();
    }
  }

  Future<void> _refreshQuietly() async {
    // Never interrupt a visible shimmer retry; every settled face refreshes.
    if (state.value is MenubarLoading) return;
    await _pushSessionToken();
    final fresh = await _load();
    if (state.value is! MenubarLoading) {
      state = AsyncData(fresh);
    }
  }

  /// Retry / manual refresh: shows the shimmer while reloading.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// 1-click Laser toggle: start today's session or pause the active one.
  ///
  /// A 409 (no active Highlight) refreshes the screen into the Empty face.
  Future<void> toggleLaser() async {
    final current = state.value;
    if (current is! MenubarPopulated || current.busy) return;
    state = AsyncData(
      current.copyWith(laserActive: current.laserActive, busy: true),
    );
    final gateway = ref.read(telemetryGatewayProvider);
    try {
      final result = await gateway.toggleLaser();
      final active = result.active;
      final startedAt = result.startedAt;
      final updated = current.copyWith(
        laserActive: active,
        elapsedMinutes: active
            ? _elapsedMinutes(startedAt ?? DateTime.now().toUtc())
            : current.elapsedMinutes,
        busy: false,
      );
      state = AsyncData(updated);
      await _publishPill(
        highlightTitle: updated.summary.highlight?.title,
        laserActive: active,
        laserStartedAt: active ? startedAt : null,
      );
    } on GatewayNetwork {
      state = AsyncData(
        MenubarOffline(pendingSessions: await _pendingSessions()),
      );
    } on GatewayServer catch (failure) {
      if (failure.statusCode == 409) {
        await refresh();
      } else {
        state = const AsyncData(MenubarError());
      }
    } on GatewayFailure {
      state = const AsyncData(MenubarError());
    }
  }

  /// Hands the Keychain-held JWT to the native flusher (TASK-106 D9).
  Future<void> _pushSessionToken() async {
    try {
      final session = ref.read(authSessionProvider);
      final tokens = await session.read();
      if (tokens == null) return;
      final deviceId = await session.deviceId();
      await ref
          .read(nativeTelemetryHostProvider)
          .updateSessionToken(tokens.accessToken, deviceId);
    } on Object {
      // Signed out, or no native daemon on this platform.
    }
  }

  Future<int> _pendingSessions() async {
    final host = ref.read(nativeTelemetryHostProvider);
    return host.pendingSessionCount();
  }

  Future<void> _publishPill({
    required String? highlightTitle,
    required bool laserActive,
    DateTime? laserStartedAt,
  }) async {
    final next = _nextPrayer();
    await ref
        .read(menubarStatusPublisherProvider)
        .publish(
          highlightTitle: highlightTitle,
          laserActive: laserActive,
          laserStartedAt: laserStartedAt,
          nextPrayerNameEn: next?.nameEn,
          nextPrayerNameAr: next?.nameAr,
          nextPrayerAt: next?.at,
        );
  }

  /// Reads the already-computed prayer horizon without blocking the popover
  /// on the spiritual feature's async load; absent horizon → no prayer pill.
  NextPrayer? _nextPrayer() {
    final horizon = ref.read(prayerHorizonProvider).value;
    if (horizon is! PrayerHorizonPopulated) return null;
    final now = DateTime.now();
    final clockTimes = horizon.snapshot.clockTimes;
    for (final entry in clockTimes.entries) {
      if (entry.value.isAfter(now)) {
        final names = _prayerNames[entry.key];
        if (names == null) continue;
        return (nameEn: names.$1, nameAr: names.$2, at: entry.value);
      }
    }
    return null;
  }

  int _elapsedMinutes(DateTime? startedAt) {
    if (startedAt == null) return 0;
    final diff = DateTime.now().toUtc().difference(startedAt.toUtc());
    return diff.inMinutes < 0 ? 0 : diff.inMinutes;
  }
}
