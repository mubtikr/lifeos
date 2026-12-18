/// Cross-platform external URL launcher seam for the Horizon connector flow.
///
/// The real implementation rides `url_launcher` (external browser / Custom
/// Tab / default browser) and `permission_handler` for the OS app-settings
/// page. The seam exists so tests and goldens can assert what was launched
/// without hitting the platform. URLs are never logged or printed.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as permissions;
import 'package:url_launcher/url_launcher.dart';

/// Opens external URLs and the OS settings page for this app.
abstract interface class ExternalUrlLauncher {
  /// Opens [url] outside the app; returns false when no handler exists.
  ///
  /// Implementations must never log [url] (it is an OAuth consent URL).
  Future<bool> launchExternal(Uri url);

  /// Opens the OS settings page for this app; returns false on failure.
  Future<bool> openAppSettings();
}

/// Production launcher backed by `url_launcher` + `permission_handler`.
class PlatformExternalUrlLauncher implements ExternalUrlLauncher {
  /// Creates the launcher.
  const PlatformExternalUrlLauncher();

  @override
  Future<bool> launchExternal(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await permissions.openAppSettings();
    } on Object {
      return false;
    }
  }
}

/// The live external URL launcher (overridable in tests and goldens).
final externalUrlLauncherProvider = Provider<ExternalUrlLauncher>(
  (ref) => const PlatformExternalUrlLauncher(),
);
