import Cocoa
import FlutterMacOS

/// Borderless, non-activating translucent panel for the Drift Interceptor
/// Banner (TASK-107; Doc 01 §6B "calm translucent floating banner").
///
/// T-W4-03: the panel can become key without activating the app so the
/// dismiss control, scroll view and Close Tab & Resume CTA are keyboard- and
/// VoiceOver-reachable, and it is resizable so long Anti-Vision quotes can be
/// read in full (the Dart body scrolls inside it).
final class DriftBannerPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }
}

/// Owns the lazily-created banner Flutter engine and its floating panel.
///
/// The panel hosts the Dart `driftBannerMain` entrypoint as a transparent
/// Flutter view over an `NSVisualEffectView` frosted material, giving the
/// glassmorphism translucent surface with a 1px light border (Doc 01 §3;
/// radius from `LifeOSTokens.radiusSheet`).
final class DriftBannerWindowController: NSObject {
  /// Panel dimensions follow the Dart banner width (360pt) + token padding.
  static let panelSize = NSSize(
    width: LifeOSTokens.driftBannerWidth,
    height: LifeOSTokens.driftBannerHeight
  )

  private var panel: DriftBannerPanel?
  private var engine: FlutterEngine?
  private var viewController: FlutterViewController?

  /// Shows the banner at the top-right of the active screen's visible frame.
  func show() {
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      if self.panel == nil { self.build() }
      guard let panel = self.panel else { return }
      self.position(panel)
      if !panel.isVisible {
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
          context.duration = LifeOSTokens.motionStandardMs / 1000
          panel.animator().alphaValue = 1
        }
      }
    }
  }

  /// Hides the banner.
  func hide() {
    DispatchQueue.main.async { [weak self] in
      guard let panel = self?.panel, panel.isVisible else { return }
      NSAnimationContext.runAnimationGroup(
        { context in
          context.duration = LifeOSTokens.motionStandardMs / 1000
          panel.animator().alphaValue = 0
        },
        completionHandler: { panel.orderOut(nil) }
      )
    }
  }

  /// True while the banner panel is on screen (RunnerTests seam).
  var isVisible: Bool { panel?.isVisible ?? false }

  private func build() {
    let engine = FlutterEngine(
      name: "lifeos.drift.banner",
      project: FlutterDartProject()
    )
    engine.run(withEntrypoint: "driftBannerMain")
    RegisterGeneratedPlugins(registry: engine)
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    controller.view.wantsLayer = true
    controller.view.layer?.backgroundColor = NSColor.clear.cgColor

    let panel = DriftBannerPanel(
      contentRect: NSRect(origin: .zero, size: Self.panelSize),
      styleMask: [.borderless, .nonactivatingPanel, .resizable],
      backing: .buffered,
      defer: false
    )
    panel.minSize = NSSize(
      width: LifeOSTokens.driftBannerWidth,
      height: LifeOSTokens.driftBannerHeight / 2
    )
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.hidesOnDeactivate = false
    panel.isMovableByWindowBackground = true
    panel.level = .floating
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

    // Frosted translucent material + 1px light border (glassmorphism row).
    let effect = NSVisualEffectView(
      frame: NSRect(origin: .zero, size: Self.panelSize)
    )
    effect.material = .hudWindow
    effect.blendingMode = .behindWindow
    effect.state = .active
    effect.wantsLayer = true
    effect.layer?.cornerRadius = LifeOSTokens.radiusSheet
    effect.layer?.masksToBounds = true
    effect.layer?.borderWidth = 1
    effect.layer?.borderColor = NSColor(
      LifeOSTokens.surfacesBorderSubtleLight
    ).withAlphaComponent(LifeOSTokens.driftBannerBorderAlpha).cgColor

    controller.view.frame = effect.bounds
    controller.view.autoresizingMask = [.width, .height]
    effect.addSubview(controller.view)
    panel.contentView = effect

    self.engine = engine
    self.viewController = controller
    self.panel = panel
  }

  private func position(_ panel: NSPanel) {
    let screenFrame =
      NSScreen.main?.visibleFrame
      ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
    let x = screenFrame.maxX - Self.panelSize.width - LifeOSTokens.spaceSm
    let y = screenFrame.maxY - Self.panelSize.height - LifeOSTokens.spaceSm
    panel.setFrameOrigin(NSPoint(x: x, y: y))
  }
}
