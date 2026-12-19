@Tags(['golden'])
library;

import 'package:api_client/api.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/permission_pre_prompt.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/settings_gateway.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'golden_shared.dart';
import 'mcp_hub/mcp_hub_support.dart';
import 'sensory/sensory_support.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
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

class _NoBiometrics extends LocalAuthGate {
  @override
  Future<bool> isBiometricAvailable() async => false;
}

class _FakeGateway implements AccountGateway {
  @override
  Future<void> deleteAccount() async {}

  @override
  Future<Object?> exportAllData() async => {'ok': true};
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

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  setUpAll(loadAppFonts);

  final screens = <String, Widget>{
    'settings': const SettingsScreen(),
    'permission_prompt': const Scaffold(
      body: Padding(
        padding: EdgeInsets.all(LifeOSTokens.spaceMd),
        child: PermissionPrePrompt(
          title: 'Health access',
          body:
              'Readiness uses HealthKit sleep and HRV. Skip it and you can '
              'still rate your energy manually each morning.',
          onEnable: _noop,
          onNotNow: _noop,
          icon: Icons.favorite_border,
        ),
      ),
    ),
    'permission_denied': const Scaffold(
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
  };

  for (final entry in screens.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${entry.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
        final db = LifeOsDatabase(NativeDatabase.memory());
        await tester.pumpWidget(
          goldenApp(
            home: entry.value,
            variant: variant,
            overrides: [
              sensoryGatewayProvider.overrideWithValue(
                FakeSensoryGateway.empty(),
              ),
              authControllerProvider.overrideWith(_StubAuthController.new),
              lifeOsDatabaseProvider.overrideWith((ref) async => db),
              accountGatewayProvider.overrideWithValue(_FakeGateway()),
              settingsGatewayProvider.overrideWithValue(
                _FakeSettingsGateway(),
              ),
              deviceGatewayProvider.overrideWithValue(_FakeDeviceGateway()),
              localAuthGateProvider.overrideWithValue(_NoBiometrics()),
              mcpHubGatewayProvider.overrideWithValue(
                FakeMcpHubGateway.empty(),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${entry.key}_${variant.name}.png'),
        );
      });
    }
  }
}

void _noop() {}
