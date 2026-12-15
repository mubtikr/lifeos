import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart' show PlatformException;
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
  /// Creates the store; [storage] and [legacyStorage] are injectable for
  /// tests.
  AuthSession({
    FlutterSecureStorage? storage,
    FlutterSecureStorage? legacyStorage,
  }) : _primary = storage ?? defaultSecureStorage,
       _legacy = legacyStorage ?? legacySecureStorage;

  /// The secure-storage configuration shared by every [AuthSession] build.
  ///
  /// macOS uses the Data Protection Keychain (`usesDataProtectionKeychain`
  /// defaults to `true`) together with the `keychain-access-groups` entitlement
  /// enabled in both `macos/Runner/DebugProfile.entitlements` and
  /// `Release.entitlements` (flutter_secure_storage's documented macOS/iOS
  /// setup). The legacy login Keychain is ACL-bound to the creating code
  /// signature, so every ad-hoc Flutter rebuild re-prompts; Data Protection
  /// items resolve silently to the app's access group (TASK-012 AC1,
  /// Doc 06 §2.4-7).
  static const defaultSecureStorage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  /// Legacy login-Keychain configuration used when the build has no
  /// `keychain-access-groups` entitlement (ad-hoc/unsigned macOS builds).
  static const legacySecureStorage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.first_unlock,
      usesDataProtectionKeychain: false,
    ),
  );

  static const _keychainProbeKey = 'lifeos.keychain_probe';

  static const _accessKey = 'lifeos.access_token';
  static const _refreshKey = 'lifeos.refresh_token';
  static const _deviceKey = 'lifeos.device_id';
  static const _emailKey = 'lifeos.account_email';
  static const _pairedDeviceKey = 'lifeos.paired_device_id';

  final FlutterSecureStorage _primary;
  final FlutterSecureStorage _legacy;
  FlutterSecureStorage? _active;
  Future<FlutterSecureStorage>? _resolving;

  /// Resolves the Keychain in use for this build.
  ///
  /// Signed macOS builds carry the `keychain-access-groups` entitlement and use
  /// the Data Protection Keychain silently. Ad-hoc/unsigned builds have that
  /// restricted entitlement stripped at build time (Xcode refuses to sign it),
  /// so the first Data Protection write fails with errSecMissingEntitlement
  /// (-34018); the session then falls back to the legacy login Keychain for the
  /// rest of the session (TASK-012).
  Future<FlutterSecureStorage> _storage() {
    final active = _active;
    if (active != null) return Future.value(active);
    return _resolving ??= _resolveStorage().whenComplete(() {
      _resolving = null;
    });
  }

  Future<FlutterSecureStorage> _resolveStorage() async {
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      return _active = _primary;
    }
    try {
      await _primary.write(key: _keychainProbeKey, value: '1');
      await _primary.delete(key: _keychainProbeKey);
      return _active = _primary;
    } on Object catch (error) {
      if (error is PlatformException && _isMissingEntitlement(error)) {
        return _active = _legacy;
      }
      // Another platform/plugin error: keep the primary so the real operation
      // reports it exactly as before.
      return _active = _primary;
    }
  }

  static bool _isMissingEntitlement(PlatformException error) {
    final details = error.details;
    if (details is int && details == -34018) return true;
    final message = error.message ?? '';
    return message.contains('-34018') ||
        message.contains('errSecMissingEntitlement');
  }

  Future<T> _withStorage<T>(
    Future<T> Function(FlutterSecureStorage) op,
  ) async => op(await _storage());

  /// Reads the persisted token pair, or null when signed out.
  Future<AuthTokens?> read() => _withStorage((storage) async {
    final access = await storage.read(key: _accessKey);
    final refresh = await storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return AuthTokens(accessToken: access, refreshToken: refresh);
  });

  /// Persists a rotated token pair.
  Future<void> save(AuthTokens tokens) => _withStorage((storage) async {
    await storage.write(key: _accessKey, value: tokens.accessToken);
    await storage.write(key: _refreshKey, value: tokens.refreshToken);
  });

  /// Remembers the account email so the pairing confirm sheet can show which
  /// account the Mac will be signed in to (TASK-010 Edit 1, anti-phishing).
  Future<void> saveAccountEmail(String email) =>
      _withStorage((storage) => storage.write(key: _emailKey, value: email));

  /// The last known account email, when this device signed in with one.
  Future<String?> accountEmail() =>
      _withStorage((storage) => storage.read(key: _emailKey));

  /// Remembers which device id this build itself was paired as (the Mac), so a
  /// realtime `device.revoked` can be matched to this device.
  Future<void> savePairedDeviceId(String deviceId) => _withStorage(
    (storage) => storage.write(key: _pairedDeviceKey, value: deviceId),
  );

  /// The device id this build was paired as, when it was paired in.
  Future<String?> pairedDeviceId() =>
      _withStorage((storage) => storage.read(key: _pairedDeviceKey));

  /// Stable device identity, generated once per install.
  Future<String> deviceId() => _withStorage((storage) async {
    final existing = await storage.read(key: _deviceKey);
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
    await storage.write(key: _deviceKey, value: id);
    return id;
  });

  /// Removes every credential (sign-out and account deletion, Doc 07 §6.5-54).
  Future<void> clear() => _withStorage((storage) async {
    await storage.delete(key: _accessKey);
    await storage.delete(key: _refreshKey);
    await storage.delete(key: _pairedDeviceKey);
  });

  /// Reads a generic secret from the Keychain (e.g. the database passphrase).
  Future<String?> readSecret(String key) =>
      _withStorage((storage) => storage.read(key: key));

  /// Creates and persists a 256-bit random secret on first use.
  Future<String> createSecret(String key) => _withStorage((storage) async {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final secret = base64UrlEncode(bytes);
    await storage.write(key: key, value: secret);
    return secret;
  });
}

/// Session store provider.
@Riverpod(keepAlive: true)
AuthSession authSession(Ref ref) => AuthSession();
