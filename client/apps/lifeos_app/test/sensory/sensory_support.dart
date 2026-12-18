/// Shared fixtures and fake gateway for TASK-505B sensory widget/golden tests.
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';

final _fixedInstant = DateTime.utc(2026, 12, 18, 9);

const _lastConversationLine =
    'Last conversation (2026-12-16): Agreed to review the Q3 forecast '
    'before Thursday’s board sync.';

SensoryPreferencesDto _preferences({bool listeningPaused = false}) =>
    SensoryPreferencesDto(
      listeningPaused: listeningPaused,
      policy: SanctuaryPolicyDto(utcOffsetMinutes: 120),
      retentionMode: 'zero_raw_audio',
    );

/// Empty, non-streaming dashboard used by unrelated widget tests.
SensoryDashboardDto emptySensoryDashboard() => SensoryDashboardDto(
  preferences: _preferences(),
  retentionMode: 'zero_raw_audio',
  streaming: false,
);

SensoryDeviceDto sampleMicDevice({
  String id = 'device-mic',
  String status = 'listening',
  List<MuteScheduleDto>? schedules,
}) => SensoryDeviceDto(
  id: id,
  deviceName: 'Living Room Mic',
  modality: 'mic',
  status: status,
  muteSchedules: schedules ?? const [],
  createdAt: _fixedInstant,
  updatedAt: _fixedInstant,
);

SensoryDeviceDto sampleGlassesDevice({
  String id = 'device-glasses',
  String status = 'listening',
  List<MuteScheduleDto>? schedules,
}) => SensoryDeviceDto(
  id: id,
  deviceName: 'Smart Glasses',
  modality: 'glasses',
  status: status,
  muteSchedules: schedules ?? const [],
  createdAt: _fixedInstant,
  updatedAt: _fixedInstant,
);

SensoryDeviceDto sampleMacDevice({
  String id = 'device-mac',
  String status = 'paused',
}) => SensoryDeviceDto(
  id: id,
  deviceName: 'Mac ScreenCaptureKit',
  modality: 'mac_screencapture',
  status: status,
  createdAt: _fixedInstant,
  updatedAt: _fixedInstant,
);

/// Populated dashboard with a listening mic, sanctuary-muted glasses and a
/// paused Mac capture node, ready for the Sensory Nodes golden.
SensoryDashboardDto sampleSensoryDashboard({
  bool streaming = false,
  bool listeningPaused = false,
  String? activeSanctuaryReason = 'prayer_window',
  List<SensoryDeviceDto>? devices,
}) {
  final resolvedDevices =
      devices ??
      [
        sampleMicDevice(
          schedules: [
            MuteScheduleDto(
              label: 'Work',
              startMinute: 9 * 60,
              endMinute: 17 * 60,
              days: const [1, 2, 3, 4, 5],
            ),
            MuteScheduleDto(
              label: 'Sleep',
              startMinute: 22 * 60,
              endMinute: 6 * 60,
            ),
          ],
        ),
        sampleGlassesDevice(status: 'sanctuary_muted'),
        sampleMacDevice(),
      ];
  return SensoryDashboardDto(
    devices: resolvedDevices,
    preferences: _preferences(listeningPaused: listeningPaused),
    activeSanctuaryReason: activeSanctuaryReason,
    retentionMode: 'zero_raw_audio',
    streaming: streaming,
  );
}

/// Streaming dashboard where the living-room mic and glasses are live.
SensoryDashboardDto streamingSensoryDashboard() => sampleSensoryDashboard(
  activeSanctuaryReason: null,
  streaming: true,
  devices: [
    sampleMicDevice(
      schedules: [
        MuteScheduleDto(
          label: 'Work',
          startMinute: 9 * 60,
          endMinute: 17 * 60,
          days: const [1, 2, 3, 4, 5],
        ),
      ],
    ),
    sampleGlassesDevice(),
    sampleMacDevice(status: 'listening'),
  ],
);

SensoryProposalDto sampleOwedProposal({
  String id = 'proposal-owed-1',
  String status = 'pending',
}) => SensoryProposalDto(
  id: id,
  kind: 'commitment_by_me',
  status: status,
  title: 'Send the Q3 forecast to Omar',
  personName: 'Omar Khaled',
  payload: const <String, Object?>{'due': '2026-12-20'},
  createdAt: _fixedInstant,
);

SensoryProposalDto sampleWaitingProposal({
  String id = 'proposal-wait-1',
  String status = 'pending',
}) => SensoryProposalDto(
  id: id,
  kind: 'commitment_to_me',
  status: status,
  title: 'Share the signed contract draft',
  personName: 'Sara Adel',
  payload: const <String, Object?>{'due': '2026-12-22'},
  createdAt: _fixedInstant,
);

List<SensoryProposalDto> sampleProposals() => [
  sampleOwedProposal(),
  sampleWaitingProposal(),
];

CommitmentDto sampleCommitment({
  required String id,
  required String direction,
  required String description,
  String personName = 'Omar Khaled',
}) => CommitmentDto(
  id: id,
  relationshipId: 'rel-1',
  personName: personName,
  direction: direction,
  description: description,
  status: 'open',
  createdAt: _fixedInstant,
);

