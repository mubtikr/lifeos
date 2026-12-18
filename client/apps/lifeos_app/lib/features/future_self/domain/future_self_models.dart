/// Domain views and pure helpers for the Future Self Coach feature
/// (TASK-404; Doc 04 §3, Doc 07 §6.4; extended for T-P2-02 / T-W5-02 / T-W5-03).
///
/// Keeps the encrypted cache JSON round-trip in one place; DTO parsing lives
/// in the gateway so the domain never imports the generated client.
library;

import 'dart:math';

import 'package:meta/meta.dart';

/// The seven LifeOS pillars in canonical display order.
const List<String> futureSelfPillars = [
  'deen',
  'business',
  'career',
  'health',
  'finance',
  'family',
  'growth',
];

/// Generates a v4 UUID for locally-created goals and idempotency keys.
String newFutureSelfId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int start, int end) => [
    for (var i = start; i < end; i++)
      bytes[i].toRadixString(16).padLeft(2, '0'),
  ].join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}

/// Parses an ISO-8601 timestamp or civil date string tolerantly.
DateTime? parseFutureSelfDate(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is num) {
    // Unix seconds or milliseconds.
    final raw = value.abs() > 100000000000
        ? value.toInt()
        : value.toInt() * 1000;
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return DateTime.tryParse(trimmed);
  }
  return null;
}

String? _firstString(Map<String, Object?> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

DateTime? _firstDate(Map<String, Object?> json, List<String> keys) {
  for (final key in keys) {
    final parsed = parseFutureSelfDate(json[key]);
    if (parsed != null) return parsed;
  }
  return null;
}

/// One node of the Goal Tree (`GET /api/v1/identity/goals` → `GoalDto`).
@immutable
class GoalNode {
  /// Creates a goal node.
  const GoalNode({
    required this.id,
    required this.title,
    required this.pillarKey,
    required this.hierarchyLevel,
    this.parentId,
    this.metricCurrent,
    this.metricTarget,
  });

  /// Restores a cached node.
  factory GoalNode.fromJson(Map<String, Object?> json) => GoalNode(
    id: (json['id'] as String?) ?? '',
    title: (json['title'] as String?) ?? '',
    pillarKey: (json['pillar_key'] as String?) ?? '',
    hierarchyLevel: (json['hierarchy_level'] as num?)?.toInt() ?? 0,
    parentId: json['parent_id'] as String?,
    metricCurrent: json['metric_current'] as String?,
    metricTarget: json['metric_target'] as String?,
  );

  /// Primary key.
  final String id;

  /// Goal title.
  final String title;

  /// Pillar key (`deen`, `business`, `career`, `health`, `finance`,
  /// `family`, `growth`).
  final String pillarKey;

  /// `0` vision, `1` mission, `2` Boss Fight, `3` Daily Lever.
  final int hierarchyLevel;

  /// Optional parent goal id.
  final String? parentId;

  /// Current metric value as a decimal string.
  final String? metricCurrent;

  /// Target metric value as a decimal string.
  final String? metricTarget;

  /// True when the goal shows a `current / target` metric line.
  bool get hasMetric =>
      (metricCurrent ?? '').trim().isNotEmpty &&
      (metricTarget ?? '').trim().isNotEmpty;

  /// Progress ratio (`0..1`) when both metric values parse as numbers.
  double? get metricProgress {
    if (!hasMetric) return null;
    final current = double.tryParse(metricCurrent!.trim());
    final target = double.tryParse(metricTarget!.trim());
    if (current == null || target == null || target <= 0) return null;
    return (current / target).clamp(0.0, 1.0);
  }

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'pillar_key': pillarKey,
    'hierarchy_level': hierarchyLevel,
    if (parentId != null) 'parent_id': parentId,
    if (metricCurrent != null) 'metric_current': metricCurrent,
    if (metricTarget != null) 'metric_target': metricTarget,
  };

  /// Display label for the goal metric.
  String get metricLabel => '$metricCurrent / $metricTarget';
}

/// North Star payload: Vision, Anti-Vision and the Goal Tree.
@immutable
class FutureSelfSnapshot {
  /// Creates a snapshot.
  const FutureSelfSnapshot({
    required this.antiVision,
    required this.visionStatements,
    required this.goals,
    this.visionByPillar = const {},
    this.identityStatements = const [],
    this.activeSeasonName = '',
    this.chronotypePreset,
    this.realityAudit = const {},
  });

