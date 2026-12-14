/// The popover's authenticated telemetry/laser gateway (TASK-106).
///
/// Hand-written Dio transport following the `TimeFocusGateway` precedent:
/// the generated `api_client` carries no session header and TASK-106's
/// Allowed PR Scope excludes `client/packages/api_client/`, so calls ride
/// the JWT-bearing `Dio` and reuse the shared `GatewayFailure` union and
/// `newIdempotencyKey()` helper from the Time & Focus gateway.
library;

import 'package:dio/dio.dart';
import 'package:lifeos_app/features/macos_menubar/domain/focus_breakdown.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';

export 'package:lifeos_app/features/today/data/time_focus_gateway.dart'
    show GatewayFailure, GatewayNetwork, GatewayServer, GatewayUnknown;

/// The outcome of one Laser toggle: active flag + server session start.
typedef LaserToggleResult = ({bool active, DateTime? startedAt});

/// Telemetry & Laser Mode HTTP calls (TASK-106).
class TelemetryGateway {
  /// Creates the gateway over the authenticated [Dio].
  const TelemetryGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';

  /// `GET /api/v1/telemetry/sessions/summary` — today's focus breakdown,
  /// highlights and active Laser session.
  Future<MenubarSummary> fetchSummary() {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/telemetry/sessions/summary',
      );
      final data = response.data;
      if (data is! Map) throw const GatewayUnknown();
      return MenubarSummary.fromJson(Map<String, Object?>.from(data));
    });
  }

  /// `POST /api/v1/laser/sessions/toggle` — starts today's Laser session or
  /// pauses the active one; returns the new active flag and the server's
  /// session start time (so the pill clock agrees with the next summary).
  Future<LaserToggleResult> toggleLaser() {
    return _guard(() async {
      final response = await _dio.post<Object>(
        '$_base/laser/sessions/toggle',
        data: const <String, Object?>{},
        options: Options(
          headers: {'Idempotency-Key': newIdempotencyKey()},
        ),
      );
      final data = response.data;
      if (data is! Map) throw const GatewayUnknown();
      final session = data['session'];
      DateTime? startedAt;
      if (session is Map) {
        startedAt = DateTime.tryParse(session['started_at'] as String? ?? '');
      }
      return (
        active: data['active'] == true,
        startedAt: startedAt,
      );
    });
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
