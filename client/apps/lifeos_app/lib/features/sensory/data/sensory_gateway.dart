/// Sensory nodes, privacy kill-switch, promise triage and pre-meeting brief
/// gateway over the authenticated Dio transport (TASK-505B).
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';

/// Broad failure class used to pick calm localized copy.
enum SensoryFailureKind {
  /// Device could not reach the API.
  offline,

  /// The sensory service itself was unreachable or errored.
  server,

  /// Sensory feature unavailable on the server.
  unavailable,

  /// The request was rejected as invalid.
  validation,

  /// The node, proposal or person does not exist.
  notFound,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// Calm-message failure raised for every sensory transport/contract problem.
class SensoryFailure implements Exception {
  /// Creates a sensory failure.
  const SensoryFailure(
    this.detail, {
    this.kind = SensoryFailureKind.server,
    this.statusCode,
    this.code,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline, server, unavailable, validation or unexpected classification.
  final SensoryFailureKind kind;

  /// HTTP status code from a rejected response, when available.
  final int? statusCode;

  /// Machine-readable problem `code`, when available.
  final String? code;

  @override
  String toString() => 'SensoryFailure($detail, code: $code)';
}

/// The sensory and promise-ledger endpoints the feature consumes.
abstract interface class SensoryGateway {
  /// `GET /api/v1/sensory/dashboard`.
  Future<SensoryDashboardDto> fetchDashboard();

  /// `GET /api/v1/sensory/proposals` with optional status filter.
  Future<List<SensoryProposalDto>> fetchProposals({String? status});

  /// `POST /api/v1/sensory/devices`.
  Future<SensoryDeviceDto> registerDevice(RegisterDeviceRequest request);

  /// `PATCH /api/v1/sensory/devices/{id}`.
  Future<SensoryDeviceDto> updateDevice(
    String deviceId,
    UpdateDeviceRequest request,
  );

  /// `POST /api/v1/sensory/pause`.
  Future<PrivacyActionDto> pauseListening();

  /// `POST /api/v1/sensory/resume`.
  Future<PrivacyActionDto> resumeListening();

  /// `POST /api/v1/sensory/forget-last-5-minutes`.
  Future<PrivacyActionDto> forgetLastFiveMinutes();

  /// `POST /api/v1/sensory/proposals/{id}/approve`.
  Future<SensoryProposalDto> approveProposal(String proposalId);

  /// `GET /api/v1/people/{id}/brief`.
  Future<BriefDto> fetchPersonBrief(String personId);
}

/// Real gateway over the JWT-bearing Dio transport.
class DioSensoryGateway implements SensoryGateway {
  /// Creates the gateway.
  const DioSensoryGateway(this._dio);

  final Dio _dio;

  @override
  Future<SensoryDashboardDto> fetchDashboard() => _run(
    () => _dio.get<Object>('/api/v1/sensory/dashboard'),
    SensoryDashboardDto.fromJson,
  );

  @override
  Future<List<SensoryProposalDto>> fetchProposals({String? status}) => _runList(
    () => _dio.get<Object>(
      '/api/v1/sensory/proposals',
      queryParameters: status == null
          ? null
          : <String, Object?>{
              'status': status,
            },
    ),
    SensoryProposalDto.fromJson,
    wrappedKeys: const ['proposals', 'data', 'items'],
  );

  @override
  Future<SensoryDeviceDto> registerDevice(RegisterDeviceRequest request) =>
      _run(
        () => _dio.post<Object>(
          '/api/v1/sensory/devices',
          data: request.toJson(),
        ),
        SensoryDeviceDto.fromJson,
      );

  @override
  Future<SensoryDeviceDto> updateDevice(
    String deviceId,
    UpdateDeviceRequest request,
  ) {
    final body = <String, Object?>{};
    if (request.deviceName != null) body['device_name'] = request.deviceName;
    if (request.muteSchedules != null) {
      body['mute_schedules'] = [
        for (final schedule in request.muteSchedules!) schedule.toJson(),
      ];
    }
    if (request.status != null) body['status'] = request.status;
    return _run(
      () => _dio.patch<Object>(
        '/api/v1/sensory/devices/$deviceId',
        data: body,
      ),
      SensoryDeviceDto.fromJson,
    );
  }

  @override
  Future<PrivacyActionDto> pauseListening() => _run(
    () => _dio.post<Object>('/api/v1/sensory/pause'),
    PrivacyActionDto.fromJson,
  );

  @override
  Future<PrivacyActionDto> resumeListening() => _run(
    () => _dio.post<Object>('/api/v1/sensory/resume'),
    PrivacyActionDto.fromJson,
  );

  @override
  Future<PrivacyActionDto> forgetLastFiveMinutes() => _run(
    () => _dio.post<Object>('/api/v1/sensory/forget-last-5-minutes'),
    PrivacyActionDto.fromJson,
  );

  @override
  Future<SensoryProposalDto> approveProposal(String proposalId) => _run(
    () => _dio.post<Object>('/api/v1/sensory/proposals/$proposalId/approve'),
    SensoryProposalDto.fromJson,
  );

  @override
  Future<BriefDto> fetchPersonBrief(String personId) => _run(
    () => _dio.get<Object>('/api/v1/people/$personId/brief'),
    BriefDto.fromJson,
  );

  Future<T> _run<T>(
    Future<Response<Object>> Function() call,
    T? Function(Object? data) parse,
  ) async {
    try {
      final response = await call();
      final parsed = parse(response.data);
      if (parsed == null) {
        throw const SensoryFailure(
          'sensory endpoint returned an unusable body',
          kind: SensoryFailureKind.unexpected,
        );
      }
      return parsed;
    } on SensoryFailure {
      rethrow;
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw SensoryFailure('$error', kind: SensoryFailureKind.unexpected);
    }
  }

  Future<List<T>> _runList<T>(
    Future<Response<Object>> Function() call,
    T? Function(Object? data) parse, {
    List<String> wrappedKeys = const ['data', 'items'],
  }) async {
    try {
      final response = await call();
      final data = response.data;
      final rawItems = switch (data) {
        List() => data,
        Map() => _wrappedList(
          data.cast<Object?, Object?>(),
          wrappedKeys,
        ),
        _ => const <Object?>[],
      };
      return [
        for (final item in rawItems)
          if (parse(item) case final parsed?) parsed,
      ];
    } on SensoryFailure {
      rethrow;
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw SensoryFailure('$error', kind: SensoryFailureKind.unexpected);
    }
  }

  List<Object?> _wrappedList(Map<Object?, Object?> map, List<String> keys) {
    for (final key in keys) {
      final candidate = map[key];
      if (candidate is List) return candidate;
    }
    return const [];
  }

  SensoryFailure _failureFromDio(DioException error) {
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
      DioExceptionType.sendTimeout => SensoryFailureKind.offline,
      _ when status == 404 => SensoryFailureKind.notFound,
      _ when status == 400 || status == 409 || status == 422 =>
        SensoryFailureKind.validation,
      _ when status == 503 || (code != null && code.contains('unavailable')) =>
        SensoryFailureKind.unavailable,
      _ when status == 502 => SensoryFailureKind.server,
      _ => SensoryFailureKind.server,
    };
    return SensoryFailure(
      detail ?? error.message ?? error.toString(),
      kind: kind,
      statusCode: status,
      code: code,
    );
  }
}

/// The sensory gateway bound to the authenticated Dio transport.
final sensoryGatewayProvider = Provider<SensoryGateway>(
  (ref) => DioSensoryGateway(ref.watch(dioProvider)),
);
