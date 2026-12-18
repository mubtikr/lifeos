/// Sensory nodes, privacy kill-switch and promise triage state (TASK-505B).
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';

/// Immutable sensory snapshot shown by Connectors, Today's kill-switch pill
/// and the post-meeting promises triage card.
class SensoryState {
  /// Creates a sensory state.
  const SensoryState({
    required this.dashboard,
    this.proposals = const [],
    this.offline = false,
  });

  /// Latest dashboard snapshot (devices, preferences, streaming, retention).
  final SensoryDashboardDto dashboard;

  /// Pending post-meeting promise proposals awaiting approval.
  final List<SensoryProposalDto> proposals;

  /// True when a refresh failed and the last snapshot is being shown cached.
  final bool offline;

  /// Pending proposals owed by the user.
  List<SensoryProposalDto> get owedByMe => [
    for (final proposal in proposals)
      if (isOwedByMeProposal(proposal) && isPendingProposal(proposal)) proposal,
  ];

  /// Pending proposals waiting on someone else.
  List<SensoryProposalDto> get waitingFor => [
    for (final proposal in proposals)
      if (isWaitingForProposal(proposal) && isPendingProposal(proposal))
        proposal,
  ];

  /// Total pending proposals.
  int get pendingProposalCount => owedByMe.length + waitingFor.length;

  /// Returns a copy with the provided overrides.
  SensoryState copyWith({
    SensoryDashboardDto? dashboard,
    List<SensoryProposalDto>? proposals,
    bool? offline,
  }) => SensoryState(
    dashboard: dashboard ?? this.dashboard,
    proposals: proposals ?? this.proposals,
    offline: offline ?? this.offline,
  );
}

/// Loads and mutates sensory nodes, privacy actions and promise proposals.
class SensoryController extends AsyncNotifier<SensoryState> {
  @override
  Future<SensoryState> build() => _load();

  SensoryGateway get _gateway => ref.read(sensoryGatewayProvider);

  Future<SensoryState> _load() async {
    final dashboard = await _gateway.fetchDashboard();
    final proposals = await _gateway.fetchProposals(status: 'pending');
    return SensoryState(dashboard: dashboard, proposals: proposals);
  }

  /// Reloads while keeping the previous snapshot visible when offline.
  Future<void> refresh() async {
    final previous = state.value;
    try {
      final loaded = await _load();
      state = AsyncData(loaded.copyWith(offline: false));
    } on Object catch (error, stack) {
      if (previous != null) {
        state = AsyncData(previous.copyWith(offline: true));
      } else {
        state = AsyncError<SensoryState>(error, stack);
      }
    }
  }

  /// Registers a microphone, smart glasses or Mac ScreenCaptureKit node.
  Future<SensoryDeviceDto> registerDevice({
    required String deviceName,
    required String modality,
  }) async {
    final device = await _gateway.registerDevice(
      RegisterDeviceRequest(deviceName: deviceName, modality: modality),
    );
    final current = state.value;
    if (current != null) {
      final devices = [
        for (final existing in current.dashboard.devices)
          if (existing.id != device.id) existing,
        device,
      ];
      state = AsyncData(
        current.copyWith(
          dashboard: copySensoryDashboard(
            dashboard: current.dashboard,
            devices: devices,
          ),
        ),
      );
    }
    return device;
  }

  /// Updates a node's status or mute schedules.
  Future<SensoryDeviceDto> updateDevice(
    String deviceId, {
    String? status,
    List<MuteScheduleDto>? muteSchedules,
  }) async {
    final updated = await _gateway.updateDevice(
      deviceId,
      UpdateDeviceRequest(muteSchedules: muteSchedules, status: status),
    );
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          dashboard: copySensoryDashboard(
            dashboard: current.dashboard,
            devices: [
              for (final device in current.dashboard.devices)
                if (device.id == deviceId) updated else device,
            ],
          ),
        ),
      );
    }
    return updated;
  }

  /// Global 1-tap Pause Listening across every node.
  Future<PrivacyActionDto> pauseListening() async {
    final action = await _gateway.pauseListening();
    final current = state.value;
    if (current != null) {
      final now = DateTime.now().toUtc();
      final devices = [
        for (final device in current.dashboard.devices)
          if (device.status == 'listening')
            copySensoryDeviceWithStatus(device, 'paused', updatedAt: now)
          else
            device,
      ];
      state = AsyncData(
        current.copyWith(
          dashboard: copySensoryDashboard(
            dashboard: current.dashboard,
            devices: devices,
            preferences: copySensoryPreferences(
              preferences: current.dashboard.preferences,
              listeningPaused: action.listeningPaused,
            ),
            streaming: false,
          ),
        ),
      );
    }
    return action;
  }

  /// Resumes listening after a global pause.
  Future<PrivacyActionDto> resumeListening() async {
    final action = await _gateway.resumeListening();
    final current = state.value;
    if (current != null) {
      final reason = current.dashboard.activeSanctuaryReason;
      final next = switch (reason) {
        null => 'listening',
        'private_room' => 'paused',
        _ => 'sanctuary_muted',
      };
      final now = DateTime.now().toUtc();
      final devices = [
        for (final device in current.dashboard.devices)
          if (device.status == 'paused')
            copySensoryDeviceWithStatus(device, next, updatedAt: now)
          else
            device,
      ];
      state = AsyncData(
        current.copyWith(
          dashboard: copySensoryDashboard(
            dashboard: current.dashboard,
            devices: devices,
            preferences: copySensoryPreferences(
              preferences: current.dashboard.preferences,
              listeningPaused: action.listeningPaused,
            ),
          ),
        ),
      );
    }
    return action;
  }

  /// 1-tap Forget Last 5 Min purge.
  Future<PrivacyActionDto> forgetLastFiveMinutes() =>
      _gateway.forgetLastFiveMinutes();

  /// Approves a promise proposal, turning it into a ClickUp task + calendar
  /// suggestion on the backend.
  Future<SensoryProposalDto> approveProposal(String proposalId) async {
    final updated = await _gateway.approveProposal(proposalId);
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          proposals: [
            for (final proposal in current.proposals)
              if (proposal.id == proposalId) updated else proposal,
          ],
        ),
      );
    }
    return updated;
  }

  /// Loads the 3-line pre-meeting HUD brief for one relationship.
  Future<BriefDto> fetchPersonBrief(String personId) =>
      _gateway.fetchPersonBrief(personId);
}

/// The sensory controller provider.
final AsyncNotifierProvider<SensoryController, SensoryState>
sensoryControllerProvider =
    AsyncNotifierProvider<SensoryController, SensoryState>(
      SensoryController.new,
      retry: (retryCount, error) => null,
    );

/// Pre-meeting HUD brief per relationship id.
final FutureProviderFamily<BriefDto, String> personBriefProvider =
    FutureProvider.autoDispose.family<BriefDto, String>(
      (ref, personId) =>
          ref.watch(sensoryGatewayProvider).fetchPersonBrief(personId),
      retry: (retryCount, error) => null,
    );
