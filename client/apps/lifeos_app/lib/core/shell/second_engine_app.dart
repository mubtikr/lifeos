/// Shared root widget for the second/third Flutter engines (macOS menu bar
/// popover + Drift banner, T-P7-04).
///
/// Both engines follow the persisted appearance and language choices from the
/// same `SharedPreferences`-backed `appSettingsProvider` as the main engine
/// (Doc 09 v3.7-1), with the same unsupported-locale fallback to English, and
/// use the generated `AppLocalizations` delegate so no engine surface falls
/// back to raw English mid-locale.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/data/persisted_appearance.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the localized native window title for a secondary engine.
typedef SecondEngineTitleBuilder = String Function(AppLocalizations l10n);

/// Resolves the stored theme mode (`system` when nothing is persisted).
ThemeMode secondEngineThemeMode(AppSettingsState? stored) =>
    stored?.themeMode ?? ThemeMode.system;

/// Resolves the stored locale override (`null` follows the system).
Locale? secondEngineLocale(AppSettingsState? stored) =>
    stored?.localePreference.locale;

/// Locale resolution shared by every engine: `ar`/`en` devices keep their
/// language; anything else falls back to English (never the `ar`-first list).
Locale secondEngineResolveLocale(Locale? deviceLocale, Locale? forced) {
  if (forced != null) return forced;
  final code = deviceLocale?.languageCode;
  if (code != null &&
      AppLocalizations.supportedLocales.any(
        (locale) => locale.languageCode == code,
      )) {
    return Locale(code);
  }
  return const Locale('en');
}

/// The MaterialApp shell for a secondary engine.
class SecondEngineApp extends ConsumerWidget {
  /// Creates the secondary-engine app around [home].
  const SecondEngineApp({
    required this.home,
    this.appearance,
    this.titleFor,
    super.key,
  });

  /// Engine root screen.
  final Widget home;

  /// Pre-loaded appearance snapshot; when set it takes precedence over the
  /// async settings provider so the engine never flashes the wrong theme.
  final PersistedAppearance? appearance;

  /// Localized window title builder (defaults to the app title).
  final SecondEngineTitleBuilder? titleFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stored = ref.watch(appSettingsProvider).value;
    final appearance = this.appearance;
    final themeMode = appearance?.themeMode ?? secondEngineThemeMode(stored);
    final locale = appearance?.locale ?? secondEngineLocale(stored);
    final titleFor = this.titleFor ?? ((l10n) => l10n.appTitle);
    return MaterialApp(
      onGenerateTitle: (context) => titleFor(AppLocalizations.of(context)),
      debugShowCheckedModeBanner: false,
      theme: LifeOsTheme.build(Brightness.light),
      darkTheme: LifeOsTheme.build(Brightness.dark),
      themeMode: themeMode,
      locale: locale,
      localeResolutionCallback: (deviceLocale, supportedLocales) =>
          secondEngineResolveLocale(deviceLocale, locale),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );
  }
}

/// Pre-warms the persisted appearance/language before an engine's first frame.
///
/// Bounded by a short timeout: a slow preference store must never leave a
/// secondary engine without a first frame (the provider keeps resolving and
/// `SecondEngineApp` rebuilds when it lands).
Future<void> warmSecondEngineSettings(ProviderContainer container) async {
  try {
    await container
        .read(appSettingsProvider.future)
        .timeout(const Duration(seconds: 2));
  } on Object {
    // Includes TimeoutException — system defaults apply until it lands.
  }
}
