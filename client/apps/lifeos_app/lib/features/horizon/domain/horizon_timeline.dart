/// Horizon timeline value objects (TASK-205B; Doc 02 §2.4).
///
/// Pure Dart, no Flutter or IO imports beyond [immutable]: the controller
/// composes these from the calendar window, the ClickUp queues and today's
/// Highlight, and the presentation layer renders them.
library;

import 'package:flutter/foundation.dart';

/// One busy block reported by a calendar provider (`freebusy.query` or
/// Apple EventKit `listBusyIntervals`).
@immutable
class HorizonBusyBlock {
  /// Creates a busy block.
  const HorizonBusyBlock({
    required this.start,
    required this.end,
    this.calendarId,
    this.title,
  });

  /// Parses the backend `BusyIntervalDto` JSON payload.
  factory HorizonBusyBlock.fromJson(Map<String, dynamic> json) {
    return HorizonBusyBlock(
      start: DateTime.parse(json['start'] as String).toLocal(),
      end: DateTime.parse(json['end'] as String).toLocal(),
      calendarId: json['calendar_id'] as String?,
      title: json['title'] as String?,
    );
  }

  /// Block start (local time).
  final DateTime start;

  /// Block end (local time).
  final DateTime end;

  /// Owning calendar identifier, when known.
  final String? calendarId;

  /// Optional title (EventKit busy summary).
  final String? title;

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
    if (calendarId != null) 'calendar_id': calendarId,
    if (title != null) 'title': title,
  };
}

/// One calendar event in the Horizon window (LifeOS-owned or external).
@immutable
class HorizonCalendarEvent {
  /// Creates a calendar event.
  const HorizonCalendarEvent({
    required this.title,
    required this.start,
    required this.end,
    required this.isOwned,
    this.lifeosEventId,
    this.providerEventId,
    this.notes,
    this.location,
  });

  /// Parses the backend `CalendarEventDto` JSON payload.
  factory HorizonCalendarEvent.fromJson(Map<String, dynamic> json) {
    return HorizonCalendarEvent(
      title: json['title'] as String? ?? '',
      start: DateTime.parse(json['start'] as String).toLocal(),
      end: DateTime.parse(json['end'] as String).toLocal(),
      isOwned: json['is_owned'] as bool? ?? false,
      lifeosEventId: json['lifeos_event_id'] as String?,
      providerEventId: json['provider_event_id'] as String?,
      notes: json['notes'] as String?,
      location: json['location'] as String?,
    );
  }

  /// Event title.
  final String title;

  /// Start instant (local time).
  final DateTime start;

  /// End instant (local time).
  final DateTime end;

  /// True when LifeOS created the event (carries `lifeos_event_id`).
  final bool isOwned;

  /// Ownership tag (`lifeos:<uuid>`), absent on external events.
  final String? lifeosEventId;

  /// Provider-native event id.
  final String? providerEventId;

  /// Optional notes.
  final String? notes;

  /// Optional location.
  final String? location;

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'title': title,
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
    'is_owned': isOwned,
    if (lifeosEventId != null) 'lifeos_event_id': lifeosEventId,
    if (providerEventId != null) 'provider_event_id': providerEventId,
    if (notes != null) 'notes': notes,
    if (location != null) 'location': location,
  };
}

/// One ClickUp task row shown in the Work vs Private queues.
@immutable
class HorizonQueueTask {
  /// Creates a queue task.
  const HorizonQueueTask({
    required this.title,
    required this.status,
    required this.pillarKey,
    required this.workspaceTag,
    this.dueAt,
  });

  /// Parses the backend `ExternalTaskDto` JSON payload.
  factory HorizonQueueTask.fromJson(Map<String, dynamic> json) {
    final dueRaw = json['due_at'];
    return HorizonQueueTask(
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      pillarKey: json['pillar_key'] as String? ?? '',
      workspaceTag: json['workspace_tag'] as String? ?? '',
      dueAt: dueRaw is String ? DateTime.tryParse(dueRaw)?.toLocal() : null,
    );
  }

