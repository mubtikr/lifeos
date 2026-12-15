import Foundation

/// One Drift Interceptor trigger produced by the detector.
struct DriftTrigger: Equatable {
  /// The drifting domain (host without query string), when known.
  let domain: String?
  /// Accumulated drift minutes at trigger time.
  let minutes: Int
  /// True when the trigger fired immediately inside Strict Laser Mode.
  let strictImmediate: Bool
}

/// macOS Drift Interceptor threshold state machine (TASK-107; Doc 01 §6B).
///
/// Accumulates consecutive drift-classified minutes while today's Highlight
/// is incomplete and fires once at ≥10 minutes. Suppressed while a standard
/// Laser session is active; fires immediately during Strict Laser Mode
/// (`deep_lock`) as the local Sanctuary Shield. Any non-drift block, an idle
/// gap, or a manual reset clears the accumulator.
final class DriftDetector {
  /// Minutes of consecutive drift that trigger the banner (Doc 01 §6B).
  static let thresholdMinutes = 10

  /// A gap larger than this between blocks resets the consecutive counter.
  static let maxGapSeconds: TimeInterval = 120

  private let lock = NSLock()
  private var _consecutiveDriftSeconds = 0
  private var currentDomain: String?
  private var fired = false
  private var lastBlockAt: Date?

  /// Mirrored from `laser.sync` (suppresses the standard-mode banner).
  private var laserActive = false

  /// Current Laser mode (`standard|deep_lock|research`).
  private var laserMode: String?

  /// Accumulated consecutive drift seconds (thread-safe read).
  var consecutiveDriftSeconds: Int {
    lock.withLock { _consecutiveDriftSeconds }
  }

  /// Applies a `laser.sync` transition (thread-safe).
  func setLaser(active: Bool, mode: String?) {
    lock.withLock {
      laserActive = active
      laserMode = mode
    }
  }

  /// Feeds one aggregated block; returns a trigger when the banner should show.
  @discardableResult
  func record(
    focusClass: String,
    domain: String?,
    durationSec: Int,
    at: Date = Date()
  ) -> DriftTrigger? {
    lock.withLock {
      recordLocked(focusClass: focusClass, domain: domain, durationSec: durationSec, at: at)
    }
  }

  private func recordLocked(
    focusClass: String,
    domain: String?,
    durationSec: Int,
    at: Date
  ) -> DriftTrigger? {
    if let last = lastBlockAt, at.timeIntervalSince(last) > Self.maxGapSeconds {
      resetAccumulator()
    }
    lastBlockAt = at
    guard focusClass == "drift" else {
      resetAccumulator()
      return nil
    }
    let normalized = Self.normalizedDomain(domain)
    if currentDomain != nil, normalized != currentDomain {
      resetAccumulator()
    }
    currentDomain = normalized
    _consecutiveDriftSeconds += max(0, durationSec)
    if laserActive {
      guard laserMode == "deep_lock" else { return nil }
      if !fired {
        fired = true
        return DriftTrigger(
          domain: normalized,
          minutes: max(1, _consecutiveDriftSeconds / 60),
          strictImmediate: true
        )
      }
      return nil
    }
    guard !fired, _consecutiveDriftSeconds >= Self.thresholdMinutes * 60 else {
      return nil
    }
    fired = true
    return DriftTrigger(
      domain: normalized,
      minutes: _consecutiveDriftSeconds / 60,
      strictImmediate: false
    )
  }

  /// Clears the whole episode (e.g. Highlight completed or user resumed).
  func reset() {
    lock.withLock {
      resetAccumulator()
      lastBlockAt = nil
    }
  }

  /// Caller must already hold `lock`.
  private func resetAccumulator() {
    _consecutiveDriftSeconds = 0
    currentDomain = nil
    fired = false
  }

  /// Lowercased host without scheme/path/`www.` for display + grouping.
  static func normalizedDomain(_ raw: String?) -> String? {
    guard let raw, !raw.trimmingCharacters(in: .whitespaces).isEmpty else {
      return nil
    }
    var host = raw.lowercased()
    if let schemeRange = host.range(of: "://") {
      host = String(host[schemeRange.upperBound...])
    }
    host = String(host.split(separator: "/").first ?? "")
    if let query = host.firstIndex(of: "?") {
      host = String(host[..<query])
    }
    if host.hasPrefix("www.") { host.removeFirst(4) }
    return host.isEmpty ? nil : host
  }
}
