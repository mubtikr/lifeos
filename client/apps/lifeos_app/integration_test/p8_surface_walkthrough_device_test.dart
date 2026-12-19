// Device walkthrough for the P8 surface audit: Settings, first-run intro,
// pairing scanner (permission denied + invalid code) and permission
// preprompts, rendered from the app's own pixels on Android (Genymotion),
// iOS Simulator and macOS (Doc 09 Guard 2) in Dark EN, Light EN and Dark RTL
// AR.
//
// Network, storage and native seams are stubbed through provider overrides so
// the run needs no server; tokens, fonts, widgets and state switches are the
// real shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:api_client/api.dart';
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/core/platform/device_identity.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/domain/pairing_qr.dart';
import 'package:lifeos_app/features/auth/presentation/first_run_screen.dart';
import 'package:lifeos_app/features/auth/presentation/scanner_screen.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/pairing_confirm_sheet.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/permission_pre_prompt.dart';
import 'package:lifeos_app/features/settings/data/settings_gateway.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

GlobalKey _rootKey = GlobalKey();

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

class _NoBiometrics extends LocalAuthGate {
  @override
  Future<bool> isBiometricAvailable() async => false;
}

class _FakeAccountGateway implements AccountGateway {
  @override
  Future<void> deleteAccount() async {}

  @override
  Future<Object?> exportAllData() async => {'ok': true};
}

class _FakeDeviceGateway implements DeviceGateway {
  @override
  Future<List<DeviceListItem>> list() async => [
    DeviceListItem(
      deviceId: 'mac-1',
      deviceName: 'MacBook Pro',
      isCurrent: true,
      platform: 'macos',
      lastSeenAt: '2026-12-14T18:00:00Z',
    ),
    DeviceListItem(
      deviceId: 'phone-1',
      deviceName: "Hesham's iPhone",
      isCurrent: false,
      platform: 'ios',
      lastSeenAt: '2026-12-14T18:05:00Z',
    ),
  ];

  @override
  Future<void> revoke(String deviceId) async {}
}

class _FakeSettingsGateway implements SettingsGateway {
  @override
  Future<String?> fetchAccountEmail() async => 'founder@lifeos.app';

  @override
  Future<List<ManagedDevice>> listDevices() async => const [
    ManagedDevice(
      deviceId: 'mac-1',
      platform: 'macos',
      deviceName: 'MacBook Pro',
      isCurrent: true,
      lastSeenAt: '2026-12-14T18:00:00Z',
    ),
    ManagedDevice(
      deviceId: 'phone-1',
      platform: 'ios',
      deviceName: "Hesham's iPhone",
      lastSeenAt: '2026-12-14T18:05:00Z',
    ),
  ];

  @override
  Future<void> revokeDevice(String deviceId) async {}

  @override
  Future<ManagedDevice> renameDevice(String deviceId, String name) async =>
      ManagedDevice(deviceId: deviceId, platform: 'ios', deviceName: name);

  @override
  Future<bool?> fetchGraceMode() async => false;

  @override
  Future<bool> setGraceMode(bool enabled) async => enabled;

  @override
  Future<bool> fetchPrayerAutoPause() async => false;

  @override
  Future<bool> setPrayerAutoPause(bool enabled) async => enabled;

  @override
  Future<void> setPrayerLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  }) async {}

  @override
  Future<List<ConnectorStatus>> fetchConnectors() async => const [
    ConnectorStatus(
      id: 'google-calendar',
      connected: true,
      accountLabel: 'calendar@lifeos.app',
    ),
    ConnectorStatus(id: 'clickup', connected: false),
  ];

  @override
  Future<String?> connectorAuthorizeUrl(String connectorId) async => null;

  @override
  Future<ClickUpDiscovery> discoverClickUp(String apiToken) async =>
      const ClickUpDiscovery(teams: [], lists: []);

  @override
  Future<String> registerClickUpWorkspace({
    required String apiToken,
    required String teamId,
    required List<String> listIds,
    required String workspaceTag,
    required String pillarKey,
    required String webhookBaseUrl,
    String? displayName,
    String? teamName,
  }) async => 'connector-id';

  @override
  Future<void> syncClickUpWorkspace(String connectorId) async {}

  @override
  Future<void> disconnectClickUpWorkspace(String connectorId) async {}

  @override
  Future<void> disconnectGoogleConnection(String connectorId) async {}

  @override
  Future<void> disconnectConnector(String connectorId) async {}

  @override
  Future<ExportSummary?> fetchExportSummary() async =>
      const ExportSummary(sizeBytes: 48213, records: 148);

  @override
  Future<int?> fetchMemoryCount() async => 12;

  @override
  Future<Object?> exportAllData() async => {'ok': true};
}

class _FixedIdentity implements DeviceIdentity {
  const _FixedIdentity(this.name);
  final String name;

