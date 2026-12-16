/// Health & Habits API gateway over the authenticated Dio transport.
///
/// Mirrors the app's established gateway pattern (`DioFinanceGateway`,
/// TASK-303B plan D2): the JWT-bearing Dio carries the session and rotates on
/// 401, while the generated `api_client` models own the wire deserialization
/// (`HabitDto` / `ConditionDto` / `ContraindicationDto` — never hand-edited,
/// Doc 07 §1.10). Contract paths already carry `/api/v1`.
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'health_habits_gateway.g.dart';

/// Broad failure class used to pick the calm offline vs error face.
enum HealthFailureKind {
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
class HealthFailure implements Exception {
  /// Creates a health failure.
  const HealthFailure(this.detail, {this.kind = HealthFailureKind.server});

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final HealthFailureKind kind;

  @override
  String toString() => 'HealthFailure($detail)';
}

/// A life pillar option returned by `GET /api/v1/identity/pillars`.
class PillarOption {
  /// Creates a pillar option.
  const PillarOption({required this.id, required this.pillarKey});

  /// Pillar UUID (used as `pillar_id` when creating a habit).
  final String id;

  /// Pillar key (e.g. `health`).
  final String pillarKey;
}

/// The health endpoints the feature consumes (TASK-303B plan §3).
abstract interface class HealthHabitsGateway {
  /// `GET /api/v1/habits` (optional `as_of`).
  Future<List<HabitCard>> listHabits({String? asOf});

  /// `POST /api/v1/habits` — routes to `seed` or `incubator` server-side.
  Future<HabitCard> createHabit({
    required String title,
    required String pillarId,
    required String anchorEvent,
    required String seedAction,
    required String targetAction,
    String? primaryCategoryId,
    String? asOf,
  });

  /// `POST /api/v1/habits/{habit_id}/logs`.
  Future<HabitCard> logHabit({
    required String habitId,
    required String date,
    required String status,
    required String clientEventId,
    String? asOf,
  });

  /// `POST /api/v1/habits/{habit_id}/activate` (may return the unchanged
  /// incubator snapshot when no slot is free).
  Future<HabitCard> activateHabit(String habitId, {String? asOf});

  /// `GET /api/v1/health/conditions`.
  Future<List<ConditionCard>> listConditions();

  /// `POST /api/v1/health/conditions`.
  Future<ConditionCard> createCondition({
    required String conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  });

  /// `PATCH /api/v1/health/conditions/{condition_id}`.
  Future<ConditionCard> updateCondition(
    String conditionId, {
    String? conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  });

  /// `DELETE /api/v1/health/conditions/{condition_id}`.
  Future<void> deleteCondition(String conditionId);

  /// `GET /api/v1/health/conditions/contraindications`.
  Future<List<ContraindicationCard>> contraindications();

  /// `GET /api/v1/identity/pillars`.
  Future<List<PillarOption>> listPillars();
}

/// Dio-backed implementation of [HealthHabitsGateway].
class DioHealthHabitsGateway implements HealthHabitsGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioHealthHabitsGateway(this._dio);

  final Dio _dio;

