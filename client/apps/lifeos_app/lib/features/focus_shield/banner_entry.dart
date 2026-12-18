/// Third Flutter engine entrypoint for the macOS Drift Interceptor Banner
/// (TASK-107, Doc 01 §6B; T-P7-04 second-engine bootstrap).
///
/// Runs as its own `SecondEngineApp` (no go_router) so the banner stays
/// self-contained inside the feature's Allowed PR Scope while following the
/// persisted theme/locale from shared preferences (Doc 09 v3.7-1). The window
/// is transparent so the native `NSVisualEffectView` frosted material shows
/// through (glassmorphism skill row: translucent surface + 1px light border).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/shell/second_engine_app.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Entrypoint passed to the banner `FlutterViewController` engine.
///
/// `@pragma('vm:entry-point')` keeps it reachable in release AOT builds.
@pragma('vm:entry-point')
Future<void> driftBannerMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  await warmSecondEngineSettings(container);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DriftBannerApp(),
    ),
  );
}

/// The banner's MaterialApp shell.
class DriftBannerApp extends StatelessWidget {
  /// Creates the app.
  const DriftBannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return SecondEngineApp(
      titleFor: (l10n) => l10n.driftBannerWindowTitle,
      home: const Scaffold(
        backgroundColor: Colors.transparent,
        body: DriftBannerScreen(),
      ),
    );
  }
}
