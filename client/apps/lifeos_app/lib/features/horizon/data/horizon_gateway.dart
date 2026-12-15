/// Authenticated Horizon HTTP gateway (TASK-205B; Doc 07 §3.1).
///
/// Rides the JWT-bearing `Dio` (`core/api/lifeos_api.dart`) and parses the
/// calendar-window JSON plus the generated external-task payload. Every
/// failure is a typed [HorizonGatewayFailure]; controllers map them to calm
/// states and never throw into the widget tree (Doc 06 §3.2).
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
  const HorizonServerFailure([this.statusCode]);

  /// The HTTP status code, when one was returned.
  final int? statusCode;
}

/// Anything else (parsing, cancellation, unexpected transport shape).
final class HorizonUnknownFailure extends HorizonGatewayFailure {
  /// Creates the failure.
  const HorizonUnknownFailure();
}

/// Result of the read-through calendar window (`/calendar/busy`).
class HorizonWindowResult {
  /// Creates a window result.
  const HorizonWindowResult({required this.events, required this.busy});

  /// Events in the window (owned + external).
  final List<HorizonCalendarEvent> events;

  /// Busy blocks in the window.
  final List<HorizonBusyBlock> busy;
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
      final map = _asMap(response.data);
      return HorizonWindowResult(
        events: _listFrom(map['events'])
            .map(HorizonCalendarEvent.fromJson)
            .toList(),
        busy: _listFrom(map['busy']).map(HorizonBusyBlock.fromJson).toList(),
      );
    });
  }

  /// `GET /api/v1/connectors/external-tasks` — Work/Private ClickUp queues.
  Future<List<HorizonQueueTask>> fetchExternalTasks() async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/connectors/external-tasks',
      );
      final map = _asMap(response.data);
      return _listFrom(map['tasks']).map(HorizonQueueTask.fromJson).toList();
    });
  }

  /// `GET /api/v1/connectors/google-calendar/status` — connected flag.
  Future<bool> googleConnected() async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/connectors/google-calendar/status',
      );
      return _asMap(response.data)['connected'] == true;
    });
  }

  /// `GET /api/v1/connectors/google-calendar/authorize-url` — consent URL.
  Future<String> googleAuthorizeUrl() async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/connectors/google-calendar/authorize-url',
      );
      final url = _asMap(response.data)['url'];
      if (url is! String || url.isEmpty) {
        throw const HorizonUnknownFailure();
      }
      return url;
    });
  }

  static Map<String, dynamic> _asMap(Object? raw) =>
      raw is Map<String, dynamic> ? raw : const <String, dynamic>{};

  static Iterable<Map<String, dynamic>> _listFrom(Object? raw) sync* {
    if (raw is! List) return;
    for (final item in raw) {
      if (item is Map<String, dynamic>) yield item;
    }
  }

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
        throw HorizonServerFailure(error.response?.statusCode);
      }
      throw const HorizonUnknownFailure();
    } on Object {
      throw const HorizonUnknownFailure();
    }
  }
}

/// The live Horizon gateway over the authenticated Dio client.
final horizonGatewayProvider = Provider<HorizonGateway>(
  (ref) => HorizonGateway(ref.watch(dioProvider)),
);