  @override
  Future<String> deviceName() async => name;
}

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final directory = Directory('${Directory.systemTemp.path}/p8_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('P8_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print('P8_B64 $name ${offset ~/ chunk} ${encoded.substring(offset, end)}');
  }
  print('P8_B64_END $name');
}

Widget _app({
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  key: UniqueKey(),
  overrides: overrides.cast(),
  child: RepaintBoundary(
    key: _rootKey,
    child: MaterialApp(
      theme: LifeOsTheme.build(brightness),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
      debugShowCheckedModeBanner: false,
    ),
  ),
);

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  int frames = 12,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: home,
      overrides: overrides,
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester, frames);
  await _capture(name);
}

Future<List<Object>> _signedInOverrides() async => [
  authControllerProvider.overrideWith(_StubAuthController.new),
  lifeOsDatabaseProvider.overrideWith(
    (ref) async => LifeOsDatabase(NativeDatabase.memory()),
  ),
  accountGatewayProvider.overrideWithValue(_FakeAccountGateway()),
  settingsGatewayProvider.overrideWithValue(_FakeSettingsGateway()),
  deviceGatewayProvider.overrideWithValue(_FakeDeviceGateway()),
  localAuthGateProvider.overrideWithValue(_NoBiometrics()),
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('settings, intro, scanner and permission surfaces', (
    tester,
  ) async {
    final settingsOverrides = await _signedInOverrides();
    for (final variant in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('light_en', Brightness.light, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _render(
        tester,
        name: 'settings_${variant.$1}',
        home: const SettingsScreen(),
        overrides: settingsOverrides,
        brightness: variant.$2,
        locale: variant.$3,
      );
    }

    final introOverrides = await _signedInOverrides();
    for (final variant in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('light_en', Brightness.light, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _render(
        tester,
        name: 'intro_${variant.$1}',
        home: const FirstRunScreen(),
        overrides: introOverrides,
        brightness: variant.$2,
        locale: variant.$3,
      );
    }

    for (final variant in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('light_en', Brightness.light, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _render(
        tester,
        name: 'scanner_permission_denied_${variant.$1}',
        home: ScannerScreen(permissionChecker: () async => CameraAccess.denied),
        overrides: [
          authControllerProvider.overrideWith(_StubAuthController.new),
        ],
        brightness: variant.$2,
        locale: variant.$3,
      );

      final expired = PairingQrPayload.encode(
        baseUrl: lifeosApiBaseUrl,
        sessionId: 'sid-1',
        code: '482913',
        expiresAt: DateTime.utc(2026, 12, 14, 11),
        deviceName: 'MacBook Pro',
      );
      _rootKey = GlobalKey();
      await tester.pumpWidget(
        _app(
          home: ScannerScreen(
            permissionChecker: () async => CameraAccess.granted,
            scannerBuilder: (context, onDetect) => TextButton(
              onPressed: () => onDetect(expired),
              child: const Text('scan'),
            ),
          ),
          overrides: [
            authControllerProvider.overrideWith(_StubAuthController.new),
            deviceIdentityProvider.overrideWithValue(
              const _FixedIdentity("Hesham's iPhone"),
            ),
          ],
          brightness: variant.$2,
          locale: variant.$3,
        ),
      );
      await _settle(tester);
      await tester.tap(find.text('scan'));
      await _settle(tester, 6);
      await _capture('scanner_invalid_code_${variant.$1}');
    }

    for (final variant in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _render(
        tester,
        name: 'pairing_confirm_sheet_${variant.$1}',
        home: const Scaffold(
          body: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: PairingConfirmSheet(
              deviceName: 'MacBook Pro',
              accountEmail: 'founder@lifeos.app',
              onConfirm: _noop,
              onCancel: _noop,
            ),
          ),
        ),
        overrides: const [],
        brightness: variant.$2,
        locale: variant.$3,
      );
      await _render(
        tester,
        name: 'permission_prompt_${variant.$1}',
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(LifeOSTokens.spaceMd),
            child: PermissionPrePrompt(
              title: 'Health access',
              body:
                  'Readiness uses HealthKit sleep and HRV. Skip it and you '
                  'can still rate your energy manually each morning.',
              onEnable: _noop,
              onNotNow: _noop,
              icon: Icons.favorite_border,
            ),
          ),
        ),
        overrides: const [],
        brightness: variant.$2,
        locale: variant.$3,
      );
      await _render(
        tester,
        name: 'permission_denied_${variant.$1}',
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(LifeOSTokens.spaceMd),
            child: DeniedStateRecoveryBanner(
              title: 'Notifications are off',
              fallbackNote:
                  'Prayer anchors and Highlight nudges stay silent. '
                  'Everything else keeps working.',
            ),
          ),
        ),
        overrides: const [],
        brightness: variant.$2,
        locale: variant.$3,
      );
    }
  });
}

void _noop() {}
