/// Second Flutter engine entrypoint for the macOS Menu Bar Popover
/// (TASK-106, Doc 01 §6A.23; T-P7-04 second-engine bootstrap).
///
/// Runs as its own `SecondEngineApp` (no go_router) so the popover stays
/// self-contained inside the feature's Allowed PR Scope while following the
/// persisted theme/locale from shared preferences (Doc 09 v3.7-1).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/shell/second_engine_app.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/macos_menubar_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Entrypoint passed to the second `FlutterViewController` engine.
///
/// `@pragma('vm:entry-point')` keeps it reachable in release AOT builds.
@pragma('vm:entry-point')
Future<void> popoverMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  await warmSecondEngineSettings(container);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MenubarPopoverApp(),
    ),
  );
}

/// The popover's MaterialApp shell.
class MenubarPopoverApp extends StatelessWidget {
  /// Creates the app.
  const MenubarPopoverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const SecondEngineApp(home: MacOsMenubarScreen());
  }
}
