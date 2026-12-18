import Cocoa
import FlutterMacOS

/// Bridge used by the native menu bar to send shell commands to Flutter.
///
/// `TodayNavShell` listens on the same `lifeos/shell_menu` method channel and
/// switches on the method name (`command_palette`, `quick_capture`,
/// `settings`, `tab_today` … `tab_future_self`).
final class ShellMenuBridge {
  static let shared = ShellMenuBridge()

  private var channel: FlutterMethodChannel?

  func attach(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "lifeos/shell_menu",
      binaryMessenger: messenger
    )
  }

  func send(_ method: String) {
    channel?.invokeMethod(method, arguments: nil)
  }
}

class MainFlutterWindow: NSWindow {
  /// T-P7-04: enforced minimum desktop window size (Doc 01 desktop layout).
  static let minimumSize = NSSize(width: 1024, height: 700)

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
    self.minSize = Self.minimumSize
    self.setFrame(windowFrame, display: true)
    // A persisted small frame must not open below the desktop minimum.
    if frame.width < Self.minimumSize.width ||
      frame.height < Self.minimumSize.height {
      var target = frame
      target.size.width = max(frame.width, Self.minimumSize.width)
      target.size.height = max(frame.height, Self.minimumSize.height)
      self.setFrame(target, display: true)
    }

    RegisterGeneratedPlugins(registry: flutterViewController)
    // TASK-106: Pigeon MacTelemetryService host (Doc 07 §3.2-11).
    MacTelemetrySetup.register(messenger: flutterViewController.engine.binaryMessenger)
    // TASK-504A: Pigeon MacSensoryAndMcpService host + stdio tunnel link (Doc 07 §3.2-12).
    McpBridgeSetup.register(messenger: flutterViewController.engine.binaryMessenger)
    // T-P7-04: native menu bar → Flutter shell commands.
    ShellMenuBridge.shared.attach(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}
