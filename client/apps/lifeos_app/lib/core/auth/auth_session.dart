import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_session.g.dart';

/// Tokens held for the signed-in session.
class AuthTokens {
  /// Creates a token pair.
  const AuthTokens({required this.accessToken, required this.refreshToken});

  /// Short-lived (15 min) Ed25519 access JWT.
  final String accessToken;

  /// Rotating opaque 30-day refresh token.
  final String refreshToken;

  /// JSON form persisted in the platform Keychain.
  String toJson() =>
      jsonEncode({'access': accessToken, 'refresh': refreshToken});

  /// Parses a persisted pair; returns null on corruption.
  static AuthTokens? tryParse(String? raw) {
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final access = map['access'] as String?;
      final refresh = map['refresh'] as String?;
      if (access == null || refresh == null) return null;
      return AuthTokens(accessToken: access, refreshToken: refresh);
    } on FormatException {
      return null;
    }
  }
}

/// Keychain-backed session store (iOS/macOS Keychain, Doc 06 §2.4-7).
///
/// Access/refresh tokens never touch Drift or plain preferences; only the
/// Keychain holds them. The device id is stable across launches and is sent as
/// `X-Device-Id` (Doc 07 §3.1-3).
class AuthSession {
  /// Creates the store; [storage] is injectable for tests.
  AuthSession({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
            mOptions: MacOsOptions(
              accessibility: KeychainAccessibility.first_unlock,
              // Ad-hoc / unsigned macOS builds cannot use the Data Protection
              // Keychain (it requires a signed keychain-access-group), where
              // writes block; the login Keychain works for sandboxed builds.
              usesDataProtectionKeychain: false,
            ),
          );

  static const _accessKey = 'lifeos.access_token';
  static const _refreshKey = 'lifeos.refresh_token';
  static const _deviceKey = 'lifeos.device_id';
  static const _emailKey = 'lifeos.account_email';
  static const _pairedDeviceKey = 'lifeos.paired_device_id';

  final FlutterSecureStorage _storage;

  /// Reads the persisted token pair, or null when signed out.
  Future<AuthTokens?> read() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return AuthTokens(accessToken: access, refreshToken: refresh);
  }

  /// Persists a rotated token pair.
  Future<void> save(AuthTokens tokens) async {
    await _storage.write(key: _accessKey, value: tokens.accessToken);
    await _storage.write(key: _refreshKey, value: tokens.refreshToken);
  }

  /// Remembers the account email so the pairing confirm sheet can show which
  /// account the Mac will be signed in to (TASK-010 Edit 1, anti-phishing).
  Future<void> saveAccountEmail(String email) async {
    await _storage.write(key: _emailKey, value: email);
  }

  /// The last known account email, when this device signed in with one.
  Future<String?> accountEmail() => _storage.read(key: _emailKey);

  /// Remembers which device id this build itself was paired as (the Mac), so a
  /// realtime `device.revoked` can be matched to this device.
  Future<void> savePairedDeviceId(String deviceId) async {
    await _storage.write(key: _pairedDeviceKey, value: deviceId);
  }

  /// The device id this build was paired as, when it was paired in.
  Future<String?> pairedDeviceId() => _storage.read(key: _pairedDeviceKey);

  /// Stable device identity, generated once per install.
  Future<String> deviceId() async {
    final existing = await _storage.read(key: _deviceKey);
    if (existing != null) return existing;
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // UUID v4 layout
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final id =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
    await _storage.write(key: _deviceKey, value: id);
    return id;
  }

  /// Removes every credential (sign-out and account deletion, Doc 07 §6.5-54).
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _pairedDeviceKey);
  }

  /// Reads a generic secret from the Keychain (e.g. the database passphrase).
  Future<String?> readSecret(String key) => _storage.read(key: key);

  /// Creates and persists a 256-bit random secret on first use.
  Future<String> createSecret(String key) async {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final secret = base64UrlEncode(bytes);
    await _storage.write(key: key, value: secret);
    return secret;
  }
}

/// Session store provider.
@Riverpod(keepAlive: true)
AuthSession authSession(Ref ref) => AuthSession();
