/// War Room HTTP gateway (TASK-405, T-API-05, T-W6-02).
///
/// Hand-written Dio transport over the JWT-bearing Dio, following the
/// `TelemetryGateway` precedent. The aggregate `/api/v1/war-room/dashboard`
/// endpoint is preferred (one request for the week + inspector); when it is
/// unavailable (older backend / partial rollout) the gateway degrades to the
/// parallel legacy endpoints so the War Room keeps working.
library;

import 'package:dio/dio.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';

export 'package:lifeos_app/features/today/data/time_focus_gateway.dart'
    show GatewayFailure, GatewayNetwork, GatewayServer, GatewayUnknown;

/// Formats a calendar day as `YYYY-MM-DD`.
String formatWarRoomDateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Heavy AI generations (briefing refresh, weekly review) exceed the 10s
/// CRUD budget; keep these requests alive while System 2 composes.
const warRoomAiTimeout = Duration(seconds: 120);

/// Telemetry, anchors and System 2 context calls for the War Room.
class WarRoomGateway {
  /// Creates the gateway over the authenticated [Dio].
  const WarRoomGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';

  /// Prefers the aggregate `GET /api/v1/war-room/dashboard?week_end=` payload;
  /// falls back to the legacy parallel endpoints when the aggregate is absent
  /// or malformed (tolerant rollout parsing).
  Future<WarRoomDashboardData> fetchDashboard({DateTime? weekEnd}) async {
    final end = _civilDay(weekEnd ?? DateTime.now());
    try {
      final response = await _dio.get<Object>(
        '$_base/war-room/dashboard',
        queryParameters: {'week_end': formatWarRoomDateKey(end)},
      );
      final parsed = _parseDashboard(response.data, end);
      if (parsed != null) return parsed;
    } on Object {
      // Fall through to the legacy fan-out below.
    }
    final results = await Future.wait<Object>([
      fetchWeek(end),
      fetchInspector(),
    ]);
    return WarRoomDashboardData(
      days: results[0] as List<WarRoomDay>,
      inspector: results[1] as WarRoomInspectorData,
    );
  }