  /// Restores a cached snapshot.
  factory FutureSelfSnapshot.fromJson(Map<String, Object?> json) {
    final rawVision = json['vision_by_pillar'];
    final visionByPillar = <String, String>{
      if (rawVision is Map)
        for (final entry in rawVision.entries)
          if (entry.key is String &&
              entry.value is String &&
              (entry.value as String).trim().isNotEmpty)
            entry.key as String: (entry.value as String).trim(),
    };
    final statements = [
      for (final item in (json['vision_statements'] as List?) ?? const [])
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
    final rawAudit = json['reality_audit'];
    return FutureSelfSnapshot(
      antiVision: (json['anti_vision'] as String?) ?? '',
      visionStatements: statements.isNotEmpty
          ? statements
          : visionByPillar.values.toList(growable: false),
      goals: [
        for (final item in (json['goals'] as List?) ?? const [])
          if (item is Map) GoalNode.fromJson(item.cast<String, Object?>()),
      ],
      visionByPillar: visionByPillar,
      identityStatements: [
        for (final item in (json['identity_statements'] as List?) ?? const [])
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ],
      activeSeasonName: (json['active_season_name'] as String?) ?? '',
      chronotypePreset: json['chronotype_preset'] as String?,
      realityAudit: rawAudit is Map
          ? rawAudit.cast<String, Object?>()
          : const {},
    );
  }

  /// Anti-Vision narrative from the identity profile.
  final String antiVision;

  /// Pillar Vision statements from the identity profile.
  final List<String> visionStatements;

  /// Goals ordered from vision down to daily levers.
  final List<GoalNode> goals;

  /// Vision keyed by pillar (`deen`, `business`, ...) when the API supplied a
  /// structured profile.
  final Map<String, String> visionByPillar;

  /// Identity statements ("I am …") from the identity profile.
  final List<String> identityStatements;

  /// Active season name, when set.
  final String activeSeasonName;

  /// Chronotype preset preserved across profile edits.
  final String? chronotypePreset;

  /// Raw reality-audit map preserved so profile edits can PUT it back intact.
  final Map<String, Object?> realityAudit;

  /// True when nothing has been written yet (the Empty face).
  bool get isEmpty =>
      antiVision.trim().isEmpty &&
      visionStatements.isEmpty &&
      goals.isEmpty &&
      visionByPillar.isEmpty &&
      identityStatements.isEmpty;

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'anti_vision': antiVision,
    'vision_statements': visionStatements,
    'goals': [for (final goal in goals) goal.toJson()],
    if (visionByPillar.isNotEmpty) 'vision_by_pillar': visionByPillar,
    if (identityStatements.isNotEmpty)
      'identity_statements': identityStatements,
    if (activeSeasonName.isNotEmpty) 'active_season_name': activeSeasonName,
    if (chronotypePreset != null) 'chronotype_preset': chronotypePreset,
    if (realityAudit.isNotEmpty) 'reality_audit': realityAudit,
  };
}

/// One pillar momentum line inside a Weekly Scorecard card.
@immutable
class PillarMomentumView {
  /// Creates a momentum line.
  const PillarMomentumView({required this.pillar, required this.momentum});

  /// Pillar key.
  final String pillar;

  /// Momentum percentage (`0..100`).
  final double momentum;
}

/// One day thumbnail inside a Weekly Scorecard memory strip.
@immutable
class MemoryDayView {
  /// Creates a day thumbnail.
  const MemoryDayView({
    required this.date,
    this.sentence = '',
    this.hasPhoto = false,
    this.photoUrl,
  });

  /// Restores a cached day thumbnail.
  factory MemoryDayView.fromJson(Map<String, Object?> json) {
    final rawDate = parseFutureSelfDate(json['date'] ?? json['day']);
    final sentence =
        _firstString(json, const ['sentence', 'text', 'memory']) ?? '';
    final url = _firstString(json, const [
      'photo_url',
      'photoUrl',
      'photo_signed_url',
      'signed_url',
      'thumbnail_url',
    ]);
    final explicitPhoto = json['has_photo'];
    return MemoryDayView(
      date: rawDate ?? DateTime(1970),
      sentence: sentence,
      hasPhoto: explicitPhoto is bool ? explicitPhoto : url != null,
      photoUrl: url,
    );
  }

