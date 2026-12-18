/// Domain views, enums and pure helpers for the AI Memory Inspector feature
/// (TASK-406; Doc 04 §5, Doc 07 §6.5; T-W7-02 envelope + history models).
///
/// Views keep the encrypted cache JSON round-trip in one place; DTO parsing
/// lives in the gateway so the domain never imports the generated client.
library;

import 'package:meta/meta.dart';

/// Source provenance modalities stored in `memory_facts.source_modality`
/// (Doc 04 §5.9; backend `domain/src/memory/fact.rs` wire strings).
enum SourceModality {
  /// Typed chat conversation.
  chat('chat'),

  /// Room microphone ambient capture.
  roomMic('room_mic'),

  /// Call audio distillation (rendered under the Meeting pill label).
  callAudio('call_audio'),

  /// Smart glasses second-brain capture.
  smartGlasses('smart_glasses'),

  /// MCP tool finding (Chess MCP, …).
  mcpTool('mcp_tool'),

  /// Passive device telemetry.
  telemetry('telemetry'),

  /// Finance ledger event.
  finance('finance');

  const SourceModality(this.wireValue);

  /// Wire string accepted by `GET /api/v1/memory/facts`.
  final String wireValue;

  /// Parses the wire string, or null when unknown.
  static SourceModality? tryParse(String raw) {
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// The inspector's valid-time scope filter: Current Truth vs Historical.
enum MemoryScope {
  /// Current truth (`valid_until IS NULL`, backend default).
  current('current'),

  /// Historical / superseded facts (`valid_until IS NOT NULL`).
  historical('historical');

  const MemoryScope(this.wireValue);

  /// Wire string sent as `scope`.
  final String wireValue;
}

/// Bulk actions offered on the desktop master-detail list.
enum MemoryBulkAction {
  /// Pin every selected fact to the core block.
  pin('pin'),

  /// Unpin every selected fact.
  unpin('unpin'),

  /// Soft-delete every selected fact (restorable via undo).
  delete('delete');

  const MemoryBulkAction(this.wireValue);

  /// Wire string for `POST /api/v1/memory/facts/bulk`.
  final String wireValue;
}

/// The seven life pillars the filter row offers (backend
/// `identity/pillar.rs` wire keys).
const List<String> memoryPillars = [
  'deen',
  'business',
  'career',
  'health',
  'finance',
  'family',
  'growth',
];

/// One stored memory fact as shown by the inspector.
@immutable
class MemoryFactView {
  /// Creates a fact view.
  const MemoryFactView({
    required this.id,
    required this.pillarKey,
    required this.factText,
    required this.importance,
    required this.validFrom,
    required this.validUntil,
    required this.supersededBy,
    required this.sourceModality,
    required this.participants,
    required this.createdAt,
    required this.pinnedInCore,
    this.memoryRank,
    this.sourceExcerpt,
    this.sourceTitle,
    this.sourceDeviceName,
  });

  /// Restores a cached view.
  factory MemoryFactView.fromJson(Map<String, Object?> json) => MemoryFactView(
    id: (json['id'] as String?) ?? '',
    pillarKey: json['pillar_key'] as String?,
    factText: (json['fact_text'] as String?) ?? '',
    importance: (json['importance'] as String?) ?? '0.5',
    validFrom: (json['valid_from'] as String?) ?? '',
    validUntil: json['valid_until'] as String?,
    supersededBy: json['superseded_by'] as String?,
    sourceModality:
        SourceModality.tryParse(
          (json['source_modality'] as String?) ?? '',
        ) ??
        SourceModality.chat,
    participants: [
      for (final participant in (json['participants'] as List?) ?? const [])
        if (participant is String) participant,
    ],
    createdAt: (json['created_at'] as String?) ?? '',
    pinnedInCore: (json['pinned_in_core'] as bool?) ?? false,
    memoryRank: json['memory_rank'] as String?,
    sourceExcerpt: json['source_excerpt'] as String?,
    sourceTitle: json['source_title'] as String?,
    sourceDeviceName: json['source_device_name'] as String?,
  );

  /// Primary key.
  final String id;

  /// Optional pillar key (`deen`, `finance`, …).
  final String? pillarKey;

  /// Fact content.
  final String factText;

  /// Importance decimal string in 0..1.
  final String importance;

  /// RFC 3339 valid-time start.
  final String validFrom;

  /// RFC 3339 valid-time end, null for current truth.
  final String? validUntil;

  /// Successor fact id when superseded.
  final String? supersededBy;

  /// Provenance modality.
  final SourceModality sourceModality;

  /// Participants of the captured moment.
  final List<String> participants;

  /// RFC 3339 creation instant.
  final String createdAt;

  /// True when pinned inside the Tier-1 core persona block.
  final bool pinnedInCore;

  /// Weighted hybrid rank decimal string (list/search hits only).
  final String? memoryRank;

  /// Provenance excerpt (T-API-02 M10).
  final String? sourceExcerpt;

  /// Provenance source title, e.g. conversation title (M10).
  final String? sourceTitle;

  /// Provenance source device name (M10).
  final String? sourceDeviceName;

  /// True when superseded (`valid_until IS NOT NULL`).
  bool get isHistorical => validUntil != null;

  /// Returns a copy with the pin flag updated.
  MemoryFactView copyWithPinned(bool pinned) => MemoryFactView(
    id: id,
    pillarKey: pillarKey,
    factText: factText,
    importance: importance,
    validFrom: validFrom,
    validUntil: validUntil,
    supersededBy: supersededBy,
    sourceModality: sourceModality,
    participants: participants,
    createdAt: createdAt,
    pinnedInCore: pinned,
    memoryRank: memoryRank,
    sourceExcerpt: sourceExcerpt,
    sourceTitle: sourceTitle,
    sourceDeviceName: sourceDeviceName,
  );

  /// Returns a copy with locally edited fields.
  MemoryFactView copyWithEdit({
    required String text,
    required String? pillar,
    required String editedImportance,
  }) => MemoryFactView(
    id: id,
    pillarKey: pillar,
    factText: text,
    importance: editedImportance,
    validFrom: validFrom,
    validUntil: validUntil,
    supersededBy: supersededBy,
    sourceModality: sourceModality,
    participants: participants,
    createdAt: createdAt,
    pinnedInCore: pinnedInCore,
    memoryRank: memoryRank,
    sourceExcerpt: sourceExcerpt,
    sourceTitle: sourceTitle,
    sourceDeviceName: sourceDeviceName,
  );

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'id': id,
    if (pillarKey != null) 'pillar_key': pillarKey,
    'fact_text': factText,
    'importance': importance,
    'valid_from': validFrom,
    if (validUntil != null) 'valid_until': validUntil,
    if (supersededBy != null) 'superseded_by': supersededBy,
    'source_modality': sourceModality.wireValue,
    'participants': participants,
    'created_at': createdAt,
    'pinned_in_core': pinnedInCore,
    if (memoryRank != null) 'memory_rank': memoryRank,
    if (sourceExcerpt != null) 'source_excerpt': sourceExcerpt,
    if (sourceTitle != null) 'source_title': sourceTitle,
    if (sourceDeviceName != null) 'source_device_name': sourceDeviceName,
  };

  /// Human-friendly short date (`YYYY-MM-DD`) from an RFC 3339 instant.
  static String shortDate(String rfc3339) {
    if (rfc3339.length >= 10) return rfc3339.substring(0, 10);
    return rfc3339;
  }
}

/// Facet counts returned alongside the facts envelope (T-API-02 M1).
@immutable
class MemoryFacets {
  /// Creates facets.
  const MemoryFacets({
    this.pillars = const {},
    this.modalities = const {},
  });

