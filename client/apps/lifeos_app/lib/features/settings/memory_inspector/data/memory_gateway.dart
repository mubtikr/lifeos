/// AI Memory Inspector API gateway over the authenticated Dio transport
/// (TASK-406, Doc 07 §6.5; T-W7-02 envelope/history/restore/bulk).
///
/// Every transport error AND every decode/mapping failure is converted to a
/// [MemoryFailure] inside `_guard`, so a contract drift can never leave a
/// controller stuck in loading or leak a raw exception (Doc 01 §8-9).
/// Parsing is tolerant: both the legacy `Vec<FactDto>` list and the T-API-02
/// envelope (`{facts, next_cursor, total, facets, core_budget}`) decode.
library;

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

  /// A 422 validation error (`validation_error`) — field-level, not budget.
  validation,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// A calm-message failure raised for every transport/contract problem.
///
/// The UI renders its own localized copy (Doc 01 §8-9.5: never raw stack
/// traces or HTTP codes); this type carries diagnostic detail plus the
/// structured RFC 7807 fields for classification.
class MemoryFailure implements Exception {
  /// Creates a memory failure.
  const MemoryFailure(
    this.detail, {
    this.kind = MemoryFailureKind.server,
    this.coreBudget = false,
    this.validation = false,
    this.code,
    this.serverDetail,
    this.usedTokens,
    this.limitTokens,
    this.statusCode,
  });

  /// Diagnostic detail (never rendered to the user raw).
  final String detail;

  /// Offline vs server vs validation vs unexpected classification.
  final MemoryFailureKind kind;

  /// True when the API refused a pin because the 800-token core block is full
  /// (HTTP 422, code `memory_core_budget`).
  final bool coreBudget;

  /// True when a 422 carried `validation_error` (or another non-budget code).
  final bool validation;

  /// RFC 7807 `code` when present.
  final String? code;

  /// RFC 7807 `detail` (human-written server message) when present.
  final String? serverDetail;

  /// Core budget usage at failure time, when the server sent it.
  final int? usedTokens;

  /// Core budget limit at failure time, when the server sent it.
  final int? limitTokens;

  /// HTTP status when a response arrived.
  final int? statusCode;

  /// True when the route itself is absent (404/405).
  bool get unsupported => statusCode == 404 || statusCode == 405;

  @override
  String toString() => 'MemoryFailure($detail)';
}

/// The memory endpoints the inspector consumes.
abstract interface class MemoryGateway {
  /// `GET /api/v1/memory/facts` — envelope or legacy list.
  Future<InspectorSnapshot> fetchFacts({
    required MemoryScope scope,
    String? query,
    String? pillarKey,
    String? cursor,
    int limit = 20,
    String? sort,
  });

  /// `GET /api/v1/memory/facts/{id}`.
  Future<MemoryFactView> fetchFact(String id);

  /// `GET /api/v1/memory/facts/{id}/history`.
  Future<MemoryHistory> fetchHistory(String id);

  /// `GET /api/v1/memory/stats`.
  Future<MemoryStats> fetchStats();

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

  /// `DELETE /api/v1/memory/facts/{id}` (soft delete).
  Future<void> deleteFact(String id);

  /// `POST /api/v1/memory/facts/{id}/restore`.
  Future<MemoryFactView?> restoreFact(String id);

  /// `POST /api/v1/memory/facts/bulk` `{ids, action}`.
  Future<void> bulkAction({
    required List<String> ids,
    required MemoryBulkAction action,
  });
}

