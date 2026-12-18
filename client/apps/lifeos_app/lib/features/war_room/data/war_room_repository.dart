/// War Room repository: encrypted persistent cache behind the gateway
/// (TASK-405, T-W6-02, W-P0-4).
///
/// The War Room keeps the last-synced snapshot in memory and, when a
/// persistent cache is attached, in the per-user encrypted Drift table. When
/// a refresh fails but a cached snapshot exists, the repository serves that
/// snapshot flagged `offline` so the Offline/Cached face proves local data is
/// in use (Doc 01 §8-9) — including cold starts on a plane.
library;

import 'package:lifeos_app/features/war_room/data/war_room_cache_store.dart';
import 'package:lifeos_app/features/war_room/data/war_room_gateway.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';

export 'package:lifeos_app/features/war_room/data/war_room_cache_store.dart'
    show WarRoomSnapshot, WarRoomSnapshotCache;

/// Caches War Room payloads and degrades to the cache on network failure.
class WarRoomRepository {
  /// Creates the repository over the gateway and an optional seeded cache.
  WarRoomRepository(
    this._gateway, {
    WarRoomSnapshot? seed,
    DateTime Function()? clock,
    WarRoomSnapshotCache? cache,
  }) : _cache = seed,
       _persistent = cache,
       _clock = clock ?? DateTime.now;

  final WarRoomGateway _gateway;
  final DateTime Function() _clock;
  final WarRoomSnapshotCache? _persistent;
  WarRoomSnapshot? _cache;

  /// Loads the week + inspector from the aggregate endpoint (or legacy
  /// fallback); serves the last-synced snapshot flagged offline on failure.
  Future<WarRoomSnapshot> loadDashboard() async {
    final today = _clock();
    final dayDate = DateTime(today.year, today.month, today.day);
    try {
      final dashboard = await _gateway.fetchDashboard(weekEnd: dayDate);
      var timeline = dashboard.timeline;
      if (timeline.isEmpty) {
        timeline = await _timelineBestEffort(dayDate);
      }
      final week = dashboard.days;
      final snapshot = WarRoomSnapshot(
        // The week's final row IS today; reusing it avoids a duplicate row.
        day: week.last,
        week: week,
        inspector: dashboard.inspector,
        offline: false,
        timeline: timeline,
        syncedAt: _clock(),
      );
      _cache = snapshot;
      await _writePersistent(snapshot);
      return snapshot;
    } on Object {
      final cached = _cache ?? await _readPersistent();
      if (cached == null) rethrow;
      return WarRoomSnapshot(
        day: cached.day,
        week: cached.week,
        inspector: cached.inspector,
        offline: true,
        timeline: cached.timeline,
        syncedAt: cached.syncedAt,
      );
    }
  }

  /// Re-fetches only the inspector context after a Weekly Review run.
  Future<WarRoomInspectorData> refreshInspector() async {
    try {
      final inspector = await _gateway.fetchInspector();
      await _replaceInspector(inspector);
      return inspector;
    } on Object {
      final cached = _cache ?? await _readPersistent();
      if (cached == null) rethrow;
      return cached.inspector;
    }
  }

  /// Runs the Manual Weekly Strategy Review and returns the refreshed data
  /// (legacy entry point kept for existing callers/tests).
  Future<WarRoomInspectorData> runWeeklyReview() async {
    final outcome = await runWeeklyReviewWithOutcome();
    return outcome.inspector;
  }

  /// Runs the Manual Weekly Strategy Review and surfaces the backend outcome
  /// (`completed` with inline review, or `deferred` on 202 quota exhaustion).
  Future<({WarRoomInspectorData inspector, WarRoomReviewRun run})>
  runWeeklyReviewWithOutcome() async {
    final run = await _gateway.runWeeklyReview();
    final inspector = await refreshInspector();
    return (inspector: inspector, run: run);
  }

  /// Regenerates the cached AI briefing and merges it into the inspector.
  Future<WarRoomInspectorData> refreshBriefing({DateTime? date}) async {
    final briefing = await _gateway.refreshBriefing(date: date ?? _clock());
    final cached = _cache ?? await _readPersistent();
    final base = cached?.inspector ?? WarRoomInspectorData.empty;
    final merged = base.withBriefing(briefing);
    await _replaceInspector(merged);
    return merged;
  }

  /// Fetches block-level telemetry for [date] and merges it into the cache.
  Future<List<WarRoomTimeBlock>> loadDayBlocks(DateTime date) async {
    final blocks = await _gateway.fetchBlocks(date);
    final cached = _cache ?? await _readPersistent();
    if (cached != null) {
      final updatedWeek = [
        for (final day in cached.week)
          if (_sameCivilDay(day.date, date)) day.withBlocks(blocks) else day,
      ];
      final updatedDay = updatedWeek.firstWhere(
        (day) => _sameCivilDay(day.date, cached.day.date),
        orElse: () => cached.day.withBlocks(blocks),
      );
      final snapshot = WarRoomSnapshot(
        day: updatedDay,
        week: updatedWeek,
        inspector: cached.inspector,
        offline: cached.offline,
        timeline: cached.timeline,
        syncedAt: cached.syncedAt,
      );
      _cache = snapshot;
      await _writePersistent(snapshot);
    }
    return blocks;
  }

  Future<WarRoomInspectorData> _replaceInspector(
    WarRoomInspectorData inspector,
  ) async {
    final cached = _cache ?? await _readPersistent();
    if (cached == null) return inspector;
    final snapshot = WarRoomSnapshot(
      day: cached.day,
      week: cached.week,
      inspector: inspector,
      offline: false,
      timeline: cached.timeline,
      syncedAt: _clock(),
    );
    _cache = snapshot;
    await _writePersistent(snapshot);
    return inspector;
  }

  Future<List<WarRoomTimelineEntry>> _timelineBestEffort(DateTime today) async {
    try {
      final start = today.subtract(const Duration(days: 6));
      return await _gateway.fetchCalendarTimeline(
        from: DateTime(start.year, start.month, start.day),
        to: DateTime(today.year, today.month, today.day, 23, 59, 59),
      );
    } on Object {
      return const [];
    }
  }

  Future<WarRoomSnapshot?> _readPersistent() async {
    final cache = _persistent;
    if (cache == null) return null;
    try {
      return await cache.read();
    } on Object {
      return null;
    }
  }

  Future<void> _writePersistent(WarRoomSnapshot snapshot) async {
    final cache = _persistent;
    if (cache == null) return;
    try {
      await cache.write(snapshot);
    } on Object {
      // The cache is best-effort; the live snapshot stays authoritative.
    }
  }

  static bool _sameCivilDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
