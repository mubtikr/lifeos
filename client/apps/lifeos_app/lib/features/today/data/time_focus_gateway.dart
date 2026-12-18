/// The single authenticated Time & Focus gateway (TASK-103B, plan D13).
///
/// The generated OpenAPI `ApiClient` carries no session header, so — exactly
/// like `PairingGateway`/`AccountGateway` — every call rides the JWT-bearing
/// `Dio` (`core/api/lifeos_api.dart`) and parses the generated DTO models.
/// Mutating capture writes always send an `Idempotency-Key`; the
/// `X-Device-Id` header is attached by `JwtRefreshInterceptor` for every
/// request.
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/dio_client.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';

/// A typed gateway failure: controllers map these to calm states and never
/// throw into the widget tree (Doc 06 §3.2).
sealed class GatewayFailure implements Exception {
  const GatewayFailure();
}

/// The device is offline or the transport timed out.
final class GatewayNetwork extends GatewayFailure {
  /// Creates the failure.
  const GatewayNetwork();
}

/// Optimistic-version conflict (409); [latest] is the server's newest row,
/// embedded by the backend as the RFC 7807 `latest` extension member.
final class GatewayVersionConflict extends GatewayFailure {
  /// Creates the failure.
  const GatewayVersionConflict(this.latest);

  /// The latest server payload, when it could be parsed.
  final HighlightDto? latest;
}

/// The server answered with an error envelope or an unusable body.
final class GatewayServer extends GatewayFailure {
  /// Creates the failure.
  const GatewayServer([this.statusCode]);

  /// The HTTP status code, when one was returned.
  final int? statusCode;
}

/// Anything else (parsing, cancellation, unexpected transport shape).
final class GatewayUnknown extends GatewayFailure {
  /// Creates the failure.
  const GatewayUnknown();
}

/// A fresh client-generated deduplication key (RFC 4122 v4 shape).
String newIdempotencyKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int value) => value.toRadixString(16).padLeft(2, '0');
  final chars = bytes.map(hex).join();
  return '${chars.substring(0, 8)}-${chars.substring(8, 12)}-'
      '${chars.substring(12, 16)}-${chars.substring(16, 20)}-'
      '${chars.substring(20)}';
}

/// Normalizes a civil day to UTC midnight so the generated `YYYY-MM-DD`
/// serializer cannot shift it across the timezone boundary.
DateTime utcDay(DateTime day) => DateTime.utc(day.year, day.month, day.day);

/// Time & Focus HTTP calls (TASK-103A contract).
class TimeFocusGateway {
  /// Creates the gateway over the authenticated [Dio].
  const TimeFocusGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';

  /// `POST /api/v1/highlights/today` — locks (or re-locks) today's single
  /// Highlight; replays with the same key return the stored row.
  Future<HighlightResponse> lockHighlight(
    LockHighlightRequest request, {
    required String idempotencyKey,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Object>(
        '$_base/highlights/today',
        data: request.toJson(),
        options: _captureOptions(idempotencyKey),
      );
      return HighlightResponse.fromJson(response.data) ??
          (throw const GatewayUnknown());
    });
  }

  /// `PATCH /api/v1/highlights/today` — optimistic-version edit; completing
  /// the Highlight emits `highlight.completed` server-side.
  Future<HighlightDto> updateHighlight(
    UpdateHighlightRequest request, {
    required String idempotencyKey,
  }) async {
    return _guard(() async {
      final response = await _dio.patch<Object>(
        '$_base/highlights/today',
        data: request.toJson(),
        options: _captureOptions(idempotencyKey),
      );
      final responseBody = HighlightResponse.fromJson(response.data);
      if (responseBody != null) return responseBody.highlight;
      final direct = HighlightDto.fromJson(response.data);
      if (direct != null) return direct;
      throw const GatewayUnknown();
    });
  }

  /// `POST /api/v1/laser/sessions/toggle` — starts a Laser session for
  /// today's Highlight, or pauses the active one (TASK-104, Doc 07 §3.2-7).
  Future<LaserToggleResponse> toggleLaser({
    required String idempotencyKey,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Object>(
        '$_base/laser/sessions/toggle',
        options: _captureOptions(idempotencyKey),
      );
      return LaserToggleResponse.fromJson(response.data) ??
          (throw const GatewayUnknown());
    });
  }

  /// `POST /api/v1/memory-anchors` — upserts the day's single anchor.
  Future<AnchorResponse> upsertAnchor(
    UpsertAnchorRequest request, {
    required String idempotencyKey,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Object>(
        '$_base/memory-anchors',
        data: request.toJson(),
        options: _captureOptions(idempotencyKey),
      );
      return AnchorResponse.fromJson(response.data) ??
          (throw const GatewayUnknown());
    });
  }

  /// `GET /api/v1/memory-anchors?range=week` — seven ordered day slots.
  Future<FilmstripResponse> weeklyFilmstrip() async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/memory-anchors',
        queryParameters: const {'range': 'week'},
      );
      return FilmstripResponse.fromJson(response.data) ??
          (throw const GatewayUnknown());
    });
  }

  /// `GET /api/v1/memory-anchors?range=month[&date=YYYY-MM-DD]` — month
  /// slots for the Memory Filmstrip range toggle (T-W5-02).
  Future<FilmstripResponse> monthlyFilmstrip({DateTime? date}) async {
    return _guard(() async {
      final response = await _dio.get<Object>(
        '$_base/memory-anchors',
        queryParameters: {
          'range': 'month',
          if (date != null) 'date': dayString(date),
        },
      );
      return FilmstripResponse.fromJson(response.data) ??
          (throw const GatewayUnknown());
    });
  }

  /// `POST /api/v1/memory-anchors/photo-upload` — presigned object-storage
  /// upload URL for the optional memory photo.
  Future<PhotoUploadResponse> presignPhoto({
    required int byteLength,
    required String contentType,
    DateTime? date,
  }) async {
    return _guard(() async {
      final response = await _dio.post<Object>(
        '$_base/memory-anchors/photo-upload',
        data: PhotoUploadRequest(
          byteLength: byteLength,
          contentType: contentType,
          date: date == null ? null : utcDay(date),
        ).toJson(),
        options: _captureOptions(newIdempotencyKey()),
      );
      return PhotoUploadResponse.fromJson(response.data) ??
          (throw const GatewayUnknown());
    });
  }

  /// Uploads the picked photo bytes to the presigned [uploadUrl].
  ///
  /// A bare transport with no interceptors: the presigned URL carries its own
  /// signature, and the LifeOS JWT must never travel to the storage host
  /// (Doc 07 §5.4 — least-privilege secrets).
  Future<void> putPhotoBytes(
    String uploadUrl,
    Uint8List bytes,
    String contentType,
  ) async {
    return _guard(() async {
      await Dio(lifeosRequestOptions(baseUrl: uploadUrl)).put<void>(
        uploadUrl,
        data: Stream<Uint8List>.value(bytes),
        options: Options(
          contentType: contentType,
          headers: {'Content-Length': bytes.length},
        ),
      );
    });
  }

  Options _captureOptions(String idempotencyKey) => Options(
    headers: {'Idempotency-Key': idempotencyKey},
  );

  /// Runs [call], mapping every failure to a typed [GatewayFailure].
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      final response = error.response;
      if (response?.statusCode == 409) {
        final body = response?.data;
        final latest = body is Map<String, dynamic>
            ? HighlightDto.fromJson(body['latest'])
            : null;
        throw GatewayVersionConflict(latest);
      }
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
