/// HTTP gateway for `POST /api/v1/laser/drift-events` (T-API-04, T-W4-03).
///
/// The macOS Drift Interceptor records when the banner was acknowledged,
/// dismissed, when the frontmost tab was closed and when the user returned
/// to focus. Calls are best-effort and idempotent: failures never block the
/// banner UI.
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart'
    show newIdempotencyKey;

/// The drift banner events the backend accepts (`ack`/`dismiss`/
/// `closed_tab`/`returned`).
enum DriftEventType {
  /// The banner was shown and acknowledged by the daemon.
  ack('ack'),

  /// The user dismissed the banner without acting.
  dismiss('dismiss'),

  /// The frontmost distracting tab was closed.
  closedTab('closed_tab'),

  /// The user returned to the Highlight / Laser Mode resumed.
  returned('returned');

  const DriftEventType(this.wireCode);

  /// The wire value sent to `POST /api/v1/laser/drift-events`.
  final String wireCode;
}

/// Records one drift banner event.
// ignore: one_member_abstracts
abstract interface class DriftEventsGateway {
  /// `POST /api/v1/laser/drift-events` (idempotent on a fresh client id).
  Future<void> record({
    required DriftEventType type,
    int? driftMinutes,
    String? domain,
  });
}

/// Dio implementation over the authenticated API client.
class DioDriftEventsGateway implements DriftEventsGateway {
  /// Creates the gateway.
  const DioDriftEventsGateway(this._dio);

  final Dio _dio;

  static const _path = '/api/v1/laser/drift-events';

  @override
  Future<void> record({
    required DriftEventType type,
    int? driftMinutes,
    String? domain,
  }) async {
    final eventId = newIdempotencyKey();
    try {
      await _dio.post<Object>(
        _path,
        data: <String, Object?>{
          'event_type': type.wireCode,
          'client_event_id': eventId,
          'occurred_at': DateTime.now().toUtc().toIso8601String(),
          if (driftMinutes != null) 'drift_minutes': driftMinutes,
          if (domain != null && domain.trim().isNotEmpty)
            'domain': domain.trim(),
        },
        options: Options(headers: {'Idempotency-Key': eventId}),
      );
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

/// Application-wide drift events gateway.
final driftEventsGatewayProvider = Provider<DriftEventsGateway>(
  (ref) => DioDriftEventsGateway(ref.watch(dioProvider)),
);