/// Dio-backed implementation of [MemoryGateway].
class DioMemoryGateway implements MemoryGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioMemoryGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1/memory';

  @override
  Future<InspectorSnapshot> fetchFacts({
    required MemoryScope scope,
    String? query,
    String? pillarKey,
    String? cursor,
    int limit = 20,
    String? sort,
  }) => _guard(
    () => _dio.get<Object>(
      '$_base/facts',
      queryParameters: {
        if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
        'scope': scope.wireValue,
        if (pillarKey != null) 'pillar_key': pillarKey,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'limit': limit,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
      },
    ),
    (data) => _decodePage(
      data,
      scope: scope,
      query: query ?? '',
      pillarKey: pillarKey,
    ),
  );

  @override
  Future<MemoryFactView> fetchFact(String id) => _guard(
    () => _dio.get<Object>('$_base/facts/$id'),
    _mapFactResponse,
  );

  @override
  Future<MemoryHistory> fetchHistory(String id) async {
    try {
      return await _guard(
        () => _dio.get<Object>('$_base/facts/$id/history'),
        (data) => data is Map
            ? MemoryHistory.fromJson(Map<String, Object?>.from(data))
            : const MemoryHistory(),
      );
    } on MemoryFailure catch (failure) {
      if (failure.unsupported) return const MemoryHistory();
      rethrow;
    }
  }

  @override
  Future<MemoryStats> fetchStats() => _guard(
    () => _dio.get<Object>('$_base/stats'),
    (data) => data is Map
        ? MemoryStats.fromJson(Map<String, Object?>.from(data))
        : const MemoryStats(),
  );

  @override
  Future<MemoryFactView> pinFact(String id) => _guard(
    () => _dio.post<Object>('$_base/facts/$id/pin'),
    _mapFactResponse,
  );

  @override
  Future<MemoryFactView> unpinFact(String id) => _guard(
    () => _dio.delete<Object>('$_base/facts/$id/pin'),
    _mapFactResponse,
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
      '$_base/facts/$id',
      data: {
        if (factText != null) 'fact_text': factText,
        if (pillarKey != null) 'pillar_key': pillarKey,
        if (clearPillar) 'clear_pillar': true,
        if (importance != null) 'importance': importance,
      },
    ),
    _mapFactResponse,
  );

  @override
  Future<void> deleteFact(String id) => _guard(
    () => _dio.delete<Object>('$_base/facts/$id'),
    (_) {},
  );

  @override
  Future<MemoryFactView?> restoreFact(String id) => _guard(
    () => _dio.post<Object>('$_base/facts/$id/restore'),
    (data) {
      if (data == null) return null;
      if (data is Map && data.isEmpty) return null;
      try {
        return _mapFactResponse(data);
      } on MemoryFailure {
        return null;
      }
    },
  );

  @override
  Future<void> bulkAction({
    required List<String> ids,
    required MemoryBulkAction action,
  }) => _guard(
    () => _dio.post<Object>(
      '$_base/facts/bulk',
      data: <String, Object?>{
        'ids': ids,
        'action': action.wireValue,
      },
    ),
    (_) {},
  );

  InspectorSnapshot _decodePage(
    Object? data, {
    required MemoryScope scope,
    required String query,
    required String? pillarKey,
  }) {
    if (data is List) {
      final facts = _factsFromList(data);
      return InspectorSnapshot(
        facts: facts,
        scope: scope,
        pillarKey: pillarKey,
        query: query,
        offline: false,
        total: facts.length,
      );
    }
    if (data is Map) {
      final map = Map<String, Object?>.from(data);
      final rawFacts =
          map['facts'] ?? map['items'] ?? map['results'] ?? const <Object?>[];
      final facts = rawFacts is List
          ? _factsFromList(rawFacts)
          : const <MemoryFactView>[];
      final totalRaw = map['total'] ?? map['total_count'];
      final total = totalRaw is num ? totalRaw.toInt() : facts.length;
      final rawCursor = map['next_cursor'];
      final nextCursor = rawCursor is String && rawCursor.isNotEmpty
          ? rawCursor
          : null;
      return InspectorSnapshot(
        facts: facts,
        scope: scope,
        pillarKey: pillarKey,
        query: query,
        offline: false,
        nextCursor: nextCursor,
        total: total,
        facets: MemoryFacets.fromJson(map['facets']),
        budget: MemoryBudget.fromJson(
          map['core_budget'] ?? map['budget'],
        ),
      );
    }
    throw const MemoryFailure(
      'expected a facts list or envelope',
      kind: MemoryFailureKind.unexpected,
    );
  }

  List<MemoryFactView> _factsFromList(List<Object?> rows) => [
    for (final row in rows)
      if (row is Map) _factFromJson(Map<String, Object?>.from(row)),
  ];

  MemoryFactView _mapFactResponse(Object? data) {
    if (data is Map) {
      final map = Map<String, Object?>.from(data);
      final inner = map['fact'];
      if (inner is Map) {
        return _factFromJson(Map<String, Object?>.from(inner));
      }
      if (map.containsKey('id') || map.containsKey('fact_text')) {
        return _factFromJson(map);
      }
    }
    throw const MemoryFailure(
      'expected a fact JSON object body',
      kind: MemoryFailureKind.unexpected,
    );
  }

  MemoryFactView _factFromJson(Map<String, Object?> json) {
    final rawImportance = json['importance'];
    final importance = switch (rawImportance) {
      String s => s,
      num n => n.toString(),
      _ => '0.5',
    };
    final rawParticipants = json['participants'];
    return MemoryFactView(
      id: (json['id'] ?? '').toString(),
      pillarKey: json['pillar_key'] as String?,
      factText: (json['fact_text'] ?? json['text'] ?? '').toString(),
      importance: importance,
      validFrom: (json['valid_from'] ?? '').toString(),
      validUntil: json['valid_until'] as String?,
      supersededBy: json['superseded_by'] as String?,
      sourceModality:
          SourceModality.tryParse(
            (json['source_modality'] ?? '').toString(),
          ) ??
          SourceModality.chat,
      participants: [
        if (rawParticipants is List)
          for (final participant in rawParticipants)
            if (participant is String) participant,
      ],
      createdAt: (json['created_at'] ?? '').toString(),
      pinnedInCore: json['pinned_in_core'] == true,
      memoryRank: json['memory_rank']?.toString(),
      sourceExcerpt: json['source_excerpt'] as String?,
      sourceTitle: json['source_title'] as String?,
      sourceDeviceName: json['source_device_name'] as String?,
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
      throw _mapDio(error);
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

  static MemoryFailure _mapDio(DioException error) {
    final response = error.response;
    final diagnostic = '${error.type.name}: ${error.message ?? ''}';
    if (response == null) {
      final offline = switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.unknown => true,
        _ => false,
      };
      return MemoryFailure(
        diagnostic,
        kind: offline ? MemoryFailureKind.offline : MemoryFailureKind.server,
      );
    }
    final status = response.statusCode;
    final body = response.data;
    String? code;
    String? serverDetail;
    if (body is Map) {
      if (body['code'] is String) code = body['code'] as String;
      if (body['detail'] is String) serverDetail = body['detail'] as String;
    }
    // Classification is by structured `code` ONLY — a generic 422 is a
    // validation error, never a core-budget error.
    if (status == 422) {
      if (code == 'memory_core_budget') {
        final budget = body is Map
            ? MemoryBudget.fromJson(
                body['core_budget'] ?? body['budget'] ?? body,
              )
            : null;
        return MemoryFailure(
          diagnostic,
          kind: MemoryFailureKind.server,
          coreBudget: true,
          code: code,
          serverDetail: serverDetail,
          usedTokens: budget?.usedTokens,
          limitTokens: budget?.limitTokens,
          statusCode: status,
        );
      }
      return MemoryFailure(
        diagnostic,
        kind: MemoryFailureKind.validation,
        validation: true,
        code: code ?? 'validation_error',
        serverDetail: serverDetail,
        statusCode: status,
      );
    }
    return MemoryFailure(
      diagnostic,
      kind: MemoryFailureKind.server,
      code: code,
      serverDetail: serverDetail,
      statusCode: status,
    );
  }
}

/// Application-wide Memory Inspector gateway.
@Riverpod(keepAlive: true)
MemoryGateway memoryGateway(Ref ref) {
  ref.watch(authSessionProvider);
  return DioMemoryGateway(ref.watch(dioProvider));
}
