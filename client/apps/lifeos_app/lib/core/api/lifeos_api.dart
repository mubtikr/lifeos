import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/dio_client.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lifeos_api.g.dart';

/// Server origin (no `/api/v1`): the generated contract paths already carry
/// the version prefix. Override with
/// `--dart-define=LIFEOS_API_BASE_URL=https://api.example.com`.
const lifeosApiBaseUrl = String.fromEnvironment(
  'LIFEOS_API_BASE_URL',
  defaultValue: 'http://localhost:8080',
);

/// Generated OpenAPI 3.1 client factory (Doc 07 §1.10 — never hand-edited).
ApiClient buildContractClient() => ApiClient(basePath: lifeosApiBaseUrl);

/// Contract endpoints that need no session (login/register/reset/pairing).
@Riverpod(keepAlive: true)
AuthApi authApi(Ref ref) => AuthApi(buildContractClient());

/// Mac-to-iPhone pairing contract (Doc 07 §3.2, §6.1-39).
@Riverpod(keepAlive: true)
DevicesApi devicesApi(Ref ref) => DevicesApi(buildContractClient());

/// Dio transport carrying the Keychain JWT and rotating it on 401.
@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final session = ref.watch(authSessionProvider);
  final client = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl));
  client.interceptors.add(
    JwtRefreshInterceptor(
      session: session,
      refreshToken: refreshViaContract,
      // A revoked refresh clears the Keychain inside the interceptor; rebuild
      // the keep-alive controller so the UI leaves the signed-in state.
      onSignedOut: () => ref.invalidate(authControllerProvider),
    ),
  );
  return client;
}

/// Session-authenticated account operations (export + cascade delete,
/// Doc 06 §5.3-2 / Apple guideline 5.1.1(v)).
class AccountGateway {
  /// Creates the gateway over the authenticated [Dio].
  const AccountGateway(this._dio);

  final Dio _dio;

  /// Fetches the full user data export (secrets excluded by the backend).
  /// Paths carry the `/api/v1` prefix; the Dio base URL is the origin only.
  Future<Object?> exportAllData() async {
    final response = await _dio.get<Object>('/api/v1/account/export');
    return response.data;
  }

  /// Deletes the account and every row it owns (backend cascade).
  Future<void> deleteAccount() => _dio.delete<void>('/api/v1/account');
}

/// Refresh callback backed by the generated contract client (configured host).
Future<AuthTokens?> refreshViaContract(String refreshToken) async {
  final TokenResponse? token;
  try {
    token = await AuthApi(buildContractClient()).authRefresh(
      RefreshRequest(refreshToken: refreshToken),
    );
  } on Object {
    // Revoked/expired refresh (401), transport failure or timeout: the
    // interceptor must sign out, never throw out of onError.
    return null;
  }
  if (token == null) return null;
  return AuthTokens(
    accessToken: token.accessToken,
    refreshToken: token.refreshToken,
  );
}

/// Pairing is a signed-in operation: the authenticated device issues the code
/// (Doc 07 §6.1-39), so it must ride the JWT-bearing Dio, not the anonymous
/// contract client.
class PairingGateway {
  /// Creates the gateway over the authenticated [Dio].
  const PairingGateway(this._dio);

  final Dio _dio;

  /// Issues a single-use 6-digit pairing code.
  Future<PairStartResponse?> start() async {
    final response = await _dio.post<Object>('/api/v1/devices/pair/start');
    return PairStartResponse.fromJson(response.data);
  }
}

/// Authenticated pairing gateway provider.
@Riverpod(keepAlive: true)
PairingGateway pairingGateway(Ref ref) =>
    PairingGateway(ref.watch(dioProvider));

/// Authenticated account gateway provider.
@Riverpod(keepAlive: true)
AccountGateway accountGateway(Ref ref) =>
    AccountGateway(ref.watch(dioProvider));