  /// Civil date of the memory.
  final DateTime date;

  /// The one-sentence memory (empty when none was written).
  final String sentence;

  /// True when a photo is attached (or expected).
  final bool hasPhoto;

  /// Signed photo URL when available.
  final String? photoUrl;

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    'date': _civilDate(date),
    if (sentence.isNotEmpty) 'sentence': sentence,
    'has_photo': hasPhoto,
    if (photoUrl != null) 'photo_url': photoUrl,
  };
}

String _civilDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// A structured inline card rendered inside a coach reply (Doc 07 §6.4).
sealed class CoachCardView {
  const CoachCardView();

  /// Stable card discriminator used by the wire contract.
  String get kind;
}

/// Acquisition ROI comparison card (Doc 07 §6.4-49).
final class AcquisitionRoiCardView extends CoachCardView {
  /// Creates the card.
  const AcquisitionRoiCardView({
    required this.freeOption,
    required this.paidOption,
    required this.budgetCheck,
    this.recommendationId,
    this.queryTopic,
    this.tierResolved,
  });

  /// Free path label.
  final String freeOption;

  /// Best-value paid path label.
  final String paidOption;

  /// Budget check outcome line.
  final String budgetCheck;

  /// Stable recommendation id, when the backend returns one.
  final String? recommendationId;

  /// Optional search topic used to deep-link into Knowledge.
  final String? queryTopic;

  /// Optional tier resolved by the budget check (`free`, `paid`, ...).
  final String? tierResolved;

  @override
  String get kind => 'acquisition_roi';
}

/// Weekly Life Review scorecard card (Doc 07 §6.4-51).
final class WeeklyScorecardCardView extends CoachCardView {
  /// Creates the card.
  const WeeklyScorecardCardView({
    required this.headline,
    required this.pillarMomentum,
    required this.memoryStripDays,
    this.weekStart,
    this.memoryDays = const [],
    this.reviewId,
  });

  /// Week headline.
  final String headline;

  /// Per-pillar momentum summary.
  final List<PillarMomentumView> pillarMomentum;

  /// Memory Strip day thumbnails rendered with the card.
  final int memoryStripDays;

  /// First day of the reviewed week (civil date), when supplied.
  final DateTime? weekStart;

  /// Per-day memory thumbnails from the structured scorecard payload.
  final List<MemoryDayView> memoryDays;

  /// Weekly review id, when supplied.
  final String? reviewId;

  @override
  String get kind => 'weekly_scorecard';
}

/// Supervisor schedule proposal card (Doc 07 §6.4-48 — Phase 5 slot).
final class SupervisorProposalCardView extends CoachCardView {
  /// Creates the card.
  const SupervisorProposalCardView({
    required this.title,
    required this.summary,
    this.proposalId,
    this.proposedStart,
    this.proposedEnd,
    this.rationale,
    this.status,
  });

  /// Proposal title.
  final String title;

  /// Proposed schedule summary.
  final String summary;

  /// Stable supervisor proposal id, when the backend supplies one.
  final String? proposalId;

  /// Proposed block start instant.
  final DateTime? proposedStart;

  /// Proposed block end instant.
  final DateTime? proposedEnd;

  /// Rationale from the proposal record, when supplied.
  final String? rationale;

  /// Proposal status (`pending`, `approved`, …) when supplied.
  final String? status;

  @override
  String get kind => 'supervisor_proposal';
}

/// Approval-gated MCP write tool card (Doc 07 §6.4-50).
final class McpApprovalCardView extends CoachCardView {
  /// Creates the card.
  const McpApprovalCardView({
    required this.server,
    required this.tool,
    required this.arguments,
    required this.readOnly,
    this.approvalId,
    this.expiresAt,
    this.status = 'pending',
  });

  /// Explicit MCP server name.
  final String server;

  /// Explicit tool name.
  final String tool;

  /// JSON arguments shown before execution.
  final Map<String, Object?> arguments;

  /// True for read-only tools.
  final bool readOnly;

