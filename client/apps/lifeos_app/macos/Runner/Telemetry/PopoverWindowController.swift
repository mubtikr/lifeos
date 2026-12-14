import Cocoa
import FlutterMacOS

/// Non-activating panel that hosts the 380×520 Flutter popover
/// (Doc 01 §6A.23). Esc dismisses it (Doc 01 §8-10-2 macOS law).
final class PopoverPanel: NSPanel {
  override var canBecomeKey: Bool { true }

  override func cancelOperation(_ sender: Any?) {
    orderOut(nil)
  }
}

/// Owns the lazily-created second Flutter engine and the popover panel.
final class PopoverWindowController: NSObject {
  static let width: CGFloat = 380
  static let height: CGFloat = 520

  private var panel: PopoverPanel?
  private var engine: FlutterEngine?
  private var viewController: FlutterViewController?
  private var keyMonitor: Any?
  /// Installs the Pigeon host on the popover engine's messenger (set by the
  /// telemetry host so both engines share one `MacTelemetryService`).
  var registerPigeonHost: ((FlutterBinaryMessenger) -> Void)?

  /// Toggles the panel relative to the status item button.
  func toggle(relativeTo button: NSStatusBarButton?) {
    if let panel, panel.isVisible {
      panel.orderOut(nil)
      return
    }
    show(relativeTo: button)
  }

  /// Shows the panel (creating the second engine on first open).
  func show(relativeTo button: NSStatusBarButton?) {
    if panel == nil { build() }
    guard let panel else { return }
    position(panel, relativeTo: button)
    // Non-activating panel: show without activating the app or stealing the
    // frontmost application's focus.
    panel.makeKeyAndOrderFront(nil)
    if keyMonitor == nil {
      keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) {
        [weak self] event in
        if event.keyCode == 53 {
          self?.hide()
          return nil
        }
        return event
      }
    }
  }

  /// Hides the panel.
  func hide() {
    panel?.orderOut(nil)
  }

  private func build() {
    let engine = FlutterEngine(name: "lifeos.menubar.popover", project: FlutterDartProject())
    engine.run(withEntrypoint: "popoverMain")
    RegisterGeneratedPlugins(registry: engine)
    registerPigeonHost?(engine.binaryMessenger)
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    let panel = PopoverPanel(
      contentRect: NSRect(x: 0, y: 0, width: Self.width, height: Self.height),
      styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    panel.isMovable = false
    panel.hidesOnDeactivate = false
    panel.level = .popUpMenu
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.contentViewController = controller
    self.engine = engine
    self.viewController = controller
    self.panel = panel
  }

  private func position(_ panel: NSPanel, relativeTo button: NSStatusBarButton?) {
    let screenFrame = button?.window?.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
    let anchor = button?.window?.frame ?? NSRect(x: screenFrame.midX, y: screenFrame.maxY - 24, width: 0, height: 0)
    var x = anchor.midX - Self.width / 2
    x = min(max(x, screenFrame.minX + 8), screenFrame.maxX - Self.width - 8)
    let y = anchor.minY - Self.height - 6
    panel.setFrameOrigin(NSPoint(x: x, y: max(y, screenFrame.minY + 8)))
  }
}
