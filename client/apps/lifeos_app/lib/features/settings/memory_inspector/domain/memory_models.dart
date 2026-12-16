/// Domain views, enums and pure helpers for the AI Memory Inspector feature
/// (TASK-406; Doc 04 §5, Doc 07 §6.5).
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
  };

  /// Human-friendly short date (`YYYY-MM-DD`) from an RFC 3339 instant.
  static String shortDate(String rfc3339) {
    if (rfc3339.length >= 10) return rfc3339.substring(0, 10);
    return rfc3339;
  }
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
  });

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

  /// True when there are no facts at all.
  bool get isEmpty => facts.isEmpty;
}
