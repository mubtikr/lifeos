/// Shared fakes and fixtures for the TASK-406 AI Memory Inspector suites.
///
/// Test-only: no production code imports this file.
library;

import 'package:lifeos_app/features/settings/memory_inspector/application/memory_inspector_controller.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_cache_store.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_gateway.dart';
import 'package:lifeos_app/features/settings/memory_inspector/data/memory_repository.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';

/// Fixed-state controller used by goldens and screen-state widget tests.
class FixedMemoryInspectorController extends MemoryInspectorController {
  /// Creates a controller always resolving to [value].
  FixedMemoryInspectorController(this.value);

  /// The fixed state.
  final MemoryInspectorState value;

  @override
  Future<MemoryInspectorState> build() async => value;
}

/// In-memory [MemoryCache].
class MemoryMemoryCache implements MemoryCache {
  /// Stored payloads.
  final Map<String, String> values = {};

  @override
  Future<String?> read(String suffix) async => values[suffix];

  @override
  Future<void> write(String suffix, String payload) async {
    values[suffix] = payload;
  }
}

/// In-memory [MemoryCache] whose writes always fail (best-effort cache).
class ThrowingMemoryCache implements MemoryCache {
  @override
  Future<String?> read(String suffix) async => null;

  @override
  Future<void> write(String suffix, String payload) async {
    throw StateError('cache write failed');
  }
}

/// Sample facts covering all seven modalities, two pinned, mixed AR/EN text.
List<MemoryFactView> sampleFacts() => const [
  MemoryFactView(
    id: 'fact-zakat',
    pillarKey: 'finance',
    factText: 'Zakat savings target is 20,000 EGP this year',
    importance: '0.9',
    validFrom: '2026-12-01T08:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.finance,
    participants: [],
    createdAt: '2026-12-01T08:00:00Z',
    pinnedInCore: true,
    memoryRank: '1.4521',
  ),
  MemoryFactView(
    id: 'fact-fajr',
    pillarKey: 'deen',
    factText:
        'Yesterday I found Fajr deep work keeps me calm — أحب العمل بعد الفجر',
    importance: '0.85',
    validFrom: '2026-12-02T05:10:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.chat,
    participants: ['Ali'],
    createdAt: '2026-12-02T05:10:00Z',
    pinnedInCore: true,
    memoryRank: '1.2204',
  ),
  MemoryFactView(
    id: 'fact-room',
    pillarKey: 'family',
    factText: 'Uncle Samir asked about the Q1 launch plan on the family call',
    importance: '0.7',
    validFrom: '2026-12-05T19:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.roomMic,
    participants: ['Uncle Samir', 'Mona'],
    createdAt: '2026-12-05T19:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.9801',
  ),
  MemoryFactView(
    id: 'fact-meeting',
    pillarKey: 'career',
    factText: 'Meeting decision: ship the MVP checkout flow before pricing',
    importance: '0.75',
    validFrom: '2026-12-06T11:30:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.callAudio,
    participants: ['Mostafa'],
    createdAt: '2026-12-06T11:30:00Z',
    pinnedInCore: false,
    memoryRank: '0.8710',
  ),
  MemoryFactView(
    id: 'fact-chess',
    pillarKey: 'growth',
    factText: 'Chess.com rapid rating climbed to 1420 after endgame drills',
    importance: '0.65',
    validFrom: '2026-12-08T21:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.mcpTool,
    participants: [],
    createdAt: '2026-12-08T21:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.7321',
  ),
  MemoryFactView(
    id: 'fact-glasses',
    pillarKey: 'health',
    factText: 'Smart glasses noted a late-night soda run',
    importance: '0.5',
    validFrom: '2026-12-09T23:40:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.smartGlasses,
    participants: [],
    createdAt: '2026-12-09T23:40:00Z',
    pinnedInCore: false,
    memoryRank: '0.5011',
  ),
  MemoryFactView(
    id: 'fact-telemetry',
    pillarKey: 'health',
    factText: 'Sleep averaged 6h 10m during the launch week',
    importance: '0.6',
    validFrom: '2026-12-10T06:00:00Z',
    validUntil: null,
    supersededBy: null,
    sourceModality: SourceModality.telemetry,
    participants: [],
    createdAt: '2026-12-10T06:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.4410',
  ),
];

