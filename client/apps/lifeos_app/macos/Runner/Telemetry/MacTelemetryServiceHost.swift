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
    // The menu-bar daemon is resident: sampling starts with the app.
    poller?.start()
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
