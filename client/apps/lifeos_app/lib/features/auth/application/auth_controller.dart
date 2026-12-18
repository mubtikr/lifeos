import 'dart:async';
import 'dart:convert';

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/core/realtime/lifeos_realtime.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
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

/// The scanned pairing code/session expired or was already used (410).
final class PairingExpired extends AuthFailure {
  /// Creates the failure.
  const PairingExpired();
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
  const ServerRejected(this.detail, {this.code});

  /// The ProblemDetails `detail` string, or null when unavailable.
  final String? detail;

  /// The RFC 7807 `code`, when present, for localized client-side mapping.
  final String? code;
}

/// Outcome of a pre-auth pairing request from the Mac (TASK-010).
sealed class PairRequestOutcome {
  const PairRequestOutcome();
}

/// The server started a short-lived pairing session.
final class PairRequestStarted extends PairRequestOutcome {
  /// Creates the started outcome.
  const PairRequestStarted(this.response);

  /// Session id, code, expiry and echoed device name.
  final PairRequestResponse response;
}

/// The request could not reach the server (offline / timeout).
final class PairRequestOffline extends PairRequestOutcome {
  /// Creates the offline outcome.
  const PairRequestOffline();
}

/// The server rejected the request or the response was unreadable.
final class PairRequestFailed extends PairRequestOutcome {
  /// Creates the failed outcome.
  const PairRequestFailed();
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
        'invalid_request' ||
        'invalid_password' ||
        'password_too_short' ||
        'password_too_long' ||
        'weak_password' ||
        'invalid_email' ||
        'validation_error' => ServerRejected(
          problem.detail,
          code: problem.code,
        ),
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

/// Maps a raw pairing-gateway failure (`DioException`/contract exception) to
/// the calm copy hierarchy. A 410 (`pairing_expired`) is the explicit expired
/// / already-used state (TASK-010 AC4).
AuthFailure mapPairingFailure(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    final code = data is Map ? data['code'] : null;
    if (status == 410 || code == 'pairing_expired') {
      return const PairingExpired();
    }
    if (status == 429) return const RateLimited();
    if (status == 400 && data is Map && data['detail'] is String) {
      return ServerRejected(
        data['detail'] as String,
        code: data['code'] is String ? data['code'] as String : null,
      );
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const NetworkFailure();
    }
    return const UnknownFailure();
  }
  if (error is ApiException) {
    if (error.innerException != null) return const NetworkFailure();
    final problem = _problemFrom(error.message);
    if (problem?.code == 'pairing_expired' || error.code == 410) {
      return const PairingExpired();
    }
    if (error.code == 429) return const RateLimited();
    return const UnknownFailure();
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
      await _persist(token, email: email);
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
      await _persist(token, email: email);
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

  /// Starts a pre-auth pairing session on this Mac (TASK-010 AC1/AC7): the
  /// brand-new Mac needs no credentials at all — pairing is its sign-in.
  Future<PairRequestOutcome> startPairRequest({
    required String deviceName,
    required String attestationSecret,
  }) async {
    try {
      final response = await ref
          .read(pairRequestGatewayProvider)
          .start(deviceName: deviceName, attestationSecret: attestationSecret);
      return PairRequestStarted(response);
    } on DioException catch (error) {
      final unreachable =
          error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout;
      return unreachable
          ? const PairRequestOffline()
          : const PairRequestFailed();
    } on Object {
      return const PairRequestFailed();
    }
  }

  /// Confirms the scanned Mac session as the signed-in phone (AC2/AC3).
  Future<AuthFailure?> confirmPairing({
    required String sessionId,
    required String code,
    required String platform,
    required String deviceName,
  }) async {
    try {
      await ref
          .read(pairingGatewayProvider)
          .confirm(
            sessionId: sessionId,
            code: code,
            platform: platform,
            deviceName: deviceName,
          );
      return null;
    } on Object catch (error) {
      return mapPairingFailure(error);
    }
  }

  /// Signs this Mac in with the token pair delivered over the pairing channel
  /// (TASK-010 Edit 1): stores only the Mac's own tokens, never credentials.
  ///
  /// Replaces the old local `markComplete()` assumption with the server-backed
  /// check (TASK-013 change 3): the account's completion state comes from
  /// `GET /identity/onboarding-status` and only seeds the offline cache. A
  /// status failure never blocks the sign-in; the router gate fetches again.
  Future<void> acceptPairing(PairingCompletion completion) async {
    await _session.save(
      AuthTokens(
        accessToken: completion.accessToken,
        refreshToken: completion.refreshToken,
      ),
    );
    await _session.savePairedDeviceId(completion.deviceId);
    try {
      final status = await ref
          .read(onboardingGatewayProvider)
          .fetchOnboardingStatus();
      final store = await ref.read(onboardingCompletionStoreProvider.future);
      if (status.completed) {
        await store.markComplete();
      } else {
        await store.markIncomplete();
      }
    } on Object {
      // Never block a completed sign-in on the status check; the server-backed
      // router gate retries it on the next redirect.
    }
    state = const AsyncData(AuthSignedIn());
  }

  /// Handles a realtime `device.revoked`: when this build was signed in by
  /// pairing and the event matches it, clears the session immediately.
  Future<bool> handleDeviceRevoked(String deviceId) async {
    final paired = await _session.pairedDeviceId();
    if (paired == null || paired != deviceId) return false;
    await _clearLocalCache();
    await _session.clear();
    state = const AsyncData(AuthSignedOut());
    return true;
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

  Future<void> _persist(TokenResponse token, {String? email}) async {
    await _session.save(
      AuthTokens(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
      ),
    );
    if (email != null) {
      await _session.saveAccountEmail(email.trim().toLowerCase());
    }
    state = const AsyncData(AuthSignedIn());
  }
}
