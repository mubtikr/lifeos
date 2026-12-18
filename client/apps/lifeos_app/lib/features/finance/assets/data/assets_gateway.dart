/// Assets API gateway over the authenticated Dio transport (TASK-503B).
///
/// Mirrors the established gateway pattern: the JWT-bearing Dio carries the
/// session and rotates on 401, while generated `api_client` models own wire
/// deserialization (`AssetOverviewDto`, `RevalueResponseDto`, `AssetDto`,
/// `AssetGoalDto`, `GuardrailEvaluateResponseDto`). Every path carries
/// `/api/v1`.
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';

/// Broad failure class used to pick calm offline, cooldown or error copy.
enum AssetsFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// Manual valuation cooldown (`429 valuation_cooldown`).
  cooldown,

  /// Market valuation provider is not configured (`502 valuation_unavailable`).
  valuationUnavailable,

  /// The API rejected the call or returned an unusable body.
  server,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// A calm-message failure raised for every assets transport/contract problem.
class AssetsFailure implements Exception {
  /// Creates an assets failure.
  const AssetsFailure(
    this.detail, {
    this.kind = AssetsFailureKind.server,
    this.statusCode,
    this.code,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline, cooldown, valuation provider or server classification.
  final AssetsFailureKind kind;

  /// HTTP status code from a rejected response, when available.
  final int? statusCode;

  /// Machine-readable RFC 7807 problem `code`, when available.
  final String? code;

  @override
  String toString() => 'AssetsFailure($detail, code: $code)';
}

/// The assets endpoints the feature consumes.
abstract interface class AssetsGateway {
  /// `GET /api/v1/assets/overview`.
  Future<AssetOverviewDto> fetchOverview();

  /// `POST /api/v1/assets/{id}/revalue` (manual, 7-day per-asset cooldown).
  Future<AssetDto> refreshValuation(String assetId);

  /// `POST /api/v1/assets/{id}/auto-link` (classify recent debits into TCO).
  Future<AutoLinkResponseDto> autoLink(String assetId);

  /// `POST /api/v1/assets`.
  Future<AssetDto> createAsset(CreateAssetRequest request);

  /// `POST /api/v1/assets/goals`.
  Future<AssetGoalDto> createGoal(CreateAssetGoalRequest request);

  /// `POST /api/v1/assets/guardrails/evaluate`.
  Future<GuardrailReportDto> evaluateGuardrails(
    GuardrailEvaluateRequest request,
  );
}

/// Real gateway over the JWT-bearing Dio transport.
class DioAssetsGateway implements AssetsGateway {
  /// Creates the gateway.
  const DioAssetsGateway(this._dio);

  final Dio _dio;

  @override
  Future<AssetOverviewDto> fetchOverview() => _run(
    () => _dio.get<Object>('/api/v1/assets/overview'),
    AssetOverviewDto.fromJson,
  );

  @override
  Future<AssetDto> refreshValuation(String assetId) => _run(
    () => _dio.post<Object>('/api/v1/assets/$assetId/revalue'),
    (data) => RevalueResponseDto.fromJson(data)?.asset,
  );

  @override
  Future<AutoLinkResponseDto> autoLink(String assetId) => _run(
    () => _dio.post<Object>('/api/v1/assets/$assetId/auto-link'),
    AutoLinkResponseDto.fromJson,
  );

  @override
  Future<AssetDto> createAsset(CreateAssetRequest request) => _run(
    () => _dio.post<Object>(
      '/api/v1/assets',
      data: request.toJson(),
    ),
    AssetDto.fromJson,
  );

  @override
  Future<AssetGoalDto> createGoal(CreateAssetGoalRequest request) => _run(
    () => _dio.post<Object>(
      '/api/v1/assets/goals',
      data: request.toJson(),
    ),
    AssetGoalDto.fromJson,
  );

  @override
  Future<GuardrailReportDto> evaluateGuardrails(
    GuardrailEvaluateRequest request,
  ) => _run(
    () => _dio.post<Object>(
      '/api/v1/assets/guardrails/evaluate',
      data: request.toJson(),
    ),
    (data) => GuardrailEvaluateResponseDto.fromJson(data)?.report,
  );

  Future<T> _run<T>(
    Future<Response<Object>> Function() call,
    T? Function(Object? data) parse,
  ) async {
    try {
      final response = await call();
      final parsed = parse(response.data);
      if (parsed == null) {
        throw const AssetsFailure(
          'assets endpoint returned an unusable body',
          kind: AssetsFailureKind.unexpected,
        );
      }
      return parsed;
    } on AssetsFailure {
      rethrow;
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw AssetsFailure('$error', kind: AssetsFailureKind.unexpected);
    }
  }

  AssetsFailure _failureFromDio(DioException error) {
    final response = error.response;
    final status = response?.statusCode;
    final data = response?.data;
    String? code;
    String? detail;
    if (data is Map) {
      final map = data.cast<Object?, Object?>();
      final rawCode = map['code'];
      final rawDetail = map['detail'];
      code = rawCode is String ? rawCode : null;
      detail = rawDetail is String ? rawDetail : null;
    }
    final kind = switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout => AssetsFailureKind.offline,
      _ when status == 429 || code == 'valuation_cooldown' =>
        AssetsFailureKind.cooldown,
      _ when code == 'valuation_unavailable' || status == 502 =>
        AssetsFailureKind.valuationUnavailable,
      _ => AssetsFailureKind.server,
    };
    return AssetsFailure(
      detail ?? error.message ?? error.toString(),
      kind: kind,
      statusCode: status,
      code: code,
    );
  }
}

/// The assets gateway bound to the authenticated Dio transport.
final assetsGatewayProvider = Provider<AssetsGateway>(
  (ref) => DioAssetsGateway(ref.watch(dioProvider)),
);
