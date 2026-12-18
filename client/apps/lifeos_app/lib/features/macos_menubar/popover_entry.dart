/// Second Flutter engine entrypoint for the macOS Menu Bar Popover
/// (TASK-106, Doc 01 §6A.23; T-P7-04 second-engine bootstrap).
///
/// Runs as its own `SecondEngineApp` (no go_router) so the popover stays
/// self-contained inside the feature's Allowed PR Scope while following the
/// persisted theme and language choices from Settings before the first frame
/// (Doc 09 v3.7-1, T-W7-03).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/shell/second_engine_app.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/macos_menubar_screen.dart';
import 'package:lifeos_app/features/settings/data/persisted_appearance.dart';
import 'package:material_ui/material_ui.dart';

/// Entrypoint passed to the second `FlutterViewController` engine.
///
/// `@pragma('vm:entry-point')` keeps it reachable in release AOT builds.
@pragma('vm:entry-point')
Future<void> popoverMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appearance = await PersistedAppearance.load();
  runApp(ProviderScope(child: MenubarPopoverApp(appearance: appearance)));
}

/// The popover's MaterialApp shell.
class MenubarPopoverApp extends StatelessWidget {
  /// Creates the app from the persisted Settings choices.
  const MenubarPopoverApp({
    this.appearance = const PersistedAppearance.defaults(),
    super.key,
  });

  /// Theme and language choices resolved before the first frame.
  final PersistedAppearance appearance;

  @override
  Widget build(BuildContext context) {
    return SecondEngineApp(
      appearance: appearance,
      titleFor: (l10n) => l10n.menubarWindowTitle,
      home: const MacOsMenubarScreen(),
    );
  }
}
