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
  Future<FilmstripResponse?> readWeek(DateTime start) async {
    final raw = await _cache.read('filmstrip.week.${dayString(start)}');
    if (raw == null || raw.isEmpty) return null;
    try {
      return FilmstripResponse.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Caches the week starting at [start].
  Future<void> writeWeek(DateTime start, FilmstripResponse response) =>
      _cache.write(
        'filmstrip.week.${dayString(start)}',
        jsonEncode(response.toJson()),
      );
}

/// The typed store bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<FilmstripCacheStore> filmstripCacheStore(Ref ref) async =>
    FilmstripCacheStore(await ref.watch(scopedCacheStoreProvider.future));
