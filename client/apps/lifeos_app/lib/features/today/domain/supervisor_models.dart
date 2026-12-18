/// Pure view models for the AI Calendar Supervisor surfaces (TASK-502;
/// Doc 02 §2.4, Doc 01 §5-17.3, §6B-24, Doc 07 §6.4-48).
///
/// The gateway converts generated `api_client` DTOs into these views so the
/// features never depend on the wire shape, and the encrypted cache keeps a
/// lossless JSON round-trip for the offline face (Doc 01 §8-9.4).
library;

import 'dart:convert';

import 'package:meta/meta.dart';

/// One ranked alternative slot attached to a proposal (`candidates` in
/// T-API-05). Tolerant of snake/camel keys and partial payloads.
@immutable
class SupervisorSlotCandidate {
  /// Creates a candidate slot.
  const SupervisorSlotCandidate({
    required this.start,
    required this.end,
    this.compatibility,
  });

  /// Parses a candidate slot from the wire payload.
  factory SupervisorSlotCandidate.fromJson(Map<String, Object?> json) {
    final start =
        DateTime.tryParse(
          (json['start'] ?? json['proposed_start'] ?? json['proposedStart'])
                  as String? ??
              '',
        ) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final end =
        DateTime.tryParse(
          (json['end'] ?? json['proposed_end'] ?? json['proposedEnd'])
                  as String? ??
              '',
        ) ??
        start.add(const Duration(hours: 1));
    final rawScore = json['compatibility'] ?? json['score'] ?? json['total'];
    return SupervisorSlotCandidate(
      start: start,
      end: end,
      compatibility: rawScore is num
          ? rawScore.round()
          : int.tryParse(rawScore?.toString() ?? ''),
    );
  }

  /// Candidate start instant.
  final DateTime start;

  /// Candidate end instant.
  final DateTime end;

  /// Optional compatibility score (0–100).
  final int? compatibility;

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
    if (compatibility != null) 'compatibility': compatibility,
  };
}

/// A conflict note attached to a proposal (`conflict` in T-API-05).
@immutable
class SupervisorProposalConflict {
  /// Creates a conflict note.
  const SupervisorProposalConflict({this.kind, this.message});

  /// Tolerant parser: accepts a map (`kind`, `message`, `detail`, …), a bool
  /// (`true` means a conflict exists) or a string message.
  static SupervisorProposalConflict? tryParse(Object? raw) {
    if (raw == null || raw == false) return null;
    if (raw == true) return const SupervisorProposalConflict();
    if (raw is String) {
      final trimmed = raw.trim();
      return trimmed.isEmpty
          ? null
          : SupervisorProposalConflict(message: trimmed);
    }
    if (raw is Map) {
      final map = raw.cast<String, Object?>();
      final kind = (map['kind'] ?? map['type'] ?? map['code']) as String?;
      final message =
          (map['message'] ??
                  map['detail'] ??
                  map['reason'] ??
                  map['summary'] ??
                  map['description'])
              as String?;
      return SupervisorProposalConflict(kind: kind, message: message);
    }
    return const SupervisorProposalConflict();
  }

  /// Conflict kind/code when reported.
  final String? kind;

  /// Raw backend detail (localized copy is preferred in the UI).
  final String? message;

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    if (kind != null) 'kind': kind,
    if (message != null) 'message': message,
  };
}

/// One schedule proposal the Supervisor asks the user to approve, shift or
/// dismiss (Level 1 Propose & Ask — Doc 02 §2.4.14).
@immutable
class SupervisorProposalView {
  /// Creates a proposal view.
  const SupervisorProposalView({
    required this.id,
    required this.title,
    required this.sourceModule,
    required this.status,
    required this.proposedStart,
    required this.proposedEnd,
    this.rationale,
    this.cognitiveProfile,
    this.lifeosEventId,
    this.candidates = const [],
    this.conflict,
    this.sourceTitle,
    this.createdAt,
  });

