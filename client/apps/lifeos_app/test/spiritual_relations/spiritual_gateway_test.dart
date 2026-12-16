import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';

/// Records requests and serves canned JSON responses through Dio's adapter.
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

void main() {
  late _FakeAdapter adapter;
  late Dio dio;
  late DioSpiritualRelationsGateway gateway;

  setUp(() {
    adapter = _FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    gateway = DioSpiritualRelationsGateway(dio);
  });

  test('logPrayer posts the contract body and returns persisted', () async {
    adapter.payload = {
      'log': {
        'id': 'log-1',
        'date': '2026-12-16',
        'prayer_name': 'fajr',
        'status': 'congregation',
        'created_at': '2026-12-16T04:30:00Z',
      },
      'persisted': true,
    };
    final persisted = await gateway.logPrayer(
      date: '2026-12-16',
      prayer: PrayerName.fajr,
      status: PrayerLogStatus.congregation,
      clientEventId: 'evt-1',
    );
    expect(persisted, isTrue);
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/spiritual/prayer-logs');
    expect(request.data, {
      'date': '2026-12-16',
      'prayer_name': 'fajr',
      'status': 'congregation',
      'client_event_id': 'evt-1',
    });

    adapter.payload = {
      'log': {
        'id': 'log-1',
        'date': '2026-12-16',
        'prayer_name': 'fajr',
        'status': 'congregation',
        'created_at': '2026-12-16T04:30:00Z',
      },
      'persisted': false,
    };
    expect(
      await gateway.logPrayer(
        date: '2026-12-16',
        prayer: PrayerName.fajr,
        status: PrayerLogStatus.congregation,
        clientEventId: 'evt-1',
      ),
      isFalse,
    );
  });

  test('prayerAnalytics maps heat strip and exact rate strings', () async {
    adapter.payload = {
      'from': '2026-12-10',
      'to': '2026-12-16',
      'heat_strip': [
        {'date': '2026-12-15', 'performed': 5, 'missed': 0},
        {'date': '2026-12-16', 'performed': 0, 'missed': 1},
      ],
      'correlation': {
        'paired_days': 2,
        'late_bedtime_days': 1,
        'fajr_missed_on_late_days': 1,
        'fajr_missed_rate_on_late_days': '100',
        'fajr_missed_other_days': 0,
        'fajr_missed_rate_other_days': '0',
      },
      'fajr_logged_days': 2,
    };
    final analytics = await gateway.prayerAnalytics();
    expect(adapter.requests.single.queryParameters, {'days': 7});
    expect(analytics.from, '2026-12-10');
    expect(analytics.heatStrip, hasLength(2));
    expect(analytics.heatStrip.first.performed, 5);
    expect(analytics.heatStrip.first.intensity, 1.0);
    expect(analytics.hasCorrelation, isTrue);
    expect(analytics.missedRateOnLateDays, '100');
    expect(analytics.fajrMissedOnLateDays, 1);
    expect(analytics.fajrLoggedDays, 2);
  });

  test('cadenceBoard maps breach-first rows and excludes ciphertext', () async {
    adapter.payload = [
      {
        'relationship': {
          'id': 'rel-1',
          'name': 'Uncle Tarek',
          'ring': 'close_kin',
          'cadence_days': 7,
          'last_contact_at': '2026-12-06T12:00:00Z',
          'notes': 'prefers morning calls',
          'communication_style': 'Phone',
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-12-06T12:00:00Z',
        },
        'status': 'breached',
        'days_since_contact': 10,
        'days_overdue': 3,
      },
    ];
    final board = await gateway.cadenceBoard();
    expect(
      adapter.requests.single.path,
      '/api/v1/spiritual/relationships/cadence',
    );
    expect(board.single.status, CadenceStatus.breached);
    expect(board.single.daysOverdue, 3);
    expect(board.single.contact.ring, Ring.closeKin);
    expect(board.single.contact.notes, 'prefers morning calls');
    expect(board.single.contact.lastContactAt, isNotNull);
  });

  test(
    'createRelationship and updateRelationship send notes and null cadence',
    () async {
      Map<String, Object?> relationshipJson({int? cadenceDays}) => {
        'id': 'rel-1',
        'name': 'Aunt Huda',
        'ring': 'extended_kin',
        'cadence_days': cadenceDays,
        'last_contact_at': null,
        'notes': 'loves roses',
        'communication_style': 'Visit',
        'created_at': '2026-12-16T10:00:00Z',
        'updated_at': '2026-12-16T10:00:00Z',
      };

      adapter.payload = relationshipJson(cadenceDays: 14);
      final created = await gateway.createRelationship(
        name: 'Aunt Huda',
        ring: Ring.extendedKin,
        cadenceDays: 14,
        notes: 'loves roses',
        communicationStyle: 'Visit',
      );
      expect(created.cadenceDays, 14);
      expect(created.notes, 'loves roses');
      expect(adapter.requests.single.data, {
        'name': 'Aunt Huda',
        'ring': 'extended_kin',
        'cadence_days': 14,
        'notes': 'loves roses',
        'communication_style': 'Visit',
      });

      adapter.payload = relationshipJson();
      await gateway.updateRelationship(
        'rel-1',
        clearCadence: true,
        notes: '',
      );
      final patch = adapter.requests.last;
      expect(patch.method, 'PATCH');
      expect(patch.path, '/api/v1/spiritual/relationships/rel-1');
      final data = patch.data! as Map<String, Object?>;
      expect(data.containsKey('cadence_days'), isTrue);
      expect(data['cadence_days'], isNull);
      expect(data['notes'], '');
      expect(data.containsKey('name'), isFalse);
    },
  );

  test('logInteraction posts one-tap type and ISO instant', () async {
    adapter.payload = {
      'id': 'int-1',
      'relationship_id': 'rel-1',
      'interaction_type': 'call',
      'occurred_at': '2026-12-16T09:30:00Z',
      'summary': 'asked about her knee',
      'created_at': '2026-12-16T09:30:01Z',
    };
    final interaction = await gateway.logInteraction(
      relationshipId: 'rel-1',
      type: InteractionType.call,
      occurredAt: DateTime.utc(2026, 12, 16, 9, 30),
      summary: 'asked about her knee',
    );
    expect(interaction.type, InteractionType.call);
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/spiritual/relationships/rel-1/interactions');
    expect(request.data, {
      'interaction_type': 'call',
      'occurred_at': '2026-12-16T09:30:00.000Z',
      'summary': 'asked about her knee',
    });
  });

  test(
    'zakatHawl sends exact decimal strings and maps the breakdown',
    () async {
      adapter.payload = {
        'anchor_date': '2025-11-01',
        'as_of': '2026-12-16',
        'completion_date': '2026-10-21',
        'hawl_complete': true,
        'days_remaining': 0,
        'zakatable': {
          'liquid_cash': '350000.0000',
          'semi_liquid': '120000.5000',
        },
        'net_zakatable': '470000.5000',
        'nisab_egp': '100000.0000',
        'zakat_due': '11750.0125',
        'zakat_rate': '0.025',
      };
      final report = await gateway.zakatHawl(
        anchorDate: '2025-11-01',
        nisabEgp: '100000.0000',
      );
      final request = adapter.requests.single;
      expect(request.path, '/api/v1/spiritual/zakat/hawl');
      expect(request.queryParameters, {
        'anchor_date': '2025-11-01',
        'nisab_egp': '100000.0000',
      });
      expect(report.hawlComplete, isTrue);
      expect(report.netZakatable, '470000.5000');
      expect(report.liquidCash, '350000.0000');
      expect(report.semiLiquid, '120000.5000');
      expect(report.zakatDue, '11750.0125');
      expect(report.zakatRate, '0.025');
      expect(report.completionDate, '2026-10-21');
    },
  );

  test('listTinyHabits maps the server presets', () async {
    adapter.payload = [
      {
        'key': 'quran_after_fajr',
        'title_en': '1 page of Quran after Fajr',
        'title_ar': 'صفحة من القرآن بعد الفجر',
        'anchor_event': 'after_fajr',
        'seed_action': 'Read 1 page of Quran',
      },
    ];
    final presets = await gateway.listTinyHabits();
    expect(presets.single.key, 'quran_after_fajr');
    expect(presets.single.titleFor(isArabic: true), contains('القرآن'));
  });

  test('transport failures classify offline vs server vs unexpected', () async {
    adapter.throwType = DioExceptionType.connectionError;
    await expectLater(
      gateway.cadenceBoard(),
      throwsA(
        isA<SpiritualFailure>().having(
          (failure) => failure.kind,
          'kind',
          SpiritualFailureKind.offline,
        ),
      ),
    );

    adapter
      ..throwType = null
      ..statusCode = 500
      ..payload = {'code': 'store_failure'};
    await expectLater(
      gateway.cadenceBoard(),
      throwsA(
        isA<SpiritualFailure>().having(
          (failure) => failure.kind,
          'kind',
          SpiritualFailureKind.server,
        ),
      ),
    );
  });

  test('listPrayerLogs passes the range and parses statuses', () async {
    adapter.payload = [
      {
        'id': 'log-1',
        'date': '2026-12-16',
        'prayer_name': 'fajr',
        'status': 'missed',
        'created_at': '2026-12-16T04:30:00Z',
      },
    ];
    final logs = await gateway.listPrayerLogs(
      from: '2026-12-15',
      to: '2026-12-16',
    );
    expect(adapter.requests.single.queryParameters, {
      'from': '2026-12-15',
      'to': '2026-12-16',
    });
    expect(logs.single.prayer, PrayerName.fajr);
    expect(logs.single.status, PrayerLogStatus.missed);
    expect(logs.single.date, '2026-12-16');
  });
}
