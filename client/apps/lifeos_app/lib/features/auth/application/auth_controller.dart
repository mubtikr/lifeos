import 'dart:async';

import 'package:api_client/api.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_controller.g.dart';

/// Why an auth call failed, mapped to calm copy by the screens (never a raw
/// HTTP status, Doc 01 §8-3).
enum AuthFailure {
  /// Email/password rejected (401).
  wrongCredentials,

  /// Email already registered (409).
  emailTaken,

  /// Reset code expired or wrong (401).
  invalidCode,

  /// Too many attempts (429).
  rateLimited,

  /// Device/network unreachable.
  network,

  /// Anything else; screens show the calm generic error + retry.
  unknown,
}

/// Signed-in or signed-out session state.
sealed class AuthState {
  const AuthState();

  /// Whether a Keychain token pair is present.
  bool get isSignedIn => this is AuthSignedIn;
}

/// No usable token pair.
class AuthSignedOut extends AuthState {
  /// Creates the signed-out state.
  const AuthSignedOut();
}

/// A valid token pair is held in the Keychain.
class AuthSignedIn extends AuthState {
  /// Creates the signed-in state.
  const AuthSignedIn();
}

/// Maps a generated-client exception onto [AuthFailure].
AuthFailure mapAuthFailure(Object error) {
  if (error is ApiException) {
    // The generated client wraps Socket/TLS/IO failures as ApiException(400)
    // with an inner exception; those are offline, not bad credentials.
    if (error.innerException != null) return AuthFailure.network;
    return switch (error.code) {
      400 || 401 => AuthFailure.wrongCredentials,
      409 => AuthFailure.emailTaken,
      429 => AuthFailure.rateLimited,
      _ => AuthFailure.unknown,
    };
  }
  if (error is TimeoutException) return AuthFailure.network;
  return AuthFailure.unknown;
}

/// Session state plus the auth use-cases the first-run screens call
/// (Doc 07 §6.1; backend contract shipped by TASK-003).
@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  @override
  Future<AuthState> build() async {
    final tokens = await ref.watch(authSessionProvider).read();
    return tokens == null ? const AuthSignedOut() : const AuthSignedIn();
  }

  AuthSession get _session => ref.read(authSessionProvider);

  /// Clears per-user cached payloads; the SQLCipher passphrase stays in the
  /// Keychain because deleting it would make the existing cache file
  /// unreadable (the DB is re-opened with the same key next launch).
  Future<void> _clearLocalCache() async {
    try {
      final db = await ref.read(lifeOsDatabaseProvider.future);
      await db.clearAll();
    } on Object {
      // A corrupt/unopenable cache must never block sign-out.
    }
  }

  AuthApi get _authApi => ref.read(authApiProvider);

  DevicesApi get _devicesApi => ref.read(devicesApiProvider);

  /// Email + password login against `POST /api/v1/auth/login`.
  Future<AuthFailure?> login(String email, String password) async {
    try {
      final token = await _authApi.authLogin(
        LoginRequest(email: email, password: password),
      );
      if (token == null) return AuthFailure.unknown;
      await _persist(token);
      return null;
    } on Object catch (error) {
      return mapAuthFailure(error);
    }
  }

  /// First-party sign-up against `POST /api/v1/auth/register`.
  Future<AuthFailure?> signUp(String email, String password) async {
    try {
      final token = await _authApi.authRegister(
        RegisterRequest(email: email, password: password),
      );
      if (token == null) return AuthFailure.unknown;
      await _persist(token);
      return null;
    } on Object catch (error) {
      return mapAuthFailure(error);
    }
  }

  /// Sends the 6-digit reset code (15-minute TTL, 5/hour on the server).
  Future<AuthFailure?> requestPasswordReset(String email) async {
    try {
      await _authApi.authForgotPassword(ForgotPasswordRequest(email: email));
      return null;
    } on Object catch (error) {
      return mapAuthFailure(error);
    }
  }

  /// Completes the reset with the 6-digit code and a new password.
  Future<AuthFailure?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _authApi.authResetPassword(
        ResetPasswordRequest(
          email: email,
          code: code,
          newPassword: newPassword,
        ),
      );
      return null;
    } on ApiException catch (error) {
      // A 401 here means an expired/wrong single-use code, not bad credentials.
      return error.code == 401
          ? AuthFailure.invalidCode
          : mapAuthFailure(error);
    } on Object catch (error) {
      return mapAuthFailure(error);
    }
  }

  /// Issues the Mac-to-iPhone pairing QR/6-digit code (Doc 07 §6.1-39).
  Future<PairStartResponse?> startPairing() async {
    try {
      return await _devicesApi.devicePairStart();
    } on Object {
      return null;
    }
  }

  /// Clears the Keychain session and returns to the auth gate.
  Future<void> signOut() async {
    final tokens = await _session.read();
    if (tokens != null) {
      try {
        await _authApi.authLogout(
          RefreshRequest(refreshToken: tokens.refreshToken),
        );
      } on Object {
        // Local sign-out must succeed even when the server is unreachable.
      }
    }
    await _clearLocalCache();
    await _session.clear();
    state = const AsyncData(AuthSignedOut());
  }

  Future<void> _persist(TokenResponse token) async {
    await _session.save(
      AuthTokens(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
      ),
    );
    state = const AsyncData(AuthSignedIn());
  }
}