  /// Approval id used for confirm/deny.
  final String? approvalId;

  /// Approval expiry instant.
  final DateTime? expiresAt;

  /// `pending` | `confirmed` | `denied` | `expired`.
  final String status;

  @override
  String get kind => 'mcp_approval';
}

/// Unknown future card kinds render a calm fallback instead of crashing.
final class UnknownCoachCardView extends CoachCardView {
  /// Creates the fallback card for [kind].
  const UnknownCoachCardView({required this.kind});

  @override
  final String kind;
}

List<MemoryDayView> _memoryDays(Object? raw) => [
  for (final item in raw is List ? raw : const [])
    if (item is Map) MemoryDayView.fromJson(item.cast<String, Object?>()),
];

String _stringFrom(Object? value) {
  if (value is String) return value;
  if (value is Map) {
    for (final key in const ['text', 'label', 'title', 'name', 'summary']) {
      final inner = value[key];
      if (inner is String) return inner;
    }
  }
  return '';
}

/// Parses one wire card map into its typed view (tolerant of extra/renamed
/// fields from the T-P2-01 backend contract).
CoachCardView parseCoachCard(Map<String, Object?> json) {
  final kind = (json['kind'] as String?) ?? '';
  switch (kind) {
    case 'acquisition_roi':
      return AcquisitionRoiCardView(
        freeOption:
            _firstString(json, const ['free_option', 'free_path', 'free']) ??
            _stringFrom(json['free_option']),
        paidOption:
            _firstString(json, const ['paid_option', 'paid_path', 'paid']) ??
            _stringFrom(json['paid_option']),
        budgetCheck:
            _firstString(json, const ['budget_check', 'budget_check_line']) ??
            _stringFrom(json['budget_check']),
        recommendationId: _firstString(json, const [
          'recommendation_id',
          'recommendationId',
          'id',
        ]),
        queryTopic: _firstString(json, const [
          'query_topic',
          'queryTopic',
          'topic',
          'knowledge_query',
        ]),
        tierResolved: _firstString(json, const [
          'tier_resolved',
          'tierResolved',
          'tier',
        ]),
      );
    case 'weekly_scorecard':
      final rawDays = json['memory_days'] ?? json['memoryDays'];
      final days = _memoryDays(rawDays ?? json['memory_strip']);
      final rawCount = json['memory_strip_days'] ?? json['memoryStripDays'];
      return WeeklyScorecardCardView(
        headline: (json['headline'] as String?) ?? '',
        pillarMomentum: [
          for (final item
              in (json['pillar_momentum'] ?? json['pillarMomentum'] ?? const [])
                      as List? ??
                  const [])
            if (item is Map)
              PillarMomentumView(
                pillar:
                    (item['pillar'] ?? item['pillar_key'] ?? '') as String? ??
                    '',
                momentum: (item['momentum'] as num?)?.toDouble() ?? 0,
              ),
        ],
        memoryStripDays: rawCount is num ? rawCount.toInt() : days.length,
        weekStart: _firstDate(json, const ['week_start', 'weekStart']),
        memoryDays: days,
        reviewId: _firstString(json, const ['review_id', 'reviewId', 'id']),
      );
    case 'supervisor_proposal':
      final rawStart = _firstDate(json, const [
        'proposed_start',
        'proposedStart',
        'start_at',
        'startAt',
        'start',
      ]);
      final rawEnd = _firstDate(json, const [
        'proposed_end',
        'proposedEnd',
        'end_at',
        'endAt',
        'end',
      ]);
      final status =
          _firstString(json, const ['status', 'proposal_status']) ?? 'pending';
      return SupervisorProposalCardView(
        title: _firstString(json, const ['title', 'proposal_title']) ?? '',
        summary:
            _firstString(json, const [
              'summary',
              'slot_summary',
              'description',
            ]) ??
            '',
        proposalId: _firstString(json, const [
          'proposal_id',
          'proposalId',
          'id',
        ]),
        proposedStart: rawStart,
        proposedEnd: rawEnd,
        rationale: _firstString(json, const ['rationale', 'reason']),
        status: status,
      );
    case 'mcp_approval':
      final rawArguments = json['arguments'] ?? json['args'];
      final rawReadOnly = json['read_only'] ?? json['readOnly'];
      final readOnly =
          rawReadOnly == true ||
          (rawReadOnly is String &&
              (rawReadOnly.toLowerCase() == 'read_only' ||
                  rawReadOnly.toLowerCase() == 'readonly'));
      final status =
          _firstString(json, const ['status', 'approval_status']) ?? 'pending';
      return McpApprovalCardView(
        server: _firstString(json, const ['server', 'server_name']) ?? '',
        tool: _firstString(json, const ['tool', 'tool_name']) ?? '',
        arguments: rawArguments is Map
            ? rawArguments.cast<String, Object?>()
            : const {},
        readOnly: readOnly,
        approvalId: _firstString(json, const [
          'approval_id',
          'approvalId',
          'id',
        ]),
        expiresAt: _firstDate(json, const ['expires_at', 'expiresAt']),
        status: status,
      );
    default:
      return UnknownCoachCardView(kind: kind);
  }
}