  /// Parses tolerant `facets:{pillars:{},modalities:{}}`.
  factory MemoryFacets.fromJson(Object? raw) {
    if (raw is! Map) return const MemoryFacets();
    Map<String, int> counts(Object? value) {
      final result = <String, int>{};
      if (value is Map) {
        for (final entry in value.entries) {
          final v = entry.value;
          if (v is num) result[entry.key.toString()] = v.toInt();
        }
      }
      return result;
    }

    return MemoryFacets(
      pillars: counts(raw['pillars'] ?? raw['pillar_counts']),
      modalities: counts(raw['modalities'] ?? raw['modality_counts']),
    );
  }

  /// Count per pillar key.
  final Map<String, int> pillars;

  /// Count per modality wire key.
  final Map<String, int> modalities;

  /// Total facts per modality sum (fallback).
  int get modalityTotal => modalities.values.fold(0, (a, b) => a + b);

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'pillars': pillars,
    'modalities': modalities,
  };
}

/// Core persona token budget (T-API-02 M1 `core_budget` / M6 / M7).
@immutable
class MemoryBudget {
  /// Creates a budget.
  const MemoryBudget({this.usedTokens = 0, this.limitTokens = 0});

  /// Parses tolerant `{used_tokens, limit_tokens}`.
  factory MemoryBudget.fromJson(Object? raw) => MemoryBudget(
    usedTokens: _intFrom(raw, const ['used_tokens', 'used']),
    limitTokens: _intFrom(raw, const ['limit_tokens', 'limit']),
  );

