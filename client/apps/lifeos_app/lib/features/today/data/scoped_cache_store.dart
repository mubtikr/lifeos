/// Per-user JSON cache scoped over the encrypted Drift store (TASK-103B, D7).
///
/// The generic `CachedPayloads` table already exists (`core/db`), so every
/// Today/rituals/filmstrip payload rides it with a per-user key — no schema
/// migration, and a second account on the same device never sees the first
/// account's day (plan D7).
library;

import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'scoped_cache_store.g.dart';

/// `yyyy-MM-dd` for a civil day (cache keys and API day fields).
String dayString(DateTime day) {
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${day.year}-${pad(day.month)}-${pad(day.day)}';
}

/// Minimal all-days-ago helper: the Monday of [day]'s ISO week.
DateTime weekStart(DateTime day) {
  final date = DateTime(day.year, day.month, day.day);
  return date.subtract(Duration(days: date.weekday - DateTime.monday));
}

/// JSON payloads keyed by `<user id>.<suffix>`.
class ScopedCacheStore {
  /// Creates the store; the user-id resolver runs on every operation so the
  /// scope always follows the account signed in now.
  const ScopedCacheStore(this._db, this._userId);

  final LifeOsDatabase _db;
  final Future<String> Function() _userId;

  Future<String> _key(String suffix) async => '${await _userId()}.$suffix';

  /// Reads the payload stored under [suffix], or null on a miss.
  Future<String?> read(String suffix) async =>
      _db.readPayload(await _key(suffix));

  /// Upserts the payload stored under [suffix].
  Future<void> write(String suffix, String payload) async =>
      _db.writePayload(await _key(suffix), payload);

  /// Clears the payload stored under [suffix] (writes an empty marker so the
  /// encrypted row is never a dangling fragment).
  Future<void> clear(String suffix) => write(suffix, '');
}

/// The cache bound to the signed-in account.
@Riverpod(keepAlive: true)
Future<ScopedCacheStore> scopedCacheStore(Ref ref) async {
  final database = await ref.watch(lifeOsDatabaseProvider.future);
  final session = ref.watch(authSessionProvider);
  return ScopedCacheStore(database, () async {
    final tokens = await session.read();
    return userIdFromAccessToken(tokens?.accessToken ?? '') ?? 'anonymous';
  });
}