  @override
  Future<List<HabitCard>> listHabits({String? asOf}) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/habits',
        queryParameters: asOf == null ? null : {'as_of': asOf},
      ),
    );
    return [
      for (final dto in HabitDto.listFromJson(response.data))
        HabitCard.fromDto(dto),
    ];
  }

  @override
  Future<HabitCard> createHabit({
    required String title,
    required String pillarId,
    required String anchorEvent,
    required String seedAction,
    required String targetAction,
    String? primaryCategoryId,
    String? asOf,
  }) async {
    final body = CreateHabitRequest(
      anchorEvent: anchorEvent,
      pillarId: pillarId,
      primaryCategoryId: primaryCategoryId,
      seedAction: seedAction,
      targetAction: targetAction,
      title: title,
    );
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/habits',
        data: body.toJson(),
        queryParameters: asOf == null ? null : {'as_of': asOf},
      ),
    );
    final parsed = HabitDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const HealthFailure('habit create returned no body');
    }
    return HabitCard.fromDto(parsed);
  }

  @override
  Future<HabitCard> logHabit({
    required String habitId,
    required String date,
    required String status,
    required String clientEventId,
    String? asOf,
  }) async {
    final body = LogHabitRequest(
      clientEventId: clientEventId,
      date: date,
      status: status,
    );
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/habits/$habitId/logs',
        data: body.toJson(),
        queryParameters: asOf == null ? null : {'as_of': asOf},
      ),
    );
    final parsed = HabitDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const HealthFailure('habit log returned no body');
    }
    return HabitCard.fromDto(parsed);
  }

  @override
  Future<HabitCard> activateHabit(String habitId, {String? asOf}) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/habits/$habitId/activate',
        queryParameters: asOf == null ? null : {'as_of': asOf},
      ),
    );
    final parsed = HabitDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const HealthFailure('habit activate returned no body');
    }
    return HabitCard.fromDto(parsed);
  }

  @override
  Future<List<ConditionCard>> listConditions() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/health/conditions'),
    );
    return [
      for (final dto in ConditionDto.listFromJson(response.data))
        ConditionCard.fromDto(dto),
    ];
  }

  @override
  Future<ConditionCard> createCondition({
    required String conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  }) async {
    final body = CreateConditionRequest(
      active: active,
      category: category,
      conditionName: conditionName,
      safetyConstraints: safetyConstraints ?? const [],
      severity: severity,
    );
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/health/conditions',
        data: body.toJson(),
      ),
    );
    final parsed = ConditionDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const HealthFailure('condition create returned no body');
    }
    return ConditionCard.fromDto(parsed);
  }

  @override
  Future<ConditionCard> updateCondition(
    String conditionId, {
    String? conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  }) async {
    // Partial PATCH: send only the fields the caller actually supplied so a
    // toggle (active only) never clears stored safety constraints server-side
    // (UpdateConditionRequest is all-optional; Doc 03 §3.2-5).
    final body = <String, Object?>{
      if (conditionName != null) 'condition_name': conditionName,
      if (category != null) 'category': category,
      if (severity != null) 'severity': severity,
      if (active != null) 'active': active,
      // An explicit list (even empty, which clears) is sent; null omits
      // the key.
      if (safetyConstraints != null) 'safety_constraints': safetyConstraints,
    };
    final response = await _guard(
      () => _dio.patch<Object>(
        '/api/v1/health/conditions/$conditionId',
        data: body,
      ),
    );
    final parsed = ConditionDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const HealthFailure('condition update returned no body');
    }
    return ConditionCard.fromDto(parsed);
  }

  @override
  Future<void> deleteCondition(String conditionId) async {
    await _guard(
      () => _dio.delete<Object>('/api/v1/health/conditions/$conditionId'),
    );
  }

  @override
  Future<List<ContraindicationCard>> contraindications() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/health/conditions/contraindications'),
    );
    return [
      for (final dto in ContraindicationDto.listFromJson(response.data))
        ContraindicationCard.fromDto(dto),
    ];
  }

  @override
  Future<List<PillarOption>> listPillars() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/identity/pillars'),
    );
    return [
      for (final dto in PillarDto.listFromJson(response.data))
        PillarOption(id: dto.id, pillarKey: dto.pillarKey),
    ];
  }

  Future<Response<Object>> _guard(
    Future<Response<Object>> Function() call,
  ) async {
    try {
      return await call();
    } on DioException catch (error) {
      final kind = switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => HealthFailureKind.offline,
        DioExceptionType.badResponse ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => HealthFailureKind.server,
        DioExceptionType.unknown => HealthFailureKind.offline,
      };
      throw HealthFailure(
        '${error.type.name}: ${error.message ?? ''}',
        kind: kind,
      );
    } on Object catch (error) {
      throw HealthFailure(
        'unexpected: $error',
        kind: HealthFailureKind.unexpected,
      );
    }
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const HealthFailure('expected a JSON object body');
  }
}

/// Application-wide health gateway over the authenticated Dio.
@Riverpod(keepAlive: true)
HealthHabitsGateway healthHabitsGateway(Ref ref) =>
    DioHealthHabitsGateway(ref.watch(dioProvider));
