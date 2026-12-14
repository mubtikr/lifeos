import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  // TASK-106 D7: the app is menu-bar-resident; closing the main window must
  // keep the poller, pill and popover alive.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
