import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_gateway.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';

class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int statusCode = 200;
  Object? payload;
  DioExceptionType? throwType;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final failure = throwType;
    if (failure != null) {
      throw DioException(requestOptions: options, type: failure);
    }
    return ResponseBody.fromString(
      jsonEncode(payload),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _slotJson({
  String group = 'morning_fasted',
  String name = 'Levothyroxine',
  String regimenId = 'reg-levo',
  String regimenType = 'prescription_critical',
  String? status = 'taken',
}) => {
  'active_ingredients': ['levothyroxine'],
  'fasted_buffer_min': 45,
  'food_rule': 'empty_stomach',
  'group': group,
  'name': name,
  'pills_remaining': 8,
  'regimen_id': regimenId,
  'regimen_type': regimenType,
  'scheduled_for': '2026-12-16T07:00:00.000Z',
  'shifted_by_conflict': false,
  'status': status,
  'timing_anchor': 'upon_waking_fasted',
};

Map<String, Object?> _regimenJson({
  String id = 'reg-levo',
  String name = 'Levothyroxine',
  int pills = 8,
}) => {
  'id': id,
  'name': name,
  'regimen_type': 'prescription_critical',
  'active': true,
  'active_ingredients': ['levothyroxine'],
  'brand_consistency_required': true,
  'dosage_amount': '50',
  'dosage_unit': 'mcg',
  'estimated_pack_cost_egp': '265.0000',
  'fasted_buffer_min': 45,
  'food_rule': 'empty_stomach',
  'pack_size': 30,
  'pills_remaining': pills,
  'refill_threshold_days': 7,
  'timing_anchor': 'upon_waking_fasted',
};

void main() {
  late _FakeAdapter adapter;
  late Dio dio;
  late DioRegimenGateway gateway;

  setUp(() {
    adapter = _FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    gateway = DioRegimenGateway(dio);
  });

  test(
    'dayStack GETs /health/regimens/stack with date and maps DTOs',
    () async {
      adapter.payload = {
        'date': '2026-12-16',
        'disclaimer': 'Educational safety check',
        'slots': [_slotJson(status: null)],
        'conflicts': [
          {
            'code': 'ABSORPTION_CONFLICT',
            'conflicting_regimen_id': 'reg-multi',
            'conflicting_regimen_name': 'Limitless Man',
            'conflicting_ingredients': ['calcium', 'iron'],
            'disclaimer': 'Educational safety check',
            'fasted_regimen_id': 'reg-levo',
            'fasted_regimen_name': 'Levothyroxine',
            'message': 'Separate by at least 4h',
            'message_code': 'ABSORPTION_CONFLICT',
            'params': {'required_gap_minutes': 240},
            'required_gap_minutes': 240,
            'safe_from': '2026-12-16T11:00:00.000Z',
          },
        ],
        'proposals': [
          {
            'name': 'Limitless Man',
            'proposed_anchor': 'with_main_meal',
            'rationale': 'Safe after 4h',
            'regimen_id': 'reg-multi',
            'proposed_time': '2026-12-16T11:00:00.000Z',
          },
        ],
        'ripple_shifts': [
          {
            'name': 'Limitless Man',
            'new_scheduled_for': '2026-12-16T14:30:00.000Z',
            'original_scheduled_for': '2026-12-16T13:00:00.000Z',
            'regimen_id': 'reg-multi',
          },
        ],
      };
      final stack = await gateway.dayStack(date: '2026-12-16');
      expect(adapter.requests.single.path, '/api/v1/health/regimens/stack');
      expect(adapter.requests.single.queryParameters, {'date': '2026-12-16'});
      expect(stack.slots.single.regimenId, 'reg-levo');
      expect(stack.slots.single.status, DoseStatus.pending);
      expect(stack.conflicts.single.requiredGapMinutes, 240);
      expect(stack.proposals.single.proposedAnchor, 'with_main_meal');
      expect(stack.rippleShifts.single.originalScheduledFor, isNotNull);
    },
  );

  test('logs GETs /health/regimens/logs and maps rows', () async {
    adapter.payload = [
      {
        'id': 'log-1',
        'regimen_id': 'reg-levo',
        'client_event_id': 'rde-abc',
        'scheduled_for': '2026-12-16T07:00:00.000Z',
        'taken_at': '2026-12-16T07:05:00.000Z',
        'status': 'taken',
        'shifted_by_conflict': false,
      },
    ];
    final logs = await gateway.logs(date: '2026-12-16');
    expect(adapter.requests.single.path, '/api/v1/health/regimens/logs');
    expect(logs.single.regimenId, 'reg-levo');
    expect(logs.single.status, DoseStatus.taken);
    expect(logs.single.takenAt, isNotNull);
  });

  test('listRegimens GETs active regimens with the active filter', () async {
    adapter.payload = [_regimenJson()];
    final regimens = await gateway.listRegimens(active: true);
    expect(adapter.requests.single.path, '/api/v1/health/regimens');
    expect(adapter.requests.single.queryParameters, {'active': true});
    expect(regimens.single.name, 'Levothyroxine');
    expect(regimens.single.estimatedPackCostEgp, '265.0000');
    expect(regimens.single.refillThresholdDays, 7);
  });

  test('logDose POSTs the deterministic LogDoseRequest body', () async {
    adapter.payload = {
      'disclaimer': 'Educational safety check',
      'log': {
        'id': 'log-1',
        'regimen_id': 'reg-levo',
        'client_event_id': 'rde-abc',
        'scheduled_for': '2026-12-16T07:00:00.000Z',
        'taken_at': '2026-12-16T07:00:00.000Z',
        'status': 'taken',
        'shifted_by_conflict': false,
      },
      'persisted': true,
      'pills_remaining': 7,
      'refill_due': true,
      'refill_threshold_days': 7,
      'safe_coffee_meal_at': '2026-12-16T07:45:00.000Z',
      'ripple_shifts': <Object?>[],
    };
    final outcome = await gateway.logDose(
      regimenId: 'reg-levo',
      clientEventId: 'rde-abc',
      action: 'taken',
      scheduledFor: '2026-12-16T07:00:00.000Z',
      takenAt: '2026-12-16T07:00:00.000Z',
    );
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/health/regimens/reg-levo/logs');
    expect(request.method, 'POST');
    final body = request.data! as Map<String, Object?>;
    expect(body['action'], 'taken');
    expect(body['client_event_id'], 'rde-abc');
    expect(body['scheduled_for'], '2026-12-16T07:00:00.000Z');
    expect(body['taken_at'], '2026-12-16T07:00:00.000Z');
    expect(outcome.persisted, isTrue);
    expect(outcome.refillDue, isTrue);
    expect(outcome.pillsRemaining, 7);
    expect(outcome.safeCoffeeMealAt, isNotNull);
    expect(outcome.status, DoseStatus.taken);
  });

  test('applyTimingAnchor PATCHes only timing_anchor', () async {
    adapter.payload = {
      'disclaimer': 'Educational safety check',
      'regimen': _regimenJson(id: 'reg-multi', name: 'Limitless Man'),
      'warnings': <Object?>[],
      'proposals': <Object?>[],
    };
    final updated = await gateway.applyTimingAnchor(
      regimenId: 'reg-multi',
      proposedAnchor: 'with_main_meal',
    );
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/health/regimens/reg-multi');
    expect(request.method, 'PATCH');
    expect(request.data, {'timing_anchor': 'with_main_meal'});
    expect(updated.name, 'Limitless Man');
  });

  test('restock POSTs pills_added and maps the regimen', () async {
    adapter.payload = _regimenJson(pills: 38);
    final updated = await gateway.restock(
      regimenId: 'reg-levo',
      pillsAdded: 30,
    );
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/health/regimens/reg-levo/restock');
    expect(request.method, 'POST');
    expect(request.data, {'pills_added': 30});
    expect(updated.pillsRemaining, 38);
  });

  test('listLabs GETs results with optional biomarker filter', () async {
    adapter.payload = {
      'results': [
        {
          'id': 'lab-1',
          'biomarker_key': 'tsh',
          'panel_name': 'Thyroid Panel',
          'value': '3.2000',
          'unit': 'mIU/L',
          'ref_low': '0.4000',
          'ref_high': '4.0000',
          'tested_at': '2026-12-01T09:00:00.000Z',
          'next_due_date': '2027-01-15',
        },
      ],
    };
    final labs = await gateway.listLabs(biomarker: 'tsh');
    expect(adapter.requests.single.path, '/api/v1/health/labs/results');
    expect(adapter.requests.single.queryParameters, {'biomarker': 'tsh'});
    expect(labs.single.biomarkerKey, 'tsh');
    expect(labs.single.value!.formatTrimmed(), '3.2');
  });

  test('createLabResult POSTs the CreateLabResultRequest body', () async {
    adapter.payload = {
      'id': 'lab-new',
      'biomarker_key': 'vitamin_d',
      'value': '14.0000',
      'unit': 'ng/mL',
    };
    final created = await gateway.createLabResult(
      biomarkerKey: 'vitamin_d',
      value: '14.0000',
      unit: 'ng/mL',
      refLow: '30.0000',
    );
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/health/labs/results');
    expect(request.method, 'POST');
    final body = request.data! as Map<String, Object?>;
    expect(body['biomarker_key'], 'vitamin_d');
    expect(body['value'], '14.0000');
    expect(body['ref_low'], '30.0000');
    expect(created.id, 'lab-new');
  });

  test('labSummary GETs the summary markdown + disclaimer', () async {
    adapter.payload = {
      'markdown': '| Biomarker | Value |\n| TSH | 3.2 |',
      'disclaimer': 'Educational only',
    };
    final summary = await gateway.labSummary();
    expect(adapter.requests.single.path, '/api/v1/health/labs/summary');
    expect(summary.markdown, contains('TSH'));
    expect(summary.disclaimer, 'Educational only');
  });

  test('classifies transport failures like the health gateway', () async {
    adapter.throwType = DioExceptionType.connectionTimeout;
    await expectLater(
      gateway.dayStack(),
      throwsA(
        isA<HealthFailure>().having(
          (f) => f.kind,
          'kind',
          HealthFailureKind.offline,
        ),
      ),
    );
    adapter.throwType = DioExceptionType.badResponse;
    await expectLater(
      gateway.listLabs(),
      throwsA(
        isA<HealthFailure>().having(
          (f) => f.kind,
          'kind',
          HealthFailureKind.server,
        ),
      ),
    );
  });
}