  /// Tokens currently pinned.
  final int usedTokens;

  /// Token limit of the core block (0 when unknown).
  final int limitTokens;

  /// True when a limit is known and fully consumed.
  bool get isFull => limitTokens > 0 && usedTokens >= limitTokens;

  /// Fill fraction 0..1 (0 when the limit is unknown).
  double get fraction =>
      limitTokens <= 0 ? 0 : (usedTokens / limitTokens).clamp(0, 1);

  /// Returns a copy with the given fields replaced.
  MemoryBudget copyWith({int? usedTokens, int? limitTokens}) => MemoryBudget(
    usedTokens: usedTokens ?? this.usedTokens,
    limitTokens: limitTokens ?? this.limitTokens,
  );

  /// Serializes for the cache / state.
  Map<String, Object?> toJson() => {
    'used_tokens': usedTokens,
    'limit_tokens': limitTokens,
  };
}

/// `GET /api/v1/memory/stats` payload (T-API-02 M7).
@immutable
class MemoryStats {
  /// Creates stats.
  const MemoryStats({
    this.totalFacts = 0,
    this.currentCount = 0,
    this.historicalCount = 0,
    this.pinnedCount = 0,
    this.budget = const MemoryBudget(),
    this.lastUpdatedAt,
    this.pillarCounts = const {},
    this.modalityCounts = const {},
  });

  /// Parses the stats body tolerantly.
  factory MemoryStats.fromJson(Map<String, Object?> json) {
    Map<String, int> counts(Object? value) {
      final result = <String, int>{};
      if (value is Map) {
        for (final entry in value.entries) {
          final v = entry.value;
          if (v is num) result[entry.key.toString()] = v.toInt();
        }
      }
      return result;
    }

    return MemoryStats(
      totalFacts: _intFrom(json, const ['total_facts', 'total']),
      currentCount: _intFrom(json, const ['current_count']),
      historicalCount: _intFrom(json, const ['historical_count']),
      pinnedCount: _intFrom(json, const ['pinned_count']),
      budget: MemoryBudget(
        usedTokens: _intFrom(
          json,
          const ['core_tokens_used', 'used_tokens'],
        ),
        limitTokens: _intFrom(
          json,
          const ['core_tokens_limit', 'limit_tokens'],
        ),
      ),
      lastUpdatedAt: json['last_updated_at'] as String?,
      pillarCounts: counts(json['pillar_counts']),
      modalityCounts: counts(json['modality_counts']),
    );
  }

  /// Total facts across current + historical.
  final int totalFacts;

  /// Current truth count.
  final int currentCount;

  /// Historical count.
  final int historicalCount;

  /// Pinned count.
  final int pinnedCount;

  /// Core token budget.
  final MemoryBudget budget;

  /// Last update instant (ISO-8601).
  final String? lastUpdatedAt;

  /// Count per pillar.
  final Map<String, int> pillarCounts;

  /// Count per modality wire key.
  final Map<String, int> modalityCounts;
}

/// One node in a fact's supersession chain (T-API-02 M3).
@immutable
class MemoryHistoryEntry {
  /// Creates a history entry.
  const MemoryHistoryEntry({
    required this.id,
    required this.factText,
    this.validFrom,
    this.validUntil,
    this.relation,
  });

  /// Parses a chain node tolerantly.
  factory MemoryHistoryEntry.fromJson(Map<String, Object?> json) =>
      MemoryHistoryEntry(
        id: (json['id'] ?? '').toString(),
        factText: (json['fact_text'] ?? json['text'] ?? '').toString(),
        validFrom: json['valid_from'] as String?,
        validUntil: json['valid_until'] as String?,
        relation: json['relation'] as String?,
      );

  /// Fact id.
  final String id;

  /// Readable fact text (never render the raw id).
  final String factText;

  /// Valid-time start.
  final String? validFrom;

  /// Valid-time end.
  final String? validUntil;

  /// Relation label (`supersedes`, `superseded_by`, `current`, …).
  final String? relation;
}