/// Serializes one card view back to the wire/cache JSON shape.
Map<String, Object?> coachCardToJson(CoachCardView card) => switch (card) {
  AcquisitionRoiCardView() => {
    'kind': card.kind,
    'free_option': card.freeOption,
    'paid_option': card.paidOption,
    'budget_check': card.budgetCheck,
    if (card.recommendationId != null)
      'recommendation_id': card.recommendationId,
    if (card.queryTopic != null) 'query_topic': card.queryTopic,
    if (card.tierResolved != null) 'tier_resolved': card.tierResolved,
  },
  WeeklyScorecardCardView() => {
    'kind': card.kind,
    'headline': card.headline,
    'pillar_momentum': [
      for (final line in card.pillarMomentum)
        {'pillar': line.pillar, 'momentum': line.momentum},
    ],
    'memory_strip_days': card.memoryStripDays,
    if (card.weekStart != null) 'week_start': _civilDate(card.weekStart!),
    if (card.memoryDays.isNotEmpty)
      'memory_days': [for (final day in card.memoryDays) day.toJson()],
    if (card.reviewId != null) 'review_id': card.reviewId,
  },
  SupervisorProposalCardView() => {
    'kind': card.kind,
    'title': card.title,
    'summary': card.summary,
    if (card.proposalId != null) 'proposal_id': card.proposalId,
    if (card.proposedStart != null)
      'proposed_start': card.proposedStart!.toUtc().toIso8601String(),
    if (card.proposedEnd != null)
      'proposed_end': card.proposedEnd!.toUtc().toIso8601String(),
    if (card.rationale != null) 'rationale': card.rationale,
    if (card.status != null) 'status': card.status,
  },
  McpApprovalCardView() => {
    'kind': card.kind,
    'server': card.server,
    'tool': card.tool,
    'arguments': card.arguments,
    'read_only': card.readOnly,
    if (card.approvalId != null) 'approval_id': card.approvalId,
    if (card.expiresAt != null)
      'expires_at': card.expiresAt!.toUtc().toIso8601String(),
    if (card.status != 'pending') 'status': card.status,
  },
  UnknownCoachCardView() => {'kind': card.kind},
};

/// Who authored one coach chat message.
enum CoachRole {
  /// The signed-in user.
  user,

  /// The System 2 coach reply.
  coach,
}

/// One message in the Future Self coach thread.
@immutable
class CoachMessageView {
  /// Creates a message.
  const CoachMessageView({
    required this.id,
    required this.role,
    required this.text,
    this.cards = const [],
    this.streaming = false,
    this.threadId,
    this.createdAt,
  });

  /// Restores a cached message.
  factory CoachMessageView.fromJson(Map<String, Object?> json) =>
      CoachMessageView(
        id: (json['id'] as String?) ?? '',
        role: (json['role'] as String?) == 'user'
            ? CoachRole.user
            : CoachRole.coach,
        text: (json['text'] as String?) ?? '',
        cards: [
          for (final item in (json['cards'] as List?) ?? const [])
            if (item is Map) parseCoachCard(item.cast<String, Object?>()),
        ],
        streaming: (json['streaming'] as bool?) ?? false,
        threadId: json['thread_id'] as String? ?? json['threadId'] as String?,
        createdAt: parseFutureSelfDate(json['created_at'] ?? json['createdAt']),
      );

