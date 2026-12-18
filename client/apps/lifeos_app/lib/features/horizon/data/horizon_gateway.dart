/// Authenticated Horizon HTTP gateway (TASK-205B; T-P4-02; T-W6-01).
///
/// Rides the JWT-bearing `Dio` (`core/api/lifeos_api.dart`). Every call is
/// tolerant of missing fields and of older backends (T-API-05 endpoints fall
/// back to the legacy `/calendar/busy` + `/connectors/external-tasks` pair).
/// Every failure is a typed [HorizonGatewayFailure]; controllers map them to
/// calm states and never throw into the widget tree (Doc 06 §3.2).
///
/// OAuth consent URLs and tokens are never logged, printed or put into error
/// objects.
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';

/// A typed Horizon gateway failure.
sealed class HorizonGatewayFailure implements Exception {
  /// Creates the failure.
  const HorizonGatewayFailure();
}

/// The device is offline or the transport timed out.
final class HorizonNetworkFailure extends HorizonGatewayFailure {
  /// Creates the failure.
  const HorizonNetworkFailure();
}

/// The server answered with an error envelope or an unusable body.
final class HorizonServerFailure extends HorizonGatewayFailure {
  /// Creates the failure.
  const HorizonServerFailure([this.statusCode, this.code]);

  /// The HTTP status code, when one was returned.
  final int? statusCode;

  /// Structured error code from the problem envelope
  /// (`access_denied`, `invalid_state`, `state_expired`, `config_missing`,
  /// `oauth_exchange_failed`), when present.
  final String? code;
}

/// Anything else (parsing, cancellation, unexpected transport shape).
final class HorizonUnknownFailure extends HorizonGatewayFailure {
  /// Creates the failure.
  const HorizonUnknownFailure();
}

/// Result of the read-through calendar window (`/calendar/busy` or
/// `/calendar/timeline`).
class HorizonWindowResult {
  /// Creates a window result.
  const HorizonWindowResult({required this.events, required this.busy});

  /// Events in the window (owned + external).
  final List<HorizonCalendarEvent> events;

  /// Busy blocks in the window.
  final List<HorizonBusyBlock> busy;
}

/// Google OAuth consent session returned by `authorize-url`.
///
/// The [url] is deliberately excluded from diagnostics: this object has no
/// custom `toString`, so it can never leak the consent URL into logs.
class HorizonGoogleAuthSession {
  /// Creates an auth session.
  const HorizonGoogleAuthSession({
    required this.url,
    this.state,
    this.expiresAt,
  });

  /// Consent URL to open in the external browser.
  final String url;

  /// Server-side single-use state token, when returned.
  final String? state;

  /// When the state token expires, when returned.
  final DateTime? expiresAt;
}

/// Result of `/horizon/dashboard` (T-API-05 aggregate).
class HorizonDashboardResult {
  /// Creates a dashboard result.
  const HorizonDashboardResult({
    this.window,
    this.tasks,
    this.googleStatus,
    this.appleCalendarAllowed,
    this.highlightTitle,
    this.highlightStart,
    this.highlightEnd,
    this.highlightCategory,
    this.telemetry,
  });

  /// Calendar window, when the dashboard included one.
  final HorizonWindowResult? window;

  /// Queues, when the dashboard included them.
  final List<HorizonQueueTask>? tasks;

  /// Rich Google connector status, when included.
  final HorizonGoogleStatus? googleStatus;

  /// Apple Calendar grant flag reported by the server, when included.
  final bool? appleCalendarAllowed;

  /// Today's Highlight title, when included.
  final String? highlightTitle;

  /// Today's Highlight scheduled start, when included.
  final DateTime? highlightStart;

  /// Today's Highlight scheduled end, when included.
  final DateTime? highlightEnd;

  /// Today's Highlight category, when included.
  final String? highlightCategory;

  /// Telemetry summary, when included.
  final HorizonTelemetry? telemetry;
}

/// Result of `GET /highlights/today`.
class HorizonHighlightSummary {
  /// Creates a highlight summary.
  const HorizonHighlightSummary({
    required this.title,
    this.start,
    this.end,
    this.category,
  });

  /// Highlight title.
  final String title;

  /// Scheduled start, when present.
  final DateTime? start;

  /// Scheduled end, when present.
  final DateTime? end;

  /// Category key, when present.
  final String? category;
}

/// Calendar + ClickUp queue HTTP calls for the Horizon tab.
class HorizonGateway {
  /// Creates the gateway over the authenticated [Dio].
  const HorizonGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';

