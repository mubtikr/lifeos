/// Weekly filmstrip caching (TASK-103B, D12/D7).
///
/// The last successful `range=week` response is cached per ISO week so the
/// Future Self tab renders instantly offline (Doc 01 §8-3 Offline/Cached).
library;

import 'dart:convert';

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'filmstrip_cache_store.g.dart';

/// Typed reads/writes for the weekly filmstrip cache.
class FilmstripCacheStore {
  /// Creates the store over the scoped cache.
  const FilmstripCacheStore(this._cache);

  final ScopedCacheStore _cache;

  /// Reads the cached week starting at [start], or null on a miss.
  Future<FilmstripResponse?> readWeek(DateTime start) =>
      readRange(range: 'week', start: start);

  /// Caches the week starting at [start].
  ///
  /// The generated `toJson` formats `date.toUtc()`; a UTC+X device would cache
  /// every slot one day early (a 2026-12-07 local midnight renders as
  /// 2026-12-06). The payload is rebuilt with civil-day strings so the offline
  /// week matches the live one (D12).
  Future<void> writeWeek(DateTime start, FilmstripResponse response) =>
      writeRange(range: 'week', start: start, response: response);

  /// Reads the cached [range] (`week` or `month`) starting at [start].
  Future<FilmstripResponse?> readRange({
    required String range,
    required DateTime start,
  }) async {
    final raw = await _cache.read('filmstrip.$range.${dayString(start)}');
    if (raw == null || raw.isEmpty) return null;
    try {
      return FilmstripResponse.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Caches the [range] response starting at [start] with civil-day strings.
  Future<void> writeRange({
    required String range,
    required DateTime start,
    required FilmstripResponse response,
  }) => _cache.write(
    'filmstrip.$range.${dayString(start)}',
    jsonEncode(_cacheJson(response)),
  );

  Map<String, Object?> _cacheJson(FilmstripResponse response) => {
    'range': response.range,
    'from': dayString(response.from),
    'to': dayString(response.to),
    'slots': [
      for (final slot in response.slots)
        {
          'date': dayString(slot.date),
          if (slot.anchor != null)
            'anchor': {
              ...slot.anchor!.toJson(),
              'date': dayString(slot.anchor!.date),
            },
        },
    ],
  };
}

/// The typed store bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<FilmstripCacheStore> filmstripCacheStore(Ref ref) async =>
    FilmstripCacheStore(await ref.watch(scopedCacheStoreProvider.future));
