import Cocoa

/// Reads the active browser URL for Safari, Chrome, Brave and Arc
/// (Doc 02 §2.2-6). The URL is normalised immediately so only the sanitized
/// domain — never a query string — can leave this process.
final class BrowserURLReader: @unchecked Sendable {
  static let shared = BrowserURLReader()

  private let lock = NSLock()
  private var cachedBundleId: String?
  private var cachedDomain: String?

  /// Schedules a main-thread read of the active tab URL for [bundleId].
  ///
  /// `NSAppleScript` is main-thread-only, so the poller's background queue
  /// never calls it directly; the sanitized result is cached for the next
  /// sample (≤5s lag, no blocking, no deadlock with the main thread).
  func refresh(bundleId: String?) {
    guard let bundleId else {
      lock.withLock {
        cachedBundleId = nil
        cachedDomain = nil
      }
      return
    }
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      let domain = self.activeURL(bundleId: bundleId)
        .flatMap { TelemetrySanitizer.normalizeDomain($0) }
      self.lock.withLock {
        self.cachedBundleId = bundleId
        self.cachedDomain = domain
      }
    }
  }

  /// The last sanitized active domain observed for [bundleId], if any.
  func activeDomain(bundleId: String?) -> String? {
    lock.withLock { cachedBundleId == bundleId ? cachedDomain : nil }
  }

  private func activeURL(bundleId: String) -> String? {
    let target: (appName: String, tabExpression: String)
    switch bundleId {
    case "com.apple.Safari":
      target = ("Safari", "URL of current tab of front window")
    case "com.google.Chrome":
      target = ("Google Chrome", "URL of active tab of front window")
    case "com.brave.Browser":
      target = ("Brave Browser", "URL of active tab of front window")
    case "company.thebrowser.Browser":
      target = ("Arc", "URL of active tab of front window")
    default:
      return nil
    }
    let source = "tell application \"\(target.appName)\"\nreturn \(target.tabExpression)\nend tell"
    guard let script = NSAppleScript(source: source) else { return nil }
    var errorInfo: NSDictionary?
    let result = script.executeAndReturnError(&errorInfo)
    if errorInfo != nil { return nil }
    return result.stringValue
  }
}
