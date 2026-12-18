/// War Room HTTP gateway (TASK-405).
///
/// Hand-written Dio transport over the JWT-bearing Dio, following the
/// `TelemetryGateway` precedent. The generated `api_client` holds the same
/// contract but the War Room reuses the shared `GatewayFailure` union here.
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

/// Telemetry, anchors and System 2 context calls for the War Room.
class WarRoomGateway {
  /// Creates the gateway over the authenticated [Dio].
  const WarRoomGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';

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
    final end = DateTime(endingOn.year, endingOn.month, endingOn.day);
    return Future.wait([
      for (var offset = 6; offset >= 0; offset--)
        fetchDay(end.subtract(Duration(days: offset))),
    ]);
  }

  /// System 2 context: briefing, latest weekly review, linked notes and
  /// ClickUp tasks. Each source degrades independently; the inspector shows
  /// whatever is available — an all-empty result is a valid fresh-user state
  /// (the controller chooses the Empty face), never a network error.
  Future<WarRoomInspectorData> fetchInspector() async {
    final briefing = await _briefingMessage();
    final review = await _latestReview();
    final notes = <WarRoomLinkedNote>[
      ...await _knowledgeNotes(),
      ...await _memoryNotes(),
    ];
    final tasks = await _clickupTasks();
    return WarRoomInspectorData(
      briefingMessage: briefing,
      linkedNotes: notes,
      latestReview: review,
      clickupTasks: tasks,
    );
  }

  /// `POST /api/v1/ai/weekly-review/run` — Manual Weekly Strategy Review run.
  Future<void> runWeeklyReview() {
    return _guard(() async {
      await _dio.post<Object>(
        '$_base/ai/weekly-review/run',
        data: const <String, Object?>{},
      );
    });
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
            WarRoomPrayerAnchor(
              name: entry['prayer_name'] as String? ?? '',
              status: entry['status'] as String? ?? '',
            ),
      ];
    } on Object {
      // Anchors are additive; a missing log list never fails the day row.
      return const [];
    }
  }

  Future<String?> _briefingMessage() async {
    try {
      final response = await _dio.get<Object>('$_base/ai/briefing');
      final data = response.data;
      if (data is! Map) return null;
      final message = data['message'] as String?;
      return (message == null || message.trim().isEmpty) ? null : message;
    } on Object {
      return null;
    }
  }

  Future<WarRoomStrategyReview?> _latestReview() async {
    try {
      final response = await _dio.get<Object>('$_base/ai/weekly-review/latest');
      final data = response.data;
      if (data is! Map) return null;
      final cards = data['cards'];
      return WarRoomStrategyReview(
        weekStart: data['week_start'] as String? ?? '',
        message: data['message'] as String? ?? '',
        cardCount: cards is List ? cards.length : 0,
      );
    } on Object {
      return null;
    }
  }

  Future<List<WarRoomLinkedNote>> _knowledgeNotes() async {
    try {
      final response = await _dio.get<Object>('$_base/knowledge/items');
      final data = response.data;
      if (data is! List) return const [];
      return [
        for (final entry in data)
          if (entry is Map)
            WarRoomLinkedNote(
              title: entry['title'] as String? ?? '',
              subtitle: entry['item_type'] as String? ?? 'knowledge',
            ),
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
            WarRoomClickUpTask(
              title: entry['title'] as String? ?? '',
              workspaceTag: entry['workspace_tag'] as String? ?? '',
              status: entry['status'] as String? ?? 'open',
              dueAt: DateTime.tryParse(entry['due_at'] as String? ?? ''),
            ),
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
}
