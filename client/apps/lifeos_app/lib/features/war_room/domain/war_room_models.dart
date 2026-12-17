/// War Room view models (TASK-405, Doc 01 §6B).
///
/// Immutable values shared by the gateway, repository, controller and
/// presentation layers. Durations are seconds; no monetary values appear.
library;

/// The rail sections of the Strategy War Room (Doc 01 §6B-24).
enum WarRoomSection {
  /// Today's day timeline.
  today,

  /// The 7-day weekly strategy timeline.
  weeklyWarRoom,

  /// Memory Timeline (facts and linked notes).
  memoryTimeline,

  /// ClickUp workspaces and external tasks.
  clickupWorkspaces,

  /// Opens the Finance deep view.
  financeLedger,

  /// Opens the Health & Habits deep view.
  healthHabits,

  /// Opens the Knowledge deep view.
  knowledgeLibrary,

  /// Opens Connectors & Settings (Grace Mode, Memory Inspector, export).
  connectorsSettings,
}

/// The module screens the rail can open outside the War Room canvas.
enum WarRoomModule {
  /// Today home (Highlight lock flow).
  today,

  /// Finance deep view.
  finance,

  /// Health & Habits deep view.
  health,

  /// Knowledge deep view.
  knowledge,

  /// Connectors & Settings.
  settings,

  /// Memory Inspector.
  memoryInspector,
}

/// One planned Highlight on a day's timeline.
class WarRoomHighlight {
  /// Creates a planned Highlight anchor.
  const WarRoomHighlight({
    required this.title,
    this.category = '',
    this.status = 'locked',
    this.start,
    this.end,
  });

  /// Builds a Highlight from the telemetry summary payload.
  factory WarRoomHighlight.fromJson(Map<String, Object?> json) {
    return WarRoomHighlight(
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? '',
      status: json['status'] as String? ?? 'locked',
      start: DateTime.tryParse(json['scheduled_start'] as String? ?? ''),
      end: DateTime.tryParse(json['scheduled_end'] as String? ?? ''),
    );
  }

  /// The non-negotiable itself.
  final String title;

  /// `urgency`, `satisfaction` or `joy`.
  final String category;

  /// `locked` or `completed`.
  final String status;

  /// Optional scheduled window start (RFC 3339).
  final DateTime? start;

  /// Optional scheduled window end (RFC 3339).
  final DateTime? end;
}

/// One prayer anchor logged on a day.
class WarRoomPrayerAnchor {
  /// Creates a prayer anchor marker.
  const WarRoomPrayerAnchor({required this.name, this.status = ''});

  /// fajr | dhuhr | asr | maghrib | isha.
  final String name;

  /// congregation | ontime | late | missed.
  final String status;
}

/// One calendar day: actual passive telemetry vs planned anchors.
class WarRoomDay {
  /// Creates a day row.
  const WarRoomDay({
    required this.date,
    this.deepWorkSec = 0,
    this.workMaintenanceSec = 0,
    this.driftSec = 0,
    this.otherSec = 0,
    this.totalSec = 0,
    this.laserActive = false,
    this.laserStartedAt,
    this.highlight,
    this.prayers = const [],
  });

  /// Builds a day from `GET /api/v1/telemetry/sessions/summary?date=`.
  factory WarRoomDay.fromSummaryJson(
    Map<String, Object?> json, {
    required DateTime fallbackDate,
    List<WarRoomPrayerAnchor> prayers = const [],
  }) {
    final parsedDate =
        DateTime.tryParse(json['date'] as String? ?? '') ?? fallbackDate;
    final laser = json['laser'];
    final highlight = json['highlight'];
    return WarRoomDay(
      date: parsedDate,
      deepWorkSec: _intOf(json['deep_work_sec']),
      workMaintenanceSec: _intOf(json['work_maintenance_sec']),
      driftSec: _intOf(json['drift_sec']),
      otherSec: _intOf(json['other_sec']),
      totalSec: _intOf(json['total_sec']),
      laserActive: laser is Map,
      laserStartedAt: laser is Map
          ? DateTime.tryParse(laser['started_at'] as String? ?? '')
          : null,
      highlight: highlight is Map
          ? WarRoomHighlight.fromJson(Map<String, Object?>.from(highlight))
          : null,
      prayers: prayers,
    );
  }

  /// A day row with no data yet.
  factory WarRoomDay.empty(DateTime date) => WarRoomDay(date: date);

  /// Calendar day.
  final DateTime date;

