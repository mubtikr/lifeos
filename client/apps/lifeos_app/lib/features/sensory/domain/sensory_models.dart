/// Sensory domain helpers: device modalities, sanctuary-aware status
/// resolution, mute schedule formatting and promise ledger presets
/// (TASK-505B, Doc 02 §6.3, Doc 03 §5.2-17).
library;

import 'package:api_client/api.dart';

/// Modality wire values accepted by `POST /api/v1/sensory/devices`.
enum SensoryModality {
  /// Living-room microphone node.
  mic('mic'),

  /// Smart glasses node with 3-line HUD support.
  glasses('glasses'),

  /// macOS ScreenCaptureKit system-audio capture toggle.
  macScreenCapture('mac_screencapture');

  const SensoryModality(this.wireValue);

  /// Backend wire value.
  final String wireValue;

  /// Parses a wire value, defaulting to [mic] for unknown nodes.
  static SensoryModality parse(String raw) => switch (raw) {
    'glasses' => SensoryModality.glasses,
    'mac_screencapture' => SensoryModality.macScreenCapture,
    _ => SensoryModality.mic,
  };
}

/// High-level status shown on a node pill after applying sanctuary overrides.
enum SensoryDeviceVisualStatus {
  /// Actively listening (mic/glasses) or streaming capture.
  listening,

  /// Sanctuary muted during a prayer window or sleep hours.
  sanctuaryMutedPrayer,

  /// Sanctuary muted during sleep hours.
  sanctuaryMutedSleep,

  /// Paused by the user or a private-room sanctuary.
  paused,

  /// Node is offline.
  offline,
}

/// Resolves a device's visual status using the dashboard's active sanctuary
/// reason for `sanctuary_muted` nodes.
SensoryDeviceVisualStatus sensoryDeviceVisualStatus({
  required String deviceStatus,
  required String? activeSanctuaryReason,
}) {
  return switch (deviceStatus) {
    'listening' => SensoryDeviceVisualStatus.listening,
    'paused' => SensoryDeviceVisualStatus.paused,
    'offline' => SensoryDeviceVisualStatus.offline,
    'sanctuary_muted' =>
      activeSanctuaryReason == 'sleep_hours'
          ? SensoryDeviceVisualStatus.sanctuaryMutedSleep
          : SensoryDeviceVisualStatus.sanctuaryMutedPrayer,
    _ => SensoryDeviceVisualStatus.offline,
  };
}

/// Whether a modality has a direct capture toggle in the nodes panel.
bool isToggleableSensoryModality(String modality) =>
    modality == SensoryModality.macScreenCapture.wireValue;

/// Modality for any device row.
SensoryModality sensoryModalityOf(SensoryDeviceDto device) =>
    SensoryModality.parse(device.modality);

/// Formats a minute-of-day (`0..1440`) as zero-padded 24-hour `HH:mm`.
String formatSensoryMinute(int minute) {
  final clamped = minute.clamp(0, 1440);
  if (clamped == 1440) return '24:00';
  final hours = clamped ~/ 60;
  final minutes = clamped % 60;
  final hh = hours.toString().padLeft(2, '0');
  final mm = minutes.toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// Returns whether `minute` falls inside [startMinute, endMinute) allowing
/// overnight windows when `startMinute > endMinute`, mirroring the backend
/// `ClockWindow::contains` contract.
bool sensoryClockWindowContains({
  required int startMinute,
  required int endMinute,
  required int minute,
}) {
  if (startMinute == endMinute) return false;
  if (startMinute < endMinute) {
    return minute >= startMinute && minute < endMinute;
  }
  return minute >= startMinute || minute < endMinute;
}

/// Default mute preset: work hours on weekdays (Mon–Fri, 09:00–17:00).
final MuteScheduleDto sensoryWorkHoursSchedule = MuteScheduleDto(
  label: 'Work',
  startMinute: 9 * 60,
  endMinute: 17 * 60,
  days: <int>[1, 2, 3, 4, 5],
);

/// Default mute preset: sleep hours every day (22:00–06:00 overnight).
final MuteScheduleDto sensorySleepHoursSchedule = MuteScheduleDto(
  label: 'Sleep',
  startMinute: 22 * 60,
  endMinute: 6 * 60,
);

/// Whether [proposal] belongs to the "Owed by Me" bucket.
bool isOwedByMeProposal(SensoryProposalDto proposal) =>
    proposal.kind == 'commitment_by_me';

/// Whether [proposal] belongs to the "Waiting For" bucket.
bool isWaitingForProposal(SensoryProposalDto proposal) =>
    proposal.kind == 'commitment_to_me';

/// Whether [proposal] is still pending approval.
bool isPendingProposal(SensoryProposalDto proposal) =>
    proposal.status == 'pending';

/// A commitment is owed by me when its direction is `owed_by_me`.
bool isOwedByMeCommitment(CommitmentDto commitment) =>
    commitment.direction == 'owed_by_me';

/// A commitment is waiting on someone else when direction is `waiting_for`.
bool isWaitingForCommitment(CommitmentDto commitment) =>
    commitment.direction == 'waiting_for';

/// Builds an updated device copy with a replaced status.
SensoryDeviceDto copySensoryDeviceWithStatus(
  SensoryDeviceDto device,
  String status, {
  required DateTime updatedAt,
}) => SensoryDeviceDto(
  id: device.id,
  deviceName: device.deviceName,
  modality: device.modality,
  status: status,
  muteSchedules: device.muteSchedules,
  createdAt: device.createdAt,
  updatedAt: updatedAt,
);

/// Builds a dashboard copy with replaced devices, preferences and streaming
/// derived from the dashboard contract.
SensoryDashboardDto copySensoryDashboard({
  required SensoryDashboardDto dashboard,
  List<SensoryDeviceDto>? devices,
  SensoryPreferencesDto? preferences,
  String? activeSanctuaryReason,
  bool clearSanctuaryReason = false,
  bool? streaming,
}) {
  final nextDevices = devices ?? dashboard.devices;
  final nextPreferences = preferences ?? dashboard.preferences;
  final nextReason = clearSanctuaryReason
      ? null
      : (activeSanctuaryReason ?? dashboard.activeSanctuaryReason);
  final computedStreaming =
      streaming ??
      _computeStreaming(
        devices: nextDevices,
        preferences: nextPreferences,
        activeSanctuaryReason: nextReason,
      );
  return SensoryDashboardDto(
    devices: nextDevices,
    preferences: nextPreferences,
    activeSanctuaryReason: nextReason,
    streaming: computedStreaming,
    retentionMode: dashboard.retentionMode,
  );
}

bool _computeStreaming({
  required List<SensoryDeviceDto> devices,
  required SensoryPreferencesDto preferences,
  required String? activeSanctuaryReason,
}) {
  if (preferences.listeningPaused) return false;
  if (activeSanctuaryReason != null) return false;
  for (final device in devices) {
    final modality = device.modality;
    final streams =
        modality == SensoryModality.mic.wireValue ||
        modality == SensoryModality.glasses.wireValue;
    if (streams && device.status == 'listening') return true;
  }
  return false;
}

/// Builds a preferences copy with a replaced listening pause flag.
SensoryPreferencesDto copySensoryPreferences({
  required SensoryPreferencesDto preferences,
  required bool listeningPaused,
}) => SensoryPreferencesDto(
  listeningPaused: listeningPaused,
  policy: preferences.policy,
  retentionMode: preferences.retentionMode,
);