/// Sample historical (superseded) facts.
List<MemoryFactView> sampleHistoricalFacts() => const [
  MemoryFactView(
    id: 'fact-old-salary',
    pillarKey: 'finance',
    factText: 'Old salary was 10,000 EGP',
    importance: '0.5',
    validFrom: '2026-01-01T08:00:00Z',
    validUntil: '2026-12-01T08:00:00Z',
    supersededBy: 'fact-new-salary-1234',
    sourceModality: SourceModality.chat,
    participants: [],
    createdAt: '2026-01-01T08:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.2101',
  ),
  MemoryFactView(
    id: 'fact-old-gym',
    pillarKey: 'health',
    factText: 'Gym plan was three evening sessions',
    importance: '0.4',
    validFrom: '2026-02-01T08:00:00Z',
    validUntil: '2026-12-02T08:00:00Z',
    supersededBy: 'fact-new-gym-5678',
    sourceModality: SourceModality.roomMic,
    participants: [],
    createdAt: '2026-02-01T08:00:00Z',
    pinnedInCore: false,
    memoryRank: '0.1102',
  ),
];

/// Sample populated Current Truth face.
MemoryInspectorPopulated samplePopulated() => MemoryInspectorPopulated(
  facts: sampleFacts(),
  scope: MemoryScope.current,
  pillarKey: null,
  query: '',
);

/// Sample populated Historical face.
MemoryInspectorPopulated sampleHistorical() => MemoryInspectorPopulated(
  facts: sampleHistoricalFacts(),
  scope: MemoryScope.historical,
  pillarKey: null,
  query: '',
);

/// Sample offline/cached face.
MemoryInspectorOffline sampleOffline() => MemoryInspectorOffline(
  facts: sampleFacts(),
  scope: MemoryScope.current,
  pillarKey: null,
  query: '',
);

/// Sample empty face (no facts at all).
MemoryInspectorPopulated sampleEmpty() => const MemoryInspectorPopulated(
  facts: [],
  scope: MemoryScope.current,
  pillarKey: null,
  query: '',
);

/// Sample no-results face (a query with zero matches).
MemoryInspectorPopulated sampleNoResults() => const MemoryInspectorPopulated(
  facts: [],
  scope: MemoryScope.current,
  pillarKey: null,
  query: 'zakat 2020',
);

/// In-memory [MemoryRepository] with recorded calls and failure switches.
class FakeMemoryRepository implements MemoryRepository {
  /// Creates the fake.
  FakeMemoryRepository({
    List<MemoryFactView>? facts,
    List<MemoryFactView>? historicalFacts,
    this.offline = false,
    this.loadFailure,
    this.coreBudgetOnPin = false,
    this.pinFailure,
    this.deleteFailure,
    this.editFailure,
  }) : facts = facts ?? sampleFacts(),
       historicalFacts = historicalFacts ?? sampleHistoricalFacts();

  /// Current truth rows.
  List<MemoryFactView> facts;

  /// Historical rows.
  List<MemoryFactView> historicalFacts;

  /// Whether loads resolve as the offline/cached face.
  bool offline;

  /// When set, [loadSnapshot] throws it.
  MemoryFailure? loadFailure;

  /// Optional page size cap to exercise pagination/cursors.
  int? paginationPageSize;

  /// Optional stats returned by [loadStats].
  MemoryStats? stats;

  /// Configured histories keyed by fact id.
  final Map<String, MemoryHistory> histories = {};

  /// When set, [loadHistory] throws it.
  MemoryFailure? historyFailure;

  /// When set, [restoreFact] throws it.
  MemoryFailure? restoreFailure;

  /// When set, [bulkAction] throws it.
  MemoryFailure? bulkFailure;

  /// Recorded restore calls.
  final List<String> restoreCalls = [];

  /// Recorded bulk calls.
  final List<String> bulkCalls = [];

  /// Soft-deleted facts available for restore.
  final Map<String, MemoryFactView> deletedFacts = {};

  /// Number of [loadSnapshot] calls.
  int loadCount = 0;

  /// Recorded filter combinations.
  final List<String> loadQueries = [];

  /// Recorded cursors passed to [loadSnapshot].
  final List<String?> loadCursors = [];

  /// When true, pin throws a core-budget failure.
  bool coreBudgetOnPin;

  /// When set, pin exceeds budget failure throws it.
  MemoryFailure? pinFailure;

  /// When set, delete throws it.
  MemoryFailure? deleteFailure;

