/// Second Flutter engine entrypoint for the macOS Menu Bar Popover
/// (TASK-106, Doc 01 §6A.23).
///
/// Runs as its own `MaterialApp` (no go_router) so the popover stays
/// self-contained inside the feature's Allowed PR Scope while following the
/// system theme and locale (Doc 09 v3.7-1).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/macos_menubar_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Entrypoint passed to the second `FlutterViewController` engine.
///
/// `@pragma('vm:entry-point')` keeps it reachable in release AOT builds.
@pragma('vm:entry-point')
void popoverMain() {
  runApp(const ProviderScope(child: MenubarPopoverApp()));
}

/// The popover's MaterialApp shell.
class MenubarPopoverApp extends StatelessWidget {
  /// Creates the app.
  const MenubarPopoverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) =>
          AppLocalizations.of(context).menubarWindowTitle,
      debugShowCheckedModeBanner: false,
      theme: LifeOsTheme.build(Brightness.light),
      darkTheme: LifeOsTheme.build(Brightness.dark),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const MacOsMenubarScreen(),
    );
  }
}
