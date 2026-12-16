/// Offline cache for the AI Memory Inspector over the encrypted Drift store
/// (TASK-406). Rides the generic `CachedPayloads` table with
/// `<user id>.memory.*` keys (same per-account isolation as the other
/// features; no schema migration — Doc 06).
library;

import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'memory_cache_store.g.dart';

/// The minimal cache port the repository depends on (fakeable in tests).
abstract interface class MemoryCache {
  /// Reads the raw payload under [suffix], or null on a miss.
  Future<String?> read(String suffix);

  /// Upserts the raw payload under [suffix].
  Future<void> write(String suffix, String payload);
}

/// Typed JSON payloads kept in the encrypted per-user cache.
class MemoryCacheStore implements MemoryCache {
  /// Creates the store over the database and user-id resolver.
  const MemoryCacheStore(this._db, this._userId);

  final LifeOsDatabase _db;
  final Future<String> Function() _userId;

  Future<String> _key(String suffix) async =>
      '${await _userId()}.memory.$suffix';

  @override
  Future<String?> read(String suffix) async =>
      _db.readPayload(await _key(suffix));

  @override
  Future<void> write(String suffix, String payload) async =>
      _db.writePayload(await _key(suffix), payload);
}

/// The memory cache bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<MemoryCacheStore> memoryCacheStore(Ref ref) async {
  final database = await ref.watch(lifeOsDatabaseProvider.future);
  final session = ref.watch(authSessionProvider);
  return MemoryCacheStore(database, () async {
    final tokens = await session.read();
    return userIdFromAccessToken(tokens?.accessToken ?? '') ?? 'anonymous';
  });
}