  /// Local message key (list item identity).
  final String id;

  /// Author role.
  final CoachRole role;

  /// Message prose.
  final String text;

  /// Structured inline cards rendered after the prose.
  final List<CoachCardView> cards;

  /// True while tokens are still streaming into this reply.
  final bool streaming;

  /// Server thread id this message belongs to, when known.
  final String? threadId;

  /// Server creation instant, when supplied.
  final DateTime? createdAt;

  /// Returns a copy with selected fields replaced.
  CoachMessageView copyWith({
    String? id,
    CoachRole? role,
    String? text,
    List<CoachCardView>? cards,
    bool? streaming,
    String? threadId,
    DateTime? createdAt,
  }) => CoachMessageView(
    id: id ?? this.id,
    role: role ?? this.role,
    text: text ?? this.text,
    cards: cards ?? this.cards,
    streaming: streaming ?? this.streaming,
    threadId: threadId ?? this.threadId,
    createdAt: createdAt ?? this.createdAt,
  );

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'role': role.name,
    'text': text,
    'cards': [for (final card in cards) coachCardToJson(card)],
    if (streaming) 'streaming': true,
    if (threadId != null) 'thread_id': threadId,
    if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
  };
}

/// Payload for `PUT /api/v1/identity/profile` (North Star editor).
@immutable
class ProfileUpdate {
  /// Creates a profile update.
  const ProfileUpdate({
    required this.antiVision,
    required this.visionByPillar,
    required this.identityStatements,
    this.activeSeasonName = '',
    this.chronotypePreset,
    this.realityAudit = const {},
  });

  /// Anti-Vision narrative.
  final String antiVision;

  /// Vision text keyed by pillar (all seven pillars required by the API).
  final Map<String, String> visionByPillar;

  /// Identity statements ("I am …").
  final List<String> identityStatements;

  /// Active season name.
  final String activeSeasonName;

  /// Preserved chronotype preset.
  final String? chronotypePreset;

  /// Preserved reality audit map.
  final Map<String, Object?> realityAudit;

  /// Serializes to the exact backend `PutProfileRequest` wire shape.
  Map<String, Object?> toJson() => {
    'anti_vision_narrative': antiVision.trim(),
    'vision': [
      for (final pillar in futureSelfPillars)
        {'pillar': pillar, 'text': (visionByPillar[pillar] ?? '').trim()},
    ],
    'identity_statements': [
      for (final statement in identityStatements) statement.trim(),
    ],
    'active_season_name': activeSeasonName.trim().isEmpty
        ? null
        : activeSeasonName.trim(),
    'chronotype_preset': chronotypePreset,
    'reality_audit': _realityAuditBody(realityAudit),
  };
}

