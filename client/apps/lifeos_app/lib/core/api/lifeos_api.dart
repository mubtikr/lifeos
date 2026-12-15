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
  final client = Dio(lifeosRequestOptions(baseUrl: lifeosApiBaseUrl));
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

/// Pre-auth Mac pairing request gateway (TASK-010): the brand-new, signed-out
/// Mac starts a short-lived pairing session with no credentials at all, so it
/// rides a clean anonymous Dio (no JWT interceptor, no Authorization header).
class PairRequestGateway {
  /// Creates the gateway over an anonymous [Dio].
  const PairRequestGateway(this._dio);

  final Dio _dio;

  /// Starts a pairing session and returns its id, code and expiry.
  Future<PairRequestResponse> start({
    required String deviceName,
    required String attestationSecret,
  }) async {
    final response = await _dio.post<Object>(
      '/api/v1/devices/pair/request',
      data: {
        'platform': 'macos',
        'device_name': deviceName,
        'attestation_secret': attestationSecret,
      },
    );
    final parsed = PairRequestResponse.fromJson(response.data);
    if (parsed == null) {
      throw const FormatException('pair request returned no body');
    }
    return parsed;
  }
}

/// Phone-side pairing gateway: the signed-in device approves the scanned
/// Mac session (Doc 07 §6.1-39, TASK-010 AC2/AC3). Rides the JWT-bearing Dio.
class PairingGateway {
  /// Creates the gateway over the authenticated [Dio].
  const PairingGateway(this._dio);

  final Dio _dio;

  /// Confirms the session as the signed-in phone; returns the Mac device that
  /// joined the account. The Mac's tokens travel over its open pairing channel.
  Future<PairConfirmResponse> confirm({
    required String sessionId,
    required String code,
    required String platform,
    required String deviceName,
  }) async {
    final response = await _dio.post<Object>(
      '/api/v1/devices/pair/confirm',
      data: {
        'session_id': sessionId,
        'code': code,
        'platform': platform,
        'device_name': deviceName,
      },
    );
    final parsed = PairConfirmResponse.fromJson(response.data);
    if (parsed == null) {
      throw const FormatException('pair confirm returned no body');
    }
    return parsed;
  }
}

/// Devices registry gateway: tenanted device list + remote revocation
/// (TASK-010 AC3 / Edit 1). Rides the JWT-bearing Dio.
class DeviceGateway {
  /// Creates the gateway over the authenticated [Dio].
  const DeviceGateway(this._dio);

  final Dio _dio;

  /// Lists the account's devices, newest seen first.
  Future<List<DeviceListItem>> list() async {
    final response = await _dio.get<Object>('/api/v1/devices');
    final parsed = DeviceListResponse.fromJson(response.data);
    return parsed?.devices ?? const [];
  }

  /// Signs the device out remotely (kills its sessions + notifies it live).
  Future<void> revoke(String deviceId) async {
    await _dio.post<void>('/api/v1/devices/$deviceId/revoke');
  }
}

/// Session profile gateway: resolves the signed-in account's email when the
/// local session predates the email cache (TASK-010 Edit 1 anti-phishing).
class SessionGateway {
  /// Creates the gateway over the authenticated [Dio].
  const SessionGateway(this._dio);

  final Dio _dio;

  /// `GET /api/v1/auth/me` — the signed-in account's login email, or null.
  Future<String?> accountEmail() async {
    final response = await _dio.get<Object>('/api/v1/auth/me');
    final data = response.data;
    if (data is Map && data['email'] is String) {
      return data['email'] as String;
    }
    return null;
  }
}

/// Authenticated session profile gateway provider.
@Riverpod(keepAlive: true)
SessionGateway sessionGateway(Ref ref) =>
    SessionGateway(ref.watch(dioProvider));

/// Anonymous Dio used only by pre-auth pairing requests.
@Riverpod(keepAlive: true)
PairRequestGateway pairRequestGateway(Ref ref) => PairRequestGateway(
  Dio(
    BaseOptions(
      baseUrl: lifeosApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  ),
);

/// Authenticated pairing gateway provider.
@Riverpod(keepAlive: true)
PairingGateway pairingGateway(Ref ref) =>
    PairingGateway(ref.watch(dioProvider));

/// Authenticated devices registry gateway provider.
@Riverpod(keepAlive: true)
DeviceGateway deviceGateway(Ref ref) => DeviceGateway(ref.watch(dioProvider));

/// Authenticated account gateway provider.
@Riverpod(keepAlive: true)
AccountGateway accountGateway(Ref ref) =>
    AccountGateway(ref.watch(dioProvider));
