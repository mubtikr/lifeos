import 'dart:async';

import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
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

/// Deterministic last-sync instant rendered by the command bar/banners.
final DateTime warRoomLastSynced = DateTime(2026, 12, 17, 14, 30);

List<WarRoomPrayerAnchor> _defaultPrayers(
  DateTime date, {
  bool withAsr = false,
}) {
  DateTime at(int hour, int minute) =>
      DateTime(date.year, date.month, date.day, hour, minute);
  return [
    WarRoomPrayerAnchor(name: 'fajr', status: 'ontime', at: at(5, 30)),
    WarRoomPrayerAnchor(name: 'dhuhr', status: 'congregation', at: at(12, 30)),
    if (withAsr)
      WarRoomPrayerAnchor(name: 'asr', status: 'ontime', at: at(15, 45)),
  ];
}

List<WarRoomTimeBlock> _defaultBlocks(
  DateTime date, {
  required int deep,
  required int maintenance,
  required int drift,
}) {
  DateTime at(int hour, int minute) =>
      DateTime(date.year, date.month, date.day, hour, minute);
  final deepStart = at(5, 30);
  final maintenanceStart = at(9, 0);
  final driftStart = at(13, 0);
  return [
    WarRoomTimeBlock(
      start: deepStart,
      end: deepStart.add(Duration(seconds: deep)),
      focusClass: 'deep_work',
      durationSec: deep,
      title: 'Checkout flow deep work',
    ),
    WarRoomTimeBlock(
      start: maintenanceStart,
      end: maintenanceStart.add(Duration(seconds: maintenance)),
      focusClass: 'work_maintenance',
      durationSec: maintenance,
      title: 'Inbox & standup',
    ),
    WarRoomTimeBlock(
      start: driftStart,
      end: driftStart.add(Duration(seconds: drift)),
      focusClass: 'drift',
      durationSec: drift,
      title: 'Feed scroll',
    ),
  ];
}

/// One populated day row.
WarRoomDay warRoomDay({
  required DateTime date,
  int deep = 5400,
  int maintenance = 1800,
  int drift = 1200,
  bool laserActive = false,
  WarRoomHighlight? highlight,
  List<WarRoomPrayerAnchor>? prayers,
  List<WarRoomTimeBlock>? blocks,
}) {
  final dayHighlight =
      highlight ??
      WarRoomHighlight(
        title: 'Ship Shelvo Auth',
        category: 'satisfaction',
        start: DateTime(date.year, date.month, date.day, 8),
        end: DateTime(date.year, date.month, date.day, 10),
      );
  return WarRoomDay(
    date: date,
    deepWorkSec: deep,
    workMaintenanceSec: maintenance,
    driftSec: drift,
    totalSec: deep + maintenance + drift,
    laserActive: laserActive,
    laserStartedAt: laserActive
        ? DateTime(date.year, date.month, date.day, 13, 20)
        : null,
    highlight: dayHighlight,
    prayers: prayers ?? _defaultPrayers(date),
    blocks:
        blocks ??
        _defaultBlocks(
          date,
          deep: deep,
          maintenance: maintenance,
          drift: drift,
        ),
  );
}

/// Seven populated days ending on [warRoomToday].
List<WarRoomDay> warRoomWeek() => [
  for (var offset = 6; offset >= 0; offset--)
    () {
      final date = warRoomToday.subtract(Duration(days: offset));
      return warRoomDay(
        date: date,
        deep: 3600 + ((6 - offset) * 900),
        drift: 600 + ((offset % 3) * 600),
        prayers: offset == 2
            ? _defaultPrayers(date).take(1).toList()
            : _defaultPrayers(date, withAsr: true),
      );
    }(),
];

