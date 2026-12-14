import Foundation
import ServiceManagement

/// Launch-at-login registration (TASK-106 D7): `SMAppService.mainApp` gives
/// the menu-bar-resident app unprivileged LaunchAgent semantics on macOS 13+.
enum LoginService {
  /// Whether the app is registered to launch at login.
  static var isEnabled: Bool {
    if #available(macOS 13.0, *) {
      return SMAppService.mainApp.status == .enabled
    }
    return false
  }

  /// Registers or unregisters launch-at-login.
  static func setEnabled(_ enabled: Bool) throws {
    guard #available(macOS 13.0, *) else { return }
    if enabled {
      try SMAppService.mainApp.register()
    } else {
      try SMAppService.mainApp.unregister()
    }
  }
}
