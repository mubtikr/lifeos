/// Deen & Relations API gateway over the authenticated Dio transport
/// (TASK-401).
///
/// Mirrors the app's established gateway pattern (`DioFinanceGateway`): the
/// JWT-bearing Dio carries the session and rotates on 401, while the
/// generated `api_client` DTOs own the wire deserialization (`*Dto.fromJson`
/// / `*Dto.listFromJson`, never hand-edited — Doc 07 §1.10). Contract paths
/// already carry `/api/v1`.
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'spiritual_relations_gateway.g.dart';

/// Broad failure class used to pick the calm offline vs error face.
enum SpiritualFailureKind {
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
class SpiritualFailure implements Exception {
  /// Creates a spiritual-relations failure.
  const SpiritualFailure(
    this.detail, {
    this.kind = SpiritualFailureKind.server,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final SpiritualFailureKind kind;

  @override
  String toString() => 'SpiritualFailure($detail)';
}

String _dateOnly(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// The Deen & Relations endpoints the feature consumes.
abstract interface class SpiritualRelationsGateway {
  /// `GET /api/v1/spiritual/prayer-logs` over `[from, to]`.
  Future<List<PrayerLogEntry>> listPrayerLogs({String? from, String? to});

  /// `POST /api/v1/spiritual/prayer-logs` (idempotent on `clientEventId`).
  Future<bool> logPrayer({
    required String date,
    required PrayerName prayer,
    required PrayerLogStatus status,
    required String clientEventId,
  });

  /// `GET /api/v1/spiritual/prayer-analytics`.
  Future<PrayerAnalyticsView> prayerAnalytics({int days = 7});

  /// `GET /api/v1/spiritual/deen/tiny-habits`.
  Future<List<TinyHabitPreset>> listTinyHabits();

  /// `GET /api/v1/spiritual/relationships`.
  Future<List<RelativeContact>> listRelationships();

  /// `POST /api/v1/spiritual/relationships`.
  Future<RelativeContact> createRelationship({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  });

  /// `PATCH /api/v1/spiritual/relationships/{id}` — only non-null fields are
  /// sent; `clearCadence` sends `cadence_days: null`.
  Future<RelativeContact> updateRelationship(
    String id, {
    String? name,
    Ring? ring,
    int? cadenceDays,
    bool clearCadence = false,
    String? notes,
    String? communicationStyle,
  });

  /// `DELETE /api/v1/spiritual/relationships/{id}`.
  Future<void> deleteRelationship(String id);

  /// `GET /api/v1/spiritual/relationships/cadence`.
  Future<List<CadenceEntry>> cadenceBoard();

  /// `POST /api/v1/spiritual/relationships/{id}/interactions`.
  Future<RelativeInteraction> logInteraction({
    required String relationshipId,
    required InteractionType type,
    required DateTime occurredAt,
    String? summary,
  });

  /// `GET /api/v1/spiritual/zakat/hawl`.
  Future<ZakatHawlReport> zakatHawl({
    required String anchorDate,
    required String nisabEgp,
  });
}

/// Dio-backed implementation of [SpiritualRelationsGateway].
class DioSpiritualRelationsGateway implements SpiritualRelationsGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioSpiritualRelationsGateway(this._dio);

  final Dio _dio;

  @override
  Future<List<PrayerLogEntry>> listPrayerLogs({
    String? from,
    String? to,
  }) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/spiritual/prayer-logs',
        queryParameters: {
          if (from != null) 'from': from,
          if (to != null) 'to': to,
        },
      ),
    );
    return [
      for (final dto in PrayerLogDto.listFromJson(response.data))
        PrayerLogEntry(
          id: dto.id,
          date: _dateOnly(dto.date),
          prayer: PrayerName.tryParse(dto.prayerName) ?? PrayerName.fajr,
          status:
              PrayerLogStatus.tryParse(dto.status) ?? PrayerLogStatus.ontime,
        ),
    ];
  }