Map<String, Object?> _realityAuditBody(Map<String, Object?> raw) {
  String hours(String key) {
    final value = raw[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    return '0';
  }

  final rawNonNegotiables = raw['non_negotiables'];
  final rawHealth = raw['health_baseline'];
  final rawSchedule = raw['fixed_job_schedule'];
  return {
    'sleep_hours': hours('sleep_hours'),
    'job_hours': hours('job_hours'),
    'commute_hours': hours('commute_hours'),
    'baseline_physiology_hours': hours('baseline_physiology_hours'),
    'non_negotiables_hours': hours('non_negotiables_hours'),
    'health_baseline': rawHealth is String ? rawHealth : null,
    'non_negotiables': [
      for (final item
          in rawNonNegotiables is List ? rawNonNegotiables : const [])
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ],
    'fixed_job_schedule': rawSchedule is String ? rawSchedule : null,
  };
}

/// One editable goal row for the Goal editor.
@immutable
class GoalDraft {
  /// Creates a goal draft.
  const GoalDraft({
    required this.id,
    required this.title,
    this.pillarKey = 'deen',
    this.parentId,
  });

  /// Stable goal id (existing or locally generated UUID v4).
  final String id;

  /// Goal title.
  final String title;

  /// Pillar key (Boss Fights only).
  final String pillarKey;

  /// Parent Boss Fight id (Daily Levers only).
  final String? parentId;
}

/// Payload for `PUT /api/v1/identity/goals` (Goal Tree editor).
@immutable
class GoalsUpdate {
  /// Creates a goals update.
  const GoalsUpdate({required this.bossFights, required this.dailyLevers});

  /// 1–3 Boss Fights.
  final List<GoalDraft> bossFights;

  /// At most two Daily Levers.
  final List<GoalDraft> dailyLevers;

  /// Serializes to the exact backend `PutGoalsRequest` wire shape.
  Map<String, Object?> toJson() => {
    'boss_fights': [
      for (final fight in bossFights)
        {
          'id': fight.id,
          'pillar_key': fight.pillarKey,
          'title': fight.title.trim(),
        },
    ],
    'daily_levers': [
      for (final lever in dailyLevers)
        {
          'id': lever.id,
          'parent_id': lever.parentId,
          'title': lever.title.trim(),
        },
    ],
  };
}

/// One server-side coach thread summary (`GET /api/v1/ai/coach/threads`).
@immutable
class CoachThreadSummary {
  /// Creates a thread summary.
  const CoachThreadSummary({
    required this.id,
    this.title = '',
    this.updatedAt,
    this.messageCount,
  });

  /// Restores a cached/parsed summary.
  factory CoachThreadSummary.fromJson(Map<String, Object?> json) {
    final id = _firstString(json, const ['id', 'thread_id', 'threadId']) ?? '';
    final fallbackTitle = _firstString(json, const [
      'title',
      'subject',
      'preview',
      'last_message',
      'first_message',
    ]);
    return CoachThreadSummary(
      id: id,
      title: fallbackTitle ?? '',
      updatedAt: _firstDate(json, const [
        'updated_at',
        'updatedAt',
        'last_message_at',
        'created_at',
        'createdAt',
      ]),
      messageCount:
          (json['message_count'] as num?)?.toInt() ??
          (json['messageCount'] as num?)?.toInt(),
    );
  }

  /// Thread id.
  final String id;

  /// Thread title or preview.
  final String title;

  /// Last activity instant.
  final DateTime? updatedAt;

  /// Optional message count.
  final int? messageCount;
}

/// One page of thread messages (`GET /api/v1/ai/coach/threads/{id}/messages`).
@immutable
class CoachMessagePage {
  /// Creates a message page.
  const CoachMessagePage({
    required this.messages,
    this.nextCursor,
    this.threadId,
  });

  /// Messages in chronological order.
  final List<CoachMessageView> messages;

  /// Cursor for the next older page, when more history exists.
  final String? nextCursor;

  /// Owning thread id, when supplied.
  final String? threadId;
}

/// Coach quota snapshot (`GET /api/v1/ai/quota`), when exposed.
@immutable
class CoachQuotaView {
  /// Creates a quota snapshot.
  const CoachQuotaView({
    this.usedPercent,
    this.remaining,
    this.limit,
    this.resetsAt,
  });

  /// Quota used percentage (`0..100`).
  final double? usedPercent;

  /// Remaining requests/tokens, when supplied.
  final int? remaining;

  /// Limit, when supplied.
  final int? limit;

  /// Reset instant, when supplied.
  final DateTime? resetsAt;
}

/// Result of `POST /api/v1/ai/weekly-review/run`.
@immutable
class WeeklyReviewRunResult {
  /// Creates a run result.
  const WeeklyReviewRunResult({
    required this.completed,
    this.weekStart,
    this.message,
    this.cards = const [],
    this.reviewId,
    this.retryAfterSeconds,
    this.resetsAt,
    this.quotaUsedPct,
  });

  /// True when a review was produced; false when deferred (HTTP 202).
  final bool completed;

  /// Week start civil date.
  final DateTime? weekStart;

  /// Review prose when completed.
  final String? message;

  /// Review cards when completed.
  final List<CoachCardView> cards;

  /// Review id when completed.
  final String? reviewId;

  /// Deferred retry delay in seconds.
  final int? retryAfterSeconds;

  /// Deferred quota reset instant.
  final DateTime? resetsAt;

  /// Deferred quota usage percentage.
  final double? quotaUsedPct;

  /// Retry instant computed from [retryAfterSeconds] when present.
  DateTime? get retryAt => retryAfterSeconds == null
      ? null
      : DateTime.now().add(Duration(seconds: retryAfterSeconds!));
}
