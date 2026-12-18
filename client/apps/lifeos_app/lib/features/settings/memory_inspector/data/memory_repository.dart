/// AI Memory Inspector repository: online snapshot with encrypted offline
/// cache fallback and mutation pass-throughs (TASK-406, T-W7-02).
library;

import 'dart:convert';

import 'package:lifeos_app/features/settings/memory_inspector/data/memory_cache_store.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_gateway.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'memory_repository.g.dart';

/// The Memory Inspector repository contract consumed by the controller.
abstract interface class MemoryRepository {
  /// Loads one page of facts: online first, then the encrypted cache when the
  /// network is unavailable or the server has a transient failure.
  ///
  /// Throws [MemoryFailure] when neither the network nor a cache is available
  /// (the Error face).
  Future<InspectorSnapshot> loadSnapshot({
    required MemoryScope scope,
    String query = '',
    String? pillarKey,
    String? cursor,
    int limit = 20,
    String? sort,
  });

  /// Loads one fact detail.
  Future<MemoryFactView> fetchFact(String id);

  /// Loads a fact's supersession chain.
  Future<MemoryHistory> loadHistory(String id);

  /// Loads aggregate memory stats; null when unavailable.
  Future<MemoryStats?> loadStats();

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

  /// Forgets a fact permanently (soft delete).
  Future<void> deleteFact(String id);

  /// Restores a soft-deleted fact (undo).
  Future<MemoryFactView?> restoreFact(String id);

  /// Runs a bulk action over several facts.
  Future<void> bulkAction({
    required List<String> ids,
    required MemoryBulkAction action,
  });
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
    String? cursor,
    String? sort,
  }) {
    final base =
        'snapshot:${scope.wireValue}:${pillarKey ?? 'all'}:${query.trim()}';
    if (sort != null && sort.isNotEmpty) return '$base:$sort';
    if (cursor != null && cursor.isNotEmpty) return '$base:c:$cursor';
    return base;
  }

  @override
  Future<InspectorSnapshot> loadSnapshot({
    required MemoryScope scope,
    String query = '',
    String? pillarKey,
    String? cursor,
    int limit = 20,
    String? sort,
  }) async {
    final key = _cacheKey(
      query: query,
      scope: scope,
      pillarKey: pillarKey,
      cursor: cursor,
      sort: sort,
    );
    try {
      final page = await gateway.fetchFacts(
        query: query,
        scope: scope,
        pillarKey: pillarKey,
        cursor: cursor,
        limit: limit,
        sort: sort,
      );
      if (cursor == null) {
        try {
          await cache.write(
            key,
            jsonEncode({
              'facts': [for (final fact in page.facts) fact.toJson()],
              'total': page.total,
              'next_cursor': page.nextCursor,
              'facets': page.facets.toJson(),
              'budget': page.budget.toJson(),
            }),
          );
        } on Object {
          // The encrypted cache write is best-effort: a cache failure must
          // not turn a successful online load into an error face.
        }
      }
      return InspectorSnapshot(
        facts: page.facts,
        scope: scope,
        pillarKey: pillarKey,
        query: query.trim(),
        offline: false,
        nextCursor: page.nextCursor,
        total: page.total,
        facets: page.facets,
        budget: page.budget,
      );
    } on MemoryFailure catch (failure) {
      final transient =
          failure.kind == MemoryFailureKind.offline ||
          (failure.statusCode != null && failure.statusCode! >= 500);
      if (!transient || cursor != null) rethrow;
      final decoded = await _readCached(
        key,
        scope: scope,
        pillarKey: pillarKey,
        query: query.trim(),
      );
      if (decoded == null) rethrow;
      return decoded;
    }
  }

  Future<InspectorSnapshot?> _readCached(
    String key, {
    required MemoryScope scope,
    required String? pillarKey,
    required String query,
  }) async {
    String? cached;
    try {
      cached = await cache.read(key);
    } on Object {
      return null;
    }
    if (cached == null) return null;
    try {
      final decoded = jsonDecode(cached);
      if (decoded is! Map) return null;
      final rawFacts = decoded['facts'];
      if (rawFacts is! List) return null;
      final facts = <MemoryFactView>[];
      for (final item in rawFacts) {
        if (item is Map) {
          final fact = MemoryFactView.fromJson(
            Map<String, Object?>.from(item),
          );
          facts.add(fact);
        }
      }
      final totalRaw = decoded['total'];
      return InspectorSnapshot(
        facts: facts,
        scope: scope,
        pillarKey: pillarKey,
        query: query,
        offline: true,
        total: totalRaw is num ? totalRaw.toInt() : facts.length,
        facets: MemoryFacets.fromJson(decoded['facets']),
        budget: MemoryBudget.fromJson(decoded['budget']),
      );
    } on Object {
      // A corrupt cache entry is treated as a cache miss, never a crash.
      return null;
    }
  }

  @override
  Future<MemoryFactView> fetchFact(String id) => gateway.fetchFact(id);

  @override
  Future<MemoryHistory> loadHistory(String id) => gateway.fetchHistory(id);

  @override
  Future<MemoryStats?> loadStats() async {
    try {
      return await gateway.fetchStats();
    } on MemoryFailure {
      return null;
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

  @override
  Future<MemoryFactView?> restoreFact(String id) => gateway.restoreFact(id);

  @override
  Future<void> bulkAction({
    required List<String> ids,
    required MemoryBulkAction action,
  }) => gateway.bulkAction(ids: ids, action: action);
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
