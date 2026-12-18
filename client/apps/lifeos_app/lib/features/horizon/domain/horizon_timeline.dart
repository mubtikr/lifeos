/// Horizon timeline value objects (TASK-205B; T-W6-01; Doc 02 §2.4).
///
/// Pure Dart, no Flutter or IO imports beyond [immutable]: the controller
/// composes these from the calendar window, the ClickUp queues, today's
/// Highlight, telemetry and the connector status, and the presentation layer
/// renders them.
library;

import 'package:flutter/foundation.dart';

/// Tolerant instant parser for cache and API payloads (local time).
DateTime? parseHorizonInstant(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

/// The rich Google Calendar connector status (`GET /connectors/google-calendar/status`).
///
/// Only `connected` is required by the contract; every other field degrades
/// to null/false so an older backend (or a partial response) still renders.
@immutable
class HorizonGoogleStatus {
  /// Creates a connector status.
  const HorizonGoogleStatus({
    this.connected = false,
    this.email,
    this.calendarId,
    this.connectedAt,
    this.lastSyncAt,
    this.tokenExpired = false,
    this.lastError,
  });

  /// Parses the status payload tolerantly.
  factory HorizonGoogleStatus.fromJson(Map<String, dynamic> json) {
    final rawEmail = json['email'];
    final rawCalendarId = json['calendar_id'];
    return HorizonGoogleStatus(
      connected: json['connected'] == true,
      email: rawEmail is String && rawEmail.isNotEmpty ? rawEmail : null,
      calendarId: rawCalendarId is String && rawCalendarId.isNotEmpty
          ? rawCalendarId
          : null,
      connectedAt: parseHorizonInstant(json['connected_at']),
      lastSyncAt: parseHorizonInstant(json['last_sync_at']),
      tokenExpired: json['token_expired'] == true,
      lastError: _parseLastError(json['last_error']),
    );
  }

  static String? _parseLastError(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    if (raw is Map) {
      final code = raw['code'];
      if (code is String && code.trim().isNotEmpty) return code.trim();
      final message = raw['message'];
      if (message is String && message.trim().isNotEmpty) return message.trim();
    }
    return null;
  }

  /// Whether Google Calendar credentials are stored for this account.
  final bool connected;

  /// Granted Google account email, when reported.
  final String? email;

  /// Selected calendar identifier, when reported.
  final String? calendarId;

  /// When the connector was first connected.
  final DateTime? connectedAt;

  /// When the connector last synced.
  final DateTime? lastSyncAt;

  /// True when the stored token expired and re-consent is required.
  final bool tokenExpired;

  /// Last error code/message reported by the backend, when any.
  final String? lastError;

  /// True when the user needs to reconnect (expired token).
  bool get needsReconnect => tokenExpired;

  /// Returns a copy with the provided fields replaced.
  HorizonGoogleStatus copyWith({
    bool? connected,
    String? email,
    bool clearEmail = false,
    String? calendarId,
    DateTime? connectedAt,
    DateTime? lastSyncAt,
    bool? tokenExpired,
    String? lastError,
    bool clearLastError = false,
  }) {
    return HorizonGoogleStatus(
      connected: connected ?? this.connected,
      email: clearEmail ? null : (email ?? this.email),
      calendarId: calendarId ?? this.calendarId,
      connectedAt: connectedAt ?? this.connectedAt,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      tokenExpired: tokenExpired ?? this.tokenExpired,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'connected': connected,
    if (email != null) 'email': email,
    if (calendarId != null) 'calendar_id': calendarId,
    if (connectedAt != null)
      'connected_at': connectedAt!.toUtc().toIso8601String(),
    if (lastSyncAt != null)
      'last_sync_at': lastSyncAt!.toUtc().toIso8601String(),
    'token_expired': tokenExpired,
    if (lastError != null) 'last_error': lastError,
  };
}

/// Screen-time / focus telemetry summary for today (T-API-05).
@immutable
class HorizonTelemetry {
  /// Creates a telemetry summary.
  const HorizonTelemetry({
    this.deepWorkSeconds = 0,
    this.maintenanceSeconds = 0,
    this.driftSeconds = 0,
    this.totalSeconds = 0,
    this.focusScore,
    this.laserActive = false,
  });

  /// Parses a tolerant telemetry payload (seconds or minutes, flat or nested
  /// under a `laser` object).
  factory HorizonTelemetry.fromJson(Map<String, dynamic> json) {
    final laser = json['laser'];
    final laserActive =
        json['laser_active'] == true ||
        json['active'] == true ||
        (laser is Map && (laser['active'] == true || laser['running'] == true));
    final focusScore = _intFrom(json['focus_score']) ?? _intFrom(json['score']);
    return HorizonTelemetry(
      deepWorkSeconds: _durationSeconds(
        json,
        seconds: const ['deep_work_sec', 'deep_work_secs', 'deep_work_seconds'],
        minutes: const ['deep_work_minutes', 'deep_work_mins'],
      ),
      maintenanceSeconds: _durationSeconds(
        json,
        seconds: const [
          'work_maintenance_sec',
          'work_maintenance_secs',
          'work_maintenance_seconds',
          'maintenance_sec',
          'maintenance_secs',
          'maintenance_seconds',
        ],
        minutes: const ['work_maintenance_minutes', 'maintenance_minutes'],
      ),
      driftSeconds: _durationSeconds(
        json,
        seconds: const ['drift_sec', 'drift_secs', 'drift_seconds'],
        minutes: const ['drift_minutes', 'drift_mins'],
      ),
      totalSeconds: _durationSeconds(
        json,
        seconds: const [
          'total_sec',
          'total_secs',
          'total_seconds',
          'tracked_sec',
          'tracked_secs',
          'tracked_seconds',
        ],
        minutes: const ['total_minutes', 'tracked_minutes'],
      ),
      focusScore: focusScore,
      laserActive: laserActive,
    );
  }

  static int? _intFrom(Object? raw) {
    if (raw is num) return raw.round();
    if (raw is String) {
      return int.tryParse(raw) ?? double.tryParse(raw)?.round();
    }
    return null;
  }

  static int _durationSeconds(
    Map<String, dynamic> json, {
    required List<String> seconds,
    required List<String> minutes,
  }) {
    for (final key in seconds) {
      final value = _intFrom(json[key]);
      if (value != null && value >= 0) return value;
    }
    for (final key in minutes) {
      final value = _intFrom(json[key]);
      if (value != null && value >= 0) return value * 60;
    }
    return 0;
  }

  /// Deep work seconds.
  final int deepWorkSeconds;

  /// Work-maintenance seconds.
  final int maintenanceSeconds;

  /// Drift / distraction seconds.
  final int driftSeconds;

  /// Explicit total tracked seconds (0 when not reported).
  final int totalSeconds;

  /// Optional focus score (0–100).
  final int? focusScore;

  /// True while a Laser/focus session is running.
  final bool laserActive;

  /// Total tracked seconds, preferring the explicit server total.
  int get trackedSeconds => totalSeconds > 0
      ? totalSeconds
      : deepWorkSeconds + maintenanceSeconds + driftSeconds;

  /// True when there is anything worth rendering in the ledger.
  bool get hasData => trackedSeconds > 0 || focusScore != null || laserActive;

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'deep_work_seconds': deepWorkSeconds,
    'maintenance_seconds': maintenanceSeconds,
    'drift_seconds': driftSeconds,
    'total_seconds': totalSeconds,
    if (focusScore != null) 'focus_score': focusScore,
    'laser_active': laserActive,
  };
}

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
    this.allDay = false,
    this.calendarId,
    this.isProposal = false,
  });

  /// Parses the backend `CalendarEventDto` JSON payload (plus the T-API-05
  /// `/calendar/timeline` entry shape with `kind`).
  factory HorizonCalendarEvent.fromJson(Map<String, dynamic> json) {
    final kind = (json['kind'] as String?)?.toLowerCase();
    final isOwned =
        json['is_owned'] == true ||
        kind == 'owned' ||
        (json['lifeos_event_id'] is String &&
            (json['lifeos_event_id'] as String).isNotEmpty &&
            kind == null);
    return HorizonCalendarEvent(
      title: json['title'] as String? ?? '',
      start: DateTime.parse(json['start'] as String).toLocal(),
      end: DateTime.parse(json['end'] as String).toLocal(),
      isOwned: isOwned,
      lifeosEventId: json['lifeos_event_id'] as String?,
      providerEventId: json['provider_event_id'] as String?,
      notes: json['notes'] as String?,
      location: json['location'] as String?,
      allDay: json['all_day'] == true,
      calendarId: json['calendar_id'] as String?,
      isProposal: kind == 'proposal' || json['is_proposal'] == true,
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

  /// True for all-day events (rendered in the top strip, not the timed grid).
  final bool allDay;

  /// Owning calendar identifier, when known.
  final String? calendarId;

  /// True for supervisor-proposed blocks returned by the timeline endpoint.
  final bool isProposal;

  /// Stable identity used to drop duplicate entries (provider id, then
  /// LifeOS id, then title + interval).
  String get dedupeKey {
    if (providerEventId != null && providerEventId!.isNotEmpty) {
      return 'provider:${providerEventId!.trim()}';
    }
    if (lifeosEventId != null && lifeosEventId!.isNotEmpty) {
      return 'lifeos:${lifeosEventId!.trim()}';
    }
    return 'event:${title.trim()}|'
        '${start.toUtc().toIso8601String()}|${end.toUtc().toIso8601String()}';
  }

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
    if (allDay) 'all_day': true,
    if (calendarId != null) 'calendar_id': calendarId,
    if (isProposal) 'is_proposal': true,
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
    this.id,
    this.url,
    this.listName,
    this.priority,
  });

  /// Parses the backend `ExternalTaskDto` JSON payload (tolerant of the
  /// T-API-05 enriched fields `id/list_name/priority/url/description`).
  factory HorizonQueueTask.fromJson(Map<String, dynamic> json) {
    final dueRaw = json['due_at'];
    final rawId = json['id'];
    final priorityRaw = json['priority'];
    int? priority;
    if (priorityRaw is num) {
      priority = priorityRaw.round();
    } else if (priorityRaw is String) {
      priority = int.tryParse(priorityRaw);
    }
    final rawUrl = json['url'];
    final rawList = json['list_name'];
    return HorizonQueueTask(
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      pillarKey: json['pillar_key'] as String? ?? '',
      workspaceTag: json['workspace_tag'] as String? ?? '',
      dueAt: dueRaw is String ? DateTime.tryParse(dueRaw)?.toLocal() : null,
      id: rawId?.toString(),
      url: rawUrl is String && rawUrl.isNotEmpty ? rawUrl : null,
      listName: rawList is String && rawList.isNotEmpty ? rawList : null,
      priority: priority,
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

  /// Backend task id (required for complete / focus-time actions).
  final String? id;

  /// Deep link back to the ClickUp task, when provided.
  final String? url;

  /// ClickUp list name, when provided.
  final String? listName;

  /// Priority (1 = urgent … 4 = low), when provided.
  final int? priority;

  /// Whether the task is already completed.
  bool get isDone => const {'done', 'completed', 'closed'}.contains(status);

  /// Whether server-side actions are available for this task.
  bool get isActionable => id != null && id!.isNotEmpty;

  /// Returns a copy with a replaced [status] (optimistic completion).
  HorizonQueueTask copyWith({String? status, DateTime? dueAt}) {
    return HorizonQueueTask(
      title: title,
      status: status ?? this.status,
      pillarKey: pillarKey,
      workspaceTag: workspaceTag,
      dueAt: dueAt ?? this.dueAt,
      id: id,
      url: url,
      listName: listName,
      priority: priority,
    );
  }

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'title': title,
    'status': status,
    'pillar_key': pillarKey,
    'workspace_tag': workspaceTag,
    if (dueAt != null) 'due_at': dueAt!.toUtc().toIso8601String(),
    if (id != null) 'id': id,
    if (url != null) 'url': url,
    if (listName != null) 'list_name': listName,
    if (priority != null) 'priority': priority,
  };
}

