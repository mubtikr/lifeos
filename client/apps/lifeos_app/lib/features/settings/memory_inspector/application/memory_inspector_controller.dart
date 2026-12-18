/// AI Memory Inspector state (TASK-406, T-W7-02; Doc 07 §6.5, Doc 01 §8-9).
///
/// Sealed states keep the mandatory faces explicit: loading obsidian
/// shimmer, error, populated, offline/cached — the Empty and no-results faces
/// are rendered from the populated/offline state when the fact list is empty.
/// Refreshes after the first load are inline (data stays mounted, preserving
/// scroll position and focus).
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

  /// Pin refused: the Tier-1 core block would exceed 800 tokens
  /// (HTTP 422, code `memory_core_budget`).
  coreBudget,

  /// Edit refused: HTTP 422 validation error (`validation_error`).
  validation,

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
    int total = 0,
    this.facets = const MemoryFacets(),
    this.budget = const MemoryBudget(),
    this.nextCursor,
    this.refreshing = false,
    this.loadingMore = false,
    this.selectedId,
    this.history,
    this.historyLoading = false,
    this.historyUnavailable = false,
    this.stats,
    this.bulkSelection = const <String>{},
    this.bulkMode = false,
  }) : _total = total;

  /// Facts in backend order (hybrid rank or recency).
  final List<MemoryFactView> facts;

  /// Active valid-time scope.
  final MemoryScope scope;

  /// Active pillar filter, null for All.
  final String? pillarKey;

  /// Active search query, '' when listing.
  final String query;

  final int _total;

  /// Total matching facts across all pages (falls back to the loaded count).
  int get total => _total > 0 ? _total : facts.length;

  /// Facet counts from the envelope.
  final MemoryFacets facets;

  /// Core token budget from the envelope.
  final MemoryBudget budget;

  /// Cursor for the next page, null on the last page.
  final String? nextCursor;

  /// True while an inline refresh is in flight (data stays visible).
  final bool refreshing;

  /// True while the next page is loading.
  final bool loadingMore;

  /// Currently selected fact id (desktop detail pane / mobile sheet).
  final String? selectedId;

  /// Supersession chain for [selectedId], when loaded.
  final MemoryHistory? history;

  /// True while the selected fact's history loads.
  final bool historyLoading;

  /// True when the history endpoint was unavailable for [selectedId].
  final bool historyUnavailable;

  /// Aggregate memory stats, when available.
  final MemoryStats? stats;

  /// Selected fact ids for bulk actions (desktop).
  final Set<String> bulkSelection;

  /// True when bulk selection mode is active.
  final bool bulkMode;

  /// True when there are no facts for the active filter.
  bool get isEmpty => facts.isEmpty;

  /// True when the active filter is a non-empty search query.
  bool get hasQuery => query.trim().isNotEmpty;

  /// True when another page can be loaded.
  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;

  /// Returns a copy preserving the runtime face (populated vs offline).
  MemoryInspectorData copyWith({
    List<MemoryFactView>? facts,
    MemoryScope? scope,
    String? pillarKey,
    bool clearPillar = false,
    String? query,
    int? total,
    MemoryFacets? facets,
    MemoryBudget? budget,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? refreshing,
    bool? loadingMore,
    String? selectedId,
    bool clearSelected = false,
    MemoryHistory? history,
    bool clearHistory = false,
    bool? historyLoading,
    bool? historyUnavailable,
    MemoryStats? stats,
    Set<String>? bulkSelection,
    bool? bulkMode,
  }) {
    final nextPillar = clearPillar ? null : (pillarKey ?? this.pillarKey);
    final nextFacts = facts ?? this.facts;
    final nextSelected = clearSelected ? null : (selectedId ?? this.selectedId);
    final nextHistory = clearHistory ? null : (history ?? this.history);
    final nextBulk = bulkSelection ?? this.bulkSelection;
    if (this is MemoryInspectorOffline) {
      return MemoryInspectorOffline(
        facts: nextFacts,
        scope: scope ?? this.scope,
        pillarKey: nextPillar,
        query: query ?? this.query,
        total: total ?? this.total,
        facets: facets ?? this.facets,
        budget: budget ?? this.budget,
        nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
        refreshing: refreshing ?? this.refreshing,
        loadingMore: loadingMore ?? this.loadingMore,
        selectedId: nextSelected,
        history: nextHistory,
        historyLoading: historyLoading ?? this.historyLoading,
        historyUnavailable: historyUnavailable ?? this.historyUnavailable,
        stats: stats ?? this.stats,
        bulkSelection: nextBulk,
        bulkMode: bulkMode ?? this.bulkMode,
      );
    }
    return MemoryInspectorPopulated(
      facts: nextFacts,
      scope: scope ?? this.scope,
      pillarKey: nextPillar,
      query: query ?? this.query,
      total: total ?? this.total,
      facets: facets ?? this.facets,
      budget: budget ?? this.budget,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      refreshing: refreshing ?? this.refreshing,
      loadingMore: loadingMore ?? this.loadingMore,
      selectedId: nextSelected,
      history: nextHistory,
      historyLoading: historyLoading ?? this.historyLoading,
      historyUnavailable: historyUnavailable ?? this.historyUnavailable,
      stats: stats ?? this.stats,
      bulkSelection: nextBulk,
      bulkMode: bulkMode ?? this.bulkMode,
    );
  }
}

