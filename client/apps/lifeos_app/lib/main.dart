import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_app/today_home_shell.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const ProviderScope(child: LifeOsApp()));
}

/// Root widget: Riverpod scope, theme, localization, typed routing.
class LifeOsApp extends ConsumerStatefulWidget {
  /// Creates the app; [brightness] and [locale] exist for golden variants.
  const LifeOsApp({
    this.brightness = Brightness.dark,
    this.locale,
    super.key,
  });

  /// Obsidian Dark (default) or Warm Paper Light.
  final Brightness brightness;

  /// Forces a locale (golden tests use `ar` for RTL).
  final Locale? locale;

  @override
  ConsumerState<LifeOsApp> createState() => _LifeOsAppState();
}

class _LifeOsAppState extends ConsumerState<LifeOsApp> {
  late final GoRouter _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const TodayHomeShell(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = LifeOsTheme.build(widget.brightness);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: theme,
      darkTheme: theme,
      themeMode: widget.brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      locale: widget.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