/// Classifies a ClickUp task into the Work queue when its workspace tag or
/// pillar is career/work flavoured; everything else is the Private queue.
bool isWorkQueueTask(HorizonQueueTask task) {
  final marker = '${task.workspaceTag} ${task.pillarKey}'.toLowerCase();
  const workMarkers = ['work', 'career', 'job'];
  return workMarkers.any(marker.contains);
}

/// The three pre-approved protective categories the user may opt into at
/// Level 2 of the Trust & Permission Ladder (Doc 02 §2.4-15, TASK-501/502).
///
/// [wireName] is the exact `calendar_auto_rules.rule_type` value the backend
/// whitelists (`PROTECTIVE_RULE_TYPES` in `trust_ladder.rs`).
enum HorizonProtectiveRule {
  /// Locked Highlight protection.
  highlightLock('highlight_lock'),

  /// Quiet buffer around prayer times.
  prayerBuffer('prayer_buffer'),

  /// Wind-down protection before sleep.
  windDown('wind_down');

  const HorizonProtectiveRule(this.wireName);

  /// The `rule_type` value exchanged with `GET/PUT /calendar/auto-rules`.
  final String wireName;
}

/// One opt-in Level 2 Auto-Block rule (`calendar_auto_rules` row).
///
/// A rule only auto-blocks when [enabled] is true; every auto-blocked event
/// is tagged `[LifeOS]` by the server (Doc 02 §2.4-15). [bufferMinutes] is
/// the protective padding around the protected window (capped to 60 by the
/// panel, capped to a day by the server).
@immutable
class HorizonAutoRule {
  /// Creates an auto-block rule (disabled with no buffer by default).
  const HorizonAutoRule({
    required this.ruleType,
    this.enabled = false,
    this.bufferMinutes = 0,
  });

