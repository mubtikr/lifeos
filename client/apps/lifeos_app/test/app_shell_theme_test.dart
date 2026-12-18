import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

class _SignedInAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

/// Fixed persisted settings: the test supplies the exact state under review.
class _FixedAppSettings extends AppSettings {
  _FixedAppSettings(this._initial);

  final AppSettingsState _initial;

  @override
  Future<AppSettingsState> build() async => _initial;
}

Widget _app(AppSettingsState settings) {
  return ProviderScope(
    overrides: [
      sensoryGatewayProvider.overrideWithValue(
        FakeSensoryGateway.empty(),
      ),
      authControllerProvider.overrideWith(_SignedInAuthController.new),
      appSettingsProvider.overrideWith(() => _FixedAppSettings(settings)),
      // The real Today face needs the encrypted Drift store, which has no
      // plugin in a host test; the theme assertions only need a stable screen.
      todayHomeProvider.overrideWith(
        () => FakeTodayHome(samplePopulatedDay()),
      ),
      regimenStackControllerProvider.overrideWith(
        () => FixedRegimenStackController(emptyRegimenState()),
      ),
      supervisorProposalsProvider.overrideWith(
        () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
      ),
    ],
    child: const LifeOsApp(),
  );
}

Brightness _renderedBrightness(WidgetTester tester) {
  final context = tester.element(find.byType(Scaffold).first);
  return Theme.of(context).brightness;
}

void main() {
  setUp(() {
    // The Today shell's horizon card reads the persisted city preference.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AC 1 — system mode follows the device light/dark setting', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(_app(const AppSettingsState()));
    await tester.pumpAndSettle();
    expect(_renderedBrightness(tester), Brightness.light);

    // Flip the OS setting: the app must follow with no user action.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(_renderedBrightness(tester), Brightness.dark);
  });

  testWidgets('AC 1 — a stored explicit choice wins over the system', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      _app(const AppSettingsState(themeMode: ThemeMode.light)),
    );
    await tester.pumpAndSettle();
    expect(_renderedBrightness(tester), Brightness.light);
  });

  testWidgets('AC 3/6 — the stored Arabic choice renders the app RTL', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const AppSettingsState(
          themeMode: ThemeMode.dark,
          localePreference: LocalePreference.arabic,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    expect(Directionality.of(context), TextDirection.rtl);
  });
}
