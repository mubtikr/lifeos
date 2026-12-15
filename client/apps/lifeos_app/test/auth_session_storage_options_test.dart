import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';

/// Simulates an ad-hoc macOS build whose restricted Keychain Sharing
/// entitlement was stripped: the Data Protection Keychain write fails with
/// errSecMissingEntitlement (-34018).
class _MissingEntitlementStorage extends FlutterSecureStorage {
  const _MissingEntitlementStorage();

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw PlatformException(
      code: 'Unexpected security result code',
      message: "Code: -34018, Message: A required entitlement isn't present.",
      details: -34018,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('macOS secure storage uses the Data Protection Keychain', () {
    const storage = AuthSession.defaultSecureStorage;
    final mac = storage.mOptions;

    expect(mac, isA<MacOsOptions>());
    // TASK-012 AC1: the legacy login Keychain loops prompts on ad-hoc
    // rebuilds; the Data Protection Keychain resolves silently via the
    // keychain-access-groups entitlement.
    expect((mac as MacOsOptions).usesDataProtectionKeychain, isTrue);
    expect(mac.accessibility, KeychainAccessibility.first_unlock);
    expect(
      storage.iOptions.accessibility,
      KeychainAccessibility.first_unlock,
    );
  });

  test('tokens round-trip through the shared storage configuration', () async {
    final session = AuthSession();
    const tokens = AuthTokens(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    );

    await session.save(tokens);
    final read = await session.read();
    expect(read?.accessToken, 'access-token');
    expect(read?.refreshToken, 'refresh-token');

    final secret = await session.createSecret('lifeos.db_passphrase');
    expect(await session.readSecret('lifeos.db_passphrase'), secret);

    await session.clear();
    expect(await session.read(), isNull);
  });

  test(
    'falls back to the legacy Keychain when the entitlement is missing',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final session = AuthSession(
        storage: const _MissingEntitlementStorage(),
        legacyStorage: const FlutterSecureStorage(),
      );
      const tokens = AuthTokens(
        accessToken: 'legacy-access',
        refreshToken: 'legacy-refresh',
      );

      await session.save(tokens);
      final read = await session.read();
      expect(read?.accessToken, 'legacy-access');
      expect(read?.refreshToken, 'legacy-refresh');

      await session.clear();
      expect(await session.read(), isNull);
    },
  );
}
