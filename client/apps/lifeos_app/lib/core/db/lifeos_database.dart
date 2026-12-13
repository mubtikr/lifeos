import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lifeos_database.g.dart';

/// Generic offline cache row: one JSON payload per feature key.
///
/// TASK-004 configures the encrypted cache foundation (task line 9); module
/// tables land with their owning tasks. No credentials are ever stored here —
/// tokens live in the Keychain only (`AuthSession`).
class CachedPayloads extends Table {
  /// Cache key, e.g. `today.highlights`.
  TextColumn get key => text()();

  /// JSON payload exactly as served by the API.
  TextColumn get payload => text()();

  /// When the payload was last refreshed from the API.
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Drift database encrypted with SQLCipher (Doc 06 §3.1-14).
@DriftDatabase(tables: [CachedPayloads])
class LifeOsDatabase extends _$LifeOsDatabase {
  /// Creates the database over [executor] (injectable for tests).
  LifeOsDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  /// Reads a cached payload, or null on a miss.
  Future<String?> readPayload(String key) async {
    final row = await (select(
      cachedPayloads,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.payload;
  }

  /// Upserts a payload served by the API.
  Future<void> writePayload(String key, String payload) async {
    await into(cachedPayloads).insertOnConflictUpdate(
      CachedPayloadsCompanion.insert(
        key: key,
        payload: payload,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  /// Removes every cached row (sign-out, account deletion).
  Future<void> clearAll() async {
    await delete(cachedPayloads).go();
  }
}

const _sqlCipherKeyEntry = 'lifeos.db_passphrase';

/// Opens the on-disk database with a SQLCipher passphrase kept in the Keychain.
Future<LifeOsDatabase> openEncryptedDatabase(AuthSession session) async {
  final dir = await getApplicationSupportDirectory();
  final file = File('${dir.path}/lifeos_cache.sqlite');
  final passphrase =
      await session.readSecret(_sqlCipherKeyEntry) ??
      await session.createSecret(_sqlCipherKeyEntry);
  return LifeOsDatabase(
    NativeDatabase.createInBackground(
      file,
      setup: (raw) => raw.execute("PRAGMA key = '$passphrase';"),
    ),
  );
}

/// Encrypted cache provider.
@Riverpod(keepAlive: true)
Future<LifeOsDatabase> lifeOsDatabase(Ref ref) async {
  final db = await openEncryptedDatabase(ref.watch(authSessionProvider));
  ref.onDispose(db.close);
  return db;
}