/// Rich calendar entries rendered in the Day grid Calendar lane.
List<WarRoomTimelineEntry> warRoomTimeline() {
  DateTime at(int hour, int minute) => DateTime(
    warRoomToday.year,
    warRoomToday.month,
    warRoomToday.day,
    hour,
    minute,
  );
  return [
    WarRoomTimelineEntry(
      id: 'cal-all-day',
      kind: 'owned',
      title: 'Quarterly planning',
      start: at(0, 0),
      end: at(23, 59),
      allDay: true,
      editable: true,
    ),
    WarRoomTimelineEntry(
      id: 'cal-owned',
      kind: 'owned',
      title: 'Deep work review',
      start: at(10, 0),
      end: at(11, 0),
      location: 'Studio',
      editable: true,
    ),
    WarRoomTimelineEntry(
      id: 'cal-external',
      kind: 'external',
      title: 'Team sync',
      start: at(11, 30),
      end: at(12, 30),
    ),
    WarRoomTimelineEntry(
      id: 'cal-proposal-event',
      kind: 'proposal',
      title: 'Evening walk',
      start: at(18, 30),
      end: at(19, 30),
    ),
    WarRoomTimelineEntry(
      id: 'cal-dismissed',
      kind: 'dismissed',
      title: 'Late call',
      start: at(20, 0),
      end: at(20, 30),
    ),
  ];
}

/// Rich inspector fixture.
final WarRoomInspectorData warRoomInspector = WarRoomInspectorData(
  briefingMessage:
      'Deep work is peaking before Asr — protect the checkout flow block.',
  briefingDate: '2026-12-17',
  briefingGeneratedAt: DateTime(2026, 12, 17, 6, 30),
  briefingCached: true,
  briefingCards: const [
    WarRoomReviewCard(
      kind: 'insight',
      title: 'Protect the morning block',
      body: 'Your deepest focus window is 08:00–10:00, before Dhuhr.',
      rows: [
        WarRoomReviewCardRow(
          label: 'Focused',
          value: '90 minutes',
          fraction: 0.75,
        ),
        WarRoomReviewCardRow(
          label: 'Drift',
          value: '20 minutes',
          fraction: 0.15,
        ),
      ],
    ),
  ],
  linkedNotes: [
    WarRoomLinkedNote(
      title: 'The Effective Executive',
      subtitle: 'book · knowledge',
      at: DateTime(2026, 12, 15, 10),
    ),
    WarRoomLinkedNote(
      title: 'User prefers focused mornings before 10:00',
      subtitle: 'highlight',
      source: 'memory',
      at: DateTime(2026, 12, 16, 9),
    ),
  ],
  latestReview: WarRoomStrategyReview(
    weekStart: '2026-12-14',
    message: 'Two of three highlights landed; drift spiked Thursday afternoon.',
    cards: const [
      WarRoomReviewCard(
        kind: 'weekly_scorecard',
        body:
            'Two of three highlights landed; drift spiked Thursday afternoon.',
        rows: [
          WarRoomReviewCardRow(
            label: 'Focused work',
            value: '12h 30m',
            fraction: 0.78,
          ),
          WarRoomReviewCardRow(
            label: 'Drift',
            value: '2h 15m',
            fraction: 0.22,
          ),
          WarRoomReviewCardRow(
            label: 'Prayer consistency',
            value: '17/21',
            fraction: 0.81,
          ),
        ],
      ),
      WarRoomReviewCard(
        kind: 'pattern',
        title: 'Evening drift pattern',
        body: 'Drift rises after 21:00 on weekdays.',
        rows: [
          WarRoomReviewCardRow(
            label: 'Late drift',
            value: '45 minutes',
            fraction: 0.45,
          ),
        ],
      ),
      WarRoomReviewCard(
        kind: 'supervisor_proposal',
        title: 'Car oil change',
        body: 'Move to Friday 09:00 for lower cognitive load.',
        rows: [
          WarRoomReviewCardRow(
            label: 'Compatibility',
            value: '82%',
            fraction: 0.82,
          ),
        ],
      ),
    ],
    generatedAt: DateTime(2026, 12, 17, 6, 45),
  ),
  clickupTasks: [
    WarRoomClickUpTask(
      id: 'cu-1',
      title: 'Ship Shelvo Auth',
      workspaceTag: 'Work',
      status: 'in_progress',
      dueAt: DateTime(2026, 12, 18, 12),
      priority: '2',
    ),
    WarRoomClickUpTask(
      id: 'cu-2',
      title: 'Review Q1 budget',
      workspaceTag: 'Private',
      status: 'open',
      dueAt: DateTime(2026, 12, 20, 17),
      priority: '4',
    ),
  ],
);