/// The designed, online state.
final class MemoryInspectorPopulated extends MemoryInspectorData {
  /// Creates the populated face.
  const MemoryInspectorPopulated({
    required super.facts,
    required super.scope,
    required super.pillarKey,
    required super.query,
    super.total,
    super.facets,
    super.budget,
    super.nextCursor,
    super.refreshing,
    super.loadingMore,
    super.selectedId,
    super.history,
    super.historyLoading,
    super.historyUnavailable,
    super.stats,
    super.bulkSelection,
    super.bulkMode,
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
    super.total,
    super.facets,
    super.budget,
    super.nextCursor,
    super.refreshing,
    super.loadingMore,
    super.selectedId,
    super.history,
    super.historyLoading,
    super.historyUnavailable,
    super.stats,
    super.bulkSelection,
    super.bulkMode,
  });
}

/// Loads and mutates the AI Memory Inspector.
@Riverpod(keepAlive: true)
class MemoryInspectorController extends _$MemoryInspectorController {
  Timer? _debounce;
  MemoryScope _scope = MemoryScope.current;
  String? _pillar;
  String _query = '';
  String? _sort;
  int _generation = 0;
  MemoryFailure? _lastFailure;

  /// Debounce window for server-side search (ui-ux-pro-max debounced fetch).
  static const debounceDuration = Duration(milliseconds: 400);

  /// Page size requested from the API.
  static const pageSize = 20;

  /// Last classified failure, for localized server messages in the UI.
  MemoryFailure? get lastFailure => _lastFailure;

  /// Active sort key, if any.
  String? get sort => _sort;

  /// Active search query (without waiting for the debounce).
  String get query => _query;

  @override
  Future<MemoryInspectorState> build() {
    ref.onDispose(() => _debounce?.cancel());
    return _loadInitial();
  }

  Future<MemoryRepository> _repository() =>
      ref.read(memoryRepositoryProvider.future);

  Future<MemoryInspectorState> _loadInitial() async {
    final generation = ++_generation;
    _lastFailure = null;
    try {
      final repository = await _repository();
      final snapshot = await repository.loadSnapshot(
        query: _query,
        scope: _scope,
        pillarKey: _pillar,
        limit: pageSize,
        sort: _sort,
      );
      final stats = await _safeStats(repository);
      if (generation != _generation) {
        final current = state.value;
        return current ?? _faceFromSnapshot(snapshot, stats: stats);
      }
      return _faceFromSnapshot(snapshot, stats: stats);
    } on MemoryFailure catch (failure) {
      _lastFailure = failure;
      return const MemoryInspectorError();
    }
  }

  Future<MemoryStats?> _safeStats(MemoryRepository repository) async {
    try {
      return await repository.loadStats();
    } on Object {
      return null;
    }
  }

  MemoryInspectorData _faceFromSnapshot(
    InspectorSnapshot snapshot, {
    MemoryStats? stats,
  }) {
    if (snapshot.offline) {
      return MemoryInspectorOffline(
        facts: snapshot.facts,
        scope: _scope,
        pillarKey: _pillar,
        query: _query,
        total: snapshot.total,
        facets: snapshot.facets,
        budget: snapshot.budget,
        nextCursor: snapshot.nextCursor,
        stats: stats,
      );
    }
    return MemoryInspectorPopulated(
      facts: snapshot.facts,
      scope: _scope,
      pillarKey: _pillar,
      query: _query,
      total: snapshot.total,
      facets: snapshot.facets,
      budget: snapshot.budget,
      nextCursor: snapshot.nextCursor,
      stats: stats,
    );
  }

