/// Strategy War Room controller (TASK-405, T-W6-02, Doc 01 §6B).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9):
/// Loading (AsyncLoading shimmer), Empty, Populated, Offline/Cached and Error.
/// The populated state also carries the Strategy Desk UI state: selected day,
/// inspector segment/collapse, canvas collapse, briefing refresh, deferred
/// weekly-review outcome and last-synced timestamp.
library;

import 'dart:async';

import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/war_room/data/war_room_cache_store.dart';
import 'package:lifeos_app/features/war_room/data/war_room_gateway.dart';
import 'package:lifeos_app/features/war_room/data/war_room_repository.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'war_room_controller.g.dart';

/// The telemetry/context gateway over the JWT-bearing Dio transport.
@Riverpod(keepAlive: true)
WarRoomGateway warRoomGateway(Ref ref) =>
    WarRoomGateway(ref.watch(dioProvider));

/// The encrypted-cache-backed repository behind the gateway.
@Riverpod(keepAlive: true)
WarRoomRepository warRoomRepository(Ref ref) => WarRoomRepository(
  ref.watch(warRoomGatewayProvider),
  cache: _RefWarRoomCache(ref),
);

class _RefWarRoomCache implements WarRoomSnapshotCache {
  const _RefWarRoomCache(this._ref);

  final Ref _ref;

