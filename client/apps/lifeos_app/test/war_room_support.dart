import 'dart:async';

import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';

import 'supervisor_support.dart';

/// Fixed controller for widget and golden tests.
class FixedWarRoomController extends WarRoomController {
  /// Creates a controller that always resolves to [initial].
  FixedWarRoomController(this.initial);

  /// State returned by `build()`.
  final WarRoomState initial;

  @override
  Future<WarRoomState> build() async => initial;
}

/// Pending controller that never resolves (Loading face).
class PendingWarRoomController extends WarRoomController {
  @override
  Future<WarRoomState> build() => Completer<WarRoomState>().future;
}

/// Fixed "today" used by every fixture and golden.
final DateTime warRoomToday = DateTime(2026, 12, 17);

/// One populated day row.
WarRoomDay warRoomDay({
  required DateTime date,
  int deep = 5400,
  int maintenance = 1800,
  int drift = 1200,
  WarRoomHighlight? highlight,
  List<WarRoomPrayerAnchor> prayers = const [
    WarRoomPrayerAnchor(name: 'fajr', status: 'ontime'),
    WarRoomPrayerAnchor(name: 'dhuhr', status: 'congregation'),
  ],
}) => WarRoomDay(
  date: date,
  deepWorkSec: deep,
  workMaintenanceSec: maintenance,
  driftSec: drift,
  totalSec: deep + maintenance + drift,
  highlight:
      highlight ??
      const WarRoomHighlight(
        title: 'Ship Shelvo Auth',
        category: 'satisfaction',
      ),
  prayers: prayers,
);

/// Seven populated days ending on [warRoomToday].
List<WarRoomDay> warRoomWeek() => [
  for (var offset = 6; offset >= 0; offset--)
    warRoomDay(
      date: warRoomToday.subtract(Duration(days: offset)),
      deep: 3600 + ((6 - offset) * 900),
      drift: 600 + ((offset % 3) * 600),
      prayers: offset == 2
          ? const [WarRoomPrayerAnchor(name: 'fajr', status: 'ontime')]
          : const [
              WarRoomPrayerAnchor(name: 'fajr', status: 'ontime'),
              WarRoomPrayerAnchor(name: 'dhuhr', status: 'congregation'),
              WarRoomPrayerAnchor(name: 'asr', status: 'ontime'),
            ],
    ),
];

/// Rich inspector fixture.
const warRoomInspector = WarRoomInspectorData(
  briefingMessage:
      'Deep work is peaking before Asr — protect the checkout flow block.',
  linkedNotes: [
    WarRoomLinkedNote(
      title: 'The Effective Executive',
      subtitle: 'book · knowledge',
    ),
    WarRoomLinkedNote(
      title: 'User prefers focused mornings before 10:00',
      subtitle: 'highlight',
      source: 'memory',
    ),
  ],
  latestReview: WarRoomStrategyReview(
    weekStart: '2026-12-14',
    message: 'Two of three highlights landed; drift spiked Thursday afternoon.',
    cardCount: 3,
  ),
  clickupTasks: [
    WarRoomClickUpTask(
      title: 'Ship Shelvo Auth',
      workspaceTag: 'Work',
      status: 'in_progress',
    ),
    WarRoomClickUpTask(
      title: 'Review Q1 budget',
      workspaceTag: 'Private',
      status: 'open',
    ),
  ],
);

/// Blank inspector (every sub-section on its empty face).
const WarRoomInspectorData emptyWarRoomInspector = WarRoomInspectorData.empty;

/// Supervisor queue fixture for the War Room tests and goldens (two pending
/// proposals plus one approved this session so both canvas chip styles show).
SupervisorProposalsPopulated warRoomSupervisor() => samplePopulated(
  proposals: [sampleProposal(), sampleSecondProposal()],
  scheduled: [
    sampleProposal(
      id: 'scheduled-1',
      title: 'Morning run',
      status: 'approved',
      start: DateTime(2026, 12, 17, 7),
      end: DateTime(2026, 12, 17, 7, 30),
      rationale: null,
      lifeosEventId: 'lifeos:test-scheduled-1',
    ),
  ],
);

/// The populated face with the given [section].
WarRoomPopulated warRoomPopulated({
  WarRoomSection section = WarRoomSection.weeklyWarRoom,
  bool offline = false,
  bool paletteOpen = false,
  bool reviewRunning = false,
  bool reviewFailed = false,
  WarRoomInspectorData inspector = warRoomInspector,
}) {
  final week = warRoomWeek();
  return WarRoomPopulated(
    day: week.last,
    week: week,
    inspector: inspector,
    section: section,
    offline: offline,
    paletteOpen: paletteOpen,
    reviewRunning: reviewRunning,
    reviewFailed: reviewFailed,
  );
}
