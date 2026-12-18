/// HTTP gateway for the TASK-107 laser verbs, Prayer Auto-Pause settings and
/// the macOS drift-banner context.
///
/// Follows the `TelemetryGateway` precedent: calls ride the JWT-bearing
/// [Dio] and reuse the shared [GatewayFailure] union from the Time & Focus
/// gateway, so failures stay calm and typed.
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';

export 'package:lifeos_app/features/today/data/time_focus_gateway.dart'
    show GatewayFailure, GatewayNetwork, GatewayServer, GatewayUnknown;

/// The user's focus context the Drift Interceptor banner renders.
///
/// Extended by T-W4-03 / T-API-04 with the drift telemetry summary
/// (`drift_minutes`, `sanitized_domain`/`domain`, `highlight_scheduled_end`,
/// `laser_active`, `mode`, `generated_at`). Every new field is decoded
/// tolerantly so an older backend that only returns the TASK-107 fields keeps
/// working.
class DriftContext {
  /// Creates the context.
  const DriftContext({
    required this.highlightIncomplete,
    this.highlightTitle,
    this.antiVisionExcerpt,
    this.driftMinutes,
    this.domain,
    this.highlightScheduledEnd,
    this.laserActive,
    this.mode,
    this.generatedAt,
  });

  /// Tolerant decoder (unreadable fields become null, never thrown).
  factory DriftContext.fromJson(Map<String, Object?> json) {
    final rawMinutes = json['drift_minutes'];
    final rawDomain = json['sanitized_domain'] ?? json['domain'];
    final rawEnd = json['highlight_scheduled_end'] ?? json['scheduled_end'];
    final rawGenerated = json['generated_at'];
    final rawMode = json['mode'];
    final rawLaserActive = json['laser_active'];
    return DriftContext(
      highlightTitle: json['highlight_title'] as String?,
      highlightIncomplete: json['highlight_incomplete'] == true,
      antiVisionExcerpt: json['anti_vision_excerpt'] as String?,
      driftMinutes: rawMinutes is num
          ? rawMinutes.round()
          : rawMinutes is String
          ? int.tryParse(rawMinutes)
          : null,
      domain: rawDomain is String && rawDomain.trim().isNotEmpty
          ? rawDomain.trim()
          : null,
      highlightScheduledEnd: rawEnd is String
          ? DateTime.tryParse(rawEnd)
          : null,
      laserActive: rawLaserActive is bool ? rawLaserActive : null,
      mode: rawMode is String && rawMode.isNotEmpty ? rawMode : null,
      generatedAt: rawGenerated is String
          ? DateTime.tryParse(rawGenerated)
          : null,
    );
  }

  /// Today's Highlight title, when one exists.
  final String? highlightTitle;

  /// True only while today's Highlight is locked and incomplete.
  final bool highlightIncomplete;

  /// Sanitized Anti-Vision excerpt (≤280 chars).
  final String? antiVisionExcerpt;

  /// Observed drift minutes today on blocked domains (null when unknown).
  final int? driftMinutes;

  /// Sanitized drifted domain (never a full URL or path).
  final String? domain;

  /// When today's Highlight is scheduled to end.
  final DateTime? highlightScheduledEnd;

  /// Whether a Laser session is currently running.
  final bool? laserActive;

  /// The active Laser mode (`standard`, `deep`, …) when known.
  final String? mode;

  /// When the drift context was generated on the server.
  final DateTime? generatedAt;
}

/// The TASK-107 Laser sync + settings + drift-context operations.
// Injectable seam: tests substitute a fake gateway.
// ignore: one_member_abstracts
abstract class LaserSyncGateway {
  /// `POST /api/v1/laser/start`.
  Future<bool> startLaser({String mode = 'standard'});

  /// `POST /api/v1/laser/complete`.
  Future<bool> completeLaser();

  /// `POST /api/v1/laser/prayer-pause` (clean pause, no bypass penalty).
  Future<bool> prayerPauseLaser();

  /// `GET /api/v1/laser/settings/prayer-auto-pause`.
  Future<bool> fetchPrayerAutoPause();

  /// `PUT /api/v1/laser/settings/prayer-auto-pause`.
  Future<bool> setPrayerAutoPause(bool enabled);

  /// `PUT /api/v1/laser/settings/prayer-auto-pause/location` — lets the
  /// server Adhan job pause even while the phone is locked (review fix).
  Future<void> setPrayerAutoPauseLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  });

  /// `GET /api/v1/laser/drift-context`.
  Future<DriftContext> fetchDriftContext();
}

/// Dio implementation over the authenticated API client.
class DioLaserSyncGateway implements LaserSyncGateway {
  /// Creates the gateway.
  const DioLaserSyncGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';

  @override
  Future<bool> startLaser({String mode = 'standard'}) =>
      _postActive('$_base/laser/start', <String, Object?>{'mode': mode});

  @override
  Future<bool> completeLaser() =>
      _postActive('$_base/laser/complete', const <String, Object?>{});

  @override
  Future<bool> prayerPauseLaser() =>
      _postActive('$_base/laser/prayer-pause', const <String, Object?>{});

  Future<bool> _postActive(String path, Map<String, Object?> body) {
    return _guard(() async {
      final response = await _dio.post<Object>(
        path,
        data: body,
        options: Options(headers: {'Idempotency-Key': newIdempotencyKey()}),
      );
      final data = response.data;
      if (data is! Map) throw const GatewayUnknown();
      return data['active'] == true;
    });
  }

  @override
  Future<bool> fetchPrayerAutoPause() {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/laser/settings/prayer-auto-pause',
      );
      final data = response.data;
      if (data is! Map) throw const GatewayUnknown();
      return data['enabled'] == true;
    });
  }

  @override
  Future<bool> setPrayerAutoPause(bool enabled) {
    return _guard(() async {
      final response = await _dio.put<Object>(
        '$_base/laser/settings/prayer-auto-pause',
        data: <String, Object?>{'enabled': enabled},
      );
      final data = response.data;
      if (data is! Map) throw const GatewayUnknown();
      return data['enabled'] == true;
    });
  }

  @override
  Future<void> setPrayerAutoPauseLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  }) {
    return _guard(() async {
      await _dio.put<Object>(
        '$_base/laser/settings/prayer-auto-pause/location',
        data: <String, Object?>{
          'latitude': latitude,
          'longitude': longitude,
          'utc_offset_seconds': utcOffsetSeconds,
        },
      );
    });
  }

  @override
  Future<DriftContext> fetchDriftContext() {
    return _guard(() async {
      final response = await _dio.get<Object>('$_base/laser/drift-context');
      final data = response.data;
      if (data is! Map) throw const GatewayUnknown();
      return DriftContext.fromJson(Map<String, Object?>.from(data));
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

/// The Laser sync gateway over the JWT-bearing Dio transport.
final laserSyncGatewayProvider = Provider<LaserSyncGateway>(
  (ref) => DioLaserSyncGateway(ref.watch(dioProvider)),
);
