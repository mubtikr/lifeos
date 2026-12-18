/// Horizon timeline cache (TASK-205B; Doc 06 §3.1-14 offline-first).
///
/// Rides the existing per-user encrypted [ScopedCacheStore] payload table so
/// the Offline/Cached face can serve the last known timeline with no schema
/// migration (the same approach as `TodayCacheStore`).
library;

import 'dart:convert';

import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'horizon_cache_store.g.dart';

/// Typed reads/writes of the last Horizon timeline.
class HorizonCacheStore {
  /// Creates the store over the scoped cache.
  const HorizonCacheStore(this._cache);

  final ScopedCacheStore _cache;

  static const _key = 'horizon.timeline';
  static const _appleGrantKey = 'horizon.appleCalendarAllowed';

  /// Reads the cached timeline, or null when nothing has been cached yet.
  Future<HorizonTimeline?> read() async {
    final raw = await _cache.read(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return HorizonTimeline.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }

  /// Caches [timeline] for the offline face.
  Future<void> write(HorizonTimeline timeline) =>
      _cache.write(_key, jsonEncode(timeline.toJson()));

  /// Whether Apple Calendar (EventKit) access was granted on this device.
  ///
  /// Persisted per account so a granted grant still merges local busy blocks
  /// after a cold start (H-P0-3) without re-prompting on every visit.
  Future<bool> readAppleCalendarAllowed() async =>
      await _cache.read(_appleGrantKey) == 'true';

  /// Persists the Apple Calendar grant flag for the signed-in account.
  Future<void> writeAppleCalendarAllowed(bool allowed) =>
      _cache.write(_appleGrantKey, allowed ? 'true' : '');
}

/// The cache bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<HorizonCacheStore> horizonCacheStore(Ref ref) async {
  final cache = await ref.watch(scopedCacheStoreProvider.future);
  return HorizonCacheStore(cache);
}
