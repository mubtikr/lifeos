/// AI Calendar Supervisor proposal queue state (TASK-502; Doc 02 §2.4).
///
/// Drives all three placements from one shared source of truth — the Today
/// Home triage sheet, the Future Self coach inline card and the macOS War
/// Room Right Inspector queue. Sealed states + exhaustive switch keep all
/// five mandatory faces explicit (Doc 01 §8-9): Loading, Empty, Populated,
/// Offline/Cached and Error.
library;

import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/horizon/data/calendar_write_host.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:native_bridge/native_bridge.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'supervisor_proposals_controller.g.dart';

/// One of the Supervisor queue's five mandated faces.
sealed class SupervisorProposalsState {
  const SupervisorProposalsState();
}

/// Calm obsidian shimmer skeletons before the first answer lands.
final class SupervisorProposalsLoading extends SupervisorProposalsState {
  /// Creates the loading face.
  const SupervisorProposalsLoading();
}

/// No pending proposal awaits a decision.
final class SupervisorProposalsEmpty extends SupervisorProposalsState {
  /// Creates the empty face.
  const SupervisorProposalsEmpty();
}

/// The queue could not be loaded and no cached proposals exist.
final class SupervisorProposalsError extends SupervisorProposalsState {
  /// Creates the error face.
  const SupervisorProposalsError();
}

/// Pending proposals ready for a decision (or the cached offline face).
final class SupervisorProposalsPopulated extends SupervisorProposalsState {
  /// Creates the populated face.
  const SupervisorProposalsPopulated({
    required this.proposals,
    this.scheduled = const [],
    this.offline = false,
    this.actionInFlight,
    this.actionFailed = false,
    this.rebalanceRunning = false,
    this.rebalanceFailed = false,
    this.rebalancePlan,
  });

  /// Pending proposals in proposed-start order.
  final List<SupervisorProposalView> proposals;

  /// Proposals approved this session (rendered tinted on the War Room
  /// canvas as the `[LifeOS]` events now on the calendar).
  final List<SupervisorProposalView> scheduled;

  /// True when the encrypted cache is serving while offline.
  final bool offline;

  /// Proposal id whose approve/shift call is in flight, if any.
  final String? actionInFlight;

  /// True when the last approve/shift/dismiss call failed (calm copy).
  final bool actionFailed;

  /// True while the 1-tap Day Rebalance request is in flight.
  final bool rebalanceRunning;

  /// True when the last rebalance request failed (calm copy).
  final bool rebalanceFailed;

  /// The open Day Rebalance plan view, when one is being shown.
  final RebalancePlanView? rebalancePlan;

  /// Returns a copy with the given fields changed.
  SupervisorProposalsPopulated copyWith({
    List<SupervisorProposalView>? proposals,
    List<SupervisorProposalView>? scheduled,
    bool? offline,
    String? actionInFlight,
    bool clearActionInFlight = false,
    bool? actionFailed,
    bool? rebalanceRunning,
    bool? rebalanceFailed,
    RebalancePlanView? rebalancePlan,
    bool clearRebalancePlan = false,
  }) => SupervisorProposalsPopulated(
    proposals: proposals ?? this.proposals,
    scheduled: scheduled ?? this.scheduled,
    offline: offline ?? this.offline,
    actionInFlight: clearActionInFlight
        ? null
        : (actionInFlight ?? this.actionInFlight),
    actionFailed: actionFailed ?? this.actionFailed,
    rebalanceRunning: rebalanceRunning ?? this.rebalanceRunning,
    rebalanceFailed: rebalanceFailed ?? this.rebalanceFailed,
    rebalancePlan: clearRebalancePlan
        ? null
        : (rebalancePlan ?? this.rebalancePlan),
  );
}

/// Loads the pending proposals and owns approve / shift / dismiss / rebalance.
@Riverpod(keepAlive: true)
class SupervisorProposals extends _$SupervisorProposals {
  bool _dismissInFlight = false;