  /// Reloads the active filter without unmounting the list (inline progress).
  Future<void> _refreshInline() async {
    final generation = ++_generation;
    final previous = state.value;
    final previousData = previous is MemoryInspectorData ? previous : null;
    if (previousData != null) {
      state = AsyncData(
        previousData.copyWith(refreshing: true, loadingMore: false),
      );
    } else {
      state = const AsyncLoading<MemoryInspectorState>();
    }
    try {
      final repository = await _repository();
      final snapshot = await repository.loadSnapshot(
        query: _query,
        scope: _scope,
        pillarKey: _pillar,
        limit: pageSize,
        sort: _sort,
      );
      if (generation != _generation) return;
      final fresh = _faceFromSnapshot(snapshot, stats: previousData?.stats);
      final current = state.value;
      if (current is MemoryInspectorData) {
        state = AsyncData(
          fresh.copyWith(
            selectedId: current.selectedId,
            history: current.history,
            clearSelected: current.selectedId == null,
            bulkMode: current.bulkMode,
            bulkSelection: {
              for (final id in current.bulkSelection)
                if (fresh.facts.any((fact) => fact.id == id)) id,
            },
          ),
        );
      } else {
        state = AsyncData(fresh);
      }
    } on MemoryFailure catch (failure) {
      if (generation != _generation) return;
      _lastFailure = failure;
      if (previous == null) {
        state = const AsyncData(MemoryInspectorError());
        return;
      }
      if (previousData == null) {
        state = const AsyncData(MemoryInspectorError());
        return;
      }
      if (failure.kind == MemoryFailureKind.offline &&
          previousData is MemoryInspectorPopulated) {
        state = AsyncData(
          MemoryInspectorOffline(
            facts: previousData.facts,
            scope: previousData.scope,
            pillarKey: previousData.pillarKey,
            query: previousData.query,
            total: previousData.total,
            facets: previousData.facets,
            budget: previousData.budget,
            stats: previousData.stats,
            selectedId: previousData.selectedId,
            history: previousData.history,
          ),
        );
        return;
      }
      state = AsyncData(previousData.copyWith(refreshing: false));
    }
  }

  /// Debounced server-side search (ui-ux-pro-max: debounced fetch).
  void search(String query) {
    _query = query.trim();
    _debounce?.cancel();
    _debounce = Timer(debounceDuration, () {
      unawaited(_refreshInline());
    });
  }

  /// Submits the current query immediately (keyboard submit).
  Future<void> searchNow(String query) {
    _query = query.trim();
    _debounce?.cancel();
    return _refreshInline();
  }

  /// Switches Current Truth vs Historical.
  Future<void> setScope(MemoryScope scope) {
    _scope = scope;
    _debounce?.cancel();
    return _refreshInline();
  }

  /// Filters by pillar (null = All).
  Future<void> setPillar(String? pillarKey) {
    _pillar = pillarKey;
    _debounce?.cancel();
    return _refreshInline();
  }

  /// Changes the ordering (e.g. `hybrid`, `recent`, `importance`).
  Future<void> setSort(String? sort) {
    _sort = sort;
    _debounce?.cancel();
    return _refreshInline();
  }

  /// Re-loads the snapshot preserving the active filter.
  Future<void> refresh() => _refreshInline();