  /// When set, edit throws it.
  MemoryFailure? editFailure;

  /// Recorded pin calls.
  final List<String> pinCalls = [];

  /// Recorded edit calls.
  final List<Map<String, Object?>> editCalls = [];

  /// Recorded delete calls.
  final List<String> deleteCalls = [];

  @override
  Future<InspectorSnapshot> loadSnapshot({
    required MemoryScope scope,
    String query = '',
    String? pillarKey,
    String? cursor,
    int limit = 20,
    String? sort,
  }) async {
    loadCount += 1;
    loadQueries.add('${scope.wireValue}:${pillarKey ?? 'all'}:$query');
    loadCursors.add(cursor);
    final failure = loadFailure;
    if (failure != null) throw failure;
    final source = scope == MemoryScope.historical ? historicalFacts : facts;
    final filtered = [
      for (final fact in source)
        if (pillarKey == null || fact.pillarKey == pillarKey)
          if (query.trim().isEmpty ||
              fact.factText.toLowerCase().contains(query.trim().toLowerCase()))
            fact,
    ];
    final pageSize = paginationPageSize;
    if (pageSize == null) {
      return InspectorSnapshot(
        facts: filtered,
        scope: scope,
        pillarKey: pillarKey,
        query: query,
        offline: offline,
        total: filtered.length,
        facets: _facetsFor(filtered),
      );
    }
    final offset = int.tryParse(cursor ?? '') ?? 0;
    final end = (offset + pageSize).clamp(0, filtered.length);
    final page = offset >= filtered.length
        ? const <MemoryFactView>[]
        : filtered.sublist(offset, end);
    return InspectorSnapshot(
      facts: page,
      scope: scope,
      pillarKey: pillarKey,
      query: query,
      offline: offline,
      nextCursor: end < filtered.length ? '$end' : null,
      total: filtered.length,
      facets: _facetsFor(filtered),
    );
  }

  MemoryFacets _facetsFor(List<MemoryFactView> rows) {
    final pillars = <String, int>{};
    final modalities = <String, int>{};
    for (final fact in rows) {
      final pillar = fact.pillarKey;
      if (pillar != null) pillars[pillar] = (pillars[pillar] ?? 0) + 1;
      final modality = fact.sourceModality.wireValue;
      modalities[modality] = (modalities[modality] ?? 0) + 1;
    }
    return MemoryFacets(pillars: pillars, modalities: modalities);
  }

  @override
  Future<MemoryFactView> fetchFact(String id) async {
    final failure = loadFailure;
    if (failure != null) throw failure;
    for (final fact in [...facts, ...historicalFacts]) {
      if (fact.id == id) return fact;
    }
    throw const MemoryFailure('missing fact');
  }

  @override
  Future<MemoryHistory> loadHistory(String id) async {
    final failure = historyFailure;
    if (failure != null) throw failure;
    return histories[id] ?? const MemoryHistory();
  }

  @override
  Future<MemoryStats?> loadStats() async => stats;

  @override
  Future<MemoryFactView> pinFact(String id) async {
    pinCalls.add('pin:$id');
    final failure = pinFailure;
    if (failure != null) throw failure;
    if (coreBudgetOnPin) {
      throw const MemoryFailure('budget', coreBudget: true);
    }
    final updated = _flipPin(id, true);
    return updated;
  }

  @override
  Future<MemoryFactView> unpinFact(String id) async {
    pinCalls.add('unpin:$id');
    final failure = pinFailure;
    if (failure != null) throw failure;
    return _flipPin(id, false);
  }

  MemoryFactView _flipPin(String id, bool pinned) {
    final index = facts.indexWhere((fact) => fact.id == id);
    final updated = facts[index].copyWithPinned(pinned);
    facts = [...facts]..[index] = updated;
    return updated;
  }

