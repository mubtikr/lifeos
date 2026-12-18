import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/realtime/revocation_watcher.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_bootstrap.dart';
import 'package:lifeos_app/features/horizon/application/horizon_oauth_bootstrap.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Warm the persisted appearance/language before the first frame so the saved
  // choices apply with no flash (TASK-009 context 2). The OS splash window
  // covers this read; `ThemeMode.system` stays the default when nothing is
  // stored (AC 1).
  final container = ProviderContainer();
  try {
    // Bounded: a cache or Keychain that never answers (e.g. a platform plugin
    // still initializing) must never leave the app without a first frame. The
    // provider keeps resolving in the background and the UI rebuilds when it
    // lands; until then the system defaults apply (Doc 01 §8-3).
    await container
        .read(appSettingsProvider.future)
        .timeout(const Duration(seconds: 2));
  } on Object {
    // Includes TimeoutException: launch never waits on the encrypted cache.
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const LifeOsApp(),
    ),
  );
}

/// Root widget: Riverpod scope, theme, localization, typed routing.
class LifeOsApp extends ConsumerStatefulWidget {
  /// Creates the app.
  ///
  /// [brightness] and [locale] force a variant for golden tests; production
  /// launches leave both null so the persisted choices (or the system) win.
  const LifeOsApp({this.brightness, this.locale, super.key});

  /// Forces Obsidian Dark or Warm Paper Light (goldens only).
  final Brightness? brightness;

  /// Forces a locale (golden tests use `ar` for RTL).
  final Locale? locale;

  @override
  ConsumerState<LifeOsApp> createState() => _LifeOsAppState();
}

class _LifeOsAppState extends ConsumerState<LifeOsApp> {
  @override
  Widget build(BuildContext context) {
    // TASK-010 Edit 1: remote revocation reaches a paired Mac in real time;
    // TASK-105: Laser Mode mirrors to the Focus Shield and shield actions
    // open the bypass flow; T-P4-02: Google Calendar OAuth return deep links
    // are intercepted before the router parses them.
    ref
      ..watch(revocationWatcherProvider)
      ..watch(focusShieldBootstrapProvider)
      ..watch(horizonOAuthBootstrapProvider);
    final forced = widget.brightness != null;
    // Golden variants never touch the encrypted cache; production reads the
    // persisted choice (pre-warmed in `main`) and follows the system when the
    // user has not chosen.
    final stored = forced ? null : ref.watch(appSettingsProvider).value;
    final themeMode = forced
        ? widget.brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light
        : stored?.themeMode ?? ThemeMode.system;
    final locale = widget.locale ?? stored?.localePreference.locale;
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      // A real pair, not the same object twice: `ThemeMode.system` must be
      // able to reach both (AC 1).
      theme: LifeOsTheme.build(Brightness.light),
      darkTheme: LifeOsTheme.build(Brightness.dark),
      themeMode: themeMode,
      locale: locale,
      // Flutter resolves the first supported locale when none matches, and the
      // generated list starts with `ar` — an unsupported device language would
      // otherwise open the app in Arabic. Unsupported languages fall back to
      // English; `ar`/`en` devices keep their own language (AC 3).
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (widget.locale != null) return widget.locale;
        final code = deviceLocale?.languageCode;
        if (code != null &&
            supportedLocales.any((locale) => locale.languageCode == code)) {
          return Locale(code);
        }
        return const Locale('en');
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => LifeOsWindowClassScope(
        windowClass: lifeOsWindowClassForWidth(
          MediaQuery.sizeOf(context).width,
        ),
        child: child ?? const SizedBox.shrink(),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