  /// `GET /api/v1/telemetry/sessions/summary?date=` plus that day's prayer
  /// anchors from `GET /api/v1/spiritual/prayer-logs?from=&to=`.
  Future<WarRoomDay> fetchDay(DateTime date) {
    final dateKey = formatWarRoomDateKey(date);
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/telemetry/sessions/summary',
        queryParameters: {'date': dateKey},
      );
      final data = response.data;
      if (data is! Map) throw const GatewayUnknown();
      final prayers = await _prayersFor(dateKey);
      return WarRoomDay.fromSummaryJson(
        Map<String, Object?>.from(data),
        fallbackDate: date,
        prayers: prayers,
      );
    });
  }

  /// Seven consecutive days ending on [endingOn] (week timeline).
  Future<List<WarRoomDay>> fetchWeek(DateTime endingOn) {
    final end = _civilDay(endingOn);
    return Future.wait([
      for (var offset = 6; offset >= 0; offset--)
        fetchDay(end.subtract(Duration(days: offset))),
    ]);
  }

  /// `GET /api/v1/telemetry/sessions/timeline?date=` — block-level telemetry
  /// for the Day grid (best-effort; callers degrade to summary bars).
  Future<List<WarRoomTimeBlock>> fetchBlocks(DateTime date) {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/telemetry/sessions/timeline',
        queryParameters: {'date': formatWarRoomDateKey(date)},
      );
      final data = response.data;
      final raw = data is Map ? data['blocks'] ?? data['entries'] : data;
      if (raw is! List) return const <WarRoomTimeBlock>[];
      return [
        for (final entry in raw)
          if (entry is Map)
            WarRoomTimeBlock.fromJson(Map<String, Object?>.from(entry)),
      ];
    });
  }

  /// `GET /api/v1/calendar/timeline?start_iso=&end_iso=` — calendar timeline
  /// entries (owned/external/busy/proposal). Best-effort for the grid overlay.
  Future<List<WarRoomTimelineEntry>> fetchCalendarTimeline({
    required DateTime from,
    required DateTime to,
  }) {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/calendar/timeline',
        queryParameters: {
          'start_iso': from.toUtc().toIso8601String(),
          'end_iso': to.toUtc().toIso8601String(),
        },
      );
      return _parseTimeline(response.data);
    });
  }

  /// System 2 context: briefing, latest weekly review, linked notes and
  /// ClickUp tasks. Each source degrades independently; the inspector shows
  /// whatever is available — an all-empty result is a valid fresh-user state
  /// (the controller chooses the Empty face), never a network error.
  Future<WarRoomInspectorData> fetchInspector() async {
    final results = await Future.wait<Object?>([
      _briefingOrNull(),
      _latestReview(),
      _knowledgeNotes(),
      _memoryNotes(),
      _clickupTasks(),
    ]);
    final briefing = results[0]! as WarRoomBriefingData;
    final review = results[1] as WarRoomStrategyReview?;
    final knowledge = results[2]! as List<WarRoomLinkedNote>;
    final memory = results[3]! as List<WarRoomLinkedNote>;
    final tasks = results[4]! as List<WarRoomClickUpTask>;
    return WarRoomInspectorData(
      briefingMessage: briefing.message,
      briefingDate: briefing.date,
      briefingGeneratedAt: briefing.generatedAt,
      briefingCached: briefing.cached,
      briefingCards: briefing.cards,
      linkedNotes: [...knowledge, ...memory],
      latestReview: review,
      clickupTasks: tasks,
    );
  }

  /// `POST /api/v1/ai/briefing/refresh` — regenerates today's cached briefing.
  Future<WarRoomBriefingData> refreshBriefing({DateTime? date}) {
    return _guard(() async {
      final response = await _dio.post<Object>(
        '$_base/ai/briefing/refresh',
        data: {if (date != null) 'date': formatWarRoomDateKey(date)},
        options: Options(receiveTimeout: warRoomAiTimeout),
      );
      final data = response.data;
      if (data is Map) {
        final parsed = WarRoomBriefingData.fromJson(
          Map<String, Object?>.from(data),
        );
        if (parsed.message != null) return parsed;
      }
      final fallback = await _fetchBriefing(date: date);
      return fallback ?? const WarRoomBriefingData();
    });
  }

  /// `POST /api/v1/ai/weekly-review/run` — Manual Weekly Strategy Review run.
  ///
  /// Handles both 200 `completed` (with inline review) and 202 `deferred`
  /// (`quota_used_pct`, `retry_after_seconds`, `resets_at`).
  Future<WarRoomReviewRun> runWeeklyReview() {
    return _guard(() async {
      final response = await _dio.post<Object>(
        '$_base/ai/weekly-review/run',
        data: const <String, Object?>{},
        options: Options(receiveTimeout: warRoomAiTimeout),
      );
      final data = response.data;
      if (data is Map) {
        return WarRoomReviewRun.fromJson(Map<String, Object?>.from(data));
      }
      return const WarRoomReviewRun(status: 'completed');
    });
  }

  WarRoomDashboardData? _parseDashboard(Object? raw, DateTime weekEnd) {
    if (raw is! Map) return null;
    final map = Map<String, Object?>.from(raw);
    final rawDays = map['days'] ?? map['week'];
    if (rawDays is! List) return null;
    final parsedByDate = <String, WarRoomDay>{};
    for (final entry in rawDays) {
      if (entry is! Map) continue;
      final dayMap = Map<String, Object?>.from(entry);
      final day = WarRoomDay.fromSummaryJson(
        dayMap,
        fallbackDate: weekEnd,
      );
      parsedByDate[formatWarRoomDateKey(day.date)] = day;
    }
    if (parsedByDate.isEmpty) return null;
    final days = <WarRoomDay>[
      for (var offset = 6; offset >= 0; offset--)
        () {
          final date = weekEnd.subtract(Duration(days: offset));
          return parsedByDate[formatWarRoomDateKey(date)] ??
              WarRoomDay.empty(date);
        }(),
    ];
    final rawInspector = map['inspector'];
    if (rawInspector is! Map) return null;
    final inspector = _parseInspector(Map<String, Object?>.from(rawInspector));
    final timelineRaw =
        map['timeline'] ?? map['calendar_timeline'] ?? map['calendar'];
    final timeline = timelineRaw == null
        ? const <WarRoomTimelineEntry>[]
        : _parseTimeline(timelineRaw);
    return WarRoomDashboardData(
      days: days,
      inspector: inspector,
      timeline: timeline,
    );
  }

  WarRoomInspectorData _parseInspector(Map<String, Object?> map) {
    final rawBriefing = map['briefing'] ?? map['today_briefing'];
    final rawReview = map['latest_review'] ?? map['latestReview'];
    final rawNotes = map['linked_notes'] ?? map['linkedNotes'];
    final rawTasks = map['clickup_tasks'] ?? map['clickupTasks'];
    final briefing = rawBriefing is Map
        ? WarRoomBriefingData.fromJson(Map<String, Object?>.from(rawBriefing))
        : const WarRoomBriefingData();
    final review = rawReview is Map
        ? WarRoomStrategyReview.fromJson(
            Map<String, Object?>.from(rawReview),
          )
        : null;
    final notes = <WarRoomLinkedNote>[];
    if (rawNotes is List) {
      for (final entry in rawNotes) {
        if (entry is Map) {
          notes.add(
            WarRoomLinkedNote.fromJson(Map<String, Object?>.from(entry)),
          );
        }
      }
    }
    final tasks = <WarRoomClickUpTask>[];
    if (rawTasks is List) {
      for (final entry in rawTasks) {
        if (entry is Map) {
          tasks.add(
            WarRoomClickUpTask.fromJson(Map<String, Object?>.from(entry)),
          );
        }
      }
    } else if (rawTasks is Map) {
      final nested = rawTasks['tasks'];
      if (nested is List) {
        for (final entry in nested) {
          if (entry is Map) {
            tasks.add(
              WarRoomClickUpTask.fromJson(Map<String, Object?>.from(entry)),
            );
          }
        }
      }
    }
    return WarRoomInspectorData(
      briefingMessage: briefing.message,
      briefingDate: briefing.date,
      briefingGeneratedAt: briefing.generatedAt,
      briefingCached: briefing.cached,
      briefingCards: briefing.cards,
      linkedNotes: notes,
      latestReview: review,
      clickupTasks: tasks,
    );
  }

  List<WarRoomTimelineEntry> _parseTimeline(Object? raw) {
    final list = raw is Map
        ? raw['entries'] ?? raw['events'] ?? raw['items']
        : raw;
    if (list is! List) return const <WarRoomTimelineEntry>[];
    return [
      for (final entry in list)
        if (entry is Map)
          WarRoomTimelineEntry.fromJson(Map<String, Object?>.from(entry)),
    ];
  }

  Future<List<WarRoomPrayerAnchor>> _prayersFor(String dateKey) async {
    try {
      final response = await _dio.get<Object>(
        '$_base/spiritual/prayer-logs',
        queryParameters: {'from': dateKey, 'to': dateKey},
      );
      final data = response.data;
      if (data is! List) return const [];
      return [
        for (final entry in data)
          if (entry is Map)
            WarRoomPrayerAnchor.fromJson(Map<String, Object?>.from(entry)),
      ];
    } on Object {
      // Anchors are additive; a missing log list never fails the day row.
      return const [];
    }
  }

  Future<WarRoomBriefingData> _briefingOrNull() async =>
      await _fetchBriefing() ?? const WarRoomBriefingData();

  Future<WarRoomBriefingData?> _fetchBriefing({DateTime? date}) async {
    try {
      final response = await _dio.get<Object>(
        '$_base/ai/briefing',
        queryParameters: {
          if (date != null) 'date': formatWarRoomDateKey(date),
        },
      );
      final data = response.data;
      if (data is! Map) return null;
      return WarRoomBriefingData.fromJson(Map<String, Object?>.from(data));
    } on Object {
      return null;
    }
  }

  Future<WarRoomStrategyReview?> _latestReview() async {
    try {
      final response = await _dio.get<Object>('$_base/ai/weekly-review/latest');
      final data = response.data;
      if (data is! Map) return null;
      return WarRoomStrategyReview.fromJson(Map<String, Object?>.from(data));
    } on Object {
      return null;
    }
  }

  Future<List<WarRoomLinkedNote>> _knowledgeNotes() async {
    try {
      final response = await _dio.get<Object>('$_base/knowledge/items');
      final data = response.data;
      final list = data is Map ? data['items'] ?? data['notes'] : data;
      if (list is! List) return const [];
      return [
        for (final entry in list)
          if (entry is Map)
            () {
              final map = Map<String, Object?>.from(entry);
              return WarRoomLinkedNote(
                title: map['title'] as String? ?? '',
                subtitle: (map['item_type'] ?? map['subtitle'] ?? 'knowledge')
                    .toString(),
                at: _dateOf(map['created_at'] ?? map['updated_at']),
              );
            }(),
      ];
    } on Object {
      return const [];
    }
  }

  Future<List<WarRoomLinkedNote>> _memoryNotes() async {
    try {
      final response = await _dio.get<Object>(
        '$_base/memory-anchors',
        queryParameters: const {'range': 'week'},
      );
      final data = response.data;
      if (data is! Map) return const [];
      final slots = data['slots'];
      if (slots is! List) return const [];
      final notes = <WarRoomLinkedNote>[];
      for (final slot in slots) {
        if (slot is! Map) continue;
        final anchor = slot['anchor'];
        if (anchor is! Map) continue;
        final sentence = anchor['sentence'];
        if (sentence is! String || sentence.trim().isEmpty) continue;
        final anchorDate = anchor['date'];
        final slotDate = slot['date'];
        final subtitle = anchorDate is String
            ? anchorDate
            : slotDate is String
            ? slotDate
            : 'memory';
        notes.add(
          WarRoomLinkedNote(
            title: sentence,
            subtitle: subtitle,
            source: 'memory',
            at: DateTime.tryParse(
              anchorDate is String
                  ? anchorDate
                  : slotDate is String
                  ? slotDate
                  : '',
            ),
          ),
        );
      }
      return notes;
    } on Object {
      return const [];
    }
  }

  Future<List<WarRoomClickUpTask>> _clickupTasks() async {
    try {
      final response = await _dio.get<Object>(
        '$_base/connectors/external-tasks',
      );
      final data = response.data;
      final raw = data is Map ? data['tasks'] : data;
      if (raw is! List) return const [];
      return [
        for (final entry in raw)
          if (entry is Map)
            WarRoomClickUpTask.fromJson(Map<String, Object?>.from(entry)),
      ];
    } on Object {
      return const [];
    }
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      final response = error.response;
      if (response != null) {
        throw GatewayServer(response.statusCode);
      }
      throw const GatewayNetwork();
    } on GatewayFailure {
      rethrow;
    } on Object {
      throw const GatewayUnknown();
    }
  }

  static DateTime _civilDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime? _dateOf(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;
}