/// Supersession chain + direct links for one fact (T-API-02 M3).
@immutable
class MemoryHistory {
  /// Creates a history.
  const MemoryHistory({
    this.chain = const [],
    this.supersedes,
    this.supersededBy,
  });

  /// Parses the history body tolerantly.
  factory MemoryHistory.fromJson(Map<String, Object?> json) {
    final rawChain = json['chain'];
    final entries = <MemoryHistoryEntry>[];
    if (rawChain is List) {
      for (final item in rawChain) {
        if (item is Map) {
          entries.add(
            MemoryHistoryEntry.fromJson(Map<String, Object?>.from(item)),
          );
        }
      }
    }
    return MemoryHistory(
      chain: entries,
      supersedes: json['supersedes']?.toString(),
      supersededBy: json['superseded_by']?.toString(),
    );
  }

  /// Ordered chain of facts.
  final List<MemoryHistoryEntry> chain;

  /// Id of the fact this one superseded, if any.
  final String? supersedes;

  /// Id of the newer fact replacing this one, if any.
  final String? supersededBy;
}

/// One inspector snapshot: the fact list plus the active filter.
@immutable
class InspectorSnapshot {
  /// Creates a snapshot.
  const InspectorSnapshot({
    required this.facts,
    required this.scope,
    required this.pillarKey,
    required this.query,
    required this.offline,
    this.nextCursor,
    int? total,
    this.facets = const MemoryFacets(),
    this.budget = const MemoryBudget(),
  }) : total = total ?? facts.length;

  /// Facts in backend order (hybrid rank or recency).
  final List<MemoryFactView> facts;

  /// Active valid-time scope.
  final MemoryScope scope;

  /// Active pillar filter, null for All.
  final String? pillarKey;

  /// Active search query ('' when listing).
  final String query;

  /// True when served from the encrypted cache.
  final bool offline;

  /// Opaque cursor for the next page, null when the page is the last.
  final String? nextCursor;

  /// Total matching facts across all pages.
  final int total;

  /// Facet counts from the envelope.
  final MemoryFacets facets;

  /// Core token budget from the envelope.
  final MemoryBudget budget;

  /// True when there are no facts at all.
  bool get isEmpty => facts.isEmpty;

  /// True when another page can be loaded.
  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;
}

int _intFrom(Object? raw, List<String> keys) {
  if (raw is Map) {
    for (final key in keys) {
      final value = raw[key];
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
  }
  return 0;
}

final _digitPattern = RegExp('[0-9٠-٩۰-۹]');

/// Normalizes Arabic-Indic (`٠–٩`) and Extended Arabic-Indic (`۰–۹`) digits
/// plus the Arabic decimal separator (`٫`) to ASCII.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + rune - 0x0660);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + rune - 0x06F0);
    } else if (rune == 0x066B) {
      buffer.write('.');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Parses a user-typed importance into the backend's `0..1` decimal string.
///
/// Accepts:
/// - fractions `0`–`1` with a decimal point (`0.95`, `٠٫٩٥`),
/// - percentages `0`–`100` (`95`, `٩٥`, `95%`, `١٠٠٪`),
/// - optional surrounding whitespace and a `%`/`٪` suffix.
///
/// Returns `null` for empty, non-numeric or out-of-range input.
String? parseImportanceInput(String raw) {
  var text = normalizeDigits(raw).trim();
  if (text.isEmpty) return null;
  while (text.endsWith('%') || text.endsWith('٪')) {
    text = text.substring(0, text.length - 1).trim();
  }
  if (text.isEmpty) return null;
  if (!_digitPattern.hasMatch(text)) return null;
  final hasFraction = text.contains('.');
  final value = double.tryParse(text);
  if (value == null || value.isNaN || value.isInfinite) return null;
  double fraction;
  if (hasFraction) {
    if (value < 0 || value > 1) return null;
    fraction = value;
  } else {
    // Bare integers are read as percentages (0–100).
    if (value < 0 || value > 100) return null;
    fraction = value / 100;
  }
  fraction = fraction.clamp(0, 1);
  return _formatFraction(fraction);
}

String _formatFraction(double value) {
  var text = value.toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text;
}

/// Formats a stored `0..1` decimal string as a percentage integer string
/// (used to pre-fill the edit field and the importance meta tag).
String importancePercentValue(String importanceDecimal) {
  final value = double.tryParse(importanceDecimal) ?? 0.5;
  return (value * 100).round().clamp(0, 100).toString();
}
