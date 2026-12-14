import 'dart:convert';
import 'dart:typed_data';

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';

import 'task103b_support.dart';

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

ResponseBody _json(Object body, int status) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  late _RecordingAdapter adapter;
  late TimeFocusGateway gateway;

  setUp(() {
    adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    gateway = TimeFocusGateway(dio);
  });

  test('mutating calls carry the Idempotency-Key header', () async {
    adapter.respond = (_) => _json(
      {
        'highlight': sampleHighlight().toJson(),
        'replayed': false,
      },
      201,
    );
    await gateway.lockHighlight(
      LockHighlightRequest(
        title: 'Ship it',
        category: HighlightCategory.satisfaction.wire,
        date: utcDay(todayDay()),
      ),
      idempotencyKey: 'key-1',
    );
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/highlights/today');
    expect(request.method, 'POST');
    expect(request.headers['Idempotency-Key'], 'key-1');
  });

  test('anchor upsert and PATCH are both keyed', () async {
    adapter.respond = (_) => _json(
      {
        'highlight': sampleHighlight().toJson(),
        'replayed': false,
      },
      200,
    );
    await gateway.updateHighlight(
      UpdateHighlightRequest(
        date: utcDay(todayDay()),
        version: 1,
        title: 'Ship it',
        category: 'joy',
        status: 'completed',
      ),
      idempotencyKey: 'key-2',
    );
    expect(adapter.requests.single.headers['Idempotency-Key'], 'key-2');

    adapter.respond = (_) => _json(
      {
        'anchor': sampleAnchor(day: todayDay()).toJson(),
        'replayed': false,
      },
      201,
    );
    await gateway.upsertAnchor(
      UpsertAnchorRequest(sentence: 'A day', date: utcDay(todayDay())),
      idempotencyKey: 'key-3',
    );
    expect(adapter.requests.last.headers['Idempotency-Key'], 'key-3');
  });

  test('a 409 maps to GatewayVersionConflict with the latest row', () async {
    final latest = sampleHighlight(version: 7);
    adapter.respond = (_) => _json({'latest': latest.toJson()}, 409);
    await expectLater(
      gateway.updateHighlight(
        UpdateHighlightRequest(
          date: utcDay(todayDay()),
          version: 1,
          title: 'Ship it',
          category: 'joy',
        ),
        idempotencyKey: 'key-4',
      ),
      throwsA(
        isA<GatewayVersionConflict>().having(
          (failure) => failure.latest?.version,
          'latest version',
          7,
        ),
      ),
    );
  });

  test('transport failure maps to GatewayNetwork', () async {
    adapter.respond = (options) => throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );
    await expectLater(
      gateway.weeklyFilmstrip(),
      throwsA(isA<GatewayNetwork>()),
    );
  });

  test('a server error maps to GatewayServer with its status', () async {
    adapter.respond = (_) => _json({'detail': 'boom'}, 503);
    await expectLater(
      gateway.weeklyFilmstrip(),
      throwsA(
        isA<GatewayServer>().having(
          (failure) => failure.statusCode,
          'status',
          503,
        ),
      ),
    );
  });

  test('newIdempotencyKey is a v4-shaped unique key', () {
    final first = newIdempotencyKey();
    final second = newIdempotencyKey();
    final v4 = [
      '^[0-9a-f]{8}',
      '[0-9a-f]{4}',
      '4[0-9a-f]{3}',
      '[89ab][0-9a-f]{3}',
      '[0-9a-f]{12}\u0024',
    ].join('-');
    expect(RegExp(v4).hasMatch(first), isTrue);
    expect(first, isNot(second));
  });
}