  /// `GET /api/v1/calendar/busy?start_iso=&end_iso=` — busy blocks + events.
  Future<HorizonWindowResult> fetchWindow({
    required DateTime start,
    required DateTime end,
  }) async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/calendar/busy',
        queryParameters: {
          'start_iso': start.toUtc().toIso8601String(),
          'end_iso': end.toUtc().toIso8601String(),
        },
      );
      return _windowFromMap(_asMap(response.data));
    });
  }

  /// `GET /api/v1/calendar/timeline?start_iso=&end_iso=` — deduped entries
  /// with `all_day_events[]` / `entries[]` (T-API-05 A6).
  Future<HorizonWindowResult> fetchTimeline({
    required DateTime start,
    required DateTime end,
  }) async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/calendar/timeline',
        queryParameters: {
          'start_iso': start.toUtc().toIso8601String(),
          'end_iso': end.toUtc().toIso8601String(),
        },
      );
      return _windowFromMap(_asMap(response.data));
    });
  }

  /// `GET /api/v1/connectors/external-tasks` — Work/Private ClickUp queues.
  Future<List<HorizonQueueTask>> fetchExternalTasks() async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/connectors/external-tasks',
      );
      final map = _asMap(response.data);
      return _parseTasks(map['tasks']);
    });
  }

  /// `GET /api/v1/connectors/google-calendar/status` — rich status.
  Future<HorizonGoogleStatus> googleStatus() async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/connectors/google-calendar/status',
      );
      return HorizonGoogleStatus.fromJson(_asMap(response.data));
    });
  }

  /// `GET /api/v1/connectors/google-calendar/status` — connected flag.
  Future<bool> googleConnected() async => (await googleStatus()).connected;

  /// `GET /api/v1/connectors/google-calendar/authorize-url` — consent session.
  Future<HorizonGoogleAuthSession> googleAuthorizeSession() async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/connectors/google-calendar/authorize-url',
      );
      final map = _asMap(response.data);
      final url = map['url'];
      if (url is! String || url.isEmpty) {
        throw const HorizonServerFailure(null, 'config_missing');
      }
      final state = map['state'];
      return HorizonGoogleAuthSession(
        url: url,
        state: state is String && state.isNotEmpty ? state : null,
        expiresAt: parseHorizonInstant(map['expires_at']),
      );
    });
  }

  /// `GET /api/v1/connectors/google-calendar/authorize-url` — consent URL.
  Future<String> googleAuthorizeUrl() async =>
      (await googleAuthorizeSession()).url;

  /// `DELETE /api/v1/connectors/google-calendar` — disconnect + revoke.
  Future<void> disconnectGoogle() async {
    try {
      await _guard(() async {
        await _dio.delete<Object>('$_base/connectors/google-calendar');
      });
    } on HorizonServerFailure catch (failure) {
      // Already disconnected is a success for the UI's intent.
      if (failure.statusCode == 404) return;
      rethrow;
    }
  }

  /// `POST /api/v1/connectors/external-tasks/{id}/complete` — mark done.
  Future<void> completeTask(String taskId) async {
    await _guard(() async {
      await _dio.post<Object>(
        '$_base/connectors/external-tasks/${Uri.encodeComponent(taskId)}/complete',
      );
    });
  }

  /// `POST /api/v1/connectors/external-tasks/{id}/focus-time`.
  Future<void> logTaskFocus(
    String taskId, {
    required int durationSeconds,
    DateTime? startedAt,
  }) async {
    await _guard(() async {
      await _dio.post<Object>(
        '$_base/connectors/external-tasks/${Uri.encodeComponent(taskId)}/focus-time',
        data: {
          'duration_secs': durationSeconds,
          if (startedAt != null)
            'started_at': startedAt.toUtc().toIso8601String(),
        },
      );
    });
  }

  /// `GET /api/v1/calendar/auto-rules` — the user's Level 2 Auto-Block rules
  /// (`rule_type`, `enabled`, `buffer_minutes`).
  ///
  /// Tolerant of list or `{rules: [...]}` envelopes. Throws a
  /// [HorizonServerFailure] with 404/405/501 when the backend has not shipped
  /// the route yet, so the panel can render its honest unavailable state.
  Future<List<HorizonAutoRule>> fetchAutoRules() async {
    return _guard(() async {
      final response = await _dio.get<Object>('$_base/calendar/auto-rules');
      return _parseAutoRules(response.data);
    });
  }

  /// `PUT /api/v1/calendar/auto-rules` — upserts one opt-in protective rule.
  ///
  /// Returns the rule echoed by the server when the body carries one,
  /// otherwise null (the caller keeps its optimistic value).
  Future<HorizonAutoRule?> putAutoRule(HorizonAutoRule rule) async {
    return _guard(() async {
      final response = await _dio.put<Object>(
        '$_base/calendar/auto-rules',
        data: rule.toJson(),
      );
      final raw = response.data;
      if (raw is List) {
        for (final item in raw) {
          if (item is Map<String, dynamic>) {
            final parsed = HorizonAutoRule.fromJson(item);
            if (parsed.ruleType == rule.ruleType) return parsed;
          }
        }
        return null;
      }
      final map = _asMap(raw);
      final nested = _asMapOrNull(map['rule']);
      if (nested != null) return HorizonAutoRule.fromJson(nested);
      if (map.containsKey('rule_type')) {
        final parsed = HorizonAutoRule.fromJson(map);
        if (parsed.ruleType.isNotEmpty) return parsed;
      }
      return null;
    });
  }

  /// `GET /api/v1/horizon/dashboard?date=&tz_offset=` — T-API-05 aggregate.
  ///
  /// Returns null when the backend has not shipped the endpoint yet (404/405/
  /// 501 or an unrecognized body) so the controller falls back to the legacy
  /// per-source calls.
  Future<HorizonDashboardResult?> fetchDashboard({
    required DateTime date,
    int? tzOffsetMinutes,
  }) async {
    try {
      return await _guard(() async {
        final response = await _dio.get<Object>(
          '$_base/horizon/dashboard',
          queryParameters: {
            'date': _dayString(date),
            if (tzOffsetMinutes != null) 'tz_offset': tzOffsetMinutes,
          },
        );
        return _dashboardFromMap(_asMap(response.data));
      });
    } on HorizonServerFailure catch (failure) {
      final status = failure.statusCode;
      if (status == 404 ||
          status == 405 ||
          status == 501 ||
          status == 400 ||
          status == 422) {
        return null;
      }
      rethrow;
    }
  }

  /// `GET /api/v1/highlights/today?date=` — server Highlight fallback.
  Future<HorizonHighlightSummary?> fetchTodayHighlight({
    required DateTime date,
  }) async {
    try {
      return await _guard(() async {
        final response = await _dio.get<Object>(
          '$_base/highlights/today',
          queryParameters: {'date': _dayString(date)},
        );
        final map = _asMap(response.data);
        final highlightRaw = map['highlight'];
        final highlight = highlightRaw is Map<String, dynamic>
            ? highlightRaw
            : map;
        final title = highlight['title'];
        if (title is! String || title.trim().isEmpty) return null;
        return HorizonHighlightSummary(
          title: title,
          start: parseHorizonInstant(highlight['scheduled_start']),
          end: parseHorizonInstant(highlight['scheduled_end']),
          category: highlight['category'] as String?,
        );
      });
    } on HorizonServerFailure catch (failure) {
      final status = failure.statusCode;
      if (status == 404 || status == 405 || status == 501) return null;
      rethrow;
    }
  }

  /// `GET /api/v1/telemetry/sessions/summary?date=` — screen time ledger.
  Future<HorizonTelemetry?> fetchTelemetry({required DateTime date}) async {
    try {
      return await _guard(() async {
        final response = await _dio.get<Object>(
          '$_base/telemetry/sessions/summary',
          queryParameters: {'date': _dayString(date)},
        );
        final map = _asMap(response.data);
        final summaryRaw = map['summary'];
        final source = summaryRaw is Map<String, dynamic> ? summaryRaw : map;
        final telemetry = HorizonTelemetry.fromJson(source);
        if (map['laser'] is Map && telemetry.laserActive == false) {
          return HorizonTelemetry(
            deepWorkSeconds: telemetry.deepWorkSeconds,
            maintenanceSeconds: telemetry.maintenanceSeconds,
            driftSeconds: telemetry.driftSeconds,
            totalSeconds: telemetry.totalSeconds,
            focusScore: telemetry.focusScore,
            laserActive: _laserRunning(map['laser']),
          );
        }
        return telemetry.hasData ? telemetry : null;
      });
    } on HorizonServerFailure catch (failure) {
      final status = failure.statusCode;
      if (status == 404 || status == 405 || status == 501) return null;
      rethrow;
    }
  }

  // ------------------------------------------------------------- Parsing

  HorizonWindowResult _windowFromMap(Map<String, dynamic> map) {
    final entries = map['entries'];
    if (entries is List) {
      final fromEntries = _windowFromEntries(entries);
      // `/calendar/timeline` may also carry a separate `all_day_events[]`.
      final allDay = _parseEvents(map['all_day_events']);
      return HorizonWindowResult(
        events: [...allDay, ...fromEntries.events],
        busy: fromEntries.busy,
      );
    }
    return HorizonWindowResult(
      events: _parseEvents(map['events']),
      busy: _parseBusy(map['busy']),
    );
  }

  HorizonWindowResult _windowFromEntries(List<dynamic> raw) {
    final events = <HorizonCalendarEvent>[];
    final busy = <HorizonBusyBlock>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final kind = (item['kind'] as String?)?.toLowerCase();
      if (kind == 'busy') {
        try {
          busy.add(HorizonBusyBlock.fromJson(item));
        } on Object {
          continue;
        }
      } else {
        try {
          events.add(HorizonCalendarEvent.fromJson(item));
        } on Object {
          continue;
        }
      }
    }
    return HorizonWindowResult(events: events, busy: busy);
  }

  HorizonDashboardResult? _dashboardFromMap(Map<String, dynamic> map) {
    if (map.isEmpty) return null;

    HorizonWindowResult? window;
    final calendar = _asMapOrNull(map['calendar']);
    if (calendar != null) {
      final entries = calendar['entries'];
      final hasEntries =
          entries is List ||
          calendar['events'] is List ||
          calendar['busy'] is List ||
          calendar['all_day_events'] is List;
      if (hasEntries) window = _windowFromMap(calendar);
    } else if (map['entries'] is List) {
      window = _windowFromMap(map);
    }

    List<HorizonQueueTask>? tasks;
    final queues = _asMapOrNull(map['queues']);
    if (queues != null &&
        (queues['work'] is List || queues['private'] is List)) {
      tasks = [
        ..._parseTasks(queues['work']),
        ..._parseTasks(queues['private']),
      ];
    } else if (map['tasks'] is List) {
      tasks = _parseTasks(map['tasks']);
    }

    HorizonGoogleStatus? googleStatus;
    final connectors = _asMapOrNull(map['connectors']);
    final googleMap =
        _asMapOrNull(connectors?['google']) ??
        _asMapOrNull(map['google']) ??
        _asMapOrNull(map['google_status']);
    if (googleMap != null) {
      googleStatus = HorizonGoogleStatus.fromJson(googleMap);
    }

    bool? appleAllowed;
    final appleMap = _asMapOrNull(connectors?['apple']);
    if (appleMap != null) {
      if (appleMap['allowed'] is bool) {
        appleAllowed = appleMap['allowed'] as bool;
      } else if (appleMap['connected'] is bool) {
        appleAllowed = appleMap['connected'] as bool;
      }
    }

    String? highlightTitle;
    DateTime? highlightStart;
    DateTime? highlightEnd;
    String? highlightCategory;
    final highlightRaw = map['highlight'];
    if (highlightRaw is Map<String, dynamic>) {
      final title = highlightRaw['title'];
      if (title is String && title.trim().isNotEmpty) highlightTitle = title;
      highlightStart = parseHorizonInstant(highlightRaw['scheduled_start']);
      highlightEnd = parseHorizonInstant(highlightRaw['scheduled_end']);
      final category = highlightRaw['category'];
      if (category is String && category.isNotEmpty) {
        highlightCategory = category;
      }
    } else if (map['highlight_title'] is String) {
      final title = map['highlight_title'] as String;
      if (title.trim().isNotEmpty) highlightTitle = title;
    }

    HorizonTelemetry? telemetry;
    final telemetryMap =
        _asMapOrNull(map['telemetry']) ??
        _asMapOrNull(map['telemetry_summary']);
    final laserActive = _laserRunning(map['laser']);
    if (telemetryMap != null) {
      final parsed = HorizonTelemetry.fromJson(telemetryMap);
      telemetry = parsed.laserActive == laserActive
          ? parsed
          : HorizonTelemetry(
              deepWorkSeconds: parsed.deepWorkSeconds,
              maintenanceSeconds: parsed.maintenanceSeconds,
              driftSeconds: parsed.driftSeconds,
              totalSeconds: parsed.totalSeconds,
              focusScore: parsed.focusScore,
              laserActive: laserActive,
            );
    } else if (laserActive) {
      telemetry = const HorizonTelemetry(laserActive: true);
    }

    final hasAny =
        window != null ||
        tasks != null ||
        googleStatus != null ||
        appleAllowed != null ||
        highlightTitle != null ||
        telemetry != null;
    if (!hasAny) return null;
    return HorizonDashboardResult(
      window: window,
      tasks: tasks,
      googleStatus: googleStatus,
      appleCalendarAllowed: appleAllowed,
      highlightTitle: highlightTitle,
      highlightStart: highlightStart,
      highlightEnd: highlightEnd,
      highlightCategory: highlightCategory,
      telemetry: telemetry,
    );
  }

  static bool _laserRunning(Object? raw) {
    if (raw is! Map) return false;
    return raw['active'] == true || raw['running'] == true;
  }

  static List<HorizonCalendarEvent> _parseEvents(Object? raw) {
    final events = <HorizonCalendarEvent>[];
    if (raw is! List) return events;
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      try {
        events.add(HorizonCalendarEvent.fromJson(item));
      } on Object {
        continue;
      }
    }
    return events;
  }

  static List<HorizonBusyBlock> _parseBusy(Object? raw) {
    final busy = <HorizonBusyBlock>[];
    if (raw is! List) return busy;
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      try {
        busy.add(HorizonBusyBlock.fromJson(item));
      } on Object {
        continue;
      }
    }
    return busy;
  }

  static List<HorizonQueueTask> _parseTasks(Object? raw) {
    final tasks = <HorizonQueueTask>[];
    if (raw is! List) return tasks;
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      try {
        tasks.add(HorizonQueueTask.fromJson(item));
      } on Object {
        continue;
      }
    }
    return tasks;
  }

  static List<HorizonAutoRule> _parseAutoRules(Object? raw) {
    final rules = <HorizonAutoRule>[];
    void add(Object? item) {
      if (item is! Map<String, dynamic>) return;
      final parsed = HorizonAutoRule.fromJson(item);
      if (parsed.ruleType.isEmpty) return;
      final index = rules.indexWhere((r) => r.ruleType == parsed.ruleType);
      if (index >= 0) {
        rules[index] = parsed;
      } else {
        rules.add(parsed);
      }
    }

    if (raw is List) {
      raw.forEach(add);
    } else if (raw is Map<String, dynamic>) {
      final list = raw['rules'];
      if (list is List) {
        list.forEach(add);
      } else if (list is Map) {
        for (final entry in list.entries) {
          if (entry.value is Map<String, dynamic>) {
            add({
              'rule_type': entry.key,
              ...(entry.value as Map<String, dynamic>),
            });
          }
        }
      } else if (raw.containsKey('rule_type')) {
        add(raw);
      }
    }
    return rules;
  }

  static String _dayString(DateTime day) {
    String pad(int value) => value.toString().padLeft(2, '0');
    return '${day.year}-${pad(day.month)}-${pad(day.day)}';
  }

  static Map<String, dynamic> _asMap(Object? raw) =>
      raw is Map<String, dynamic> ? raw : const <String, dynamic>{};

  static Map<String, dynamic>? _asMapOrNull(Object? raw) =>
      raw is Map<String, dynamic> ? raw : null;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on HorizonGatewayFailure {
      rethrow;
    } on DioException catch (error) {
      final type = error.type;
      if (type == DioExceptionType.connectionTimeout ||
          type == DioExceptionType.receiveTimeout ||
          type == DioExceptionType.sendTimeout ||
          type == DioExceptionType.connectionError) {
        throw const HorizonNetworkFailure();
      }
      if (type == DioExceptionType.badResponse) {
        final response = error.response;
        throw HorizonServerFailure(
          response?.statusCode,
          _errorCodeFrom(response?.data),
        );
      }
      throw const HorizonUnknownFailure();
    } on Object {
      throw const HorizonUnknownFailure();
    }
  }

  static String? _errorCodeFrom(Object? raw) {
    if (raw is Map<String, dynamic>) {
      for (final key in const ['code', 'error_code', 'error']) {
        final value = raw[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
    }
    return null;
  }
}

/// The live Horizon gateway over the authenticated Dio client.
final horizonGatewayProvider = Provider<HorizonGateway>(
  (ref) => HorizonGateway(ref.watch(dioProvider)),
);
