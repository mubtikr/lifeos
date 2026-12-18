import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sensory/sensory_support.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedOut();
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

/// Simulates an encrypted cache that cannot be read at launch.
class _BrokenAppSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      throw StateError('cache unavailable');
}

Widget _app(LifeOsDatabase db) {
  return ProviderScope(
    overrides: [
      sensoryGatewayProvider.overrideWithValue(
        FakeSensoryGateway.empty(),
      ),
      authControllerProvider.overrideWith(_StubAuthController.new),
      lifeOsDatabaseProvider.overrideWith((ref) async => db),
      localAuthGateProvider.overrideWithValue(_NoBiometrics()),
      accountGatewayProvider.overrideWithValue(_FakeGateway()),
    ],
    child: const LifeOsApp(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('AC 4 — a fresh install opens the introduction, not auth', (
    tester,
  ) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to LifeOS'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
    // Nothing stored yet: the switchers sit on the system defaults.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(themeModeStorageKey), isNull);
    expect(prefs.getString(localeStorageKey), isNull);
  });

  testWidgets(
    'AC 3 — Dark and العربية apply immediately, persist, and survive a restart',
    (tester) async {
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(_app(db));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to LifeOS'), findsOneWidget);

      // Pick Dark: applies on the spot and persists.
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getString(themeModeStorageKey),
        'dark',
      );
      final darkContext = tester.element(find.text('Welcome to LifeOS'));
      expect(Theme.of(darkContext).brightness, Brightness.dark);

      // Pick العربية: the whole introduction flips RTL and persists.
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getString(localeStorageKey),
        'ar',
      );
      final arabicContext = tester.element(find.text('أهلاً بك في LifeOS'));
      expect(Directionality.of(arabicContext), TextDirection.rtl);

      // Get started completes the introduction and lands on auth. The write is
      // fire-and-forget (the CTA never blocks on disk), so let it land.
      await tester.tap(find.text('ابدأ الآن'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      expect(
        (await SharedPreferences.getInstance()).getBool(firstRunStorageKey),
        isTrue,
      );
      expect(find.text('أهلاً بعودتك'), findsOneWidget);

      // Restart with the same cache: no intro, and both choices restored.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(_app(db));
      await tester.pumpAndSettle();

      expect(find.text('أهلاً بك في LifeOS'), findsNothing);
      final restartedContext = tester.element(find.text('أهلاً بعودتك'));
      expect(Theme.of(restartedContext).brightness, Brightness.dark);
      expect(Directionality.of(restartedContext), TextDirection.rtl);
    },
  );

  testWidgets('AC 4 — a completed first run goes straight to auth', (
    tester,
  ) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({firstRunStorageKey: true});

    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to LifeOS'), findsNothing);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('an unreadable cache surfaces the intro error, never a trap', (
    tester,
  ) async {
    // Preferences that cannot be read: the introduction renders its calm
    // error state AND the CTA still advances (state is in memory), so the
    // user is never stranded on a screen that cannot complete.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway.empty(),
          ),
          authControllerProvider.overrideWith(_StubAuthController.new),
          appSettingsProvider.overrideWith(_BrokenAppSettings.new),
          localAuthGateProvider.overrideWithValue(_NoBiometrics()),
          accountGatewayProvider.overrideWithValue(_FakeGateway()),
        ],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to LifeOS'), findsOneWidget);
    expect(find.text('Something went wrong.'), findsOneWidget);

    await tester.ensureVisible(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
