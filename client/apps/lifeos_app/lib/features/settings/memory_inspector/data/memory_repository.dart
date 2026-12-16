/// AI Memory Inspector repository: online snapshot with encrypted offline
/// cache fallback and mutation pass-throughs (TASK-406).
library;

import 'dart:convert';

import 'package:lifeos_app/features/settings/memory_inspector/data/memory_cache_store.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_gateway.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'memory_repository.g.dart';

/// The Memory Inspector repository contract consumed by the controller.
abstract interface class MemoryRepository {
  /// Loads the fact list: online first, then the encrypted cache when offline.
  ///
  /// Throws [MemoryFailure] when neither the network nor a cache is available
  /// (the Error face).
  Future<InspectorSnapshot> loadSnapshot({
    required MemoryScope scope,
    String query = '',
    String? pillarKey,
  });

  /// Pins a fact into the Tier-1 core block.
  Future<MemoryFactView> pinFact(String id);

  /// Unpins a fact from the Tier-1 core block.
  Future<MemoryFactView> unpinFact(String id);

  /// Edits fact text, pillar or importance.
  Future<MemoryFactView> editFact({
    required String id,
    String? factText,
    String? pillarKey,
    bool clearPillar = false,
    String? importance,
  });

  /// Forgets a fact permanently.
  Future<void> deleteFact(String id);
}

/// Default online-first repository with encrypted cache fallback.
class CachedMemoryRepository implements MemoryRepository {
  /// Creates the repository.
  CachedMemoryRepository({required this.gateway, required this.cache});

  /// Memory API gateway.
  final MemoryGateway gateway;

  /// Encrypted offline cache port.
  final MemoryCache cache;

  static String _cacheKey({
    required String query,
    required MemoryScope scope,
    String? pillarKey,
  }) => 'snapshot:${scope.wireValue}:${pillarKey ?? 'all'}:${query.trim()}';

  @override
  Future<InspectorSnapshot> loadSnapshot({
    required MemoryScope scope,
    String query = '',
    String? pillarKey,
  }) async {
    final key = _cacheKey(query: query, scope: scope, pillarKey: pillarKey);
    try {
      final facts = await gateway.fetchFacts(
        query: query,
        scope: scope,
        pillarKey: pillarKey,
      );
      try {
        await cache.write(
          key,
          jsonEncode({
            'facts': [for (final fact in facts) fact.toJson()],
          }),
        );
      } on Object {
        // The encrypted cache write is best-effort: a cache failure must not
        // turn a successful online load into an error face.
      }
      return InspectorSnapshot(
        facts: facts,
        scope: scope,
        pillarKey: pillarKey,
        query: query.trim(),
        offline: false,
      );
    } on MemoryFailure catch (failure) {
      if (failure.kind != MemoryFailureKind.offline) rethrow;
      final cached = await cache.read(key);
      if (cached == null) rethrow;
      final decoded = jsonDecode(cached);
      if (decoded is! Map) rethrow;
      final rawFacts = decoded['facts'];
      if (rawFacts is! List) rethrow;
      final facts = <MemoryFactView>[
        for (final item in rawFacts)
          if (item is Map)
            MemoryFactView.fromJson(item.cast<String, Object?>()),
      ];
      return InspectorSnapshot(
        facts: facts,
        scope: scope,
        pillarKey: pillarKey,
        query: query.trim(),
        offline: true,
      );
    }
  }

  @override
  Future<MemoryFactView> pinFact(String id) => gateway.pinFact(id);

  @override
  Future<MemoryFactView> unpinFact(String id) => gateway.unpinFact(id);

  @override
  Future<MemoryFactView> editFact({
    required String id,
    String? factText,
    String? pillarKey,
    bool clearPillar = false,
    String? importance,
  }) => gateway.editFact(
    id: id,
    factText: factText,
    pillarKey: pillarKey,
    clearPillar: clearPillar,
    importance: importance,
  );

  @override
  Future<void> deleteFact(String id) => gateway.deleteFact(id);
}

/// Application-wide Memory Inspector repository.
@Riverpod(keepAlive: true)
Future<MemoryRepository> memoryRepository(Ref ref) async {
  final cache = await ref.watch(memoryCacheStoreProvider.future);
  return CachedMemoryRepository(
    gateway: ref.watch(memoryGatewayProvider),
    cache: cache,
  );
}