BriefDto sampleBrief({String personId = 'rel-1'}) => BriefDto(
  personId: personId,
  personName: 'Omar Khaled',
  role: 'close_kin',
  roleLabel: 'Close family',
  lastConversation:
      'Agreed to review the Q3 forecast before Thursday’s board sync.',
  lastContactAt: DateTime.utc(2026, 12, 16, 18, 30),
  openPromises: [
    sampleCommitment(
      id: 'commitment-owe-1',
      direction: 'owed_by_me',
      description: 'Send the Q3 forecast',
    ),
    sampleCommitment(
      id: 'commitment-wait-1',
      direction: 'waiting_for',
      description: 'Board deck feedback',
    ),
  ],
  recentFacts: const ['Prefers concise morning calls'],
  briefLines: const [
    'Omar Khaled · Close family',
    _lastConversationLine,
    'You owe: Send the Q3 forecast · Waiting for: Board deck feedback',
  ],
);

/// Brief with no conversation, promises or facts to verify the empty state.
BriefDto emptyBrief({String personId = 'rel-empty'}) => BriefDto(
  personId: personId,
  personName: 'Layla Hassan',
  role: 'extended_kin',
  roleLabel: 'Extended family',
  briefLines: const [
    'Layla Hassan · Extended family',
    'No recent conversation yet',
    'No open promises',
  ],
);

/// In-memory fake implementing every sensory endpoint with failure injection.
class FakeSensoryGateway implements SensoryGateway {
  FakeSensoryGateway({
    SensoryDashboardDto? dashboard,
    List<SensoryProposalDto>? proposals,
    Map<String, BriefDto>? briefs,
    this.fetchError,
    this.briefError,
    this.registerError,
    this.updateError,
    this.pauseError,
    this.resumeError,
    this.forgetError,
    this.approveError,
  }) : dashboard = dashboard ?? emptySensoryDashboard(),
       proposals = proposals ?? const <SensoryProposalDto>[],
       briefs = briefs ?? <String, BriefDto>{};

  /// Empty non-streaming fake for unrelated widget tests.
  factory FakeSensoryGateway.empty() => FakeSensoryGateway();

  SensoryDashboardDto dashboard;
  List<SensoryProposalDto> proposals;
  Map<String, BriefDto> briefs;

  SensoryFailure? fetchError;
  SensoryFailure? briefError;
  SensoryFailure? registerError;
  SensoryFailure? updateError;
  SensoryFailure? pauseError;
  SensoryFailure? resumeError;
  SensoryFailure? forgetError;
  SensoryFailure? approveError;

  Completer<void>? fetchGate;
  Completer<void>? briefGate;

  PurgeCountsDto forgetPurge = PurgeCountsDto(
    commitmentsWiped: 1,
    eventsWiped: 2,
    factsWiped: 1,
    rawAudioBytesWiped: 4096,
    transcriptsWiped: 3,
  );

  int dashboardFetches = 0;
  int proposalFetches = 0;
  int briefFetches = 0;
  int pauseCalls = 0;
  int resumeCalls = 0;
  int forgetCalls = 0;
  final List<RegisterDeviceRequest> registrations = [];
  final List<(String, UpdateDeviceRequest)> updates = [];
  final List<String> approvedIds = [];

  @override
  Future<SensoryDashboardDto> fetchDashboard() async {
    dashboardFetches++;
    final gate = fetchGate;
    if (gate != null) await gate.future;
    final error = fetchError;
    if (error != null) throw error;
    return dashboard;
  }

  @override
  Future<List<SensoryProposalDto>> fetchProposals({String? status}) async {
    proposalFetches++;
    final gate = fetchGate;
    if (gate != null) await gate.future;
    final error = fetchError;
    if (error != null) throw error;
    if (status == null) return [...proposals];
    return [
      for (final proposal in proposals)
        if (proposal.status == status) proposal,
    ];
  }

  @override
  Future<SensoryDeviceDto> registerDevice(RegisterDeviceRequest request) async {
    final error = registerError;
    if (error != null) throw error;
    registrations.add(request);
    final status = dashboard.preferences.listeningPaused
        ? 'paused'
        : switch (dashboard.activeSanctuaryReason) {
            null => 'listening',
            'private_room' => 'paused',
            _ => 'sanctuary_muted',
          };
    final device = SensoryDeviceDto(
      id: 'device-${request.modality}-${registrations.length}',
      deviceName: request.deviceName,
      modality: request.modality,
      status: status,
      muteSchedules: request.muteSchedules,
      createdAt: _fixedInstant,
      updatedAt: _fixedInstant,
    );
    dashboard = copySensoryDashboard(
      dashboard: dashboard,
      devices: [...dashboard.devices, device],
    );
    return device;
  }

