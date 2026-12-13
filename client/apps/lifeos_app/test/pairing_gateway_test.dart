import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/dio_client.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';

/// Captures the request the gateway sends so the test can assert the auth
/// headers and contract path without a network.
class _CaptureAdapter implements HttpClientAdapter {
  RequestOptions? captured;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    captured = options;
    return ResponseBody.fromString(
      '{"code":"482913","expires_in":600}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'pairing start rides the JWT + device headers on the contract path',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'lifeos.access_token': 'access-token',
        'lifeos.refresh_token': 'refresh-token',
      });
      final session = AuthSession();
      final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
        ..httpClientAdapter = _CaptureAdapter();
      dio.interceptors.add(
        JwtRefreshInterceptor(
          session: session,
          refreshToken: (_) async => null,
        ),
      );
      final adapter = dio.httpClientAdapter as _CaptureAdapter;

      final response = await PairingGateway(dio).start();

      expect(response?.code, '482913');
      expect(response?.expiresIn, 600);
      expect(adapter.captured?.path, '/api/v1/devices/pair/start');
      expect(
        adapter.captured?.headers['Authorization'],
        'Bearer access-token',
      );
      expect(adapter.captured?.headers['X-Device-Id'], isNotEmpty);
    },
  );
}