  @override
  Future<MemoryFactView> editFact({
    required String id,
    String? factText,
    String? pillarKey,
    bool clearPillar = false,
    String? importance,
  }) async {
    editCalls.add({
      'id': id,
      'fact_text': factText,
      'pillar_key': pillarKey,
      'clear_pillar': clearPillar,
      'importance': importance,
    });
    final failure = editFailure;
    if (failure != null) throw failure;
    final index = facts.indexWhere((fact) => fact.id == id);
    final updated = facts[index].copyWithEdit(
      text: factText ?? facts[index].factText,
      pillar: clearPillar ? null : (pillarKey ?? facts[index].pillarKey),
      editedImportance: importance ?? facts[index].importance,
    );
    facts = [...facts]..[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteFact(String id) async {
    deleteCalls.add(id);
    final failure = deleteFailure;
    if (failure != null) throw failure;
    for (final fact in facts) {
      if (fact.id == id) deletedFacts[id] = fact;
    }
    facts = [
      for (final fact in facts)
        if (fact.id != id) fact,
    ];
  }

  @override
  Future<MemoryFactView?> restoreFact(String id) async {
    restoreCalls.add(id);
    final failure = restoreFailure;
    if (failure != null) throw failure;
    final restored = deletedFacts.remove(id);
    if (restored == null) return null;
    if (!facts.any((fact) => fact.id == id)) {
      facts = [restored, ...facts];
    }
    return restored;
  }

  @override
  Future<void> bulkAction({
    required List<String> ids,
    required MemoryBulkAction action,
  }) async {
    bulkCalls.add('${action.wireValue}:${ids.join(',')}');
    final failure = bulkFailure;
    if (failure != null) throw failure;
    for (final id in ids) {
      final index = facts.indexWhere((fact) => fact.id == id);
      switch (action) {
        case MemoryBulkAction.pin:
          if (index >= 0) {
            facts = [...facts]..[index] = facts[index].copyWithPinned(true);
          }
        case MemoryBulkAction.unpin:
          if (index >= 0) {
            facts = [...facts]..[index] = facts[index].copyWithPinned(false);
          }
        case MemoryBulkAction.delete:
          if (index >= 0) {
            deletedFacts[id] = facts[index];
            facts = [
              for (final fact in facts)
                if (fact.id != id) fact,
            ];
          }
      }
    }
  }
}

/// In-memory [MemoryGateway] recording every call (repository tests).
class FakeMemoryGateway implements MemoryGateway {
  /// Creates the fake gateway.
  FakeMemoryGateway({List<MemoryFactView>? facts})
    : facts = facts ?? sampleFacts();

  /// Facts returned by [fetchFacts].
  List<MemoryFactView> facts;

  /// When set, reads throw it.
  MemoryFailure? readFailure;

  /// Recorded calls.
  final List<String> calls = [];

  void _maybeFail() {
    final failure = readFailure;
    if (failure != null) throw failure;
  }

  @override
  Future<InspectorSnapshot> fetchFacts({
    required MemoryScope scope,
    String? query,
    String? pillarKey,
    String? cursor,
    int limit = 20,
    String? sort,
  }) async {
    calls.add('fetch:${scope.wireValue}:${pillarKey ?? 'all'}:${query ?? ''}');
    _maybeFail();
    return InspectorSnapshot(
      facts: facts,
      scope: scope,
      pillarKey: pillarKey,
      query: query ?? '',
      offline: false,
    );
  }

  @override
  Future<MemoryFactView> fetchFact(String id) async {
    calls.add('get:$id');
    _maybeFail();
    return sampleFacts().first;
  }

  @override
  Future<MemoryHistory> fetchHistory(String id) async {
    calls.add('history:$id');
    _maybeFail();
    return const MemoryHistory();
  }

  @override
  Future<MemoryStats> fetchStats() async {
    calls.add('stats');
    _maybeFail();
    return const MemoryStats();
  }

  @override
  Future<MemoryFactView?> restoreFact(String id) async {
    calls.add('restore:$id');
    _maybeFail();
    return sampleFacts().first;
  }

  @override
  Future<void> bulkAction({
    required List<String> ids,
    required MemoryBulkAction action,
  }) async {
    calls.add('bulk:${action.wireValue}:${ids.join(',')}');
    _maybeFail();
  }

  @override
  Future<MemoryFactView> pinFact(String id) async {
    calls.add('pin:$id');
    _maybeFail();
    return sampleFacts().first;
  }

  @override
  Future<MemoryFactView> unpinFact(String id) async {
    calls.add('unpin:$id');
    _maybeFail();
    return sampleFacts().first;
  }

  @override
  Future<MemoryFactView> editFact({
    required String id,
    String? factText,
    String? pillarKey,
    bool clearPillar = false,
    String? importance,
  }) async {
    calls.add('edit:$id');
    _maybeFail();
    return sampleFacts().first;
  }

  @override
  Future<void> deleteFact(String id) async {
    calls.add('delete:$id');
    _maybeFail();
  }
}
