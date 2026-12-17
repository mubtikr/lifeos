/// War Room repository: session cache behind the gateway (TASK-405).
///
/// The War Room caches the last loaded day, week and inspector payloads in
/// memory (feature-scoped; the shared encrypted Drift database schema belongs
/// to another task's scope). When a refresh fails but a cached snapshot
/// exists, the repository serves the cached snapshot flagged `offline` so the
/// Offline/Cached face proves local data is in use (Doc 01 §8-9).
library;

import 'package:lifeos_app/features/war_room/data/war_room_gateway.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';

/// One loaded dashboard snapshot plus whether it came from the cache.
class WarRoomSnapshot {
  /// Creates a snapshot.
  const WarRoomSnapshot({
    required this.day,
    required this.week,
    required this.inspector,
    required this.offline,
  });

  /// Today's day row.
  final WarRoomDay day;

  /// The seven-day timeline ending today.
  final List<WarRoomDay> week;

  /// Inspector (System 2 context) data.
  final WarRoomInspectorData inspector;

  /// True when the snapshot is served from the session cache.
  final bool offline;
}

/// Caches War Room payloads and degrades to the cache on network failure.
class WarRoomRepository {
  /// Creates the repository over the gateway and an optional seeded cache.
  WarRoomRepository(
    this._gateway, {
    WarRoomSnapshot? seed,
    DateTime Function()? clock,
  }) : _cache = seed,
       _clock = clock ?? DateTime.now;

  final WarRoomGateway _gateway;
  final DateTime Function() _clock;
  WarRoomSnapshot? _cache;

  /// Loads day + week + inspector; falls back to the cached snapshot offline.
  Future<WarRoomSnapshot> loadDashboard() async {
    final today = _clock();
    final dayDate = DateTime(today.year, today.month, today.day);
    try {
      final results = await Future.wait<Object>([
        _gateway.fetchWeek(dayDate),
        _gateway.fetchInspector(),
      ]);
      final week = results[0] as List<WarRoomDay>;
      final snapshot = WarRoomSnapshot(
        // The week's final row IS today; reusing it avoids a duplicate call.
        day: week.last,
        week: week,
        inspector: results[1] as WarRoomInspectorData,
        offline: false,
      );
      _cache = snapshot;
      return snapshot;
    } on Object {
      final cached = _cache;
      if (cached == null) rethrow;
      return WarRoomSnapshot(
        day: cached.day,
        week: cached.week,
        inspector: cached.inspector,
        offline: true,
      );
    }
  }

  /// Re-fetches only the inspector context after a Weekly Review run.
  Future<WarRoomInspectorData> refreshInspector() async {
    try {
      final inspector = await _gateway.fetchInspector();
      final cached = _cache;
      if (cached != null) {
        _cache = WarRoomSnapshot(
          day: cached.day,
          week: cached.week,
          inspector: inspector,
          offline: false,
        );
      }
      return inspector;
    } on Object {
      final cached = _cache;
      if (cached == null) rethrow;
      return cached.inspector;
    }
  }

  /// Runs the Manual Weekly Strategy Review and returns the refreshed data.
  Future<WarRoomInspectorData> runWeeklyReview() async {
    await _gateway.runWeeklyReview();
    return refreshInspector();
  }
}
