/// Domain views and pure helpers for the Future Self Coach feature
/// (TASK-404; Doc 04 §3, Doc 07 §6.4).
///
/// Keeps the encrypted cache JSON round-trip in one place; DTO parsing lives
/// in the gateway so the domain never imports the generated client.
library;

import 'package:meta/meta.dart';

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
  });

  /// Restores a cached snapshot.
  factory FutureSelfSnapshot.fromJson(Map<String, Object?> json) =>
      FutureSelfSnapshot(
        antiVision: (json['anti_vision'] as String?) ?? '',
        visionStatements: [
          for (final item in (json['vision_statements'] as List?) ?? const [])
            if (item is String && item.trim().isNotEmpty) item,
        ],
        goals: [
          for (final item in (json['goals'] as List?) ?? const [])
            if (item is Map) GoalNode.fromJson(item.cast<String, Object?>()),
        ],
      );

  /// Anti-Vision narrative from the identity profile.
  final String antiVision;

  /// Pillar Vision statements from the identity profile.
  final List<String> visionStatements;

  /// Goals ordered from vision down to daily levers.
  final List<GoalNode> goals;

  /// True when nothing has been written yet (the Empty face).
  bool get isEmpty =>
      antiVision.trim().isEmpty && visionStatements.isEmpty && goals.isEmpty;

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'anti_vision': antiVision,
    'vision_statements': visionStatements,
    'goals': [for (final goal in goals) goal.toJson()],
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
  });

  /// Free path label.
  final String freeOption;

  /// Best-value paid path label.
  final String paidOption;

  /// Budget check outcome line.
  final String budgetCheck;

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
  });

  /// Week headline.
  final String headline;

  /// Per-pillar momentum summary.
  final List<PillarMomentumView> pillarMomentum;

  /// Memory Strip day thumbnails rendered with the card.
  final int memoryStripDays;

  @override
  String get kind => 'weekly_scorecard';
}

/// Supervisor schedule proposal card (Doc 07 §6.4-48 — Phase 5 slot).
final class SupervisorProposalCardView extends CoachCardView {
  /// Creates the card.
  const SupervisorProposalCardView({
    required this.title,
    required this.summary,
  });

  /// Proposal title.
  final String title;

  /// Proposed schedule summary.
  final String summary;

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
  });

  /// Explicit MCP server name.
  final String server;

  /// Explicit tool name.
  final String tool;

  /// JSON arguments shown before execution.
  final Map<String, Object?> arguments;

  /// True for read-only tools.
  final bool readOnly;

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

/// Parses one wire card map into its typed view.
CoachCardView parseCoachCard(Map<String, Object?> json) {
  final kind = (json['kind'] as String?) ?? '';
  switch (kind) {
    case 'acquisition_roi':
      return AcquisitionRoiCardView(
        freeOption: (json['free_option'] as String?) ?? '',
        paidOption: (json['paid_option'] as String?) ?? '',
        budgetCheck: (json['budget_check'] as String?) ?? '',
      );
    case 'weekly_scorecard':
      return WeeklyScorecardCardView(
        headline: (json['headline'] as String?) ?? '',
        pillarMomentum: [
          for (final item in (json['pillar_momentum'] as List?) ?? const [])
            if (item is Map)
              PillarMomentumView(
                pillar: (item['pillar'] as String?) ?? '',
                momentum: (item['momentum'] as num?)?.toDouble() ?? 0,
              ),
        ],
        memoryStripDays: (json['memory_strip_days'] as num?)?.toInt() ?? 0,
      );
    case 'supervisor_proposal':
      return SupervisorProposalCardView(
        title: (json['title'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
      );
    case 'mcp_approval':
      final rawArguments = json['arguments'];
      return McpApprovalCardView(
        server: (json['server'] as String?) ?? '',
        tool: (json['tool'] as String?) ?? '',
        arguments: rawArguments is Map
            ? rawArguments.cast<String, Object?>()
            : const {},
        readOnly: (json['read_only'] as bool?) ?? false,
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
  },
  WeeklyScorecardCardView() => {
    'kind': card.kind,
    'headline': card.headline,
    'pillar_momentum': [
      for (final line in card.pillarMomentum)
        {'pillar': line.pillar, 'momentum': line.momentum},
    ],
    'memory_strip_days': card.memoryStripDays,
  },
  SupervisorProposalCardView() => {
    'kind': card.kind,
    'title': card.title,
    'summary': card.summary,
  },
  McpApprovalCardView() => {
    'kind': card.kind,
    'server': card.server,
    'tool': card.tool,
    'arguments': card.arguments,
    'read_only': card.readOnly,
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
      );

  /// Local message key (list item identity).
  final String id;

  /// Author role.
  final CoachRole role;

  /// Message prose.
  final String text;

  /// Structured inline cards rendered after the prose.
  final List<CoachCardView> cards;

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'role': role.name,
    'text': text,
    'cards': [for (final card in cards) coachCardToJson(card)],
  };
}
