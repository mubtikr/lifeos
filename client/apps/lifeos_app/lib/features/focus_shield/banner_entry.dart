/// Third Flutter engine entrypoint for the macOS Drift Interceptor Banner
/// (TASK-107, Doc 01 §6B; T-W4-03 persisted locale/theme).
///
/// Runs as its own `MaterialApp` (no go_router) so the banner stays
/// self-contained inside the feature's Allowed PR Scope while following the
/// **persisted** theme and locale choices from the shared preference store
/// (`settings.theme_mode` / `settings.locale`, the same keys the main app
/// writes — Doc 09 v3.7-1). The window is transparent so the native
/// `NSVisualEffectView` frosted material shows through (glassmorphism skill
/// row: translucent surface + 1px light border).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Entrypoint passed to the banner `FlutterViewController` engine.
///
/// Warms the persisted appearance/language before the first frame (bounded,
/// with the system defaults as the fallback), exactly like the main app.
@pragma('vm:entry-point')
Future<void> driftBannerMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  try {
    await container
        .read(appSettingsProvider.future)
        .timeout(const Duration(seconds: 2));
  } on Object {
    // Missing preference store: system theme + device locale win.
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DriftBannerApp(),
    ),
  );
}

/// The banner's MaterialApp shell.
class DriftBannerApp extends ConsumerWidget {
  /// Creates the app.
  const DriftBannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stored = ref.watch(appSettingsProvider).value;
    final themeMode = stored?.themeMode ?? ThemeMode.system;
    final persistedLocale = stored?.localePreference.locale;
    return MaterialApp(
      title: 'LifeOS Drift Interceptor',
      debugShowCheckedModeBanner: false,
      theme: LifeOsTheme.build(Brightness.light),
      darkTheme: LifeOsTheme.build(Brightness.dark),
      themeMode: themeMode,
      locale: persistedLocale,
      // Same fallback law as the main app: unsupported device languages fall
      // back to English instead of the first generated locale (`ar`).
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (persistedLocale != null) return persistedLocale;
        final code = deviceLocale?.languageCode;
        if (code != null &&
            supportedLocales.any((locale) => locale.languageCode == code)) {
          return Locale(code);
        }
        return const Locale('en');
      },
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Scaffold(
        backgroundColor: Colors.transparent,
        body: DriftBannerScreen(),
      ),
    );
  }
}