  /// Parses one rule payload tolerantly (`rule_type`, `enabled`,
  /// `buffer_minutes`).
  factory HorizonAutoRule.fromJson(Map<String, dynamic> json) {
    final rawType = json['rule_type'] ?? json['ruleType'];
    final rawEnabled = json['enabled'];
    final rawBuffer = json['buffer_minutes'] ?? json['bufferMinutes'];
    var buffer = 0;
    if (rawBuffer is num) {
      buffer = rawBuffer.round();
    } else if (rawBuffer is String) {
      buffer = int.tryParse(rawBuffer) ?? 0;
    }
    return HorizonAutoRule(
      ruleType: rawType is String ? rawType.trim() : '',
      enabled: rawEnabled == true,
      bufferMinutes: buffer.clamp(0, 60),
    );
  }

  /// `calendar_auto_rules.rule_type` (`highlight_lock`, `prayer_buffer`,
  /// `wind_down`, …).
  final String ruleType;

  /// Whether the user opted into this protective rule.
  final bool enabled;

  /// Protective padding in minutes (0–60 in the client panel).
  final int bufferMinutes;

  /// Returns a copy with the provided fields replaced.
  HorizonAutoRule copyWith({bool? enabled, int? bufferMinutes}) {
    return HorizonAutoRule(
      ruleType: ruleType,
      enabled: enabled ?? this.enabled,
      bufferMinutes: (bufferMinutes ?? this.bufferMinutes).clamp(0, 60),
    );
  }

