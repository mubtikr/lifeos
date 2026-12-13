import 'dart:io';

import 'package:api_client/api.dart';
import 'package:drift/native.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';

TokenResponse _token(String access) => TokenResponse(
  accessToken: access,
  refreshToken: 'refresh-$access',
  expiresIn: 900,
  tokenType: 'Bearer',
);

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi(this.loginResult);

  final Object? loginResult;
  String? lastEmail;
  int logoutCalls = 0;

  @override
  Future<TokenResponse?> authLogin(LoginRequest loginRequest) async {
    lastEmail = loginRequest.email;
    final result = loginResult;
    if (result is TokenResponse) return result;
    if (result is Exception) throw result;
    return null;
  }

  @override
  Future<TokenResponse?> authRegister(RegisterRequest registerRequest) async {
    final result = loginResult;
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

class _FakePairing extends PairingGateway {
  _FakePairing(this.pairResult) : super(Dio());

  final Object? pairResult;

  @override
  Future<PairStartResponse?> start() async {
    final result = pairResult;
    if (result is PairStartResponse) return result;
    if (result is Exception) throw result;
    return null;
  }
}

ProviderContainer _container({
  required _FakeAuthApi authApi,
  _FakePairing? pairing,
}) {
  final db = LifeOsDatabase(NativeDatabase.memory());
  return ProviderContainer(
    overrides: [
      lifeOsDatabaseProvider.overrideWith((ref) async => db),
      authApiProvider.overrideWithValue(authApi),
      pairingGatewayProvider.overrideWithValue(
        pairing ?? _FakePairing(null),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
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

  test('wrong password maps to a calm wrongCredentials failure', () async {
    final container = _container(
      authApi: _FakeAuthApi(ApiException(401, 'Unauthorized')),
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);

    final failure = await container
        .read(authControllerProvider.notifier)
        .login('founder@lifeos.app', 'nope');

    expect(failure, AuthFailure.wrongCredentials);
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

    expect(failure, AuthFailure.network);
  });

  test('taken email maps to emailTaken on sign-up', () async {
    final container = _container(
      authApi: _FakeAuthApi(ApiException(409, 'Conflict')),
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.future);

    final failure = await container
        .read(authControllerProvider.notifier)
        .signUp('founder@lifeos.app', 'str0ng-password');

    expect(failure, AuthFailure.emailTaken);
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
        AuthFailure.invalidCode,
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
        AuthFailure.rateLimited,
      );
    },
  );

  test('refresh failure maps to null so the interceptor signs out', () async {
    final tokens = await refreshViaContract('revoked-refresh-token');
    expect(tokens, isNull);
  });

  test('pairing start returns the 6-digit code or null on failure', () async {
    final pairing = _container(
      authApi: _FakeAuthApi(null),
      pairing: _FakePairing(
        PairStartResponse(code: '482913', expiresIn: 600),
      ),
    );
    addTearDown(pairing.dispose);
    await pairing.read(authControllerProvider.future);
    final response = await pairing
        .read(authControllerProvider.notifier)
        .startPairing();
    expect(response?.code, '482913');

    final failing = _container(
      authApi: _FakeAuthApi(null),
      pairing: _FakePairing(ApiException(500, 'boom')),
    );
    addTearDown(failing.dispose);
    await failing.read(authControllerProvider.future);
    expect(
      await failing.read(authControllerProvider.notifier).startPairing(),
      isNull,
    );
  });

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