/// Blank inspector (every sub-section on its empty face).
const WarRoomInspectorData emptyWarRoomInspector = WarRoomInspectorData.empty;

/// Supervisor queue fixture for the War Room tests and goldens (two pending
/// proposals plus one approved this session so both canvas chip styles show).
SupervisorProposalsPopulated warRoomSupervisor() => samplePopulated(
  proposals: [
    sampleProposal(
      candidates: [
        SupervisorSlotCandidate(
          start: DateTime(2026, 12, 18, 8),
          end: DateTime(2026, 12, 18, 9),
          compatibility: 84,
        ),
        SupervisorSlotCandidate(
          start: DateTime(2026, 12, 18, 16, 15),
          end: DateTime(2026, 12, 18, 17, 15),
          compatibility: 72,
        ),
      ],
      conflict: const SupervisorProposalConflict(
        kind: 'calendar_overlap',
        message: 'Overlaps an external calendar event.',
      ),
      sourceTitle: 'Car service',
      createdAt: DateTime(2026, 12, 17, 6, 10),
    ),
    sampleSecondProposal(),
  ],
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
  WarRoomViewMode? viewMode,
  bool offline = false,
  bool paletteOpen = false,
  bool reviewRunning = false,
  bool reviewFailed = false,
  bool reviewDeferred = false,
  int? reviewRetryAfterSeconds,
  int? reviewQuotaUsedPct,
  bool briefingRefreshing = false,
  bool briefingRefreshFailed = false,
  WarRoomInspectorData? inspector,
  WarRoomInspectorTab inspectorTab = WarRoomInspectorTab.assistant,
  bool inspectorCollapsed = false,
  bool railCollapsed = false,
  bool canvasCollapsed = false,
  List<WarRoomDay>? week,
  WarRoomDay? day,
  DateTime? selectedDate,
  List<WarRoomTimelineEntry>? timeline,
  DateTime? lastSyncedAt,
  bool withLastSynced = true,
}) {
  final resolvedWeek = week ?? warRoomWeek();
  final resolvedDay = day ?? resolvedWeek.last;
  final resolvedSelected = selectedDate ?? resolvedDay.date;
  final resolvedViewMode =
      viewMode ??
      (section == WarRoomSection.today
          ? WarRoomViewMode.day
          : WarRoomViewMode.week);
  return WarRoomPopulated(
    day: resolvedDay,
    week: resolvedWeek,
    inspector: inspector ?? warRoomInspector,
    section: section,
    viewMode: resolvedViewMode,
    offline: offline,
    paletteOpen: paletteOpen,
    reviewRunning: reviewRunning,
    reviewFailed: reviewFailed,
    reviewDeferred: reviewDeferred,
    reviewRetryAfterSeconds:
        reviewRetryAfterSeconds ?? (reviewDeferred ? 180 : null),
    reviewQuotaUsedPct: reviewQuotaUsedPct ?? (reviewDeferred ? 100 : null),
    selectedDate: resolvedSelected,
    inspectorTab: inspectorTab,
    inspectorCollapsed: inspectorCollapsed,
    railCollapsed: railCollapsed,
    canvasCollapsed: canvasCollapsed,
    briefingRefreshing: briefingRefreshing,
    briefingRefreshFailed: briefingRefreshFailed,
    timeline: timeline ?? warRoomTimeline(),
    lastSyncedAt: withLastSynced ? (lastSyncedAt ?? warRoomLastSynced) : null,
  );
}