  @override
  Future<WarRoomSnapshot?> read() async {
    try {
      final store = await _ref.read(warRoomCacheStoreProvider.future);
      return await store.read();
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(WarRoomSnapshot snapshot) async {
    try {
      final store = await _ref.read(warRoomCacheStoreProvider.future);
      await store.write(snapshot);
    } on Object {
      // The cache is best-effort; the live controller state stays truthful.
    }
  }
}

/// One of the War Room's mandated faces.
sealed class WarRoomState {
  const WarRoomState();

  /// The active rail section.
  WarRoomSection get section;

  /// True while the command palette overlay is open.
  bool get paletteOpen;
}

/// Calm obsidian shimmer skeletons matching the three-column geometry.
final class WarRoomLoading extends WarRoomState {
  /// Creates the loading face.
  const WarRoomLoading({
    this.section = WarRoomSection.weeklyWarRoom,
    this.paletteOpen = false,
  });

  @override
  final WarRoomSection section;

  @override
  final bool paletteOpen;
}

/// No Highlight, telemetry or context yet — purposeful guidance + 1 CTA.
final class WarRoomEmpty extends WarRoomState {
  /// Creates the empty face.
  const WarRoomEmpty({
    this.section = WarRoomSection.weeklyWarRoom,
    this.paletteOpen = false,
  });

  @override
  final WarRoomSection section;

  @override
  final bool paletteOpen;
}

/// The designed state: actual telemetry vs planned anchors + inspector.
final class WarRoomPopulated extends WarRoomState {
  /// Creates the populated face.
  const WarRoomPopulated({
    required this.day,
    required this.week,
    required this.inspector,
    this.section = WarRoomSection.weeklyWarRoom,
    this.viewMode = WarRoomViewMode.week,
    this.offline = false,
    this.paletteOpen = false,
    this.reviewRunning = false,
    this.reviewFailed = false,
    this.reviewDeferred = false,
    this.reviewDeferredReason,
    this.reviewRetryAfterSeconds,
    this.reviewQuotaUsedPct,
    this.selectedDate,
    this.inspectorTab = WarRoomInspectorTab.assistant,
    this.inspectorCollapsed = false,
    this.railCollapsed = false,
    this.canvasCollapsed = false,
    this.briefingRefreshing = false,
    this.briefingRefreshFailed = false,
    this.blocksLoading = false,
    this.autoLoadBlocks = false,
    this.timeline = const [],
    this.lastSyncedAt,
  });

  /// Today's day row (the week's final day).
  final WarRoomDay day;

  /// Seven-day timeline ending today.
  final List<WarRoomDay> week;

  /// System 2 context for the inspector.
  final WarRoomInspectorData inspector;

  @override
  final WarRoomSection section;

  /// Day or week canvas mode (mirrors [section] for Today/Weekly).
  final WarRoomViewMode viewMode;

  /// True when the snapshot is served from the encrypted cache.
  final bool offline;

  @override
  final bool paletteOpen;

  /// True while the Manual Weekly Strategy Review run is in flight.
  final bool reviewRunning;

  /// True when the last Weekly Strategy Review run failed.
  final bool reviewFailed;

  /// True when the backend deferred the run (HTTP 202 quota exhaustion).
  final bool reviewDeferred;

  /// Optional deferred reason echoed by the backend.
  final String? reviewDeferredReason;

  /// Seconds until the deferred review may be retried.
  final int? reviewRetryAfterSeconds;

  /// Daily quota percentage used when the review was deferred.
  final int? reviewQuotaUsedPct;

  /// The day focused in the grid/inspector; defaults to [day].
  final DateTime? selectedDate;

  /// Active inspector segment.
  final WarRoomInspectorTab inspectorTab;

  /// True while the right inspector is collapsed.
  final bool inspectorCollapsed;

  /// True while the left rail is collapsed to icons.
  final bool railCollapsed;

  /// True while the center canvas is collapsed.
  final bool canvasCollapsed;

  /// True while the AI briefing is being regenerated.
  final bool briefingRefreshing;

  /// True when the last briefing refresh failed.
  final bool briefingRefreshFailed;

  /// True while block-level telemetry for the selected day is loading.
  final bool blocksLoading;

  /// Internal flag: real loads may lazily fetch block telemetry.
  final bool autoLoadBlocks;

  /// Optional calendar timeline entries for the week grid.
  final List<WarRoomTimelineEntry> timeline;

  /// Last successful sync instant when known.
  final DateTime? lastSyncedAt;

  /// The focused day row in the week (falls back to [day]).
  WarRoomDay get selectedDay {
    final wanted = selectedDate;
    if (wanted == null) return day;
    for (final entry in week) {
      if (entry.date.year == wanted.year &&
          entry.date.month == wanted.month &&
          entry.date.day == wanted.day) {
        return entry;
      }
    }
    return day;
  }

  /// True when the canvas should show the single-day comparison.
  bool get showsDay =>
      section == WarRoomSection.today || viewMode == WarRoomViewMode.day;

  /// Returns a copy with the given fields replaced.
  WarRoomPopulated copyWith({
    WarRoomDay? day,
    List<WarRoomDay>? week,
    WarRoomInspectorData? inspector,
    WarRoomSection? section,
    WarRoomViewMode? viewMode,
    bool? offline,
    bool? paletteOpen,
    bool? reviewRunning,
    bool? reviewFailed,
    bool? reviewDeferred,
    String? reviewDeferredReason,
    bool clearReviewDeferredReason = false,
    int? reviewRetryAfterSeconds,
    int? reviewQuotaUsedPct,
    DateTime? selectedDate,
    WarRoomInspectorTab? inspectorTab,
    bool? inspectorCollapsed,
    bool? railCollapsed,
    bool? canvasCollapsed,
    bool? briefingRefreshing,
    bool? briefingRefreshFailed,
    bool? blocksLoading,
    bool? autoLoadBlocks,
    List<WarRoomTimelineEntry>? timeline,
    DateTime? lastSyncedAt,
  }) {
    final nextWeek = week ?? this.week;
    final nextSelected = selectedDate ?? this.selectedDate;
    WarRoomDay resolveDay() {
      if (day != null) return day;
      if (nextSelected != null) {
        for (final entry in nextWeek) {
          if (entry.date.year == nextSelected.year &&
              entry.date.month == nextSelected.month &&
              entry.date.day == nextSelected.day) {
            return entry;
          }
        }
      }
      return nextWeek.isEmpty ? this.day : nextWeek.last;
    }

    return WarRoomPopulated(
      day: resolveDay(),
      week: nextWeek,
      inspector: inspector ?? this.inspector,
      section: section ?? this.section,
      viewMode: viewMode ?? this.viewMode,
      offline: offline ?? this.offline,
      paletteOpen: paletteOpen ?? this.paletteOpen,
      reviewRunning: reviewRunning ?? this.reviewRunning,
      reviewFailed: reviewFailed ?? this.reviewFailed,
      reviewDeferred: reviewDeferred ?? this.reviewDeferred,
      reviewDeferredReason: clearReviewDeferredReason
          ? null
          : (reviewDeferredReason ?? this.reviewDeferredReason),
      reviewRetryAfterSeconds:
          reviewRetryAfterSeconds ?? this.reviewRetryAfterSeconds,
      reviewQuotaUsedPct: reviewQuotaUsedPct ?? this.reviewQuotaUsedPct,
      selectedDate: nextSelected,
      inspectorTab: inspectorTab ?? this.inspectorTab,
      inspectorCollapsed: inspectorCollapsed ?? this.inspectorCollapsed,
      railCollapsed: railCollapsed ?? this.railCollapsed,
      canvasCollapsed: canvasCollapsed ?? this.canvasCollapsed,
      briefingRefreshing: briefingRefreshing ?? this.briefingRefreshing,
      briefingRefreshFailed:
          briefingRefreshFailed ?? this.briefingRefreshFailed,
      blocksLoading: blocksLoading ?? this.blocksLoading,
      autoLoadBlocks: autoLoadBlocks ?? this.autoLoadBlocks,
      timeline: timeline ?? this.timeline,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

/// Nothing could be loaded — calm copy plus one-tap retry.
final class WarRoomError extends WarRoomState {
  /// Creates the error face.
  const WarRoomError({
    this.section = WarRoomSection.weeklyWarRoom,
    this.paletteOpen = false,
  });

  @override
  final WarRoomSection section;

  @override
  final bool paletteOpen;
}

/// Loads the dashboard, drives section selection, the palette and the review.
@Riverpod(keepAlive: true)
class WarRoomController extends _$WarRoomController {
  @override
  Future<WarRoomState> build() => _load();

  Future<WarRoomState> _load() async {
    final repository = ref.watch(warRoomRepositoryProvider);
    try {
      final snapshot = await repository.loadDashboard();
      final allEmpty =
          snapshot.week.every((day) => day.isEmpty) &&
          snapshot.inspector.isEmpty;
      if (allEmpty) return const WarRoomEmpty();
      final today = snapshot.week.isEmpty ? snapshot.day : snapshot.week.last;
      return WarRoomPopulated(
        day: today,
        week: snapshot.week,
        inspector: snapshot.inspector,
        offline: snapshot.offline,
        selectedDate: today.date,
        timeline: snapshot.timeline,
        lastSyncedAt: snapshot.syncedAt,
        autoLoadBlocks: true,
      );
    } on Object {
      return const WarRoomError();
    }
  }

  /// Re-runs the dashboard load from the Loading face.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// Switches the active rail section inside the canvas.
  void selectSection(WarRoomSection section) {
    final current = state.value;
    if (current is WarRoomEmpty) {
      state = AsyncData(WarRoomEmpty(section: section));
    } else if (current is WarRoomError) {
      state = AsyncData(WarRoomError(section: section));
    } else if (current is WarRoomLoading) {
      state = AsyncData(WarRoomLoading(section: section));
    } else if (current is WarRoomPopulated) {
      final viewMode = switch (section) {
        WarRoomSection.today => WarRoomViewMode.day,
        WarRoomSection.weeklyWarRoom => WarRoomViewMode.week,
        _ => current.viewMode,
      };
      state = AsyncData(
        current.copyWith(
          section: section,
          viewMode: viewMode,
          paletteOpen: false,
        ),
      );
      if (section == WarRoomSection.today) {
        unawaited(_loadBlocksIfNeeded(current.selectedDay.date));
      }
    }
  }

  /// Switches the Day/Week segmented control in the canvas header.
  void setViewMode(WarRoomViewMode mode) {
    switch (mode) {
      case WarRoomViewMode.day:
        selectSection(WarRoomSection.today);
      case WarRoomViewMode.week:
        selectSection(WarRoomSection.weeklyWarRoom);
    }
  }

  /// Focuses [date] in the grid and syncs the inspector without leaving the
  /// week view.
  void selectDay(DateTime date) {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    final match = current.week.where(
      (day) =>
          day.date.year == date.year &&
          day.date.month == date.month &&
          day.date.day == date.day,
    );
    if (match.isEmpty) return;
    state = AsyncData(
      current.copyWith(selectedDate: date, day: match.first),
    );
  }

  /// Opens the day detail for [date] (week grid click / Enter).
  void openDay(DateTime date) {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    selectDay(date);
    final latest = state.value;
    if (latest is! WarRoomPopulated) return;
    state = AsyncData(
      latest.copyWith(
        section: WarRoomSection.today,
        viewMode: WarRoomViewMode.day,
        paletteOpen: false,
      ),
    );
    unawaited(_loadBlocksIfNeeded(latest.selectedDay.date));
  }

  /// Opens or closes the command palette on any face.
  void setPaletteOpen({required bool open}) {
    final current = state.value;
    if (current is WarRoomPopulated) {
      state = AsyncData(current.copyWith(paletteOpen: open));
    } else if (current is WarRoomEmpty) {
      state = AsyncData(
        WarRoomEmpty(section: current.section, paletteOpen: open),
      );
    } else if (current is WarRoomError) {
      state = AsyncData(
        WarRoomError(section: current.section, paletteOpen: open),
      );
    } else if (current is WarRoomLoading) {
      state = AsyncData(
        WarRoomLoading(section: current.section, paletteOpen: open),
      );
    }
  }

  /// Selects one of the three inspector segments.
  void setInspectorTab(WarRoomInspectorTab tab) {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    state = AsyncData(
      current.copyWith(
        inspectorTab: tab,
        inspectorCollapsed: false,
      ),
    );
  }

  /// Collapses or expands the right inspector.
  void setInspectorCollapsed({required bool collapsed}) {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    state = AsyncData(current.copyWith(inspectorCollapsed: collapsed));
  }

  /// Toggles the right inspector.
  void toggleInspector() {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    state = AsyncData(
      current.copyWith(inspectorCollapsed: !current.inspectorCollapsed),
    );
  }

  /// Collapses or expands the left rail to its icon width.
  void setRailCollapsed({required bool collapsed}) {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    state = AsyncData(current.copyWith(railCollapsed: collapsed));
  }

  /// Toggles the left rail collapsed state.
  void toggleRail() {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    state = AsyncData(current.copyWith(railCollapsed: !current.railCollapsed));
  }

  /// Collapses or expands the center canvas.
  void setCanvasCollapsed({required bool collapsed}) {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    state = AsyncData(current.copyWith(canvasCollapsed: collapsed));
  }

  /// Toggles the center canvas collapsed state.
  void toggleCanvas() {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    state = AsyncData(
      current.copyWith(canvasCollapsed: !current.canvasCollapsed),
    );
  }

  /// Regenerates the cached AI briefing for the focused day.
  Future<void> refreshBriefing() async {
    final current = state.value;
    if (current is! WarRoomPopulated || current.briefingRefreshing) return;
    state = AsyncData(
      current.copyWith(
        briefingRefreshing: true,
        briefingRefreshFailed: false,
      ),
    );
    final repository = ref.read(warRoomRepositoryProvider);
    try {
      final inspector = await repository.refreshBriefing(
        date: current.selectedDay.date,
      );
      final latest = state.value;
      if (latest is WarRoomPopulated) {
        state = AsyncData(
          latest.copyWith(
            inspector: inspector,
            briefingRefreshing: false,
            briefingRefreshFailed: false,
            lastSyncedAt: DateTime.now(),
          ),
        );
      }
    } on Object {
      final latest = state.value;
      if (latest is WarRoomPopulated) {
        state = AsyncData(
          latest.copyWith(
            briefingRefreshing: false,
            briefingRefreshFailed: true,
          ),
        );
      }
    }
  }

  /// Runs the Manual Weekly Strategy Review and refreshes the inspector.
  ///
  /// A 202 `deferred` outcome is a calm quota state (not an error); a 200
  /// `completed` outcome refreshes the review and clears any deferred flag.
  Future<void> runWeeklyReview() async {
    final current = state.value;
    if (current is! WarRoomPopulated || current.reviewRunning) return;
    state = AsyncData(
      current.copyWith(
        reviewRunning: true,
        reviewFailed: false,
        reviewDeferred: false,
        clearReviewDeferredReason: true,
      ),
    );
    final repository = ref.read(warRoomRepositoryProvider);
    try {
      final outcome = await repository.runWeeklyReviewWithOutcome();
      final latest = state.value;
      if (latest is! WarRoomPopulated) return;
      var inspector = outcome.inspector;
      final inlineReview = outcome.run.review;
      if (outcome.run.isCompleted &&
          inlineReview != null &&
          inspector.latestReview == null) {
        inspector = WarRoomInspectorData(
          briefingMessage: inspector.briefingMessage,
          briefingDate: inspector.briefingDate,
          briefingGeneratedAt: inspector.briefingGeneratedAt,
          briefingCached: inspector.briefingCached,
          briefingCards: inspector.briefingCards,
          linkedNotes: inspector.linkedNotes,
          latestReview: inlineReview,
          clickupTasks: inspector.clickupTasks,
        );
      }
      if (outcome.run.isDeferred) {
        state = AsyncData(
          latest.copyWith(
            inspector: inspector,
            reviewRunning: false,
            reviewFailed: false,
            reviewDeferred: true,
            reviewDeferredReason: outcome.run.reason,
            reviewRetryAfterSeconds: outcome.run.retryAfterSeconds,
            reviewQuotaUsedPct: outcome.run.quotaUsedPct,
            lastSyncedAt: DateTime.now(),
          ),
        );
      } else {
        state = AsyncData(
          latest.copyWith(
            inspector: inspector,
            reviewRunning: false,
            reviewFailed: false,
            reviewDeferred: false,
            clearReviewDeferredReason: true,
            lastSyncedAt: DateTime.now(),
          ),
        );
      }
    } on Object {
      final latest = state.value;
      if (latest is WarRoomPopulated) {
        state = AsyncData(
          latest.copyWith(reviewRunning: false, reviewFailed: true),
        );
      }
    }
  }

  Future<void> _loadBlocksIfNeeded(DateTime date) async {
    final current = state.value;
    if (current is! WarRoomPopulated) return;
    if (!current.autoLoadBlocks || current.blocksLoading) return;
    final target = current.week.where(
      (day) =>
          day.date.year == date.year &&
          day.date.month == date.month &&
          day.date.day == date.day,
    );
    if (target.isEmpty || target.first.blocks.isNotEmpty) return;
    state = AsyncData(current.copyWith(blocksLoading: true));
    try {
      final blocks = await ref
          .read(warRoomRepositoryProvider)
          .loadDayBlocks(date);
      final latest = state.value;
      if (latest is WarRoomPopulated) {
        final updatedWeek = [
          for (final day in latest.week)
            if (_sameDay(day.date, date)) day.withBlocks(blocks) else day,
        ];
        final updatedDay = updatedWeek.firstWhere(
          (day) => _sameDay(day.date, latest.selectedDay.date),
          orElse: () => latest.selectedDay.withBlocks(blocks),
        );
        state = AsyncData(
          latest.copyWith(
            week: updatedWeek,
            day: updatedDay,
            blocksLoading: false,
          ),
        );
      }
    } on Object {
      final latest = state.value;
      if (latest is WarRoomPopulated) {
        state = AsyncData(latest.copyWith(blocksLoading: false));
      }
    }
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