  /// Loads the next page and appends it, preserving scroll and selection.
  Future<void> loadMore() async {
    final current = state.value;
    if (current is! MemoryInspectorData) return;
    if (!current.hasMore || current.loadingMore) return;
    final cursor = current.nextCursor;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final repository = await _repository();
      final page = await repository.loadSnapshot(
        query: _query,
        scope: _scope,
        pillarKey: _pillar,
        cursor: cursor,
        limit: pageSize,
        sort: _sort,
      );
      final latest = state.value;
      if (latest is! MemoryInspectorData) return;
      final seen = {for (final fact in latest.facts) fact.id};
      final merged = [
        ...latest.facts,
        for (final fact in page.facts)
          if (seen.add(fact.id)) fact,
      ];
      state = AsyncData(
        latest.copyWith(
          facts: merged,
          total: page.total < merged.length ? merged.length : page.total,
          nextCursor: page.nextCursor,
          clearNextCursor: page.nextCursor == null,
          facets: page.facets,
          budget: page.budget,
          loadingMore: false,
          refreshing: false,
        ),
      );
    } on MemoryFailure catch (failure) {
      _lastFailure = failure;
      final latest = state.value;
      if (latest is MemoryInspectorData) {
        state = AsyncData(latest.copyWith(loadingMore: false));
      }
    }
  }

  /// Selects a fact for the detail pane (null clears the selection).
  void select(String? id) {
    final current = state.value;
    if (current is! MemoryInspectorData) return;
    if (id == null) {
      state = AsyncData(
        current.copyWith(
          clearSelected: true,
          clearHistory: true,
          historyLoading: false,
          historyUnavailable: false,
        ),
      );
      return;
    }
    state = AsyncData(
      current.copyWith(
        selectedId: id,
        clearHistory: true,
        historyLoading: true,
        historyUnavailable: false,
      ),
    );
    unawaited(_loadHistory(id));
  }

  Future<void> _loadHistory(String id) async {
    try {
      final repository = await _repository();
      final history = await repository.loadHistory(id);
      final latest = state.value;
      if (latest is! MemoryInspectorData || latest.selectedId != id) return;
      state = AsyncData(
        latest.copyWith(
          history: history,
          historyLoading: false,
          historyUnavailable: false,
        ),
      );
    } on MemoryFailure catch (failure) {
      final latest = state.value;
      if (latest is! MemoryInspectorData || latest.selectedId != id) return;
      final unavailable = failure.unsupported;
      state = AsyncData(
        latest.copyWith(
          historyLoading: false,
          historyUnavailable: unavailable,
          clearHistory: true,
        ),
      );
      if (!unavailable) _lastFailure = failure;
    }
  }

  /// Enters or leaves bulk selection mode.
  void setBulkMode(bool enabled) {
    final current = state.value;
    if (current is! MemoryInspectorData) return;
    state = AsyncData(
      current.copyWith(
        bulkMode: enabled,
        bulkSelection: enabled ? current.bulkSelection : const <String>{},
      ),
    );
  }

  /// Toggles one fact in the bulk selection.
  void toggleBulkSelection(String id) {
    final current = state.value;
    if (current is! MemoryInspectorData) return;
    final next = <String>{...current.bulkSelection};
    if (!next.add(id)) next.remove(id);
    state = AsyncData(current.copyWith(bulkSelection: next));
  }

  /// Clears the bulk selection.
  void clearBulkSelection() {
    final current = state.value;
    if (current is! MemoryInspectorData) return;
    state = AsyncData(current.copyWith(bulkSelection: const <String>{}));
  }

  /// Runs a bulk action with a sequential fallback when the endpoint is absent.
  Future<MemoryActionOutcome> bulkAction(MemoryBulkAction action) async {
    final current = state.value;
    if (current is! MemoryInspectorData) return MemoryActionOutcome.failed;
    final ids = current.bulkSelection.toList(growable: false);
    if (ids.isEmpty) return MemoryActionOutcome.ok;
    final repository = await _repository();
    _lastFailure = null;
    try {
      try {
        await repository.bulkAction(ids: ids, action: action);
      } on MemoryFailure catch (failure) {
        if (!failure.unsupported) rethrow;
        for (final id in ids) {
          switch (action) {
            case MemoryBulkAction.pin:
              await repository.pinFact(id);
            case MemoryBulkAction.unpin:
              await repository.unpinFact(id);
            case MemoryBulkAction.delete:
              await repository.deleteFact(id);
          }
        }
      }
      final latest = state.value;
      if (latest is MemoryInspectorData) {
        state = AsyncData(
          latest.copyWith(
            bulkSelection: const <String>{},
            bulkMode: false,
          ),
        );
      }
      await _refreshInline();
      return MemoryActionOutcome.ok;
    } on MemoryFailure catch (failure) {
      _lastFailure = failure;
      return _outcomeFor(failure);
    }
  }

  MemoryActionOutcome _outcomeFor(MemoryFailure failure) {
    if (failure.coreBudget) {
      _applyBudgetFromFailure(failure);
      return MemoryActionOutcome.coreBudget;
    }
    if (failure.validation) return MemoryActionOutcome.validation;
    return MemoryActionOutcome.failed;
  }

  void _applyBudgetFromFailure(MemoryFailure failure) {
    final used = failure.usedTokens;
    final limit = failure.limitTokens;
    if (used == null && limit == null) return;
    final current = state.value;
    if (current is! MemoryInspectorData) return;
    state = AsyncData(
      current.copyWith(
        budget: MemoryBudget(
          usedTokens: used ?? current.budget.usedTokens,
          limitTokens: limit ?? current.budget.limitTokens,
        ),
      ),
    );
  }

  MemoryInspectorData? _replaceFact(MemoryFactView updated) {
    final current = state.value;
    if (current is! MemoryInspectorData) return null;
    final index = current.facts.indexWhere((fact) => fact.id == updated.id);
    if (index < 0) return current;
    final next = [...current.facts]..[index] = updated;
    final updatedState = current.copyWith(facts: next);
    state = AsyncData(updatedState);
    return updatedState;
  }

  /// Pins/unpins one fact.
  Future<MemoryActionOutcome> togglePin(MemoryFactView fact) async {
    final repository = await _repository();
    _lastFailure = null;
    try {
      final updated = fact.pinnedInCore
          ? await repository.unpinFact(fact.id)
          : await repository.pinFact(fact.id);
      _replaceFact(updated);
      await _refreshInline();
      return MemoryActionOutcome.ok;
    } on MemoryFailure catch (error) {
      _lastFailure = error;
      return _outcomeFor(error);
    }
  }

  /// Edits one fact's text, pillar and importance.
  Future<MemoryActionOutcome> editMemory({
    required MemoryFactView fact,
    required String text,
    required String? pillarKey,
    required String importance,
  }) async {
    final repository = await _repository();
    _lastFailure = null;
    try {
      final updated = await repository.editFact(
        id: fact.id,
        factText: text,
        pillarKey: pillarKey,
        clearPillar: pillarKey == null,
        importance: importance,
      );
      _replaceFact(updated);
      await _refreshInline();
      return MemoryActionOutcome.ok;
    } on MemoryFailure catch (error) {
      _lastFailure = error;
      return _outcomeFor(error);
    }
  }

  /// Deletes one fact optimistically; [restoreMemory] undoes it.
  Future<MemoryActionOutcome> deleteMemory(String id) async {
    final repository = await _repository();
    _lastFailure = null;
    MemoryInspectorData? before;
    MemoryFactView? removed;
    final current = state.value;
    if (current is MemoryInspectorData) {
      before = current;
      final index = current.facts.indexWhere((fact) => fact.id == id);
      if (index >= 0) removed = current.facts[index];
      final next = [
        for (final fact in current.facts)
          if (fact.id != id) fact,
      ];
      state = AsyncData(
        current.copyWith(
          facts: next,
          total: current.total > 0 ? current.total - 1 : 0,
          clearSelected: current.selectedId == id,
          clearHistory: current.selectedId == id,
          bulkSelection: {...current.bulkSelection}..remove(id),
          facets: _facetsWithout(current.facets, removed),
        ),
      );
    }
    try {
      await repository.deleteFact(id);
      return MemoryActionOutcome.ok;
    } on MemoryFailure catch (error) {
      _lastFailure = error;
      if (before != null) {
        state = AsyncData(before);
      }
      return _outcomeFor(error);
    }
  }

  MemoryFacets _facetsWithout(MemoryFacets facets, MemoryFactView? removed) {
    if (removed == null) return facets;
    final pillars = {...facets.pillars};
    final pillar = removed.pillarKey;
    if (pillar != null && pillars.containsKey(pillar)) {
      final count = pillars[pillar]!;
      pillars[pillar] = count > 0 ? count - 1 : 0;
    }
    final modalities = {...facets.modalities};
    final key = removed.sourceModality.wireValue;
    if (modalities.containsKey(key)) {
      final count = modalities[key]!;
      modalities[key] = count > 0 ? count - 1 : 0;
    }
    return MemoryFacets(pillars: pillars, modalities: modalities);
  }

  /// Restores a just-deleted fact (undo).
  Future<MemoryActionOutcome> restoreMemory(
    String id, {
    MemoryFactView? fallback,
  }) async {
    final repository = await _repository();
    _lastFailure = null;
    try {
      final restored = await repository.restoreFact(id);
      final current = state.value;
      if (current is MemoryInspectorData) {
        final fact = restored ?? fallback;
        if (fact != null && !current.facts.any((item) => item.id == fact.id)) {
          state = AsyncData(
            current.copyWith(
              facts: [fact, ...current.facts],
              total: current.total + 1,
            ),
          );
        }
      }
      await _refreshInline();
      return MemoryActionOutcome.ok;
    } on MemoryFailure catch (error) {
      _lastFailure = error;
      return _outcomeFor(error);
    }
  }
}