  @override
  Future<SupervisorProposalsState> build() {
    final gateway = ref.watch(supervisorGatewayProvider);
    return _load(gateway);
  }

  bool get _busy {
    if (_dismissInFlight) return true;
    final current = state.value;
    return current is SupervisorProposalsPopulated &&
        (current.actionInFlight != null || current.rebalanceRunning);
  }

  Future<SupervisorProposalsState> _load(SupervisorGateway gateway) async {
    try {
      final pending = await gateway.listPending();
      await _cache(pending);
      return _faceFor(pending);
    } on SupervisorFailure {
      final cached = await _readCache();
      final pendingCached = [
        for (final proposal in cached)
          if (proposal.isPending) proposal,
      ];
      if (pendingCached.isNotEmpty) {
        return SupervisorProposalsPopulated(
          proposals: pendingCached,
          offline: true,
        );
      }
      return const SupervisorProposalsError();
    }
  }

  /// Re-loads the queue after a retry tap.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _load(ref.read(supervisorGatewayProvider)),
    );
  }

  /// Approves [proposalId] — writes the `[LifeOS]` event idempotently and, on
  /// iOS, stamps it into Apple EventKit through the existing Pigeon bridge.
  Future<void> approve(String proposalId) async {
    final current = state.value;
    if (current is! SupervisorProposalsPopulated) return;
    if (_busy) return;
    final target = _findById(current.proposals, proposalId);
    if (target == null) return;
    state = AsyncData(
      current.copyWith(actionInFlight: proposalId, actionFailed: false),
    );
    try {
      final outcome = await ref
          .read(supervisorGatewayProvider)
          .approve(proposalId);
      if (outcome.proposal.status != 'approved') {
        throw const SupervisorFailure('unexpected approve status');
      }
      await _writeAppleEvent(outcome.event);
      final latest = _latestPopulated();
      final base = latest?.proposals ?? current.proposals;
      final remaining = [
        for (final proposal in base)
          if (proposal.id != proposalId) proposal,
      ];
      final approved = _asApproved(outcome.proposal, target);
      final scheduled = [...?latest?.scheduled, approved];
      final plan = _prunePlan(latest?.rebalancePlan, proposalId);
      await _cache(remaining);
      state = AsyncData(
        _faceFor(remaining, scheduled: scheduled, rebalancePlan: plan),
      );
    } on SupervisorFailure {
      state = AsyncData(current.copyWith(actionFailed: true));
    }
  }

  /// Shifts [proposalId] to the backend's next optimal pending slot.
  Future<void> shift(String proposalId) async {
    final current = state.value;
    if (current is! SupervisorProposalsPopulated) return;
    if (_busy) return;
    if (_findById(current.proposals, proposalId) == null) return;
    state = AsyncData(
      current.copyWith(actionInFlight: proposalId, actionFailed: false),
    );
    try {
      final shifted = await ref
          .read(supervisorGatewayProvider)
          .shift(proposalId);
      final latest = _latestPopulated();
      final base = latest?.proposals ?? current.proposals;
      final next = sortSupervisorProposals([
        for (final proposal in base)
          if (proposal.id != proposalId) proposal,
        shifted,
      ]);
      final plan = _prunePlan(latest?.rebalancePlan, proposalId);
      await _cache(next);
      state = AsyncData(
        _faceFor(
          next,
          scheduled: latest?.scheduled ?? current.scheduled,
          rebalancePlan: plan,
        ),
      );
    } on SupervisorFailure {
      state = AsyncData(current.copyWith(actionFailed: true));
    }
  }

  /// Dismisses [proposalId]. The card leaves immediately (so swipe-away
  /// settles on the next card) and is restored with calm copy if the API
  /// rejects the dismissal.
  Future<void> dismiss(String proposalId) async {
    final current = state.value;
    if (current is! SupervisorProposalsPopulated) return;
    if (_busy) return;
    final target = _findById(current.proposals, proposalId);
    if (target == null) return;
    _dismissInFlight = true;
    final remaining = [
      for (final proposal in current.proposals)
        if (proposal.id != proposalId) proposal,
    ];
    final plan = _prunePlan(current.rebalancePlan, proposalId);
    final face = _faceFor(
      remaining,
      scheduled: current.scheduled,
      rebalancePlan: plan,
      offline: current.offline,
    );
    state = AsyncData(
      face is SupervisorProposalsPopulated
          ? SupervisorProposalsPopulated(
              proposals: face.proposals,
              scheduled: face.scheduled,
              rebalancePlan: face.rebalancePlan,
              offline: face.offline,
              actionInFlight: proposalId,
            )
          : face,
    );
    await _cache(remaining);
    try {
      await ref.read(supervisorGatewayProvider).dismiss(proposalId);
    } on SupervisorFailure {
      final latest = _latestPopulated();
      final base = latest?.proposals ?? remaining;
      final restored = sortSupervisorProposals([...base, target]);
      await _cache(restored);
      state = AsyncData(
        SupervisorProposalsPopulated(
          proposals: restored,
          scheduled: current.scheduled,
          rebalancePlan: latest?.rebalancePlan ?? current.rebalancePlan,
          offline: current.offline,
          actionFailed: true,
        ),
      );
    } finally {
      _dismissInFlight = false;
      final latest = _latestPopulated();
      if (latest != null && latest.actionInFlight == proposalId) {
        state = AsyncData(latest.copyWith(clearActionInFlight: true));
      }
    }
  }

  /// Runs the 1-tap Level 3 Day Rebalance and opens the plan view.
  Future<RebalancePlanView?> rebalance({DateTime? date}) async {
    final current = state.value;
    if (current is SupervisorProposalsPopulated) {
      if (_busy) {
        return null;
      }
      state = AsyncData(
        current.copyWith(
          rebalanceRunning: true,
          rebalanceFailed: false,
          clearRebalancePlan: true,
        ),
      );
    } else if (current is SupervisorProposalsLoading) {
      return null;
    } else if (_busy) {
      return null;
    } else {
      state = const AsyncLoading();
    }
    try {
      final plan = await ref
          .read(supervisorGatewayProvider)
          .rebalance(date: date);
      final latest = _latestPopulated();
      final base = latest?.proposals ?? const <SupervisorProposalView>[];
      final merged = _mergePlan(base, plan);
      await _cache(merged);
      state = AsyncData(
        SupervisorProposalsPopulated(
          proposals: merged,
          scheduled: latest?.scheduled ?? const [],
          rebalancePlan: plan,
        ),
      );
      return plan;
    } on SupervisorFailure {
      final latest = state.value;
      if (latest is SupervisorProposalsPopulated) {
        state = AsyncData(
          latest.copyWith(rebalanceRunning: false, rebalanceFailed: true),
        );
      } else {
        state = const AsyncData(SupervisorProposalsError());
      }
      return null;
    }
  }

  /// Leaves the Day Rebalance plan view without changing the proposals.
  void closeRebalancePlan() {
    final current = state.value;
    if (current is! SupervisorProposalsPopulated) return;
    if (current.proposals.isEmpty && current.scheduled.isEmpty) {
      state = const AsyncData(SupervisorProposalsEmpty());
      return;
    }
    state = AsyncData(current.copyWith(clearRebalancePlan: true));
  }

  SupervisorProposalsPopulated? _latestPopulated() {
    final latest = state.value;
    return latest is SupervisorProposalsPopulated ? latest : null;
  }

  SupervisorProposalView? _findById(
    List<SupervisorProposalView> proposals,
    String id,
  ) {
    for (final proposal in proposals) {
      if (proposal.id == id) return proposal;
    }
    return null;
  }

  SupervisorProposalView _asApproved(
    SupervisorProposalView fromResponse,
    SupervisorProposalView fallback,
  ) {
    if (fromResponse.status == 'approved') return fromResponse;
    return SupervisorProposalView(
      id: fromResponse.id,
      title: fromResponse.title,
      sourceModule: fromResponse.sourceModule,
      status: 'approved',
      proposedStart: fromResponse.proposedStart,
      proposedEnd: fromResponse.proposedEnd,
      rationale: fromResponse.rationale,
      cognitiveProfile: fromResponse.cognitiveProfile,
      lifeosEventId: fromResponse.lifeosEventId ?? fallback.lifeosEventId,
      candidates: fromResponse.candidates,
      conflict: fromResponse.conflict,
      sourceTitle: fromResponse.sourceTitle ?? fallback.sourceTitle,
      createdAt: fromResponse.createdAt ?? fallback.createdAt,
    );
  }

  List<SupervisorProposalView> _mergePlan(
    List<SupervisorProposalView> current,
    RebalancePlanView plan,
  ) {
    final byId = <String, SupervisorProposalView>{
      for (final proposal in current) proposal.id: proposal,
    };
    for (final shift in plan.shifts) {
      byId.remove(shift.previousProposalId);
      byId[shift.proposal.id] = shift.proposal;
    }
    return sortSupervisorProposals(byId.values);
  }

  RebalancePlanView? _prunePlan(RebalancePlanView? plan, String proposalId) {
    if (plan == null) return null;
    final remaining = [
      for (final shift in plan.shifts)
        if (shift.proposal.id != proposalId) shift,
    ];
    if (remaining.isEmpty) return null;
    return RebalancePlanView(
      triggered: plan.triggered,
      reason: plan.reason,
      shifts: remaining,
    );
  }

  SupervisorProposalsState _faceFor(
    List<SupervisorProposalView> proposals, {
    List<SupervisorProposalView> scheduled = const [],
    RebalancePlanView? rebalancePlan,
    bool offline = false,
    bool actionFailed = false,
  }) {
    if (proposals.isEmpty && scheduled.isEmpty && rebalancePlan == null) {
      return const SupervisorProposalsEmpty();
    }
    return SupervisorProposalsPopulated(
      proposals: proposals,
      scheduled: scheduled,
      rebalancePlan: rebalancePlan,
      offline: offline,
      actionFailed: actionFailed,
    );
  }

  Future<List<SupervisorProposalView>> _readCache() async {
    try {
      final store = await ref.read(todayCacheStoreProvider.future);
      return await store.readSupervisorProposals();
    } on Object {
      // No cache available (first run / keychain locked) — the callers fall
      // back to the calm Error face.
      return const [];
    }
  }

  Future<void> _cache(List<SupervisorProposalView> pending) async {
    try {
      final store = await ref.read(todayCacheStoreProvider.future);
      await store.writeSupervisorProposals(pending);
    } on Object {
      // The cache is best-effort; the live queue stays authoritative.
    }
  }

  /// Stamps the approved `[LifeOS]` event into Apple EventKit on iOS through
  /// the existing Pigeon bridge (owned by the Horizon feature; imported
  /// read-only). Off Apple, or when the tag is absent, this is a no-op.
  Future<void> _writeAppleEvent(ApprovedCalendarEventView? event) async {
    if (event == null) return;
    final tag = event.lifeosEventId;
    if (tag == null || tag.isEmpty) return;
    if (!ref.read(platformCapabilitiesProvider).canUseAppleCalendar) return;
    try {
      await ref
          .read(calendarWriteHostProvider)
          .upsertLifeOsEvent(
            CalendarEventDto(
              lifeosEventId: tag,
              title: event.title,
              startIso: event.start.toUtc().toIso8601String(),
              endIso: event.end.toUtc().toIso8601String(),
              calendarId: event.calendarId,
              notes: event.notes,
            ),
          );
    } on Object {
      // The bridge degrades gracefully; the server already stored the event
      // with its lifeos_event_id so a later sync can stamp it again.
    }
  }
}
