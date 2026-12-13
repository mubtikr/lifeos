import 'dart:async';
import 'dart:convert';

import 'package:api_client/api.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_controller.g.dart';

/// Why an auth call failed, mapped to calm copy by the screens (never a raw
/// HTTP status, Doc 01 §8-3).
///
/// A sealed hierarchy (not an enum) because the backend's RFC 7807
/// `ProblemDetails.detail` must reach the screen verbatim (TASK-007) and an
/// enum variant cannot carry it (Doc 06 §3.1: sealed classes + matching).
sealed class AuthFailure {
  const AuthFailure();
}

/// Email/password rejected (401 `invalid_credentials`).
final class WrongCredentials extends AuthFailure {
  /// Creates the failure.
  const WrongCredentials();
}

/// Email already registered (409 `email_taken`).
final class EmailTaken extends AuthFailure {
  /// Creates the failure.
  const EmailTaken();
}

/// Reset code expired or wrong (401).
final class InvalidCode extends AuthFailure {
  /// Creates the failure.
  const InvalidCode();
}

/// Too many attempts (429).
final class RateLimited extends AuthFailure {
  /// Creates the failure.
  const RateLimited();
}

/// Device/network unreachable.
final class NetworkFailure extends AuthFailure {
  /// Creates the failure.
  const NetworkFailure();
}

/// Anything else; screens show the calm generic error + retry.
final class UnknownFailure extends AuthFailure {
  /// Creates the failure.
  const UnknownFailure();
}

/// The server rejected the request with a specific reason (400
/// `invalid_request`). [detail] is the backend's own human-readable message
/// (e.g. "password must be 8 to 128 characters"), shown as-is (TASK-007 AC 1).
/// Null when the body could not be parsed — the screen supplies calm fallback
/// copy instead.
final class ServerRejected extends AuthFailure {
  /// Creates the failure with the server's own reason (when it was parsed).
  const ServerRejected(this.detail);

  /// The ProblemDetails `detail` string, or null when unavailable.
  final String? detail;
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
///
/// The generated client throws `ApiException(status, rawBody)`; on auth
/// failures that body is the backend's RFC 7807 ProblemDetails JSON
/// (`auth_problem` in `crates/interface/src/auth/error.rs`), so the server's
/// own `code`/`detail` is parsed first and only an unparseable body falls back
/// to status codes. [isSignUp] keeps the fallback mode-aware: a sign-up
/// failure must never become sign-in copy (TASK-007).
AuthFailure mapAuthFailure(Object error, {bool isSignUp = false}) {
  if (error is ApiException) {
    // The generated client wraps Socket/TLS/IO failures as ApiException(400)
    // with an inner exception; those are offline, not bad credentials.
    if (error.innerException != null) return const NetworkFailure();
    final problem = _problemFrom(error.message);
    if (problem != null) {
      return switch (problem.code) {
        'invalid_credentials' => const WrongCredentials(),
        'email_taken' => const EmailTaken(),
        'rate_limited' => const RateLimited(),
        'invalid_request' => ServerRejected(problem.detail),
        _ => const UnknownFailure(),
      };
    }
    // Unparseable body: fall back to the status, keeping sign-up distinct.
    return switch (error.code) {
      400 when isSignUp => const ServerRejected(null),
      400 || 401 => const WrongCredentials(),
      409 => const EmailTaken(),
      429 => const RateLimited(),
      _ => const UnknownFailure(),
    };
  }
  if (error is TimeoutException) return const NetworkFailure();
  return const UnknownFailure();
}

/// Decodes an RFC 7807 body held in `ApiException.message`, or null when the
/// body is not a complete ProblemDetails envelope.
ProblemDetails? _problemFrom(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    return ProblemDetails.fromJson(decoded);
  } on Object {
    // A truncated/non-JSON body must never break error surfacing.
    return null;
  }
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

  /// Email + password login against `POST /api/v1/auth/login`.
  Future<AuthFailure?> login(String email, String password) async {
    try {
      final token = await _authApi.authLogin(
        LoginRequest(email: email, password: password),
      );
      if (token == null) return const UnknownFailure();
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
      if (token == null) return const UnknownFailure();
      await _persist(token);
      return null;
    } on Object catch (error) {
      return mapAuthFailure(error, isSignUp: true);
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
      return error.code == 401 ? const InvalidCode() : mapAuthFailure(error);
    } on Object catch (error) {
      return mapAuthFailure(error);
    }
  }

  /// Issues the Mac-to-iPhone pairing QR/6-digit code (Doc 07 §6.1-39).
  Future<PairStartResponse?> startPairing() async {
    try {
      return await ref.read(pairingGatewayProvider).start();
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
