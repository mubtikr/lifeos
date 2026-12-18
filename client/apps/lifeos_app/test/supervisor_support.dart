/// Shared fakes and fixtures for the TASK-502 Supervisor suites.
///
/// Test-only: no production code imports this file.
library;

import 'dart:async';

import 'package:lifeos_app/features/horizon/data/calendar_write_host.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:native_bridge/native_bridge.dart';

/// Fixed-state Supervisor controller used by goldens and screen-state tests.
class FixedSupervisorProposals extends SupervisorProposals {
  /// Creates a controller that always resolves to [value].
  FixedSupervisorProposals(this.value);

  /// State returned by `build()`.
  final SupervisorProposalsState value;

  @override
  Future<SupervisorProposalsState> build() async => value;
}

/// Pending Supervisor controller that never resolves (Loading face).
class PendingSupervisorProposals extends SupervisorProposals {
  @override
  Future<SupervisorProposalsState> build() =>
      Completer<SupervisorProposalsState>().future;
}

/// Gateway fake recording every call and serving configured outcomes.
class FakeSupervisorGateway implements SupervisorGateway {
  /// Creates the fake over [pending].
  FakeSupervisorGateway({
    List<SupervisorProposalView>? pending,
    this.shiftResult,
    this.rebalanceResult,
    this.listFailure,
    this.actionFailure,
    this.rebalanceFailure,
  }) : pending = pending ?? [sampleProposal(), sampleSecondProposal()];

  /// Current pending list returned by [listPending].
  List<SupervisorProposalView> pending;

  /// Optional explicit shift result; a shifted slot is synthesized otherwise.
  SupervisorProposalView? shiftResult;

  /// Optional explicit rebalance plan; a triggered plan is synthesized
  /// otherwise.
  RebalancePlanView? rebalanceResult;

  /// Failure thrown by [listPending].
  SupervisorFailure? listFailure;

  /// Failure thrown by every mutating call.
  SupervisorFailure? actionFailure;

  /// Failure thrown only by [rebalance].
  SupervisorFailure? rebalanceFailure;

  /// When set, every mutating call waits for this gate before resolving.
  Completer<void>? actionGate;

  /// Status the fake echoes on approve (defaults to the contract `approved`).
  String approveStatus = 'approved';

  /// Recorded approve ids.
  final List<String> approveCalls = [];

  /// Recorded shift ids.
  final List<String> shiftCalls = [];

  /// Recorded dismiss ids.
  final List<String> dismissCalls = [];

  /// Number of rebalance calls.
  int rebalanceCalls = 0;

  /// Date passed to the last rebalance call.
  DateTime? lastRebalanceDate;

  @override
  Future<List<SupervisorProposalView>> listPending() async {
    final failure = listFailure;
    if (failure != null) throw failure;
    return sortSupervisorProposals(pending);
  }

  @override
  Future<ApproveProposalOutcome> approve(String proposalId) async {
    approveCalls.add(proposalId);
    final failure = actionFailure;
    if (failure != null) throw failure;
    await actionGate?.future;
    final base = _find(proposalId);
    final approved = SupervisorProposalView(
      id: base.id,
      title: base.title,
      sourceModule: base.sourceModule,
      status: approveStatus,
      proposedStart: base.proposedStart,
      proposedEnd: base.proposedEnd,
      rationale: base.rationale,
      cognitiveProfile: base.cognitiveProfile,
      lifeosEventId: 'lifeos:test-${base.id}',
      sourceTitle: base.sourceTitle,
      createdAt: base.createdAt,
    );
    pending = [
      for (final proposal in pending)
        if (proposal.id != proposalId) proposal,
    ];
    return ApproveProposalOutcome(
      proposal: approved,
      event: ApprovedCalendarEventView(
        title: approved.title,
        start: approved.proposedStart,
        end: approved.proposedEnd,
        lifeosEventId: approved.lifeosEventId,
        calendarId: 'primary',
        notes: 'LifeOS',
      ),
    );
  }

  @override
  Future<SupervisorProposalView> shift(String proposalId) async {
    shiftCalls.add(proposalId);
    final failure = actionFailure;
    if (failure != null) throw failure;
    await actionGate?.future;
    final base = _find(proposalId);
    final shifted =
        shiftResult ??
        SupervisorProposalView(
          id: 'shifted-$proposalId',
          title: base.title,
          sourceModule: base.sourceModule,
          status: 'pending',
          proposedStart: base.proposedStart.add(const Duration(days: 1)),
          proposedEnd: base.proposedEnd.add(const Duration(days: 1)),
          rationale: 'Moved to the next free window.',
          cognitiveProfile: base.cognitiveProfile,
          candidates: base.candidates,
          sourceTitle: base.sourceTitle,
          createdAt: base.createdAt,
        );
    pending = [
      for (final proposal in pending)
        if (proposal.id != proposalId) proposal,
      shifted,
    ];
    return shifted;
  }

  @override
  Future<SupervisorProposalView> dismiss(String proposalId) async {
    dismissCalls.add(proposalId);
    final failure = actionFailure;
    if (failure != null) throw failure;
    await actionGate?.future;
    final base = _find(proposalId);
    pending = [
      for (final proposal in pending)
        if (proposal.id != proposalId) proposal,
    ];
    return SupervisorProposalView(
      id: base.id,
      title: base.title,
      sourceModule: base.sourceModule,
      status: 'dismissed',
      proposedStart: base.proposedStart,
      proposedEnd: base.proposedEnd,
      rationale: base.rationale,
      cognitiveProfile: base.cognitiveProfile,
      candidates: base.candidates,
      conflict: base.conflict,
      sourceTitle: base.sourceTitle,
      createdAt: base.createdAt,
    );
  }