  @override
  Future<SensoryDeviceDto> updateDevice(
    String deviceId,
    UpdateDeviceRequest request,
  ) async {
    final error = updateError;
    if (error != null) throw error;
    updates.add((deviceId, request));
    final index = dashboard.devices.indexWhere(
      (device) => device.id == deviceId,
    );
    if (index < 0) {
      throw const SensoryFailure(
        'device not found',
        kind: SensoryFailureKind.notFound,
        statusCode: 404,
      );
    }
    final existing = dashboard.devices[index];
    var status = request.status ?? existing.status;
    if (request.status == 'listening') {
      if (dashboard.preferences.listeningPaused) {
        status = 'paused';
      } else if (dashboard.activeSanctuaryReason != null) {
        status = dashboard.activeSanctuaryReason == 'private_room'
            ? 'paused'
            : 'sanctuary_muted';
      }
    }
    final updated = SensoryDeviceDto(
      id: existing.id,
      deviceName: request.deviceName ?? existing.deviceName,
      modality: existing.modality,
      status: status,
      muteSchedules: request.muteSchedules ?? existing.muteSchedules,
      createdAt: existing.createdAt,
      updatedAt: _fixedInstant,
    );
    dashboard = copySensoryDashboard(
      dashboard: dashboard,
      devices: [
        for (var i = 0; i < dashboard.devices.length; i++)
          if (i == index) updated else dashboard.devices[i],
      ],
    );
    return updated;
  }

  @override
  Future<PrivacyActionDto> pauseListening() async {
    pauseCalls++;
    final error = pauseError;
    if (error != null) throw error;
    dashboard = copySensoryDashboard(
      dashboard: dashboard,
      devices: [
        for (final device in dashboard.devices)
          if (device.status == 'listening')
            copySensoryDeviceWithStatus(
              device,
              'paused',
              updatedAt: _fixedInstant,
            )
          else
            device,
      ],
      preferences: copySensoryPreferences(
        preferences: dashboard.preferences,
        listeningPaused: true,
      ),
      streaming: false,
    );
    return PrivacyActionDto(
      listeningPaused: true,
      purge: PurgeCountsDto(
        commitmentsWiped: 0,
        eventsWiped: 1,
        factsWiped: 0,
        rawAudioBytesWiped: 2048,
        transcriptsWiped: 1,
      ),
      status: 'paused',
    );
  }

  @override
  Future<PrivacyActionDto> resumeListening() async {
    resumeCalls++;
    final error = resumeError;
    if (error != null) throw error;
    final reason = dashboard.activeSanctuaryReason;
    final next = switch (reason) {
      null => 'listening',
      'private_room' => 'paused',
      _ => 'sanctuary_muted',
    };
    dashboard = copySensoryDashboard(
      dashboard: dashboard,
      devices: [
        for (final device in dashboard.devices)
          if (device.status == 'paused')
            copySensoryDeviceWithStatus(
              device,
              next,
              updatedAt: _fixedInstant,
            )
          else
            device,
      ],
      preferences: copySensoryPreferences(
        preferences: dashboard.preferences,
        listeningPaused: false,
      ),
    );
    return PrivacyActionDto(
      listeningPaused: false,
      purge: PurgeCountsDto(
        commitmentsWiped: 0,
        eventsWiped: 0,
        factsWiped: 0,
        rawAudioBytesWiped: 0,
        transcriptsWiped: 0,
      ),
      status: next,
    );
  }

  @override
  Future<PrivacyActionDto> forgetLastFiveMinutes() async {
    forgetCalls++;
    final error = forgetError;
    if (error != null) throw error;
    return PrivacyActionDto(
      listeningPaused: dashboard.preferences.listeningPaused,
      purge: forgetPurge,
      status: 'forgotten',
    );
  }

  @override
  Future<SensoryProposalDto> approveProposal(String proposalId) async {
    approvedIds.add(proposalId);
    final error = approveError;
    if (error != null) throw error;
    final index = proposals.indexWhere((proposal) => proposal.id == proposalId);
    if (index < 0) {
      throw const SensoryFailure(
        'proposal not found',
        kind: SensoryFailureKind.notFound,
        statusCode: 404,
      );
    }
    final existing = proposals[index];
    final approved = SensoryProposalDto(
      id: existing.id,
      kind: existing.kind,
      status: 'approved',
      title: existing.title,
      personName: existing.personName,
      payload: existing.payload,
      commitmentId: existing.commitmentId ?? 'commitment-${existing.id}',
      calendarProposalId: 'calendar-proposal-${existing.id}',
      externalTaskId: 'clickup-task-${existing.id}',
      approvedAt: _fixedInstant,
      createdAt: existing.createdAt,
    );
    proposals = [
      for (var i = 0; i < proposals.length; i++)
        if (i == index) approved else proposals[i],
    ];
    return approved;
  }

  @override
  Future<BriefDto> fetchPersonBrief(String personId) async {
    briefFetches++;
    final gate = briefGate;
    if (gate != null) await gate.future;
    final error = briefError;
    if (error != null) throw error;
    final brief = briefs[personId];
    if (brief == null) {
      throw const SensoryFailure(
        'brief not found',
        kind: SensoryFailureKind.notFound,
        statusCode: 404,
      );
    }
    return brief;
  }
}
