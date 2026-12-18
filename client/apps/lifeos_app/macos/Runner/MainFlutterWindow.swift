import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    // Branded launch ground (Doc 09 v3.7-2): the Obsidian brand ground
    // (#0E0E10, the same value the icon/splash pipeline bakes into the native
    // assets) so the window never flashes the system grey before Flutter's
    // first frame paints the in-app brand frame.
    self.backgroundColor = NSColor(
      srgbRed: 14.0 / 255.0,
      green: 14.0 / 255.0,
      blue: 16.0 / 255.0,
      alpha: 1
    )
    self.contentViewController = flutterViewController
    // T-W6-02 / Doc 01 §8-10: the Strategy War Room 3-column desk needs a
    // 1024x720 logical minimum; enforce it on launch and on resize so the
    // layout never opens below its supported window size.
    let minimumSize = NSSize(width: 1024, height: 720)
    self.minSize = minimumSize
    let launchFrame = NSRect(
      x: windowFrame.origin.x,
      y: windowFrame.origin.y,
      width: max(windowFrame.width, minimumSize.width),
      height: max(windowFrame.height, minimumSize.height)
    )
    self.setFrame(launchFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    // TASK-106: Pigeon MacTelemetryService host (Doc 07 §3.2-11).
    MacTelemetrySetup.register(messenger: flutterViewController.engine.binaryMessenger)
    // TASK-504A: Pigeon MacSensoryAndMcpService host + stdio tunnel link (Doc 07 §3.2-12).
    McpBridgeSetup.register(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}