  /// Serializes for `PUT /api/v1/calendar/auto-rules`.
  Map<String, dynamic> toJson() => {
    'rule_type': ruleType,
    'enabled': enabled,
    'buffer_minutes': bufferMinutes,
  };

  @override
  bool operator ==(Object other) =>
      other is HorizonAutoRule &&
      other.ruleType == ruleType &&
      other.enabled == enabled &&
      other.bufferMinutes == bufferMinutes;

  @override
  int get hashCode => Object.hash(ruleType, enabled, bufferMinutes);
}

/// Visual kind of a unified timeline entry.
enum HorizonEntryKind {
  /// LifeOS-owned block.
  owned,

  /// External calendar event.
  external,

  /// Busy block from a provider.
  busy,

  /// Supervisor-proposed block.
  proposal,
}

/// One deduped, render-ready entry on the day timeline.
@immutable
class HorizonTimelineEntry {
  /// Creates a timeline entry.
  const HorizonTimelineEntry({
    required this.start,
    required this.end,
    required this.title,
    required this.kind,
    this.allDay = false,
    this.location,
    this.notes,
    this.calendarId,
  });

  /// Start instant (local time).
  final DateTime start;

  /// End instant (local time).
  final DateTime end;

  /// Title (may be empty for untitled busy blocks).
  final String title;

  /// Visual kind.
  final HorizonEntryKind kind;

  /// True for all-day entries.
  final bool allDay;

  /// Optional location.
  final String? location;

  /// Optional notes.
  final String? notes;

