import Cocoa

/// Closes the frontmost browser tab for the Drift Interceptor's 1-click
/// "Close Tab & Resume Highlight" (TASK-107; Doc 01 §6B).
///
/// Uses the same Apple-events temporary exceptions already granted for
/// Safari/Chrome/Brave/Arc URL reading (Runner entitlements).
enum BrowserTabCloser {
  /// Supported browser bundle ids → AppleScript closing the active tab.
  static func script(for bundleId: String) -> String? {
    switch bundleId {
    case "com.apple.Safari":
      return "tell application \"Safari\" to close current tab of front window"
    case "com.google.Chrome":
      return "tell application \"Google Chrome\" to close active tab of front window"
    case "org.chromium.Chromium":
      return "tell application \"Chromium\" to close active tab of front window"
    case "com.brave.Browser":
      return "tell application \"Brave Browser\" to close active tab of front window"
    case "company.thebrowser.Browser":
      return "tell application \"Arc\" to close active tab of front window"
    default:
      return nil
    }
  }

  /// Closes the frontmost browser's active tab; false when unsupported.
  static func closeFrontmostTab() -> Bool {
    guard
      let app = NSWorkspace.shared.frontmostApplication,
      let bundleId = app.bundleIdentifier,
      let script = script(for: bundleId)
    else { return false }
    var error: NSDictionary?
    guard let appleScript = NSAppleScript(source: script) else { return false }
    appleScript.executeAndReturnError(&error)
    return error == nil
  }
}
