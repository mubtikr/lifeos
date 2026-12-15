import Cocoa
import Network

/// The 5-second NSWorkspace + Accessibility poller (TASK-106).
///
/// Zero screenshots, zero keystrokes. Accumulation pauses after 120s without
/// hardware input (`CGEventSourceSecondsSinceLastEventType`), matching
/// Doc 02 §2.2-7. Samples aggregate into 1-minute blocks buffered locally.
final class ActivityPoller: @unchecked Sendable {
  private let buffer: SessionBuffer
  private let flusher: BatchFlusher
  private let queue = DispatchQueue(label: "app.lifeos.telemetry.poller")
  private var samples: [ActivitySample] = []
  private var sampleTimer: DispatchSourceTimer?
  private var flushTimer: DispatchSourceTimer?
  private var pathMonitor: NWPathMonitor?
  private var running = false

  /// Called on the poller queue with each newly aggregated minute batch
  /// (TASK-107 DriftDetector hook).
  var onBlocks: (([TelemetryBlock]) -> Void)?

  init(buffer: SessionBuffer, flusher: BatchFlusher) {
    self.buffer = buffer
    self.flusher = flusher
  }

  deinit {
    stop()
  }

  /// Local-only classifier: focus buckets from Doc 01 §6A.23.
  static func focusClass(bundleId: String?, domain: String?) -> String {
    if let domain = domain?.lowercased() {
      var host = String(domain.split(separator: "/").first ?? "")
      if host.hasPrefix("www.") { host.removeFirst(4) }
      let driftDomains = [
        "youtube.com", "x.com", "twitter.com", "reddit.com",
        "instagram.com", "tiktok.com", "netflix.com",
      ]
      if driftDomains.contains(where: { host == $0 || host.hasSuffix(".\($0)") }) {
        return "drift"
      }
    }
    guard let bundleId else { return "other" }
    let deepWorkApps = [
      "com.apple.dt.Xcode", "com.apple.Terminal", "com.microsoft.VSCode",
      "com.apple.dt.Instruments",
    ]
    if deepWorkApps.contains(bundleId) { return "deep_work" }
    return "work_maintenance"
  }

  /// True after 120 seconds without keyboard or mouse input (Doc 02 §2.2-7).
  static func isIdle() -> Bool {
    let anyEvent = CGEventType(rawValue: UInt32.max) ?? .null
    let seconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyEvent)
    return seconds >= 120
  }

  /// Reads the focused window title through the Accessibility API; called
  /// only when AX is trusted, and the title never leaves this class.
  static func focusedWindowTitle(pid: pid_t) -> String? {
    guard AXIsProcessTrusted() else { return nil }
    let app = AXUIElementCreateApplication(pid)
    var windowValue: CFTypeRef?
    let windowResult = AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &windowValue)
    guard windowResult == .success, let window = windowValue else { return nil }
    var titleValue: CFTypeRef?
    let titleResult = AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &titleValue)
    guard titleResult == .success, let title = titleValue as? String else { return nil }
    return TelemetrySanitizer.sanitizeTitle(title)
  }

  /// Builds one sample for [now], or `nil` while idle (accumulation paused).
  func currentSample(now: Date = Date()) -> ActivitySample? {
    if Self.isIdle() { return nil }
    let front = NSWorkspace.shared.frontmostApplication
    let bundleId = front?.bundleIdentifier
    // Browser reads are scheduled on the main thread (NSAppleScript is not
    // thread-safe); this sample uses the most recent cached sanitized domain.
    BrowserURLReader.shared.refresh(bundleId: bundleId)
    let domain = BrowserURLReader.shared.activeDomain(bundleId: bundleId)
    let title: String? = front.flatMap { Self.focusedWindowTitle(pid: $0.processIdentifier) }
    let focusClass = Self.focusClass(bundleId: bundleId, domain: domain)
    return ActivitySample(
      at: now,
      appBundleId: bundleId,
      sanitizedDomain: domain,
      focusClass: focusClass,
      windowTitle: title
    )
  }

  /// Starts 5-second sampling and 60-second aggregation/flush ticks.
  func start() {
    queue.async {
      guard !self.running else { return }
      self.running = true

      let sampleTimer = DispatchSource.makeTimerSource(queue: self.queue)
      sampleTimer.schedule(deadline: .now() + 5, repeating: 5)
      sampleTimer.setEventHandler { [weak self] in self?.tick() }
      sampleTimer.resume()
      self.sampleTimer = sampleTimer

      let flushTimer = DispatchSource.makeTimerSource(queue: self.queue)
      flushTimer.schedule(deadline: .now() + 60, repeating: 60)
      flushTimer.setEventHandler { [weak self] in
        guard let self else { return }
        // Already on `queue`: never re-enter via `queue.sync`.
        self.drainOnQueue()
        Task { _ = await self.flusher.flush() }
      }
      flushTimer.resume()
      self.flushTimer = flushTimer

      let monitor = NWPathMonitor()
      monitor.pathUpdateHandler = { [weak self] path in
        guard path.status == .satisfied, let self else { return }
        Task { _ = await self.flushAndDrain() }
      }
      monitor.start(queue: self.queue)
      self.pathMonitor = monitor
    }
  }

  /// Stops sampling and timers.
  func stop() {
    queue.sync {
      running = false
      sampleTimer?.cancel()
      sampleTimer = nil
      flushTimer?.cancel()
      flushTimer = nil
      pathMonitor?.cancel()
      pathMonitor = nil
    }
  }

  private func tick() {
    guard let sample = currentSample() else { return }
    samples.append(sample)
  }

  /// Aggregates collected samples into 1-minute blocks and buffers them.
  func drainToBuffer() {
    queue.sync { drainOnQueue() }
  }

  /// Queue-confined drain body; callers must already hold `queue`.
  private func drainOnQueue() {
    guard !samples.isEmpty else { return }
    let deviceId = KeychainSessionReader.deviceId ?? "unknown"
    let blocks = MinuteAggregator.blocks(from: samples, deviceId: deviceId)
    samples.removeAll()
    buffer.append(blocks)
    onBlocks?(blocks)
  }

  /// Drains pending samples then flushes the buffer (network restore / manual).
  func flushAndDrain() async -> [String: Int] {
    drainToBuffer()
    return await flusher.flush()
  }
}
