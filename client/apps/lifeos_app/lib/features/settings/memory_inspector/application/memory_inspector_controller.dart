/// AI Memory Inspector state (TASK-406; Doc 07 §6.5, Doc 01 §8-9).
///
/// Sealed states keep the mandatory faces explicit: loading obsidian
/// shimmer, error, populated, offline/cached — the Empty and no-results faces
/// are rendered from the populated/offline state when the fact list is empty.
library;

import 'dart:async';

import 'package:lifeos_app/features/settings/memory_inspector/data/memory_gateway.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_repository.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'memory_inspector_controller.g.dart';

/// Outcome of a pin/edit/delete mutation.
enum MemoryActionOutcome {
  /// The mutation succeeded and the list refreshed.
  ok,

  /// Pin refused: the Tier-1 core block would exceed 800 tokens (HTTP 422).
  coreBudget,

  /// Any other failure; the screen shows calm copy (Doc 01 §8-9.5).
  failed,
}

/// One of the inspector's faces.
sealed class MemoryInspectorState {
  const MemoryInspectorState();
}

/// Calm obsidian shimmer skeletons matching the real card geometry.
final class MemoryInspectorLoading extends MemoryInspectorState {
  /// Creates the loading face.
  const MemoryInspectorLoading();
}

/// Nothing could be loaded and nothing was cached.
final class MemoryInspectorError extends MemoryInspectorState {
  /// Creates the error face.
  const MemoryInspectorError();
}

/// Shared data fields for the populated and offline faces.
sealed class MemoryInspectorData extends MemoryInspectorState {
  /// Creates the data face.
  const MemoryInspectorData({
    required this.facts,
    required this.scope,
    required this.pillarKey,
    required this.query,
  });

  /// Facts in backend order (hybrid rank or recency).
  final List<MemoryFactView> facts;

  /// Active valid-time scope.
  final MemoryScope scope;

  /// Active pillar filter, null for All.
  final String? pillarKey;

  /// Active search query, '' when listing.
  final String query;

  /// True when there are no facts for the active filter.
  bool get isEmpty => facts.isEmpty;

  /// True when the active filter is a non-empty search query.
  bool get hasQuery => query.trim().isNotEmpty;
}

/// The designed, online state.
final class MemoryInspectorPopulated extends MemoryInspectorData {
  /// Creates the populated face.
  const MemoryInspectorPopulated({
    required super.facts,
    required super.scope,
    required super.pillarKey,
    required super.query,
  });
}

/// Cached data is serving while the network is unavailable.
final class MemoryInspectorOffline extends MemoryInspectorData {
  /// Creates the offline face.
  const MemoryInspectorOffline({
    required super.facts,
    required super.scope,
    required super.pillarKey,
    required super.query,
  });
}

/// Loads and mutates the AI Memory Inspector.
@Riverpod(keepAlive: true)
class MemoryInspectorController extends _$MemoryInspectorController {
  Timer? _debounce;
  MemoryScope _scope = MemoryScope.current;
  String? _pillar;
  String _query = '';

  /// Debounce window for server-side search (ui-ux-pro-max debounced fetch).
  static const debounceDuration = Duration(milliseconds: 400);

  @override
  Future<MemoryInspectorState> build() {
    ref.onDispose(() => _debounce?.cancel());
    return _load();
  }

  Future<MemoryInspectorState> _load() async {
    final repository = await ref.watch(memoryRepositoryProvider.future);
    try {
      final snapshot = await repository.loadSnapshot(
        query: _query,
        scope: _scope,
        pillarKey: _pillar,
      );
      if (snapshot.offline) {
        return MemoryInspectorOffline(
          facts: snapshot.facts,
          scope: _scope,
          pillarKey: _pillar,
          query: _query,
        );
      }
      return MemoryInspectorPopulated(
        facts: snapshot.facts,
        scope: _scope,
        pillarKey: _pillar,
        query: _query,
      );
    } on MemoryFailure {
      return const MemoryInspectorError();
    }
  }

  Future<void> _reload() async {
    state = const AsyncLoading<MemoryInspectorState>();
    final next = await _load();
    state = AsyncData(next);
  }

  /// Debounced server-side search (ui-ux-pro-max: debounced fetch).
  void search(String query) {
    _query = query.trim();
    _debounce?.cancel();
    _debounce = Timer(debounceDuration, _reload);
  }

  /// Submits the current query immediately (keyboard submit).
  Future<void> searchNow(String query) {
    _query = query.trim();
    _debounce?.cancel();
    return _reload();
  }

  /// Switches Current Truth vs Historical.
  Future<void> setScope(MemoryScope scope) {
    _scope = scope;
    _debounce?.cancel();
    return _reload();
  }

  /// Filters by pillar (null = All).
  Future<void> setPillar(String? pillarKey) {
    _pillar = pillarKey;
    _debounce?.cancel();
    return _reload();
  }

  /// Re-loads the snapshot preserving the active filter.
  Future<void> refresh() => _reload();

  /// Pins/unpins one fact.
  Future<MemoryActionOutcome> togglePin(MemoryFactView fact) async {
    final repository = await ref.read(memoryRepositoryProvider.future);
    try {
      if (fact.pinnedInCore) {
        await repository.unpinFact(fact.id);
      } else {
        await repository.pinFact(fact.id);
      }
      await _reload();
      return MemoryActionOutcome.ok;
    } on MemoryFailure catch (error) {
      if (error.coreBudget) return MemoryActionOutcome.coreBudget;
      return MemoryActionOutcome.failed;
    }
  }

  /// Edits one fact's text, pillar and importance.
  Future<MemoryActionOutcome> editMemory({
    required MemoryFactView fact,
    required String text,
    required String? pillarKey,
    required String importance,
  }) async {
    final repository = await ref.read(memoryRepositoryProvider.future);
    try {
      await repository.editFact(
        id: fact.id,
        factText: text,
        pillarKey: pillarKey,
        clearPillar: pillarKey == null,
        importance: importance,
      );
      await _reload();
      return MemoryActionOutcome.ok;
    } on MemoryFailure {
      return MemoryActionOutcome.failed;
    }
  }

  /// Deletes one fact.
  Future<MemoryActionOutcome> deleteMemory(String id) async {
    final repository = await ref.read(memoryRepositoryProvider.future);
    try {
      await repository.deleteFact(id);
      await _reload();
      return MemoryActionOutcome.ok;
    } on MemoryFailure {
      return MemoryActionOutcome.failed;
    }
  }
}
