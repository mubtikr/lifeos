@Tags(['golden'])
library;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/permission_pre_prompt.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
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

typedef _Variant = ({
  String name,
  Brightness brightness,
  Locale locale,
  double textScale,
});

const _variants = <_Variant>[
  (
    name: 'dark_en',
    brightness: Brightness.dark,
    locale: Locale('en'),
    textScale: 1,
  ),
  (
    name: 'light_en',
    brightness: Brightness.light,
    locale: Locale('en'),
    textScale: 1,
  ),
  (
    name: 'dark_rtl_ar',
    brightness: Brightness.dark,
    locale: Locale('ar'),
    textScale: 1,
  ),
  (
    name: 'dark_en_t13',
    brightness: Brightness.dark,
    locale: Locale('en'),
    textScale: 1.3,
  ),
  (
    name: 'light_en_t13',
    brightness: Brightness.light,
    locale: Locale('en'),
    textScale: 1.3,
  ),
  (
    name: 'dark_rtl_ar_t13',
    brightness: Brightness.dark,
    locale: Locale('ar'),
    textScale: 1.3,
  ),
];

Widget _wrap(Widget home, _Variant variant) {
  final db = LifeOsDatabase(NativeDatabase.memory());
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(_StubAuthController.new),
      lifeOsDatabaseProvider.overrideWith((ref) async => db),
      accountGatewayProvider.overrideWithValue(_FakeGateway()),
      localAuthGateProvider.overrideWithValue(_NoBiometrics()),
    ],
    child: MaterialApp(
      theme: LifeOsTheme.build(variant.brightness),
      locale: variant.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
      debugShowCheckedModeBanner: false,
    ),
  );
}

void main() {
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
    for (final variant in _variants) {
      testWidgets('golden ${entry.key}_${variant.name}', (tester) async {
        tester.view
          ..physicalSize = const Size(390, 844)
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = variant.textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(_wrap(entry.value, variant));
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
