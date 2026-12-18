import 'package:dio/dio.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:material_ui/material_ui.dart';

/// Timeout for every LifeOS HTTP request — connect, send and receive.
///
/// Matches the pre-auth pairing gateway budget (10 s). Without it a stalled
/// socket never errors, so callers never reach an offline/error state
/// (TASK-012 AC3; Doc 01 §8-3).
const lifeosRequestTimeout = Duration(seconds: 10);

/// [BaseOptions] carrying the shared [lifeosRequestTimeout] budget.
///
/// When [locale] is supplied, requests advertise the normalized UI language
/// through `Accept-Language` (en/ar) so structured server problems can be
/// rendered in the same language (T-API-01/03/04 contract).
BaseOptions lifeosRequestOptions({
  required String baseUrl,
  Locale? locale,
}) => BaseOptions(
  baseUrl: baseUrl,
  connectTimeout: lifeosRequestTimeout,
  receiveTimeout: lifeosRequestTimeout,
  sendTimeout: lifeosRequestTimeout,
  headers: {
    if (locale != null) 'Accept-Language': normalizedLanguageCode(locale),
  },
);

/// Dio interceptor that attaches the Keychain JWT and rotates it on 401
/// (Doc 06 §3.1-15: JWT refresh interceptor; Doc 07 §3.1-3 headers).
///
/// Refresh is single-flight: concurrent 401s share one rotation because the
/// refresh token is single-use, and a second rotation would sign the user out.
class JwtRefreshInterceptor extends Interceptor {
  /// Creates the interceptor over [session]; [refreshToken] issues a new pair
  /// and is injectable so tests avoid the network.
  JwtRefreshInterceptor({
    required this.session,
    required this.refreshToken,
    this.onSignedOut,
  });

  /// Keychain-backed session.
  final AuthSession session;

  /// Exchange callback returning a rotated pair, or null when revoked.
  final Future<AuthTokens?> Function(String refreshToken) refreshToken;

  /// Sign-out hook (clears state and routes to /login).
  final void Function()? onSignedOut;

  static const _retriedFlag = 'lifeos.retried';

  Future<AuthTokens?>? _inFlight;

  Future<AuthTokens?> _refreshOnce(String refreshTokenValue) {
    final inFlight = _inFlight;
    if (inFlight != null) return inFlight;
    final future = refreshToken(refreshTokenValue).whenComplete(() {
      _inFlight = null;
    });
    _inFlight = future;
    return future;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final tokens = await session.read();
    if (tokens != null) {
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    options.headers['X-Device-Id'] = await session.deviceId();
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    final alreadyRetried = err.requestOptions.extra[_retriedFlag] == true;
    if (response?.statusCode != 401 || alreadyRetried) {
      handler.next(err);
      return;
    }
    final tokens = await session.read();
    final refreshed = tokens == null
        ? null
        : await _refreshOnce(tokens.refreshToken);
    if (refreshed == null) {
      await session.clear();
      onSignedOut?.call();
      handler.next(err);
      return;
    }
    await session.save(refreshed);
    final retry = err.requestOptions
      ..extra[_retriedFlag] = true
      ..headers['Authorization'] = 'Bearer ${refreshed.accessToken}';
    try {
      final client = Dio(lifeosRequestOptions(baseUrl: retry.baseUrl));
      final retried = await client.fetch<dynamic>(retry);
      handler.resolve(retried);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
