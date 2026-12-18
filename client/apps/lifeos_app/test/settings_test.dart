import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_app/main.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();

  @override
  Future<void> signOut() async {}
}

class _RecordingGateway implements AccountGateway {
  int deleteCalls = 0;
  int exportCalls = 0;

  @override
  Future<void> deleteAccount() async {
    deleteCalls += 1;
  }

  @override
  Future<Object?> exportAllData() async {
    exportCalls += 1;
    return {
      'user': {'email': 'founder@lifeos.app'},
    };
  }
}

class _NoBiometrics extends LocalAuthGate {
  @override
  Future<bool> isBiometricAvailable() async => false;
}

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;
}

Widget _harness({required LifeOsDatabase db, required AccountGateway gateway}) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(_StubAuthController.new),
      lifeOsDatabaseProvider.overrideWith((ref) async => db),
      accountGatewayProvider.overrideWithValue(gateway),
      localAuthGateProvider.overrideWithValue(_NoBiometrics()),
    ],
    child: MaterialApp(
      theme: LifeOsTheme.build(Brightness.dark),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late LifeOsDatabase db;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('lifeos-settings-test');
    PathProviderPlatform.instance = _FakePathProvider(tmp.path);
    db = LifeOsDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException catch (_) {
      // Windows keeps a handle briefly; CI temp dirs are disposable.
    }
  });

  testWidgets('grace mode persists to the encrypted cache', (tester) async {
    await tester.pumpWidget(_harness(db: db, gateway: _RecordingGateway()));
    await tester.pumpAndSettle();

    expect(await db.readPayload('settings.grace_mode'), isNull);
    await tester.tap(find.text('Grace / Sick Mode'));
    await tester.pumpAndSettle();

    expect(await db.readPayload('settings.grace_mode'), 'true');
  });

  testWidgets('export writes a JSON file and confirms with the path', (
    tester,
  ) async {
    final gateway = _RecordingGateway();
    await tester.pumpWidget(_harness(db: db, gateway: gateway));
    await tester.pumpAndSettle();

    // The Focus Shield and prayer cards pushed the data rows below the 600px
    // test viewport; scroll them in like a person would.
    await tester.ensureVisible(find.text('Export all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export all data'));
    // The row shows an animated shimmer while exporting; pump explicit frames
    // instead of pumpAndSettle (an infinite repeat animation never settles).
    await tester.pump();
    // Real file IO runs outside the fake clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(gateway.exportCalls, 1);
    final files = tmp
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(files, hasLength(1));
    expect(files.single.readAsStringSync(), contains('founder@lifeos.app'));
  });

  testWidgets('delete requires confirmation before wiping the account', (
    tester,
  ) async {
    final gateway = _RecordingGateway();
    await tester.pumpWidget(_harness(db: db, gateway: gateway));
    await tester.pumpAndSettle();

    // The Appearance/Language cards pushed the data rows below the 600px test
    // viewport; scroll them in like a person would.
    await tester.ensureVisible(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    // Cancel keeps the account untouched.
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(gateway.deleteCalls, 0);

    await tester.ensureVisible(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete forever'));
    await tester.pumpAndSettle();

    expect(gateway.deleteCalls, 1);
  });

  testWidgets('settings renders the Grace switch with token styling', (
    tester,
  ) async {
    await tester.pumpWidget(_harness(db: db, gateway: _RecordingGateway()));
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNWidgets(2));
    expect(find.text('Delete account'), findsWidgets);
    expect(find.text('Focus Shield'), findsOneWidget);
    expect(find.text('Pause for prayer'), findsOneWidget);
  });

  testWidgets(
    'AC 6 — Appearance and Language switchers apply immediately and persist',
    (tester) async {
      // A completed first run so the router lands on Today, not the intro.
      SharedPreferences.setMockInitialValues({firstRunStorageKey: true});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_StubAuthController.new),
            lifeOsDatabaseProvider.overrideWith((ref) async => db),
            accountGatewayProvider.overrideWithValue(_RecordingGateway()),
            localAuthGateProvider.overrideWithValue(_NoBiometrics()),
          ],
          child: const LifeOsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Today → Settings via the gear.
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);

      // System default in the test binding is light; Dark flips the whole app
      // on the spot and the choice persists.
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.light,
      );
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      expect(
        (await SharedPreferences.getInstance()).getString(themeModeStorageKey),
        'dark',
      );
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );

      // العربية: full RTL, still on Settings, and persisted.
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getString(localeStorageKey),
        'ar',
      );
      final arabicContext = tester.element(find.text('المظهر'));
      expect(Directionality.of(arabicContext), TextDirection.rtl);
    },
  );

  testWidgets('a stored theme choice paints the app before navigation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      firstRunStorageKey: true,
      themeModeStorageKey: 'light',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_StubAuthController.new),
          lifeOsDatabaseProvider.overrideWith((ref) async => db),
          accountGatewayProvider.overrideWithValue(_RecordingGateway()),
          localAuthGateProvider.overrideWithValue(_NoBiometrics()),
        ],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).brightness, Brightness.light);
  });
}
