import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/shell/second_engine_app.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class _StubSettings extends AppSettings {
  _StubSettings(this.value);

  final AppSettingsState value;

  @override
  Future<AppSettingsState> build() async => value;
}

void main() {
  test('secondEngineResolveLocale keeps supported locales and forces wins', () {
    expect(
      secondEngineResolveLocale(const Locale('ar'), null),
      const Locale('ar'),
    );
    expect(
      secondEngineResolveLocale(const Locale('en'), null),
      const Locale('en'),
    );
    expect(
      secondEngineResolveLocale(const Locale('fr'), null),
      const Locale('en'),
    );
    expect(
      secondEngineResolveLocale(const Locale('en'), const Locale('ar')),
      const Locale('ar'),
    );
    expect(secondEngineResolveLocale(null, null), const Locale('en'));
  });

  test('secondEngineThemeMode and locale follow the persisted settings', () {
    const darkArabic = AppSettingsState(
      themeMode: ThemeMode.dark,
      localePreference: LocalePreference.arabic,
      firstRunComplete: true,
    );
    expect(secondEngineThemeMode(darkArabic), ThemeMode.dark);
    expect(secondEngineLocale(darkArabic), const Locale('ar'));
    expect(secondEngineThemeMode(null), ThemeMode.system);
    expect(secondEngineLocale(null), isNull);
  });

  testWidgets('SecondEngineApp applies persisted theme and locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(
            () => _StubSettings(
              const AppSettingsState(
                themeMode: ThemeMode.dark,
                localePreference: LocalePreference.arabic,
                firstRunComplete: true,
              ),
            ),
          ),
        ],
        child: SecondEngineApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Text(
                '${AppLocalizations.of(context).tabToday}'
                '|${Directionality.of(context).name}',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(app.locale, const Locale('ar'));
    expect(find.text('اليوم|rtl'), findsOneWidget);
  });

  test('warmSecondEngineSettings resolves the persisted state', () async {
    final container = ProviderContainer(
      overrides: [
        appSettingsProvider.overrideWith(
          () => _StubSettings(
            const AppSettingsState(
              themeMode: ThemeMode.light,
              localePreference: LocalePreference.english,
              firstRunComplete: true,
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await warmSecondEngineSettings(container);
    expect(
      container.read(appSettingsProvider).value?.themeMode,
      ThemeMode.light,
    );
    expect(
      container.read(appSettingsProvider).value?.localePreference,
      LocalePreference.english,
    );
  });
}
