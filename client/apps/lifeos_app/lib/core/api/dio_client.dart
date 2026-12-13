import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';

/// Dio interceptor that attaches the Keychain JWT and rotates it on 401
/// (Doc 06 §3.1-15: JWT refresh interceptor; Doc 07 §3.1-3 headers).
///
/// One refresh attempt per failed request; a second 401 signs the user out so
/// a revoked session can never loop.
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
        : await refreshToken(tokens.refreshToken);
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
      final client = Dio(BaseOptions(baseUrl: retry.baseUrl));
      final retried = await client.fetch<dynamic>(retry);
      handler.resolve(retried);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}

/// Refresh callback backed by the generated contract client.
Future<AuthTokens?> refreshViaContract(String refreshToken) async {
  final token = await AuthApi().authRefresh(
    RefreshRequest(refreshToken: refreshToken),
  );
  if (token == null) return null;
  return AuthTokens(
    accessToken: token.accessToken,
    refreshToken: token.refreshToken,
  );
}
