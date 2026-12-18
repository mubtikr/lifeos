/// Regimen & Labs API gateway over the authenticated Dio transport
/// (TASK-304B plan D2, D4, D5; Doc 03 §3.4; Doc 07 §2 Module 3 tables).
///
/// Mirrors the established `DioHealthHabitsGateway` pattern: the JWT-bearing
/// Dio carries the session and rotates on 401, while the generated
/// `api_client` models own wire deserialization (`DayStackResponse`,
/// `LogDoseResponse`, `LabResultDto`, `RegimenMutationResponse` — never
/// hand-edited, Doc 07 §1.10). Every path already carries `/api/v1`.
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'regimen_gateway.g.dart';

/// The regimen + lab endpoints the feature consumes (TASK-304B plan §3).
abstract interface class RegimenGateway {
  /// `GET /api/v1/health/regimens/stack?date=` — deterministic daily stack.
  Future<DayStackView> dayStack({String? date});

  /// `GET /api/v1/health/regimens/logs?date=` — today's dose logs.
  Future<List<RegimenLogView>> logs({String? date});

  /// `GET /api/v1/health/regimens` — this user's regimens (stock metadata).
  Future<List<RegimenView>> listRegimens({bool? active});

  /// `POST /api/v1/health/regimens/{id}/logs` — log one dose.
  Future<RegimenLogOutcome> logDose({
    required String regimenId,
    required String clientEventId,
    required String action,
    required String scheduledFor,
    String? takenAt,
    String? notes,
  });

  /// `POST /api/v1/health/regimens` — create a regimen.
  Future<RegimenView> createRegimen({
    required String name,
    required String regimenType,
    List<String>? activeIngredients,
    String? dosageAmount,
    String? dosageUnit,
    String? timingAnchor,
    String? foodRule,
    int? fastedBufferMin,
    bool? brandConsistencyRequired,
    int? pillsRemaining,
    int? packSize,
    int? refillThresholdDays,
    String? estimatedPackCostEgp,
  });

  /// `PATCH /api/v1/health/regimens/{id}` — partial update (sends only the
  /// supplied fields; an empty `timingAnchor` clears it server-side).
  Future<RegimenView> updateRegimen(
    String regimenId, {
    String? name,
    String? regimenType,
    List<String>? activeIngredients,
    String? dosageAmount,
    String? dosageUnit,
    String? timingAnchor,
    String? foodRule,
    int? fastedBufferMin,
    int? pillsRemaining,
    int? packSize,
    int? refillThresholdDays,
    String? estimatedPackCostEgp,
    bool? active,
  });

  /// `PATCH /api/v1/health/regimens/{id}` with only `timing_anchor` — the
  /// one-tap "Auto-Space Safely" anchor rewrite (plan D5).
  Future<RegimenView> applyTimingAnchor({
    required String regimenId,
    required String proposedAnchor,
  });

  /// `POST /api/v1/health/regimens/{id}/restock`.
  Future<RegimenView> restock({
    required String regimenId,
    required int pillsAdded,
  });

  /// `DELETE /api/v1/health/regimens/{regimen_id}/logs/{log_id}` — undo one
  /// logged (or skipped) dose.
  Future<void> deleteDoseLog({
    required String regimenId,
    required String logId,
  });

  /// `DELETE /api/v1/health/regimens/{regimen_id}`.
  Future<void> deleteRegimen(String regimenId);

  /// `GET /api/v1/health/labs/results` (optional biomarker/panel filters).
  Future<List<LabResultView>> listLabs({String? biomarker, String? panel});

  /// `POST /api/v1/health/labs/results`.
  Future<LabResultView> createLabResult({
    required String biomarkerKey,
    String? panelName,
    String? value,
    String? unit,
    String? refLow,
    String? refHigh,
    String? testedAt,
    String? nextDueDate,
    String? notes,
  });

  /// `PATCH /api/v1/health/labs/results/{lab_id}` — partial update. An empty
  /// string clears an optional field server-side.
  Future<LabResultView> updateLabResult(
    String labId, {
    String? biomarkerKey,
    String? panelName,
    String? value,
    String? unit,
    String? refLow,
    String? refHigh,
    String? testedAt,
    String? nextDueDate,
    String? notes,
  });

  /// `DELETE /api/v1/health/labs/results/{lab_id}`.
  Future<void> deleteLabResult(String labId);

  /// `GET /api/v1/health/labs/summary?format=json&lang=` — structured,
  /// localized clinician summary (falls back to legacy Markdown tolerantly).
  Future<LabSummaryView> labSummary({String language = 'en'});
}

