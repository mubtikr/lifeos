/// Third Flutter engine entrypoint for the macOS Drift Interceptor Banner
/// (TASK-107, Doc 01 §6B).
///
/// Runs as its own `MaterialApp` (no go_router) so the banner stays
/// self-contained inside the feature's Allowed PR Scope while following the
/// system theme and locale (Doc 09 v3.7-1). The window is transparent so the
/// native `NSVisualEffectView` frosted material shows through (glassmorphism
/// skill row: translucent surface + 1px light border).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Entrypoint passed to the banner `FlutterViewController` engine.
///
/// `@pragma('vm:entry-point')` keeps it reachable in release AOT builds.
@pragma('vm:entry-point')
void driftBannerMain() {
  runApp(const ProviderScope(child: DriftBannerApp()));
}

/// The banner's MaterialApp shell.
class DriftBannerApp extends StatelessWidget {
  /// Creates the app.
  const DriftBannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) =>
          AppLocalizations.of(context).driftBannerWindowTitle,
      debugShowCheckedModeBanner: false,
      theme: LifeOsTheme.build(Brightness.light),
      darkTheme: LifeOsTheme.build(Brightness.dark),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const Scaffold(
        backgroundColor: Colors.transparent,
        body: DriftBannerScreen(),
      ),
    );
  }
}
