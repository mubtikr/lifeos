/// Persistent encrypted War Room cache (T-W6-02, W-P0-4).
///
/// Rides the shared per-user encrypted `CachedPayloads` Drift table through
/// `ScopedCacheStore`, so a cold start on a plane opens the last-synced
/// Strategy Desk snapshot flagged offline (Doc 01 §8-9).
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';

/// One loaded dashboard snapshot plus whether it came from the cache.
class WarRoomSnapshot {
  /// Creates a snapshot.
  const WarRoomSnapshot({
    required this.day,
    required this.week,
    required this.inspector,
    required this.offline,
    this.timeline = const [],
    this.syncedAt,
  });

  /// Today's (or the selected week's last) day row.
  final WarRoomDay day;

  /// The seven-day timeline ending today.
  final List<WarRoomDay> week;

  /// Inspector (System 2 context) data.
  final WarRoomInspectorData inspector;

  /// True when the snapshot is served from the cache.
  final bool offline;

  /// Optional calendar timeline entries for the week grid.
  final List<WarRoomTimelineEntry> timeline;

  /// Last successful sync instant when known.
  final DateTime? syncedAt;

  /// Serializes the snapshot for the encrypted cache.
  Map<String, Object?> toJson() => {
    if (syncedAt != null) 'synced_at': syncedAt!.toIso8601String(),
    'week': [
      for (final day in week) day.toJson(),
    ],
    'inspector': inspector.toJson(),
    'timeline': [
      for (final entry in timeline) entry.toJson(),
    ],
  };

  /// Restores a cached snapshot, or null when the payload is unusable.
  static WarRoomSnapshot? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, Object?>.from(raw);
    final rawWeek = map['week'];
    if (rawWeek is! List) return null;
    final week = <WarRoomDay>[];
    for (final entry in rawWeek) {
      if (entry is Map) {
        final day = WarRoomDay.fromJson(Map<String, Object?>.from(entry));
        if (day.date.year > 1) week.add(day);
      }
    }
    if (week.isEmpty) return null;
    week.sort((a, b) => a.date.compareTo(b.date));
    final rawInspector = map['inspector'];
    final rawTimeline = map['timeline'];
    final timeline = <WarRoomTimelineEntry>[];
    if (rawTimeline is List) {
      for (final entry in rawTimeline) {
        if (entry is Map) {
          timeline.add(
            WarRoomTimelineEntry.fromJson(Map<String, Object?>.from(entry)),
          );
        }
      }
    }
    return WarRoomSnapshot(
      day: week.last,
      week: week,
      inspector: rawInspector is Map
          ? WarRoomInspectorData.fromJson(
              Map<String, Object?>.from(rawInspector),
            )
          : WarRoomInspectorData.empty,
      offline: true,
      timeline: timeline,
      syncedAt: DateTime.tryParse(map['synced_at'] as String? ?? ''),
    );
  }
}

/// Persistence boundary for `WarRoomRepository`.
abstract interface class WarRoomSnapshotCache {
  /// Reads the last-synced snapshot, or null on a miss / unreadable payload.
  Future<WarRoomSnapshot?> read();

  /// Writes the latest snapshot (best-effort merge into the encrypted table).
  Future<void> write(WarRoomSnapshot snapshot);
}

/// Encrypted per-user snapshot cache over [ScopedCacheStore].
class WarRoomCacheStore implements WarRoomSnapshotCache {
  /// Creates the cache store.
  const WarRoomCacheStore(this._cache);

  final ScopedCacheStore _cache;

  static const _key = 'war_room.snapshot';

  @override
  Future<WarRoomSnapshot?> read() async {
    final raw = await _cache.read(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return WarRoomSnapshot.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(WarRoomSnapshot snapshot) =>
      _cache.write(_key, jsonEncode(snapshot.toJson()));
}

/// The encrypted War Room cache bound to the signed-in account.
final warRoomCacheStoreProvider = FutureProvider<WarRoomCacheStore>((
  ref,
) async {
  final scoped = await ref.watch(scopedCacheStoreProvider.future);
  return WarRoomCacheStore(scoped);
});
