import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/core/realtime/lifeos_realtime.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart'
    hide NetworkFailure;
import 'package:shared_preferences/shared_preferences.dart';

String _accessJwtFor(String sub) {
  String encode(String payload) =>
      base64Url.encode(utf8.encode(payload)).replaceAll('=', '');
  return '${encode('{"alg":"EdDSA"}')}.${encode('{"sub":"$sub"}')}.sig';
}

TokenResponse _token(String access) => TokenResponse(
  accessToken: access,
  refreshToken: 'refresh-$access',
  expiresIn: 900,
  tokenType: 'Bearer',
);

/// Builds the exact RFC 7807 body `auth_problem` sends on the wire.
String _problem({
  required String code,
  required String detail,
  int status = 400,
  String title = 'Bad Request',
  String instance = '/api/v1/auth/register',
}) =>
    '{"type":"about:blank","title":"$title","status":$status,'
    '"detail":"$detail","instance":"$instance","code":"$code"}';

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi(this.loginResult, {this.registerResult});

  final Object? loginResult;
  final Object? registerResult;
  String? lastEmail;
  int logoutCalls = 0;

  @override
  Future<TokenResponse?> authLogin(LoginRequest loginRequest) async {
    lastEmail = loginRequest.email;
    return _respond(loginResult);
  }

  @override
  Future<TokenResponse?> authRegister(RegisterRequest registerRequest) async {
    lastEmail = registerRequest.email;
    return _respond(registerResult ?? loginResult);
  }

  TokenResponse? _respond(Object? result) {
    if (result is TokenResponse) return result;
    if (result is Exception) throw result;
    return null;
  }

  @override
  Future<void> authForgotPassword(
    ForgotPasswordRequest forgotPasswordRequest,
  ) async {
    final result = loginResult;
    if (result is Exception) throw result;
  }

  @override
  Future<void> authResetPassword(
    ResetPasswordRequest resetPasswordRequest,
  ) async {
    final result = loginResult;
    if (result is Exception) throw result;
  }

  @override
  Future<void> authLogout(RefreshRequest refreshRequest) async {
    logoutCalls += 1;
  }
}

class _FakePairRequest extends PairRequestGateway {
  _FakePairRequest(this.result) : super(Dio());

  final Object? result;

  @override
  Future<PairRequestResponse> start({
    required String deviceName,
    required String attestationSecret,
  }) async {
    final value = result;
    if (value is PairRequestResponse) return value;
    if (value is Exception) throw value;
    throw const FormatException('no pair-request result');
  }
}

class _FakePairing extends PairingGateway {
  _FakePairing(this.confirmResult) : super(Dio());

  final Object? confirmResult;

  @override
  Future<PairConfirmResponse> confirm({
    required String sessionId,
    required String code,
    required String platform,
    required String deviceName,
  }) async {
    final value = confirmResult;
    if (value is PairConfirmResponse) return value;
    if (value is Exception) throw value;
    throw const FormatException('no pair-confirm result');
  }
}

class _FakeOnboardingGateway implements OnboardingGateway {
  _FakeOnboardingGateway({this.error});

  final Exception? error;
  int statusCalls = 0;

  @override
  Future<OnboardingStatus> fetchOnboardingStatus() async {
    statusCalls++;
    if (error != null) throw error!;
    return const OnboardingStatus(
      completed: true,
      completedAt: '2026-12-16T12:00:00Z',
    );
  }

  @override
  Future<OnboardingStatus> completeOnboarding() async =>
      const OnboardingStatus(completed: true);

  @override
  Future<void> putProfile(Map<String, Object?> body) async {}

  @override
  Future<void> putPillars(List<Map<String, Object?>> pillars) async {}

  @override
  Future<void> putGoals({
    required List<Map<String, Object?>> bossFights,
    required List<Map<String, Object?>> dailyLevers,
  }) async {}

  @override
  Future<Map<String, dynamic>> fetchProfile() async => {'id': 'profile'};

  @override
  Future<List<Object?>> fetchPillars() async => const [];

  @override
  Future<List<Object?>> fetchGoals() async => const [];
}