  /// Deep Work seconds.
  final int deepWorkSec;

  /// Work Maintenance seconds.
  final int workMaintenanceSec;

  /// Drift / distraction seconds.
  final int driftSec;

  /// Unclassified seconds.
  final int otherSec;

  /// Total tracked seconds.
  final int totalSec;

  /// True while a Laser session is active.
  final bool laserActive;

  /// Start instant of the active Laser session, when one exists.
  final DateTime? laserStartedAt;

  /// The day's locked Highlight (planned), when one exists.
  final WarRoomHighlight? highlight;

  /// Prayer anchors logged on the day.
  final List<WarRoomPrayerAnchor> prayers;

  /// Focused work seconds (deep work + work maintenance).
  int get focusedSec => deepWorkSec + workMaintenanceSec;

  /// Tracked seconds, falling back to the component sum.
  int get trackedSec => totalSec > 0
      ? totalSec
      : deepWorkSec + workMaintenanceSec + driftSec + otherSec;

  /// True when the Mac daemon reported any telemetry for the day.
  bool get hasActual => trackedSec > 0;

  /// True when a Highlight or prayer anchor is planned for the day.
  bool get hasPlanned => highlight != null || prayers.isNotEmpty;

  /// True when neither actual telemetry nor planned anchors exist.
  bool get isEmpty => !hasActual && !hasPlanned;

  /// Share of tracked time that went to focused work (0..1).
  double get focusShare => trackedSec > 0 ? focusedSec / trackedSec : 0;

  /// Number of planned anchors (Highlight + prayer logs).
  int get anchorCount => (highlight == null ? 0 : 1) + prayers.length;
}

/// The latest System 2 Weekly Strategy Review.
class WarRoomStrategyReview {
  /// Creates a strategy review view model.
  const WarRoomStrategyReview({
    required this.weekStart,
    required this.message,
    this.cardCount = 0,
  });

  /// Monday of the reviewed week (`YYYY-MM-DD`).
  final String weekStart;

  /// Heavy-tier summary prose.
  final String message;

  /// Number of structured inline cards attached to the review.
  final int cardCount;
}

/// One linked book/note shown in the inspector.
class WarRoomLinkedNote {
  /// Creates a linked note reference.
  const WarRoomLinkedNote({
    required this.title,
    this.subtitle = '',
    this.source = 'knowledge',
  });

  /// Note or book title.
  final String title;

  /// Secondary line (type, pillar or provenance).
  final String subtitle;

  /// `knowledge` or `memory`.
  final String source;
}

/// One ClickUp workspace/task row for the ClickUp Workspaces section.
class WarRoomClickUpTask {
  /// Creates an external task row.
  const WarRoomClickUpTask({
    required this.title,
    required this.workspaceTag,
    required this.status,
    this.dueAt,
  });

  /// Task title.
  final String title;

  /// Isolated workspace tag (Work vs Private).
  final String workspaceTag;

  /// Lifecycle status.
  final String status;

  /// Optional deadline.
  final DateTime? dueAt;
}

/// One priority / focus breakdown line for the inspector.
class WarRoomPriorityLine {
  /// Creates a priority breakdown line.
  const WarRoomPriorityLine({
    required this.label,
    required this.valueLabel,
    required this.pillar,
  });

  /// Metric label (Deep Work, Work Maintenance, Drift).
  final String label;

  /// Human-readable duration or amount.
  final String valueLabel;

  /// Pillar token key (`highlight`, `finance`, `spiritual`, `health`).
  final String pillar;
}

/// Everything the right inspector renders (System 2 context).
class WarRoomInspectorData {
  /// Creates inspector data.
  const WarRoomInspectorData({
    this.briefingMessage,
    this.linkedNotes = const [],
    this.latestReview,
    this.clickupTasks = const [],
  });

  /// Empty inspector data.
  static const empty = WarRoomInspectorData();

  /// Latest System 2 morning briefing prose, when available.
  final String? briefingMessage;

  /// Linked books/notes and memory facts.
  final List<WarRoomLinkedNote> linkedNotes;

  /// Latest Weekly Strategy Review, when one exists.
  final WarRoomStrategyReview? latestReview;

  /// ClickUp external tasks (ClickUp Workspaces section).
  final List<WarRoomClickUpTask> clickupTasks;

  /// True when nothing is available for the inspector yet.
  bool get isEmpty =>
      briefingMessage == null &&
      linkedNotes.isEmpty &&
      latestReview == null &&
      clickupTasks.isEmpty;
}

int _intOf(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