  @override
  Future<bool> logPrayer({
    required String date,
    required PrayerName prayer,
    required PrayerLogStatus status,
    required String clientEventId,
  }) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/spiritual/prayer-logs',
        data: LogPrayerRequest(
          date: date,
          prayerName: prayer.wireValue,
          status: status.wireValue,
          clientEventId: clientEventId,
        ).toJson(),
      ),
    );
    final parsed = LogPrayerResponse.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const SpiritualFailure('log prayer returned no body');
    }
    return parsed.persisted;
  }

  @override
  Future<PrayerAnalyticsView> prayerAnalytics({int days = 7}) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/spiritual/prayer-analytics',
        queryParameters: {'days': days},
      ),
    );
    final parsed = PrayerAnalyticsResponse.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const SpiritualFailure('prayer analytics returned no body');
    }
    final correlation = parsed.correlation;
    return PrayerAnalyticsView(
      from: _dateOnly(parsed.from),
      to: _dateOnly(parsed.to),
      heatStrip: [
        for (final day in parsed.heatStrip)
          HeatDay(
            date: _dateOnly(day.date),
            performed: day.performed,
            missed: day.missed,
          ),
      ],
      pairedDays: correlation.pairedDays,
      lateBedtimeDays: correlation.lateBedtimeDays,
      fajrMissedOnLateDays: correlation.fajrMissedOnLateDays,
      missedRateOnLateDays: correlation.fajrMissedRateOnLateDays,
      fajrMissedOtherDays: correlation.fajrMissedOtherDays,
      missedRateOtherDays: correlation.fajrMissedRateOtherDays,
      fajrLoggedDays: parsed.fajrLoggedDays,
    );
  }

  @override
  Future<List<TinyHabitPreset>> listTinyHabits() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/spiritual/deen/tiny-habits'),
    );
    return [
      for (final dto in TinyHabitPresetDto.listFromJson(response.data))
        TinyHabitPreset(
          key: dto.key,
          titleEn: dto.titleEn,
          titleAr: dto.titleAr,
          anchorEvent: dto.anchorEvent,
          seedAction: dto.seedAction,
        ),
    ];
  }

  @override
  Future<List<RelativeContact>> listRelationships() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/spiritual/relationships'),
    );
    return [
      for (final dto in RelationshipDto.listFromJson(response.data))
        _mapRelationship(dto),
    ];
  }

  @override
  Future<RelativeContact> createRelationship({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  }) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/spiritual/relationships',
        data: {
          'name': name,
          'ring': ring.wireValue,
          if (cadenceDays != null) 'cadence_days': cadenceDays,
          if (notes != null) 'notes': notes,
          if (communicationStyle != null)
            'communication_style': communicationStyle,
        },
      ),
    );
    final parsed = RelationshipDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const SpiritualFailure('create relationship returned no body');
    }
    return _mapRelationship(parsed);
  }

  @override
  Future<RelativeContact> updateRelationship(
    String id, {
    String? name,
    Ring? ring,
    int? cadenceDays,
    bool clearCadence = false,
    String? notes,
    String? communicationStyle,
  }) async {
    final body = <String, Object?>{
      if (name != null) 'name': name,
      if (ring != null) 'ring': ring.wireValue,
      if (clearCadence)
        'cadence_days': null
      else if (cadenceDays != null)
        'cadence_days': cadenceDays,
      if (notes != null) 'notes': notes,
      if (communicationStyle != null) 'communication_style': communicationStyle,
    };
    final response = await _guard(
      () => _dio.patch<Object>(
        '/api/v1/spiritual/relationships/$id',
        data: body,
      ),
    );
    final parsed = RelationshipDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const SpiritualFailure('update relationship returned no body');
    }
    return _mapRelationship(parsed);
  }

  @override
  Future<void> deleteRelationship(String id) async {
    await _guard(
      () => _dio.delete<Object>('/api/v1/spiritual/relationships/$id'),
    );
  }

  @override
  Future<List<CadenceEntry>> cadenceBoard() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/spiritual/relationships/cadence'),
    );
    return [
      for (final dto in CadenceEntryDto.listFromJson(response.data))
        CadenceEntry(
          contact: _mapRelationship(dto.relationship),
          status: CadenceStatus.tryParse(dto.status) ?? CadenceStatus.ok,
          daysSinceContact: dto.daysSinceContact,
          daysOverdue: dto.daysOverdue,
        ),
    ];
  }

  @override
  Future<RelativeInteraction> logInteraction({
    required String relationshipId,
    required InteractionType type,
    required DateTime occurredAt,
    String? summary,
  }) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/spiritual/relationships/$relationshipId/interactions',
        data: {
          'interaction_type': type.wireValue,
          'occurred_at': occurredAt.toUtc().toIso8601String(),
          if (summary != null && summary.trim().isNotEmpty)
            'summary': summary.trim(),
        },
      ),
    );
    final parsed = InteractionDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const SpiritualFailure('log interaction returned no body');
    }
    return RelativeInteraction(
      id: parsed.id,
      relationshipId: parsed.relationshipId,
      type: InteractionType.tryParse(parsed.interactionType) ?? type,
      occurredAt: parsed.occurredAt.toUtc(),
      summary: parsed.summary,
    );
  }

  @override
  Future<ZakatHawlReport> zakatHawl({
    required String anchorDate,
    required String nisabEgp,
  }) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/spiritual/zakat/hawl',
        queryParameters: {'anchor_date': anchorDate, 'nisab_egp': nisabEgp},
      ),
    );
    final parsed = ZakatHawlResponse.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const SpiritualFailure('zakat hawl returned no body');
    }
    return ZakatHawlReport(
      anchorDate: _dateOnly(parsed.anchorDate),
      asOf: _dateOnly(parsed.asOf),
      completionDate: _dateOnly(parsed.completionDate),
      hawlComplete: parsed.hawlComplete,
      daysRemaining: parsed.daysRemaining,
      liquidCash: parsed.zakatable.liquidCash,
      semiLiquid: parsed.zakatable.semiLiquid,
      netZakatable: parsed.netZakatable,
      nisabEgp: parsed.nisabEgp,
      zakatDue: parsed.zakatDue,
      zakatRate: parsed.zakatRate,
    );
  }

  RelativeContact _mapRelationship(RelationshipDto dto) => RelativeContact(
    id: dto.id,
    name: dto.name,
    ring: Ring.tryParse(dto.ring) ?? Ring.professionalNetwork,
    cadenceDays: dto.cadenceDays,
    lastContactAt: dto.lastContactAt?.toUtc(),
    notes: dto.notes,
    communicationStyle: dto.communicationStyle,
  );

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
        DioExceptionType.receiveTimeout => SpiritualFailureKind.offline,
        DioExceptionType.badResponse ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => SpiritualFailureKind.server,
        DioExceptionType.unknown => SpiritualFailureKind.offline,
      };
      throw SpiritualFailure(
        '${error.type.name}: ${error.message ?? ''}',
        kind: kind,
      );
    } on Object catch (error) {
      throw SpiritualFailure(
        'unexpected: $error',
        kind: SpiritualFailureKind.unexpected,
      );
    }
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const SpiritualFailure('expected a JSON object body');
  }
}

/// Application-wide Deen & Relations gateway.
@Riverpod(keepAlive: true)
SpiritualRelationsGateway spiritualRelationsGateway(Ref ref) {
  ref.watch(authSessionProvider);
  return DioSpiritualRelationsGateway(ref.watch(dioProvider));
}
