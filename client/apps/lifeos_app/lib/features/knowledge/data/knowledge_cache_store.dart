/// Offline cache for the Knowledge Library feature over the encrypted Drift
/// store (TASK-402B plan D6).
///
/// Rides the generic `CachedPayloads` table with `<user id>.knowledge.*` keys
/// (same per-account isolation as Finance/Health/Spiritual; no schema
/// migration — Doc 06). Keeps the last good Knowledge Library snapshot JSON.
library;

import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'knowledge_cache_store.g.dart';

/// The minimal cache port the repository depends on (fakeable in tests).
abstract interface class KnowledgeCache {
  /// Reads the raw payload under [suffix], or null on a miss.
  Future<String?> read(String suffix);

  /// Upserts the raw payload under [suffix].
  Future<void> write(String suffix, String payload);
}

/// Typed JSON payloads kept in the encrypted per-user cache.
class KnowledgeCacheStore implements KnowledgeCache {
  /// Creates the store over the database and user-id resolver.
  const KnowledgeCacheStore(this._db, this._userId);

  final LifeOsDatabase _db;
  final Future<String> Function() _userId;

  Future<String> _key(String suffix) async =>
      '${await _userId()}.knowledge.$suffix';

  @override
  Future<String?> read(String suffix) async =>
      _db.readPayload(await _key(suffix));

  @override
  Future<void> write(String suffix, String payload) async =>
      _db.writePayload(await _key(suffix), payload);
}

/// The knowledge cache bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<KnowledgeCacheStore> knowledgeCacheStore(Ref ref) async {
  final database = await ref.watch(lifeOsDatabaseProvider.future);
  final session = ref.watch(authSessionProvider);
  return KnowledgeCacheStore(database, () async {
    final tokens = await session.read();
    return userIdFromAccessToken(tokens?.accessToken ?? '') ?? 'anonymous';
  });
}
