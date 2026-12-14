@Tags(['golden'])
library;

import 'package:api_client/api.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/permission_pre_prompt.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'golden_shared.dart';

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
      platform: 'macos',
      lastSeenAt: '2026-12-14T18:00:00Z',
    ),
    DeviceListItem(
      deviceId: 'phone-1',
      deviceName: "Hesham's iPhone",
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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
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
              authControllerProvider.overrideWith(_StubAuthController.new),
              lifeOsDatabaseProvider.overrideWith((ref) async => db),
              accountGatewayProvider.overrideWithValue(_FakeGateway()),
              deviceGatewayProvider.overrideWithValue(_FakeDeviceGateway()),
              localAuthGateProvider.overrideWithValue(_NoBiometrics()),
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