  /// Task title.
  final String title;

  /// Lifecycle status (`open`, `in_progress`, `done`, …).
  final String status;

  /// Pillar key stamped at ingest.
  final String pillarKey;

  /// Isolated workspace tag (`career_income` = Work, `business_mission` =
  /// Private Venture — TASK-205A).
  final String workspaceTag;

  /// Optional due instant (local time).
  final DateTime? dueAt;

  /// Whether the task is already completed.
  bool get isDone => const {'done', 'completed', 'closed'}.contains(status);

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'title': title,
    'status': status,
    'pillar_key': pillarKey,
    'workspace_tag': workspaceTag,
    if (dueAt != null) 'due_at': dueAt!.toUtc().toIso8601String(),
  };
}

/// Classifies a ClickUp task into the Work queue when its workspace tag or
/// pillar is career/work flavoured; everything else is the Private queue.
bool isWorkQueueTask(HorizonQueueTask task) {
  final marker = '${task.workspaceTag} ${task.pillarKey}'.toLowerCase();
  const workMarkers = ['work', 'career', 'job'];
  return workMarkers.any(marker.contains);
}

/// Immutable snapshot of the Horizon timeline.
@immutable
class HorizonTimeline {
  /// Creates a timeline snapshot.
  const HorizonTimeline({
    this.events = const [],
    this.busy = const [],
    this.tasks = const [],
    this.highlightTitle,
    this.googleConnected = false,
    this.appleCalendarAllowed = false,
  });

  /// Parses the cached JSON payload.
  factory HorizonTimeline.fromJson(Map<String, dynamic> json) {
    return HorizonTimeline(
      events: _parseList(json['events'], HorizonCalendarEvent.fromJson),
      busy: _parseList(json['busy'], HorizonBusyBlock.fromJson),
      tasks: _parseList(json['tasks'], HorizonQueueTask.fromJson),
      highlightTitle: json['highlight_title'] as String?,
      googleConnected: json['google_connected'] as bool? ?? false,
      appleCalendarAllowed: json['apple_calendar_allowed'] as bool? ?? false,
    );
  }

  static List<T> _parseList<T>(
    Object? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map<String, dynamic>) fromJson(item),
    ];
  }

  /// Calendar events in the window.
  final List<HorizonCalendarEvent> events;

  /// External busy blocks in the window.
  final List<HorizonBusyBlock> busy;

  /// ClickUp tasks feeding the Work / Private queues.
  final List<HorizonQueueTask> tasks;

  /// Today's locked Highlight title, when one exists.
  final String? highlightTitle;

  /// Whether Google Calendar credentials are stored for this user.
  final bool googleConnected;

  /// Whether Apple Calendar (EventKit) access was granted on this device.
  final bool appleCalendarAllowed;

  /// Work queue (career/day-job workspace tags).
  List<HorizonQueueTask> get workQueue => [
    for (final task in tasks)
      if (isWorkQueueTask(task)) task,
  ];

  /// Private queue (venture/private workspace tags).
  List<HorizonQueueTask> get privateQueue => [
    for (final task in tasks)
      if (!isWorkQueueTask(task)) task,
  ];

  /// True when at least one timeline surface has something to show.
  bool get hasAnyData =>
      events.isNotEmpty ||
      busy.isNotEmpty ||
      tasks.isNotEmpty ||
      (highlightTitle != null && highlightTitle!.isNotEmpty);

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'events': [for (final event in events) event.toJson()],
    'busy': [for (final block in busy) block.toJson()],
    'tasks': [for (final task in tasks) task.toJson()],
    if (highlightTitle != null) 'highlight_title': highlightTitle,
    'google_connected': googleConnected,
    'apple_calendar_allowed': appleCalendarAllowed,
  };
}
