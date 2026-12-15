/// Offline cache for the Finance feature over the encrypted Drift store.
///
/// Rides the generic `CachedPayloads` table with `<user id>.finance.*` keys
/// (same per-account isolation as Today's scoped cache, TASK-204B plan D2;
/// no schema migration — Doc 06). Keeps the last good ledger JSON plus local
/// triage confirmations (plan D4).
library;

import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_cache_store.g.dart';

/// The minimal cache port the repository depends on (fakeable in tests).
abstract interface class FinanceCache {
  /// Reads the raw payload under [suffix], or null on a miss.
  Future<String?> read(String suffix);

  /// Upserts the raw payload under [suffix].
  Future<void> write(String suffix, String payload);
}

/// Typed JSON payloads kept in the encrypted per-user cache.
class FinanceCacheStore implements FinanceCache {
  /// Creates the store over the database and user-id resolver.
  const FinanceCacheStore(this._db, this._userId);

  final LifeOsDatabase _db;
  final Future<String> Function() _userId;

  Future<String> _key(String suffix) async =>
      '${await _userId()}.finance.$suffix';

  @override
  Future<String?> read(String suffix) async =>
      _db.readPayload(await _key(suffix));

  @override
  Future<void> write(String suffix, String payload) async =>
      _db.writePayload(await _key(suffix), payload);
}

/// The finance cache bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<FinanceCacheStore> financeCacheStore(Ref ref) async {
  final database = await ref.watch(lifeOsDatabaseProvider.future);
  final session = ref.watch(authSessionProvider);
  return FinanceCacheStore(database, () async {
    final tokens = await session.read();
    return userIdFromAccessToken(tokens?.accessToken ?? '') ?? 'anonymous';
  });
}
