import Cocoa
import FlutterMacOS

/// Pigeon host for `MacTelemetryService` (Doc 07 §3.2-11, TASK-106).
///
/// Owns the native daemon pieces: SQLite buffer, idempotent batch flusher,
/// 5-second poller, Menu Bar pill, 380×520 popover and the Cmd+Shift+Space
/// global hotkey. Idle footprint before the popover engine is created is the
/// poller + buffer + status item (<25MB RAM, <1% CPU target).
final class MacTelemetryServiceHost: NSObject, MacTelemetryService, @unchecked Sendable {
  private let buffer: SessionBuffer?
  private let flusher: BatchFlusher?
  private let poller: ActivityPoller?
  private let statusItem: StatusItemController
  private let popover: PopoverWindowController
  private let driftDetector = DriftDetector()
  private let driftBanner = DriftBannerWindowController()
  private let driftClient = DriftContextClient()
  private let laserWatcher = LaserSyncWatcher()
  private var bannerVisible = false
  private var hotkey: GlobalHotkey?

  override init() {
    let openedBuffer = try? SessionBuffer()
    let batchFlusher = openedBuffer.map { BatchFlusher(buffer: $0) }
    buffer = openedBuffer
    flusher = batchFlusher
    if let openedBuffer, let batchFlusher {
      poller = ActivityPoller(buffer: openedBuffer, flusher: batchFlusher)
    } else {
      poller = nil
    }
    statusItem = StatusItemController()
    popover = PopoverWindowController()
    super.init()
    statusItem.onClick = { [weak self] button in
      self?.popover.toggle(relativeTo: button)
    }
    hotkey = GlobalHotkey { [weak self] in
      guard let self else { return }
      self.popover.show(relativeTo: self.statusItem.button)
    }
    // Both the main engine and the lazily-created popover engine share this
    // single host (TASK-106 D9): the popover's Pigeon calls must reach it.
    popover.registerPigeonHost = { [weak self] messenger in
      guard let self else { return }
      MacTelemetryServiceSetup.setUp(binaryMessenger: messenger, api: self)
    }
    // TASK-107: drift detection feeds the floating Drift Interceptor banner.
    poller?.onBlocks = { [weak self] blocks in
      self?.handle(blocks: blocks)
    }
    // TASK-107: iPhone-initiated Laser transitions reflect on the Mac <2s.
    laserWatcher.onSignal = { [weak self] signal in
      self?.applyLaserSync(signal)
    }
    if let token = KeychainSessionReader.accessToken, !token.isEmpty {
      laserWatcher.start(token: token)
    }
    // The menu-bar daemon is resident: sampling starts with the app.
    poller?.start()
  }

  private func handle(blocks: [TelemetryBlock]) {
    var fired: DriftTrigger?
    for block in blocks {
      let at =
        ISO8601DateFormatter.lifeosFractional.date(from: block.startedAt)
        ?? ISO8601DateFormatter.lifeosPlain.date(from: block.startedAt)
        ?? Date()
      if let trigger = driftDetector.record(
        focusClass: block.focusClass,
        domain: block.sanitizedDomain,
        durationSec: block.durationSec,
        at: at
      ) {
        fired = trigger
      }
    }
    if let trigger = fired {
      presentDriftBanner(trigger)
    } else if blocks.contains(where: { $0.focusClass != "drift" }) {
      DispatchQueue.main.async { [weak self] in
        guard let self, self.bannerVisible else { return }
        self.bannerVisible = false
        self.driftBanner.hide()
      }
    }
  }

  private func presentDriftBanner(_ trigger: DriftTrigger) {
    guard trigger.strictImmediate
      || trigger.minutes >= DriftDetector.thresholdMinutes
    else { return }
    // Doc 01 §6B: show only while today's Highlight is incomplete — the
    // server context is authoritative for completed/absent Highlights.
    Task { [weak self] in
      guard let self else { return }
      let context: DriftContextPayload?
      if let token = KeychainSessionReader.accessToken {
        context = await self.driftClient.fetchContext(token: token)
      } else {
        context = nil
      }
      guard DriftContextPayload.allowsBanner(context) else { return }
      DispatchQueue.main.async {
        self.bannerVisible = true
        self.driftBanner.show()
      }
    }
  }

  private func applyLaserSync(_ signal: LaserSyncSignal) {
    driftDetector.setLaser(active: signal.active, mode: signal.mode)
    if signal.active {
      driftDetector.reset()
    }
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      self.statusItem.applyLaserSync(active: signal.active)
      if signal.active, self.bannerVisible {
        self.bannerVisible = false
        self.driftBanner.hide()
      }
    }
  }

  // MARK: - MacTelemetryService

  func requestAccessibilityPermission() throws -> Bool {
    let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    let options = [promptKey: true] as CFDictionary
    return AXIsProcessTrustedWithOptions(options)
  }

  func startPoller() async throws {
    poller?.start()
  }

  func stopPoller() async throws {
    poller?.stop()
  }

  func flushBufferedSessions() async throws -> [String: Any?] {
    guard let flusher else { return ["persisted": 0, "duplicates": 0] }
    poller?.drainToBuffer()
    let result = await flusher.flush()
    return [
      "persisted": result["persisted"] ?? 0,
      "duplicates": result["duplicates"] ?? 0,
    ]
  }

  func pendingSessionCount() async throws -> Int64 {
    poller?.drainToBuffer()
    return Int64(buffer?.pendingCount() ?? 0)
  }

  func updateSessionToken(token: String, deviceId: String) async throws {
    flusher?.updateToken(token: token, deviceId: deviceId)
    laserWatcher.start(token: token)
  }

  func closeFrontmostBrowserTab() async throws -> Bool {
    BrowserTabCloser.closeFrontmostTab()
  }

  func updateStatusSnapshot(statusJson: String) async throws {
    let snapshot = StatusItemController.parseSnapshot(statusJson)
    DispatchQueue.main.async {
      self.statusItem.update(snapshot: snapshot)
    }
  }

  func showMainWindow() async throws {
    DispatchQueue.main.async {
      NSApp.activate(ignoringOtherApps: true)
      if let mainWindow = NSApp.windows.first(where: { !($0 is NSPanel) }) {
        mainWindow.makeKeyAndOrderFront(nil)
      }
    }
  }
}

extension ISO8601DateFormatter {
  /// Server timestamps may carry fractional seconds.
  static let lifeosFractional: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
  }()

  /// Plain `YYYY-MM-DDTHH:MM:SSZ` timestamps.
  static let lifeosPlain: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
  }()
}
