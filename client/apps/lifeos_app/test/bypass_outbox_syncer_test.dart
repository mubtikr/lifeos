import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_outbox_syncer.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_events_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/data/drift_events_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';

import 'task105_support.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  ResponseBody Function(RequestOptions options) respond = (_) =>
      ResponseBody.fromString('{}', 200);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final now = DateTime.utc(2026, 12, 15, 8, 14);

  BypassOutboxEntry entry(String reason, {String? id, String? statement}) =>
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: reason,
        occurredAt: now,
        clientEventId: id,
        statement: statement,
      );

  test(
    'drain sends every queued event in order and clears the queue',
    () async {
      final outbox = MemoryBypassOutbox([
        entry('family', id: 'id-1'),
        entry('urgent_work', id: 'id-2'),
      ]);
      final gateway = FakeBypassEventsGateway();
      final syncer = BypassOutboxSyncer(
        outbox: () async => outbox,
        gateway: gateway,
      );

      final result = await syncer.drain();

      expect(result.sent, 2);
      expect(result.remaining, 0);
      expect(result.complete, isTrue);
      expect(gateway.sent.map((sent) => sent.eventId), ['id-1', 'id-2']);
      expect(await outbox.read(), isEmpty);
    },
  );

  test('an empty queue is a no-op', () async {
    final outbox = MemoryBypassOutbox();
    final gateway = FakeBypassEventsGateway();
    final syncer = BypassOutboxSyncer(
      outbox: () async => outbox,
      gateway: gateway,
    );

    final result = await syncer.drain();

    expect(result.sent, 0);
    expect(result.remaining, 0);
    expect(result.complete, isTrue);
    expect(gateway.sent, isEmpty);
  });

  test('a partial failure keeps the unsent queue intact with stable ids and '
      'the retry never duplicates', () async {
    final outbox = MemoryBypassOutbox([
      entry('family', id: 'id-1'),
      entry('urgent_work', id: 'id-2'),
      entry('financial', id: 'id-3'),
    ]);
    final gateway = FakeBypassEventsGateway()..failAttempts.add(2);
    final syncer = BypassOutboxSyncer(
      outbox: () async => outbox,
      gateway: gateway,
    );

    final first = await syncer.drain();

    expect(first.sent, 1);
    expect(first.remaining, 2);
    expect(first.complete, isFalse);
    final remaining = await outbox.read();
    expect(remaining.map((queued) => queued.eventId), ['id-2', 'id-3']);

    final retry = await syncer.drain();

    expect(retry.sent, 2);
    expect(retry.remaining, 0);
    expect(retry.complete, isTrue);
    expect(
      gateway.sent.map((sent) => sent.eventId),
      ['id-1', 'id-2', 'id-3'],
      reason: 'Each event is delivered exactly once across attempts',
    );
    expect(await outbox.read(), isEmpty);
  });

  test('a total failure leaves the queue untouched', () async {
    final outbox = MemoryBypassOutbox([entry('family', id: 'id-1')]);
    final gateway = FakeBypassEventsGateway()..failuresRemaining = 5;
    final syncer = BypassOutboxSyncer(
      outbox: () async => outbox,
      gateway: gateway,
    );

    final result = await syncer.drain();

    expect(result.sent, 0);
    expect(result.remaining, 1);
    expect(result.complete, isFalse);
    expect((await outbox.read()).single.eventId, 'id-1');
  });

  test('legacy entries without a client id get a deterministic event id', () {
    final legacy = entry('family');
    expect(
      legacy.eventId,
      'legacy-emergency_pass-family-2026-12-15T08:14:00.000Z',
    );
    expect(legacy.eventId, legacy.eventId);
    expect(legacy.withEventId('fresh').eventId, 'fresh');
    expect(
      entry('family', id: 'existing').withEventId('fresh').eventId,
      'existing',
    );
  });

  group('Dio gateways', () {
    late _RecordingAdapter adapter;
    late Dio dio;

    setUp(() {
      adapter = _RecordingAdapter();
      dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = adapter;
    });

    test(
      'bypass events POST body and Idempotency-Key carry the stable id',
      () async {
        adapter.respond = (_) => ResponseBody.fromString('{}', 201);
        final gateway = DioBypassEventsGateway(dio);

        await gateway.send(
          entry(
            'friction_audit',
            id: 'event-1',
            statement:
                'I am actively breaking focus on X in order to open Y '
                'because Z.',
          ),
        );

        final request = adapter.requests.single;
        expect(request.path, '/api/v1/laser/bypass-events');
        expect(request.method, 'POST');
        expect(request.headers['Idempotency-Key'], 'event-1');
        final body = request.data as Map<String, Object?>;
        expect(body['client_event_id'], 'event-1');
        expect(body['channel'], 'emergency_pass');
        expect(body['reason'], 'friction_audit');
        expect(body['statement'], contains('breaking focus'));
        expect(body['occurred_at'], now.toUtc().toIso8601String());
      },
    );

    test(
      'bypass events omit an empty statement and map failures calmly',
      () async {
        adapter.respond = (_) => ResponseBody.fromString('', 503);
        final gateway = DioBypassEventsGateway(dio);

        await expectLater(
          gateway.send(entry('family', id: 'event-2')),
          throwsA(isA<GatewayServer>()),
        );
        final body = adapter.requests.single.data as Map<String, Object?>;
        expect(body.containsKey('statement'), isFalse);

        adapter.respond = (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
        await expectLater(
          gateway.send(entry('family', id: 'event-3')),
          throwsA(isA<GatewayNetwork>()),
        );
      },
    );

    test(
      'drift events POST type, idempotency key and optional context',
      () async {
        adapter.respond = (_) => ResponseBody.fromString('{}', 201);
        final gateway = DioDriftEventsGateway(dio);

        await gateway.record(
          type: DriftEventType.closedTab,
          driftMinutes: 12,
          domain: 'youtube.com',
        );

        final request = adapter.requests.single;
        expect(request.path, '/api/v1/laser/drift-events');
        expect(request.headers['Idempotency-Key'], isNotEmpty);
        final body = request.data as Map<String, Object?>;
        expect(body['event_type'], 'closed_tab');
        expect(body['drift_minutes'], 12);
        expect(body['domain'], 'youtube.com');
        expect(body['client_event_id'], request.headers['Idempotency-Key']);
      },
    );

    test('drift events map HTTP failures to GatewayServer', () async {
      adapter.respond = (_) => ResponseBody.fromString(
        jsonEncode({'error': 'offline'}),
        500,
      );
      final gateway = DioDriftEventsGateway(dio);

      await expectLater(
        gateway.record(type: DriftEventType.dismiss),
        throwsA(isA<GatewayServer>()),
      );
      final body = adapter.requests.single.data as Map<String, Object?>;
      expect(body.containsKey('drift_minutes'), isFalse);
      expect(body.containsKey('domain'), isFalse);
    });
  });
}
