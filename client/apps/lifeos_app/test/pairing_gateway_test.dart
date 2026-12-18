import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/dio_client.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';

/// Captures every request the gateways send so the tests assert the inverted
/// roles' headers, payloads and contract paths without a network.
class _CaptureAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  String responseFor(String path) => switch (path) {
    '/api/v1/devices/pair/request' => '{"session_id":"sid-1","code":"482913","expires_in":90,"device_name":"MacBook Pro"}',
    '/api/v1/devices/pair/confirm' => '{"device_id":"mac-1","device_name":"MacBook Pro","phone_device_name":"Hesham\'s iPhone"}',
    '/api/v1/devices' => '{"devices":[{"device_id":"mac-1","device_name":"MacBook Pro","platform":"macos","is_current":true,"last_seen_at":"2026-12-14T18:00:00Z"},{"device_id":"phone-1","platform":"ios","is_current":false,"revoked_at":null}]}',
    _ => '{}',
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      responseFor(options.path),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

RequestOptions _last(_CaptureAdapter adapter) => adapter.requests.last;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'pair request is pre-auth: no Authorization header, session payload sent',
    () async {
      final adapter = _CaptureAdapter();
      final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
        ..httpClientAdapter = adapter;

      final response = await PairRequestGateway(dio).start(
        deviceName: 'MacBook Pro',
        attestationSecret: 'attestation-secret-0123456789',
      );

      expect(response.sessionId, 'sid-1');
      expect(response.code, '482913');
      expect(response.expiresIn, 90);
      expect(response.deviceName, 'MacBook Pro');
      final captured = _last(adapter);
      expect(captured.path, '/api/v1/devices/pair/request');
      expect(captured.headers['Authorization'], isNull);
      final body = captured.data as Map<String, dynamic>;
      expect(body['platform'], 'macos');
      expect(body['device_name'], 'MacBook Pro');
      expect(body['attestation_secret'], 'attestation-secret-0123456789');
    },
  );

  test(
    'pair confirm rides the JWT + device headers with the scanned session',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'lifeos.access_token': 'access-token',
        'lifeos.refresh_token': 'refresh-token',
      });
      final session = AuthSession();
      final adapter = _CaptureAdapter();
      final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(
        JwtRefreshInterceptor(
          session: session,
          refreshToken: (_) async => null,
        ),
      );

      final response = await PairingGateway(dio).confirm(
        sessionId: 'sid-1',
        code: '482913',
        platform: 'ios',
        deviceName: "Hesham's iPhone",
      );

      expect(response.deviceId, 'mac-1');
      expect(response.deviceName, 'MacBook Pro');
      expect(response.phoneDeviceName, "Hesham's iPhone");
      final captured = _last(adapter);
      expect(captured.path, '/api/v1/devices/pair/confirm');
      expect(
        captured.headers['Authorization'],
        'Bearer access-token',
      );
      expect(captured.headers['X-Device-Id'], isNotEmpty);
      final raw = captured.data;
      final body = raw is Map
          ? Map<String, dynamic>.from(raw)
          : jsonDecode(raw as String) as Map<String, dynamic>;
      expect(body['session_id'], 'sid-1');
      expect(body['code'], '482913');
      expect(body['platform'], 'ios');
      expect(body['device_name'], "Hesham's iPhone");
    },
  );

  test('device list and revoke hit the tenanted endpoints', () async {
    FlutterSecureStorage.setMockInitialValues({
      'lifeos.access_token': 'access-token',
      'lifeos.refresh_token': 'refresh-token',
    });
    final adapter = _CaptureAdapter();
    final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
      ..httpClientAdapter = adapter;
    final gateway = DeviceGateway(dio);

    final devices = await gateway.list();
    expect(_last(adapter).method, 'GET');
    expect(_last(adapter).path, '/api/v1/devices');
    expect(devices, hasLength(2));
    expect(devices.first.deviceName, 'MacBook Pro');
    expect(devices.first.platform, 'macos');

    await gateway.revoke('mac-1');
    expect(_last(adapter).method, 'POST');
    expect(_last(adapter).path, '/api/v1/devices/mac-1/revoke');
  });
}