  @override
  Future<RebalancePlanView> rebalance({DateTime? date}) async {
    rebalanceCalls += 1;
    lastRebalanceDate = date;
    final failure = rebalanceFailure;
    if (failure != null) throw failure;
    await actionGate?.future;
    final explicit = rebalanceResult;
    if (explicit != null) {
      for (final shift in explicit.shifts) {
        pending = [
          for (final proposal in pending)
            if (proposal.id != shift.previousProposalId) proposal,
          shift.proposal,
        ];
      }
      return explicit;
    }
    if (pending.isEmpty) {
      return const RebalancePlanView(triggered: false);
    }
    final first = pending.first;
    final moved = SupervisorProposalView(
      id: 'rebalance-${first.id}',
      title: first.title,
      sourceModule: first.sourceModule,
      status: 'pending',
      proposedStart: first.proposedStart.add(const Duration(days: 1)),
      proposedEnd: first.proposedEnd.add(const Duration(days: 1)),
      rationale: 'Moved to the next optimal slot.',
      cognitiveProfile: first.cognitiveProfile,
      candidates: first.candidates,
      sourceTitle: first.sourceTitle,
      createdAt: first.createdAt,
    );
    pending = [
      for (final proposal in pending)
        if (proposal.id != first.id) proposal,
      moved,
    ];
    return RebalancePlanView(
      triggered: true,
      reason: 'An urgent meeting collided with your slot.',
      shifts: [
        RebalanceShiftView(previousProposalId: first.id, proposal: moved),
      ],
    );
  }

  SupervisorProposalView _find(String id) {
    for (final proposal in pending) {
      if (proposal.id == id) return proposal;
    }
    return sampleProposal(id: id);
  }
}

/// Pigeon calendar host fake recording idempotent EventKit upserts.
class FakeCalendarWriteHost implements CalendarWriteHost {
  /// Recorded upserts.
  final List<CalendarEventDto> upserts = [];

  @override
  Future<bool> requestCalendarAccess() async => true;

  @override
  Future<List<CalendarBusyIntervalDto>> listBusyIntervals(
    String startIso,
    String endIso,
  ) async => const [];

  @override
  Future<CalendarEventDto?> upsertLifeOsEvent(CalendarEventDto event) async {
    upserts.add(event);
    return event;
  }

  @override
  Future<bool> deleteLifeOsEvent(String lifeosEventId) async => true;
}

/// One deterministic pending proposal (local wall-clock slot so goldens render
/// identically in every host timezone).
SupervisorProposalView sampleProposal({
  String id = 'proposal-1',
  String title = 'Schedule Car Oil Change & Inspection',
  String sourceModule = 'finance',
  String status = 'pending',
  DateTime? start,
  DateTime? end,
  String? rationale = 'Post-Asr free gap · low cognitive energy needed.',
  String? cognitiveProfile = 'physical_errand',
  String? lifeosEventId,
  List<SupervisorSlotCandidate> candidates = const [],
  SupervisorProposalConflict? conflict,
  String? sourceTitle,
  DateTime? createdAt,
}) => SupervisorProposalView(
  id: id,
  title: title,
  sourceModule: sourceModule,
  status: status,
  proposedStart: start ?? DateTime(2026, 12, 17, 16, 15),
  proposedEnd: end ?? DateTime(2026, 12, 17, 17, 15),
  rationale: rationale,
  cognitiveProfile: cognitiveProfile,
  lifeosEventId: lifeosEventId,
  candidates: candidates,
  conflict: conflict,
  sourceTitle: sourceTitle,
  createdAt: createdAt,
);

/// A second deterministic pending proposal with a different profile.
SupervisorProposalView sampleSecondProposal() => sampleProposal(
  id: 'proposal-2',
  title: 'Deep work: draft the Q1 plan',
  sourceModule: 'ai_coach',
  start: DateTime(2026, 12, 18, 9),
  end: DateTime(2026, 12, 18, 10, 30),
  rationale: null,
  cognitiveProfile: 'deep_creative',
  candidates: [
    SupervisorSlotCandidate(
      start: DateTime(2026, 12, 18, 9),
      end: DateTime(2026, 12, 18, 10, 30),
      compatibility: 91,
    ),
    SupervisorSlotCandidate(
      start: DateTime(2026, 12, 18, 14),
      end: DateTime(2026, 12, 18, 15, 30),
      compatibility: 76,
    ),
  ],
);

/// A populated Supervisor state for widget and golden fixtures.
SupervisorProposalsPopulated samplePopulated({
  List<SupervisorProposalView>? proposals,
  List<SupervisorProposalView> scheduled = const [],
  bool offline = false,
  String? actionInFlight,
  bool actionFailed = false,
  bool rebalanceRunning = false,
  bool rebalanceFailed = false,
  RebalancePlanView? rebalancePlan,
}) => SupervisorProposalsPopulated(
  proposals: proposals ?? [sampleProposal(), sampleSecondProposal()],
  scheduled: scheduled,
  offline: offline,
  actionInFlight: actionInFlight,
  actionFailed: actionFailed,
  rebalanceRunning: rebalanceRunning,
  rebalanceFailed: rebalanceFailed,
  rebalancePlan: rebalancePlan,
);

/// A triggered Rebalance plan matching [sampleProposal] moving to Friday.
RebalancePlanView sampleRebalancePlan() {
  final moved = sampleProposal(
    id: 'rebalance-proposal-1',
    start: DateTime(2026, 12, 18, 16, 15),
    end: DateTime(2026, 12, 18, 17, 15),
    rationale: null,
  );
  return RebalancePlanView(
    triggered: true,
    reason: 'An urgent meeting collided with your 16:15 slot.',
    shifts: [
      RebalanceShiftView(
        previousProposalId: 'proposal-1',
        proposal: moved,
      ),
    ],
  );
}
