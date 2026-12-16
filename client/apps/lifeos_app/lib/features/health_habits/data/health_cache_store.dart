/// Offline cache for the Health & Habits feature over the encrypted Drift
/// store.
///
/// Rides the generic `CachedPayloads` table with `<user id>.health.*` keys
/// (same per-account isolation as Today's scoped cache and Finance,
/// TASK-303B plan D2; no schema migration — Doc 06).
library;

import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'health_cache_store.g.dart';

/// The minimal cache port the repository depends on (fakeable in tests).
abstract interface class HealthCache {
  /// Reads the raw payload under [suffix], or null on a miss.
  Future<String?> read(String suffix);

  /// Upserts the raw payload under [suffix].
  Future<void> write(String suffix, String payload);
}

/// Typed JSON payloads kept in the encrypted per-user cache.
class HealthCacheStore implements HealthCache {
  /// Creates the store over the database and user-id resolver.
  const HealthCacheStore(this._db, this._userId);

  final LifeOsDatabase _db;
  final Future<String> Function() _userId;

  Future<String> _key(String suffix) async =>
      '${await _userId()}.health.$suffix';

  @override
  Future<String?> read(String suffix) async =>
      _db.readPayload(await _key(suffix));

  @override
  Future<void> write(String suffix, String payload) async =>
      _db.writePayload(await _key(suffix), payload);
}

/// The health cache bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<HealthCacheStore> healthCacheStore(Ref ref) async {
  final database = await ref.watch(lifeOsDatabaseProvider.future);
  final session = ref.watch(authSessionProvider);
  return HealthCacheStore(database, () async {
    final tokens = await session.read();
    return userIdFromAccessToken(tokens?.accessToken ?? '') ?? 'anonymous';
  });
}