  /// Owning calendar identifier, when known.
  final String? calendarId;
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
    this.highlightStart,
    this.highlightEnd,
    this.highlightCategory,
    bool? googleConnected,
    HorizonGoogleStatus? googleStatus,
    this.appleCalendarAllowed = false,
    this.telemetry,
    this.cachedAt,
    // The nullable storage keeps the constructor `const` while the public
    // getters tolerate both `googleConnected` and `googleStatus` inputs.
    // ignore: prefer_initializing_formals
  }) : _googleConnected = googleConnected,
       // Same reason: `_googleStatus` is the nullable storage behind the
       // tolerant `googleStatus` getter.
       // ignore: prefer_initializing_formals
       _googleStatus = googleStatus;

  /// Parses the cached JSON payload (tolerant of pre-T-W6-01 caches).
  factory HorizonTimeline.fromJson(Map<String, dynamic> json) {
    final statusRaw = json['google_status'];
    final legacyConnected = json['google_connected'] == true;
    final status = statusRaw is Map<String, dynamic>
        ? HorizonGoogleStatus.fromJson(statusRaw)
        : HorizonGoogleStatus(connected: legacyConnected);
    final telemetryRaw = json['telemetry'];
    return HorizonTimeline(
      events: _parseList(json['events'], HorizonCalendarEvent.fromJson),
      busy: _parseList(json['busy'], HorizonBusyBlock.fromJson),
      tasks: _parseList(json['tasks'], HorizonQueueTask.fromJson),
      highlightTitle: json['highlight_title'] is String
          ? json['highlight_title'] as String
          : null,
      highlightStart: parseHorizonInstant(json['highlight_start']),
      highlightEnd: parseHorizonInstant(json['highlight_end']),
      highlightCategory: json['highlight_category'] is String
          ? json['highlight_category'] as String
          : null,
      googleStatus: status,
      appleCalendarAllowed: json['apple_calendar_allowed'] == true,
      telemetry: telemetryRaw is Map<String, dynamic>
          ? HorizonTelemetry.fromJson(telemetryRaw)
          : null,
      cachedAt: parseHorizonInstant(json['cached_at']),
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

  final bool? _googleConnected;
  final HorizonGoogleStatus? _googleStatus;

  /// Today's locked Highlight title, when one exists.
  final String? highlightTitle;

  /// Highlight scheduled start, when known.
  final DateTime? highlightStart;

  /// Highlight scheduled end, when known.
  final DateTime? highlightEnd;

  /// Highlight category key, when known.
  final String? highlightCategory;

  /// Whether Google Calendar credentials are stored for this user.
  bool get googleConnected =>
      _googleConnected ?? _googleStatus?.connected ?? false;

  /// Rich connector status (email, sync time, token expiry, last error).
  HorizonGoogleStatus get googleStatus =>
      _googleStatus ??
      HorizonGoogleStatus(connected: _googleConnected ?? false);

  /// Whether Apple Calendar (EventKit) access was granted on this device.
  final bool appleCalendarAllowed;

  /// Screen-time / focus telemetry summary, when available.
  final HorizonTelemetry? telemetry;

  /// When this snapshot was composed (for the offline banner timestamp).
  final DateTime? cachedAt;

  /// True when at least one calendar provider is connected.
  bool get hasConnectedCalendar => googleConnected || appleCalendarAllowed;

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

  /// Deduped, chronologically sorted entries (all-day first, then timed).
  ///
  /// Dedupe rules: events collapse by provider/LifeOS id or title+interval;
  /// overlapping busy blocks merge into one interval; busy blocks fully
  /// covered by calendar events are dropped so they never render twice.
  List<HorizonTimelineEntry> get entries {
    final allDay = <HorizonTimelineEntry>[];
    final timed = <HorizonTimelineEntry>[];
    final seenKeys = <String>{};
    for (final event in events) {
      if (!event.end.isAfter(event.start)) continue;
      if (!seenKeys.add(event.dedupeKey)) continue;
      final kind = event.isProposal
          ? HorizonEntryKind.proposal
          : event.isOwned
          ? HorizonEntryKind.owned
          : HorizonEntryKind.external;
      final entry = HorizonTimelineEntry(
        start: event.start,
        end: event.end,
        title: event.title,
        kind: kind,
        allDay: event.allDay,
        location: event.location,
        notes: event.notes,
        calendarId: event.calendarId,
      );
      (event.allDay ? allDay : timed).add(entry);
    }

    // Merge event intervals to test busy coverage against their union.
    final eventIntervals = <({DateTime start, DateTime end})>[];
    final sortedEvents = [...events]
      ..removeWhere((event) => !event.end.isAfter(event.start))
      ..sort((a, b) => a.start.compareTo(b.start));
    for (final event in sortedEvents) {
      if (eventIntervals.isEmpty) {
        eventIntervals.add((start: event.start, end: event.end));
        continue;
      }
      final last = eventIntervals.last;
      if (!event.start.isAfter(last.end)) {
        eventIntervals[eventIntervals.length - 1] = (
          start: last.start,
          end: event.end.isAfter(last.end) ? event.end : last.end,
        );
      } else {
        eventIntervals.add((start: event.start, end: event.end));
      }
    }
    bool coveredByEvents(DateTime start, DateTime end) => eventIntervals.any(
      (interval) =>
          !start.isBefore(interval.start) && !end.isAfter(interval.end),
    );

    // Merge overlapping/touching busy blocks into one interval.
    final mergedBusy = <HorizonBusyBlock>[];
    final sortedBusy = [...busy]
      ..removeWhere((block) => !block.end.isAfter(block.start))
      ..sort((a, b) => a.start.compareTo(b.start));
    for (final block in sortedBusy) {
      if (mergedBusy.isEmpty) {
        mergedBusy.add(block);
        continue;
      }
      final last = mergedBusy.last;
      if (!block.start.isAfter(last.end)) {
        final lastTitle = last.title?.trim() ?? '';
        final blockTitle = block.title?.trim() ?? '';
        mergedBusy[mergedBusy.length - 1] = HorizonBusyBlock(
          start: last.start,
          end: block.end.isAfter(last.end) ? block.end : last.end,
          calendarId: last.calendarId ?? block.calendarId,
          title: lastTitle.isNotEmpty ? lastTitle : blockTitle,
        );
      } else {
        mergedBusy.add(block);
      }
    }
    for (final block in mergedBusy) {
      if (coveredByEvents(block.start, block.end)) continue;
      timed.add(
        HorizonTimelineEntry(
          start: block.start,
          end: block.end,
          title: block.title?.trim() ?? '',
          kind: HorizonEntryKind.busy,
          calendarId: block.calendarId,
        ),
      );
    }

    int byStart(HorizonTimelineEntry a, HorizonTimelineEntry b) {
      final byStart = a.start.compareTo(b.start);
      if (byStart != 0) return byStart;
      return a.end.compareTo(b.end);
    }

    timed.sort(byStart);
    allDay.sort(byStart);
    return [...allDay, ...timed];
  }

  /// All-day entries for the top strip.
  List<HorizonTimelineEntry> get allDayEntries => [
    for (final entry in entries)
      if (entry.allDay) entry,
  ];

  /// Timed entries for the chapter timeline.
  List<HorizonTimelineEntry> get timedEntries => [
    for (final entry in entries)
      if (!entry.allDay) entry,
  ];

  /// Returns a copy with the provided fields replaced.
  HorizonTimeline copyWith({
    List<HorizonCalendarEvent>? events,
    List<HorizonBusyBlock>? busy,
    List<HorizonQueueTask>? tasks,
    String? highlightTitle,
    bool clearHighlight = false,
    DateTime? highlightStart,
    DateTime? highlightEnd,
    String? highlightCategory,
    bool? googleConnected,
    HorizonGoogleStatus? googleStatus,
    bool? appleCalendarAllowed,
    HorizonTelemetry? telemetry,
    DateTime? cachedAt,
  }) {
    final resolvedStatus =
        googleStatus ??
        (googleConnected != null
            ? this.googleStatus.copyWith(connected: googleConnected)
            : this.googleStatus);
    return HorizonTimeline(
      events: events ?? this.events,
      busy: busy ?? this.busy,
      tasks: tasks ?? this.tasks,
      highlightTitle: clearHighlight
          ? null
          : (highlightTitle ?? this.highlightTitle),
      highlightStart: clearHighlight
          ? null
          : (highlightStart ?? this.highlightStart),
      highlightEnd: clearHighlight ? null : (highlightEnd ?? this.highlightEnd),
      highlightCategory: clearHighlight
          ? null
          : (highlightCategory ?? this.highlightCategory),
      googleConnected: resolvedStatus.connected,
      googleStatus: resolvedStatus,
      appleCalendarAllowed: appleCalendarAllowed ?? this.appleCalendarAllowed,
      telemetry: telemetry ?? this.telemetry,
      cachedAt: cachedAt ?? this.cachedAt,
    );
  }

  /// Serializes for the offline cache.
  Map<String, dynamic> toJson() => {
    'events': [for (final event in events) event.toJson()],
    'busy': [for (final block in busy) block.toJson()],
    'tasks': [for (final task in tasks) task.toJson()],
    if (highlightTitle != null) 'highlight_title': highlightTitle,
    if (highlightStart != null)
      'highlight_start': highlightStart!.toUtc().toIso8601String(),
    if (highlightEnd != null)
      'highlight_end': highlightEnd!.toUtc().toIso8601String(),
    if (highlightCategory != null) 'highlight_category': highlightCategory,
    'google_connected': googleConnected,
    'google_status': googleStatus.toJson(),
    'apple_calendar_allowed': appleCalendarAllowed,
    if (telemetry != null) 'telemetry': telemetry!.toJson(),
    if (cachedAt != null) 'cached_at': cachedAt!.toUtc().toIso8601String(),
  };
}