/// Dio-backed implementation of [RegimenGateway].
class DioRegimenGateway implements RegimenGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioRegimenGateway(this._dio);

  final Dio _dio;

  @override
  Future<DayStackView> dayStack({String? date}) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/health/regimens/stack',
        queryParameters: date == null ? null : {'date': date},
      ),
    );
    final parsed = DayStackResponse.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('regimen stack returned no body');
    }
    return DayStackView.fromDto(parsed);
  }

  @override
  Future<List<RegimenLogView>> logs({String? date}) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/health/regimens/logs',
        queryParameters: date == null ? null : {'date': date},
      ),
    );
    return [
      for (final dto in RegimenLogDto.listFromJson(response.data))
        RegimenLogView.fromDto(dto),
    ];
  }

  @override
  Future<List<RegimenView>> listRegimens({bool? active}) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/health/regimens',
        queryParameters: active == null ? null : {'active': active},
      ),
    );
    return [
      for (final dto in RegimenDto.listFromJson(response.data))
        RegimenView.fromDto(dto),
    ];
  }

  @override
  Future<RegimenLogOutcome> logDose({
    required String regimenId,
    required String clientEventId,
    required String action,
    required String scheduledFor,
    String? takenAt,
    String? notes,
  }) async {
    final body = LogDoseRequest(
      action: action,
      clientEventId: clientEventId,
      notes: notes,
      scheduledFor: scheduledFor,
      takenAt: takenAt,
    );
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/health/regimens/$regimenId/logs',
        data: body.toJson(),
      ),
    );
    final parsed = LogDoseResponse.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('regimen log returned no body');
    }
    return RegimenLogOutcome.fromDto(regimenId, parsed);
  }

  @override
  Future<RegimenView> createRegimen({
    required String name,
    required String regimenType,
    List<String>? activeIngredients,
    String? dosageAmount,
    String? dosageUnit,
    String? timingAnchor,
    String? foodRule,
    int? fastedBufferMin,
    bool? brandConsistencyRequired,
    int? pillsRemaining,
    int? packSize,
    int? refillThresholdDays,
    String? estimatedPackCostEgp,
  }) async {
    final body = CreateRegimenRequest(
      activeIngredients: activeIngredients,
      brandConsistencyRequired: brandConsistencyRequired,
      dosageAmount: dosageAmount,
      dosageUnit: dosageUnit,
      estimatedPackCostEgp: estimatedPackCostEgp,
      fastedBufferMin: fastedBufferMin,
      foodRule: foodRule,
      name: name,
      packSize: packSize,
      pillsRemaining: pillsRemaining,
      refillThresholdDays: refillThresholdDays,
      regimenType: regimenType,
      timingAnchor: timingAnchor,
    );
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/health/regimens',
        data: body.toJson(),
      ),
    );
    final parsed = RegimenMutationResponse.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('regimen create returned no body');
    }
    return RegimenView.fromDto(parsed.regimen);
  }

  @override
  Future<RegimenView> updateRegimen(
    String regimenId, {
    String? name,
    String? regimenType,
    List<String>? activeIngredients,
    String? dosageAmount,
    String? dosageUnit,
    String? timingAnchor,
    String? foodRule,
    int? fastedBufferMin,
    int? pillsRemaining,
    int? packSize,
    int? refillThresholdDays,
    String? estimatedPackCostEgp,
    bool? active,
  }) async {
    // Partial PATCH: send only supplied fields so toggling/activating never
    // clears stored optional fields (UpdateRegimenRequest is all-optional).
    final body = <String, Object?>{
      if (name != null) 'name': name,
      if (regimenType != null) 'regimen_type': regimenType,
      if (activeIngredients != null) 'active_ingredients': activeIngredients,
      if (dosageAmount != null) 'dosage_amount': dosageAmount,
      if (dosageUnit != null) 'dosage_unit': dosageUnit,
      if (timingAnchor != null) 'timing_anchor': timingAnchor,
      if (foodRule != null) 'food_rule': foodRule,
      if (fastedBufferMin != null) 'fasted_buffer_min': fastedBufferMin,
      if (pillsRemaining != null) 'pills_remaining': pillsRemaining,
      if (packSize != null) 'pack_size': packSize,
      if (refillThresholdDays != null)
        'refill_threshold_days': refillThresholdDays,
      if (estimatedPackCostEgp != null)
        'estimated_pack_cost_egp': estimatedPackCostEgp,
      if (active != null) 'active': active,
    };
    return _patchRegimen(regimenId, body);
  }

  @override
  Future<RegimenView> applyTimingAnchor({
    required String regimenId,
    required String proposedAnchor,
  }) => _patchRegimen(regimenId, {'timing_anchor': proposedAnchor});

  Future<RegimenView> _patchRegimen(
    String regimenId,
    Map<String, Object?> body,
  ) async {
    final response = await _guard(
      () => _dio.patch<Object>(
        '/api/v1/health/regimens/$regimenId',
        data: body,
      ),
    );
    final parsed = RegimenMutationResponse.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('regimen update returned no body');
    }
    return RegimenView.fromDto(parsed.regimen);
  }

  @override
  Future<void> deleteDoseLog({
    required String regimenId,
    required String logId,
  }) async {
    await _guard(
      () => _dio.delete<Object>(
        '/api/v1/health/regimens/$regimenId/logs/$logId',
      ),
    );
  }

  @override
  Future<void> deleteRegimen(String regimenId) async {
    await _guard(
      () => _dio.delete<Object>('/api/v1/health/regimens/$regimenId'),
    );
  }

  @override
  Future<RegimenView> restock({
    required String regimenId,
    required int pillsAdded,
  }) async {
    final body = RestockRequest(pillsAdded: pillsAdded);
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/health/regimens/$regimenId/restock',
        data: body.toJson(),
      ),
    );
    final parsed = RegimenDto.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('regimen restock returned no body');
    }
    return RegimenView.fromDto(parsed);
  }

  @override
  Future<List<LabResultView>> listLabs({
    String? biomarker,
    String? panel,
  }) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/health/labs/results',
        queryParameters: {
          if (biomarker != null) 'biomarker': biomarker,
          if (panel != null) 'panel': panel,
        },
      ),
    );
    final parsed = ListLabResultsResponse.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('lab results returned no body');
    }
    return [
      for (final dto in parsed.results) LabResultView.fromDto(dto),
    ];
  }

  @override
  Future<LabResultView> createLabResult({
    required String biomarkerKey,
    String? panelName,
    String? value,
    String? unit,
    String? refLow,
    String? refHigh,
    String? testedAt,
    String? nextDueDate,
    String? notes,
  }) async {
    final body = CreateLabResultRequest(
      biomarkerKey: biomarkerKey,
      nextDueDate: nextDueDate,
      notes: notes,
      panelName: panelName,
      refHigh: refHigh,
      refLow: refLow,
      testedAt: testedAt,
      unit: unit,
      value: value,
    );
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/health/labs/results',
        data: body.toJson(),
      ),
    );
    final parsed = LabResultDto.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('lab result create returned no body');
    }
    return LabResultView.fromDto(parsed);
  }

  @override
  Future<LabResultView> updateLabResult(
    String labId, {
    String? biomarkerKey,
    String? panelName,
    String? value,
    String? unit,
    String? refLow,
    String? refHigh,
    String? testedAt,
    String? nextDueDate,
    String? notes,
  }) async {
    // Partial PATCH (UpdateLabResultRequest is all-optional); an explicit
    // empty string clears the field server-side.
    final body = <String, Object?>{
      if (biomarkerKey != null) 'biomarker_key': biomarkerKey,
      if (panelName != null) 'panel_name': panelName,
      if (value != null) 'value': value,
      if (unit != null) 'unit': unit,
      if (refLow != null) 'ref_low': refLow,
      if (refHigh != null) 'ref_high': refHigh,
      if (testedAt != null) 'tested_at': testedAt,
      if (nextDueDate != null) 'next_due_date': nextDueDate,
      if (notes != null) 'notes': notes,
    };
    final response = await _guard(
      () => _dio.patch<Object>(
        '/api/v1/health/labs/results/$labId',
        data: body,
      ),
    );
    final data = response.data;
    if (data is Map) {
      final map = data.cast<String, Object?>();
      try {
        return LabResultView.fromJson(map);
      } on Object {
        final dto = LabResultDto.fromJson(map);
        if (dto != null) return LabResultView.fromDto(dto);
      }
    }
    throw const HealthFailure('lab result update returned no body');
  }

  @override
  Future<void> deleteLabResult(String labId) async {
    await _guard(
      () => _dio.delete<Object>('/api/v1/health/labs/results/$labId'),
    );
  }

  @override
  Future<LabSummaryView> labSummary({String language = 'en'}) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/health/labs/summary',
        queryParameters: {'format': 'json', 'lang': language},
      ),
    );
    final structured = LabSummaryView.tryParseApi(
      response.data,
      language: language,
    );
    if (structured != null) return structured;
    final parsed = LabSummaryResponse.fromJson(response.data);
    if (parsed == null) {
      throw const HealthFailure('lab summary returned no body');
    }
    return LabSummaryView.fromDto(parsed);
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
    } on HealthFailure {
      rethrow;
    } on Object catch (error) {
      throw HealthFailure(
        'unexpected: $error',
        kind: HealthFailureKind.unexpected,
      );
    }
  }
}

/// Application-wide regimen/lab gateway over the authenticated Dio.
@Riverpod(keepAlive: true)
RegimenGateway regimenGateway(Ref ref) =>
    DioRegimenGateway(ref.watch(dioProvider));
