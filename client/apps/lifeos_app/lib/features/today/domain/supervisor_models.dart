/// Pure view models for the AI Calendar Supervisor surfaces (TASK-502;
/// Doc 02 §2.4, Doc 01 §5-17.3, §6B-24, Doc 07 §6.4-48).
///
/// The gateway converts generated `api_client` DTOs into these views so the
/// features never depend on the wire shape, and the encrypted cache keeps a
/// lossless JSON round-trip for the offline face (Doc 01 §8-9.4).
library;

import 'dart:convert';

import 'package:meta/meta.dart';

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
      );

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

  /// True while the proposal still awaits a decision.
  bool get isPending => status == 'pending';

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