  /// Restores a cached proposal.
  factory SupervisorProposalView.fromJson(Map<String, Object?> json) =>
      SupervisorProposalView(
        id: (json['id'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        sourceModule: (json['source_module'] as String?) ?? '',
        status: (json['status'] as String?) ?? 'pending',
        proposedStart:
            DateTime.tryParse((json['proposed_start'] as String?) ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        proposedEnd:
            DateTime.tryParse((json['proposed_end'] as String?) ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        rationale: json['rationale'] as String?,
        cognitiveProfile: json['cognitive_profile'] as String?,
        lifeosEventId: json['lifeos_event_id'] as String?,
        candidates: _candidatesFromJson(json['candidates']),
        conflict: SupervisorProposalConflict.tryParse(json['conflict']),
        sourceTitle: (json['source_title'] ?? json['sourceTitle']) as String?,
        createdAt: DateTime.tryParse(
          (json['created_at'] ?? json['createdAt']) as String? ?? '',
        ),
      );

  /// Parses candidates list tolerantly.
  static List<SupervisorSlotCandidate> _candidatesFromJson(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final entry in raw)
        if (entry is Map)
          SupervisorSlotCandidate.fromJson(entry.cast<String, Object?>()),
    ];
  }

  /// Proposal primary key.
  final String id;

  /// Proposed calendar event title.
  final String title;

  /// Module that produced the proposal (`finance`, `health_habits`, …).
  final String sourceModule;

  /// Lifecycle status (`pending|approved|shifted|dismissed`).
  final String status;

  /// Proposed slot start instant (UTC on the wire).
  final DateTime proposedStart;

  /// Proposed slot end instant (UTC on the wire).
  final DateTime proposedEnd;

  /// Why this slot was chosen — rendered verbatim when present.
  final String? rationale;

  /// Cognitive profile key used to score the slot
  /// (`deep_creative|operational_work|light_admin|physical_errand|
  /// social_relational`).
  final String? cognitiveProfile;

  /// Idempotent ownership tag (`lifeos:<uuid>`) once written.
  final String? lifeosEventId;

  /// Ranked alternative slots when the backend provides them.
  final List<SupervisorSlotCandidate> candidates;

  /// Calendar conflict note when the proposed slot collides.
  final SupervisorProposalConflict? conflict;

  /// Optional source title for context.
  final String? sourceTitle;

  /// Proposal creation instant when reported.
  final DateTime? createdAt;

  /// True while the proposal still awaits a decision.
  bool get isPending => status == 'pending';

  /// Top alternative slots (at most two) excluding the proposed slot when it
  /// duplicates a candidate.
  List<SupervisorSlotCandidate> get alternativeSlots {
    final out = <SupervisorSlotCandidate>[];
    for (final candidate in candidates) {
      final sameAsProposed =
          candidate.start.toUtc() == proposedStart.toUtc() &&
          candidate.end.toUtc() == proposedEnd.toUtc();
      if (sameAsProposed) continue;
      out.add(candidate);
      if (out.length == 2) break;
    }
    return out;
  }

  /// Serializes for the encrypted cache (wire-compatible keys).
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'source_module': sourceModule,
    'status': status,
    'proposed_start': proposedStart.toUtc().toIso8601String(),
    'proposed_end': proposedEnd.toUtc().toIso8601String(),
    if (rationale != null) 'rationale': rationale,
    if (cognitiveProfile != null) 'cognitive_profile': cognitiveProfile,
    if (lifeosEventId != null) 'lifeos_event_id': lifeosEventId,
    if (candidates.isNotEmpty)
      'candidates': [
        for (final candidate in candidates) candidate.toJson(),
      ],
    if (conflict != null) 'conflict': conflict!.toJson(),
    if (sourceTitle != null) 'source_title': sourceTitle,
    if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
  };

  /// Restores cached proposals from the encrypted payload.
  static List<SupervisorProposalView> listFromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            SupervisorProposalView.fromJson(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return const [];
    }
  }

  /// Serializes a proposal list for the encrypted cache.
  static String listToJsonString(List<SupervisorProposalView> proposals) =>
      jsonEncode([for (final proposal in proposals) proposal.toJson()]);
}

/// The provider event created or reused by an approval (idempotent by
/// `lifeosEventId` — Doc 02 §2.4.18 Ownership Guardrail).
@immutable
class ApprovedCalendarEventView {
  /// Creates the approved event view.
  const ApprovedCalendarEventView({
    required this.title,
    required this.start,
    required this.end,
    this.lifeosEventId,
    this.calendarId,
    this.notes,
  });

  /// Event title.
  final String title;

  /// Event start instant.
  final DateTime start;

  /// Event end instant.
  final DateTime end;

  /// Idempotent LifeOS ownership tag (`lifeos:<uuid>`), when present.
  final String? lifeosEventId;

  /// Provider calendar id (`primary` for Google).
  final String? calendarId;

  /// Optional notes.
  final String? notes;
}

/// One approve outcome: the transitioned proposal plus its written event.
@immutable
class ApproveProposalOutcome {
  /// Creates the outcome.
  const ApproveProposalOutcome({required this.proposal, this.event});

  /// The proposal after the transition (status `approved`).
  final SupervisorProposalView proposal;

  /// The created (or idempotently reused) provider event.
  final ApprovedCalendarEventView? event;
}

/// One shifted proposal inside a Level 3 Day Rebalance plan (Doc 02 §2.4.16).
@immutable
class RebalanceShiftView {
  /// Creates a shift view.
  const RebalanceShiftView({
    required this.previousProposalId,
    required this.proposal,
  });

  /// Proposal whose slot was replaced.
  final String previousProposalId;

  /// The new pending proposal at the next optimal slot.
  final SupervisorProposalView proposal;
}

/// A Level 3 Day Rebalance plan returned by `POST /api/v1/calendar/rebalance`.
@immutable
class RebalancePlanView {
  /// Creates a plan view.
  const RebalancePlanView({
    required this.triggered,
    this.reason,
    this.shifts = const [],
  });

  /// Whether a collision or Readiness < 50% triggered the plan.
  final bool triggered;

  /// Human-readable trigger reason when triggered.
  final String? reason;

  /// Shifted pending proposals.
  final List<RebalanceShiftView> shifts;
}

/// Binds a coach-chat proposal card to the unique pending proposal whose title
/// matches exactly (decision 7 of the TASK-502 plan).
///
/// The coach card wire payload carries no proposal id, so the card binds to
/// the deterministic pending list: exactly one exact-title match wins; zero
/// or ambiguous matches return null and the card keeps its calm note.
String? bindSupervisorProposal(
  List<SupervisorProposalView> pending,
  String title,
) {
  final wanted = title.trim();
  if (wanted.isEmpty) return null;
  final matches = [
    for (final proposal in pending)
      if (proposal.isPending && proposal.title.trim() == wanted) proposal.id,
  ];
  return matches.length == 1 ? matches.single : null;
}

/// Sorts proposals by proposed start (then id) for a stable queue order.
List<SupervisorProposalView> sortSupervisorProposals(
  Iterable<SupervisorProposalView> proposals,
) {
  final sorted = [...proposals]
    ..sort((a, b) {
      final byStart = a.proposedStart.compareTo(b.proposedStart);
      return byStart != 0 ? byStart : a.id.compareTo(b.id);
    });
  return sorted;
}
