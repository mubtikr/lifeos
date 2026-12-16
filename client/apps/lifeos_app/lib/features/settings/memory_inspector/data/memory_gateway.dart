/// AI Memory Inspector API gateway over the authenticated Dio transport
/// (TASK-406, Doc 07 §6.5).
///
/// Mirrors the app's established gateway pattern (`DioKnowledgeGateway`): the
/// JWT-bearing Dio carries the session and rotates on 401 while generated
/// `api_client` DTOs own the wire deserialization (never hand-edited — Doc 07
/// §1.10). Every transport error AND every decode/mapping failure is converted
/// to a [MemoryFailure] inside `_guard`, so a contract drift can never leave a
/// controller stuck in loading or leak a raw exception (Doc 01 §8-9).
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'memory_gateway.g.dart';

/// Broad failure class used to pick the calm offline vs error face.
enum MemoryFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// The API rejected the call or returned an unusable body.
  server,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// A calm-message failure raised for every transport/contract problem.
///
/// The UI renders its own localized error copy (Doc 01 §8-9.5: never raw
/// stack traces or HTTP codes); this type carries diagnostic detail only.
class MemoryFailure implements Exception {
  /// Creates a memory failure.
  const MemoryFailure(
    this.detail, {
    this.kind = MemoryFailureKind.server,
    this.coreBudget = false,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final MemoryFailureKind kind;

  /// True when the API refused a pin because the 800-token core block is full
  /// (HTTP 422, code `memory_core_budget`).
  final bool coreBudget;

  @override
  String toString() => 'MemoryFailure($detail)';
}

/// The memory endpoints the inspector consumes.
abstract interface class MemoryGateway {
  /// `GET /api/v1/memory/facts` (query, scope, pillar filters).
  Future<List<MemoryFactView>> fetchFacts({
    required MemoryScope scope,
    String? query,
    String? pillarKey,
  });

  /// `POST /api/v1/memory/facts/{id}/pin`.
  Future<MemoryFactView> pinFact(String id);

  /// `DELETE /api/v1/memory/facts/{id}/pin`.
  Future<MemoryFactView> unpinFact(String id);

  /// `PATCH /api/v1/memory/facts/{id}`.
  Future<MemoryFactView> editFact({
    required String id,
    String? factText,
    String? pillarKey,
    bool clearPillar = false,
    String? importance,
  });

  /// `DELETE /api/v1/memory/facts/{id}`.
  Future<void> deleteFact(String id);
}

/// Dio-backed implementation of [MemoryGateway].
class DioMemoryGateway implements MemoryGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioMemoryGateway(this._dio);

  final Dio _dio;

  @override
  Future<List<MemoryFactView>> fetchFacts({
    required MemoryScope scope,
    String? query,
    String? pillarKey,
  }) => _guard(
    () => _dio.get<Object>(
      '/api/v1/memory/facts',
      queryParameters: {
        if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
        'scope': scope.wireValue,
        if (pillarKey != null) 'pillar_key': pillarKey,
      },
    ),
    (data) => [
      for (final dto in FactDto.listFromJson(data)) _mapFact(dto),
    ],
  );

  @override
  Future<MemoryFactView> pinFact(String id) => _guard(
    () => _dio.post<Object>('/api/v1/memory/facts/$id/pin'),
    _mapFactDto,
  );

  @override
  Future<MemoryFactView> unpinFact(String id) => _guard(
    () => _dio.delete<Object>('/api/v1/memory/facts/$id/pin'),
    _mapFactDto,
  );

  @override
  Future<MemoryFactView> editFact({
    required String id,
    String? factText,
    String? pillarKey,
    bool clearPillar = false,
    String? importance,
  }) => _guard(
    () => _dio.patch<Object>(
      '/api/v1/memory/facts/$id',
      data: {
        if (factText != null) 'fact_text': factText,
        if (pillarKey != null) 'pillar_key': pillarKey,
        if (clearPillar) 'clear_pillar': true,
        if (importance != null) 'importance': importance,
      },
    ),
    _mapFactDto,
  );

  @override
  Future<void> deleteFact(String id) => _guard(
    () => _dio.delete<Object>('/api/v1/memory/facts/$id'),
    (_) {},
  );

  MemoryFactView _mapFactDto(Object? data) {
    final dto = FactDto.fromJson(_asMap(data));
    if (dto == null) {
      throw const MemoryFailure('expected a fact JSON object body');
    }
    return _mapFact(dto);
  }

  MemoryFactView _mapFact(FactDto dto) {
    final modality =
        SourceModality.tryParse(dto.sourceModality) ?? SourceModality.chat;
    return MemoryFactView(
      id: dto.id,
      pillarKey: dto.pillarKey,
      factText: dto.factText,
      importance: dto.importance,
      validFrom: dto.validFrom,
      validUntil: dto.validUntil,
      supersededBy: dto.supersededBy,
      sourceModality: modality,
      participants: List.unmodifiable(dto.participants),
      createdAt: dto.createdAt,
      pinnedInCore: dto.pinnedInCore,
      memoryRank: dto.memoryRank,
    );
  }

  Future<T> _guard<T>(
    Future<Response<Object>> Function() call,
    T Function(Object? data) decode,
  ) async {
    final Response<Object> response;
    try {
      response = await call();
    } on DioException catch (error) {
      final kind = switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => MemoryFailureKind.offline,
        DioExceptionType.badResponse ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => MemoryFailureKind.server,
        DioExceptionType.unknown => MemoryFailureKind.offline,
      };
      final status = error.response?.statusCode;
      final body = error.response?.data;
      var coreBudget = status == 422;
      if (body is Map && body['code'] is String) {
        coreBudget = body['code'] == 'memory_core_budget';
      }
      throw MemoryFailure(
        '${error.type.name}: ${error.message ?? ''}',
        kind: kind,
        coreBudget: coreBudget,
      );
    } on MemoryFailure {
      rethrow;
    } on Object catch (error) {
      throw MemoryFailure(
        'unexpected: $error',
        kind: MemoryFailureKind.unexpected,
      );
    }
    try {
      return decode(response.data);
    } on MemoryFailure {
      rethrow;
    } on Object catch (error) {
      throw MemoryFailure(
        'unexpected decode: $error',
        kind: MemoryFailureKind.unexpected,
      );
    }
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const MemoryFailure('expected a JSON object body');
  }
}

/// Application-wide Memory Inspector gateway.
@Riverpod(keepAlive: true)
MemoryGateway memoryGateway(Ref ref) {
  ref.watch(authSessionProvider);
  return DioMemoryGateway(ref.watch(dioProvider));
}