ProviderContainer _container({
  required _FakeAuthApi authApi,
  _FakePairRequest? pairRequest,
  _FakePairing? pairing,
  _FakeOnboardingGateway? onboardingGateway,
}) {
  final db = LifeOsDatabase(NativeDatabase.memory());
  return ProviderContainer(
    overrides: [
      lifeOsDatabaseProvider.overrideWith((ref) async => db),
      authApiProvider.overrideWithValue(authApi),
      pairRequestGatewayProvider.overrideWithValue(
        pairRequest ?? _FakePairRequest(null),
      ),
      pairingGatewayProvider.overrideWithValue(
        pairing ?? _FakePairing(null),
      ),
      onboardingGatewayProvider.overrideWithValue(
        onboardingGateway ?? _FakeOnboardingGateway(),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  test('starts signed out when the Keychain holds no tokens', () async {
    final container = _container(authApi: _FakeAuthApi(null));
    addTearDown(container.dispose);
    final state = await container.read(authControllerProvider.future);
    expect(state.isSignedIn, isFalse);
    expect(state, isA<AuthSignedOut>());
  });

  test('login persists the token pair in the Keychain and signs in', () async {
    final api = _FakeAuthApi(_token('access-1'));
    final container = _container(authApi: api);
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);

    final failure = await container
        .read(authControllerProvider.notifier)
        .login('founder@lifeos.app', 'correct horse battery');

    expect(failure, isNull);
    expect(api.lastEmail, 'founder@lifeos.app');
    final tokens = await AuthSession().read();
    expect(tokens?.accessToken, 'access-1');
    expect(
      container.read(authControllerProvider).value?.isSignedIn,
      isTrue,
    );
  });

  test('sign-up persists the token pair and signs in (201 path)', () async {
    final api = _FakeAuthApi(_token('access-2'));
    final container = _container(authApi: api);
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);

    final failure = await container
        .read(authControllerProvider.notifier)
        .signUp('fresh@lifeos.app', 'valid-password');

    expect(failure, isNull);
    expect(api.lastEmail, 'fresh@lifeos.app');
    final tokens = await AuthSession().read();
    expect(tokens?.accessToken, 'access-2');
    expect(
      container.read(authControllerProvider).value?.isSignedIn,
      isTrue,
    );
  });

  test('wrong password maps to a calm wrongCredentials failure', () async {
    final container = _container(
      authApi: _FakeAuthApi(
        ApiException(
          401,
          _problem(
            code: 'invalid_credentials',
            detail: 'invalid email or password',
            status: 401,
            title: 'Unauthorized',
            instance: '/api/v1/auth/login',
          ),
        ),
      ),
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);

    final failure = await container
        .read(authControllerProvider.notifier)
        .login('founder@lifeos.app', 'nope');

    expect(failure, isA<WrongCredentials>());
    expect(await AuthSession().read(), isNull);
  });

  test('transport failure maps to network, not wrong credentials', () async {
    final offline = _container(
      authApi: _FakeAuthApi(
        ApiException.withInner(
          400,
          'Socket operation failed: POST /api/v1/auth/login',
          const SocketException('Connection refused'),
          StackTrace.current,
        ),
      ),
    );
    addTearDown(offline.dispose);
    await offline.read(authControllerProvider.future);

    final failure = await offline
        .read(authControllerProvider.notifier)
        .login('founder@lifeos.app', 'password');

    expect(failure, isA<NetworkFailure>());
  });

  test('taken email maps to emailTaken on sign-up (409 path)', () async {
    final container = _container(
      authApi: _FakeAuthApi(
        null,
        registerResult: ApiException(
          409,
          _problem(
            code: 'email_taken',
            detail: 'email already registered',
            status: 409,
            title: 'Conflict',
          ),
        ),
      ),
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);

    final failure = await container
        .read(authControllerProvider.notifier)
        .signUp('founder@lifeos.app', 'str0ng-password');

    expect(failure, isA<EmailTaken>());
  });

  test('sign-up 400 surfaces the server ProblemDetails reason (AC 1)', () {
    const detail = 'password must be 8 to 128 characters';
    final failure = mapAuthFailure(
      ApiException(400, _problem(code: 'invalid_request', detail: detail)),
      isSignUp: true,
    );

    expect(failure, isA<ServerRejected>());
    expect((failure as ServerRejected).detail, detail);
  });

  test('sign-up 400 with an unparseable body stays a server rejection', () {
    final failure = mapAuthFailure(
      ApiException(400, 'Bad Request'),
      isSignUp: true,
    );

    expect(failure, isA<ServerRejected>());
    expect((failure as ServerRejected).detail, isNull);
  });

  test('sign-in 400 with an unparseable body keeps the mismatch copy', () {
    final failure = mapAuthFailure(ApiException(400, 'Bad Request'));

    expect(failure, isA<WrongCredentials>());
  });

  test('sign-in 400 ProblemDetails surfaces the server reason too', () {
    const detail = 'email is not valid';
    final failure = mapAuthFailure(
      ApiException(400, _problem(code: 'invalid_request', detail: detail)),
    );

    expect(failure, isA<ServerRejected>());
    expect((failure as ServerRejected).detail, detail);
  });

  test('429 maps to rateLimited; timeouts and unknown errors are calm', () {
    expect(
      mapAuthFailure(
        ApiException(
          429,
          _problem(
            code: 'rate_limited',
            detail: 'too many attempts; retry later',
            status: 429,
            title: 'Too Many Requests',
          ),
        ),
      ),
      isA<RateLimited>(),
    );
    expect(mapAuthFailure(TimeoutException('slow')), isA<NetworkFailure>());
    expect(mapAuthFailure(StateError('boom')), isA<UnknownFailure>());
    expect(
      mapAuthFailure(ApiException(500, 'Internal Server Error')),
      isA<UnknownFailure>(),
    );
  });

  test(
    '6-digit reset: valid code succeeds, expired code maps to failure',
    () async {
      final ok = _container(authApi: _FakeAuthApi(null));
      addTearDown(ok.dispose);
      await ok.read(authControllerProvider.future);
      expect(
        await ok
            .read(authControllerProvider.notifier)
            .resetPassword(
              email: 'founder@lifeos.app',
              code: '123456',
              newPassword: 'new-password',
            ),
        isNull,
      );

      final expired = _container(
        authApi: _FakeAuthApi(ApiException(401, 'Invalid or expired code')),
      );
      addTearDown(expired.dispose);
      await expired.read(authControllerProvider.future);
      expect(
        await expired
            .read(authControllerProvider.notifier)
            .resetPassword(
              email: 'founder@lifeos.app',
              code: '000000',
              newPassword: 'new-password',
            ),
        isA<InvalidCode>(),
      );

      final limited = _container(
        authApi: _FakeAuthApi(ApiException(429, 'Too many attempts')),
      );
      addTearDown(limited.dispose);
      await limited.read(authControllerProvider.future);
      expect(
        await limited
            .read(authControllerProvider.notifier)
            .requestPasswordReset('founder@lifeos.app'),
        isA<RateLimited>(),
      );
    },
  );

  test('refresh failure maps to null so the interceptor signs out', () async {
    final tokens = await refreshViaContract('revoked-refresh-token');
    expect(tokens, isNull);
  });

  test(
    'pair request returns the session, offline, or failed outcome',
    () async {
      final started = _container(
        authApi: _FakeAuthApi(null),
        pairRequest: _FakePairRequest(
          PairRequestResponse(
            sessionId: 'session-1',
            code: '482913',
            expiresIn: 90,
            deviceName: 'MacBook Pro',
          ),
        ),
      );
      addTearDown(started.dispose);
      await started.read(authControllerProvider.future);
      final outcome = await started
          .read(authControllerProvider.notifier)
          .startPairRequest(
            deviceName: 'MacBook Pro',
            attestationSecret: 'attestation-secret-0123456789',
          );
      expect(outcome, isA<PairRequestStarted>());
      expect((outcome as PairRequestStarted).response.code, '482913');
      expect(outcome.response.sessionId, 'session-1');

      final offline = _container(
        authApi: _FakeAuthApi(null),
        pairRequest: _FakePairRequest(
          DioException(
            requestOptions: RequestOptions(
              path: '/api/v1/devices/pair/request',
            ),
            type: DioExceptionType.connectionError,
          ),
        ),
      );
      addTearDown(offline.dispose);
      await offline.read(authControllerProvider.future);
      expect(
        await offline
            .read(authControllerProvider.notifier)
            .startPairRequest(
              deviceName: 'MacBook Pro',
              attestationSecret: 'attestation-secret-0123456789',
            ),
        isA<PairRequestOffline>(),
      );

      final failed = _container(
        authApi: _FakeAuthApi(null),
        pairRequest: _FakePairRequest(const FormatException('boom')),
      );
      addTearDown(failed.dispose);
      await failed.read(authControllerProvider.future);
      expect(
        await failed
            .read(authControllerProvider.notifier)
            .startPairRequest(
              deviceName: 'MacBook Pro',
              attestationSecret: 'attestation-secret-0123456789',
            ),
        isA<PairRequestFailed>(),
      );
    },
  );

  test(
    'confirm pairing maps expired codes and succeeds as the phone',
    () async {
      final ok = _container(
        authApi: _FakeAuthApi(null),
        pairing: _FakePairing(
          PairConfirmResponse(
            deviceId: 'mac-1',
            deviceName: 'MacBook Pro',
            phoneDeviceName: "Hesham's iPhone",
          ),
        ),
      );
      addTearDown(ok.dispose);
      await ok.read(authControllerProvider.future);
      expect(
        await ok
            .read(authControllerProvider.notifier)
            .confirmPairing(
              sessionId: 'session-1',
              code: '482913',
              platform: 'ios',
              deviceName: "Hesham's iPhone",
            ),
        isNull,
      );

      final expired = _container(
        authApi: _FakeAuthApi(null),
        pairing: _FakePairing(
          DioException(
            requestOptions: RequestOptions(
              path: '/api/v1/devices/pair/confirm',
            ),
            response: Response(
              statusCode: 410,
              requestOptions: RequestOptions(
                path: '/api/v1/devices/pair/confirm',
              ),
              data: {'code': 'pairing_expired', 'detail': 'expired'},
            ),
          ),
        ),
      );
      addTearDown(expired.dispose);
      await expired.read(authControllerProvider.future);
      expect(
        await expired
            .read(authControllerProvider.notifier)
            .confirmPairing(
              sessionId: 'session-1',
              code: '482913',
              platform: 'ios',
              deviceName: "Hesham's iPhone",
            ),
        isA<PairingExpired>(),
      );
    },
  );

  test(
    'acceptPairing signs the Mac in with its own tokens and seeds the '
    'server-backed completion cache (TASK-013)',
    () async {
      final gateway = _FakeOnboardingGateway();
      final container = _container(
        authApi: _FakeAuthApi(null),
        onboardingGateway: gateway,
      );
      addTearDown(container.dispose);
      await container.read(authControllerProvider.future);
      final notifier = container.read(authControllerProvider.notifier);
      final accessToken = _accessJwtFor('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
      await notifier.acceptPairing(
        PairingCompletion(
          deviceId: 'mac-1',
          deviceName: 'MacBook Pro',
          phoneDeviceName: "Hesham's iPhone",
          accessToken: accessToken,
          refreshToken: 'mac-refresh',
          expiresIn: 900,
        ),
      );
      final session = AuthSession();
      final tokens = await session.read();
      expect(tokens?.accessToken, accessToken);
      expect(tokens?.refreshToken, 'mac-refresh');
      expect(await session.pairedDeviceId(), 'mac-1');
      expect(
        container.read(authControllerProvider).value?.isSignedIn,
        isTrue,
      );
      expect(gateway.statusCalls, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(
          'onboarding.complete.aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        ),
        isTrue,
        reason: 'the server confirmed completion seeds the offline cache',
      );

      // Remote revocation for this Mac signs it out; other ids are ignored.
      expect(await notifier.handleDeviceRevoked('other-device'), isFalse);
      expect(
        container.read(authControllerProvider).value?.isSignedIn,
        isTrue,
      );
      expect(await notifier.handleDeviceRevoked('mac-1'), isTrue);
      expect(await session.read(), isNull);
      expect(
        container.read(authControllerProvider).value?.isSignedIn,
        isFalse,
      );
    },
  );

  test(
    'acceptPairing never blocks sign-in when the status check fails '
    '(TASK-013)',
    () async {
      final gateway = _FakeOnboardingGateway(
        error: DioException(
          requestOptions: RequestOptions(
            path: '/api/v1/identity/onboarding-status',
          ),
          type: DioExceptionType.connectionError,
        ),
      );
      final container = _container(
        authApi: _FakeAuthApi(null),
        onboardingGateway: gateway,
      );
      addTearDown(container.dispose);
      await container.read(authControllerProvider.future);
      final notifier = container.read(authControllerProvider.notifier);
      await notifier.acceptPairing(
        PairingCompletion(
          deviceId: 'mac-2',
          deviceName: 'MacBook Pro',
          phoneDeviceName: "Hesham's iPhone",
          accessToken: _accessJwtFor('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),
          refreshToken: 'mac-refresh',
          expiresIn: 900,
        ),
      );
      expect(
        container.read(authControllerProvider).value?.isSignedIn,
        isTrue,
        reason: 'a failed status check never blocks the paired sign-in',
      );
      expect(gateway.statusCalls, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(
          'onboarding.complete.bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        ),
        isNot(isTrue),
        reason: 'no completion is asserted without a server confirmation',
      );
    },
  );

  test('signOut revokes the refresh token and wipes the Keychain', () async {
    final api = _FakeAuthApi(_token('access-1'));
    final container = _container(authApi: api);
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);
    final notifier = container.read(authControllerProvider.notifier);
    await notifier.login('founder@lifeos.app', 'pass');
    expect(await AuthSession().read(), isNotNull);

    await notifier.signOut();

    expect(api.logoutCalls, 1);
    expect(await AuthSession().read(), isNull);
    final db = await container.read(lifeOsDatabaseProvider.future);
    expect(await db.readPayload('today.highlights'), isNull);
    expect(container.read(authControllerProvider).value?.isSignedIn, isFalse);
  });
}
