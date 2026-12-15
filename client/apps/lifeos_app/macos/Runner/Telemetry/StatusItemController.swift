import Cocoa
import SwiftUI

/// The Menu Bar pill (Doc 01 §6A.22): `[Gold Dot] 42m · Highlight` during
/// Laser mode, `[Teal Dot] Asr in 28m` in the normal flow. Dot colors come
/// from the generated Swift design tokens — never raw hex values.
final class StatusItemController: NSObject {
  /// The snapshot pushed by Dart (TASK-106 D9).
  struct Snapshot: Equatable {
    var mode: String = "normal"
    var highlightTitle: String?
    var laserStartedAt: Date?
    var nextPrayerNameEn: String?
    var nextPrayerNameAr: String?
    var nextPrayerAt: Date?
  }

  private var statusItem: NSStatusItem?
  private var timer: Timer?
  private var snapshot = Snapshot()
  var onClick: ((NSStatusBarButton?) -> Void)?

  /// The status bar button hosting the pill.
  var button: NSStatusBarButton? { statusItem?.button }

  /// Parses the JSON snapshot pushed over Pigeon.
  static func parseSnapshot(_ json: String) -> Snapshot {
    guard
      let data = json.data(using: .utf8),
      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return Snapshot() }
    let fractional = ISO8601DateFormatter()
    fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    let plain = ISO8601DateFormatter()
    func date(_ key: String) -> Date? {
      guard let raw = object[key] as? String else { return nil }
      return fractional.date(from: raw) ?? plain.date(from: raw)
    }
    return Snapshot(
      mode: object["mode"] as? String ?? "normal",
      highlightTitle: object["highlightTitle"] as? String,
      laserStartedAt: date("laserStartedAt"),
      nextPrayerNameEn: object["nextPrayerNameEn"] as? String,
      nextPrayerNameAr: object["nextPrayerNameAr"] as? String,
      nextPrayerAt: date("nextPrayerAt")
    )
  }

  /// Pure pill text: gold during Laser mode, teal for the next prayer.
  static func pillText(snapshot: Snapshot, now: Date = Date()) -> (text: String, gold: Bool) {
    if snapshot.mode == "laser" {
      let start = snapshot.laserStartedAt ?? now
      let minutes = max(0, Int(now.timeIntervalSince(start) / 60))
      let title = snapshot.highlightTitle.map { String($0.prefix(20)) } ?? ""
      return (title.isEmpty ? "\(minutes)m" : "\(minutes)m · \(title)", true)
    }
    if let at = snapshot.nextPrayerAt, at > now {
      let minutes = max(0, Int((at.timeIntervalSince(now) / 60).rounded(.up)))
      let name = snapshot.nextPrayerNameEn ?? snapshot.nextPrayerNameAr ?? ""
      return ("\(name) in \(minutes)m", false)
    }
    if let title = snapshot.highlightTitle.map({ String($0.prefix(20)) }), !title.isEmpty {
      // Normal flow (no Laser session) always keeps the prayer teal dot.
      return (title, false)
    }
    return ("LifeOS", false)
  }

  /// Meaningful atomic status for VoiceOver (never a bare number).
  static func accessibilityLabel(snapshot: Snapshot, now: Date = Date()) -> String {
    let arabic = Locale.preferredLanguages.first?.hasPrefix("ar") == true
    let title = snapshot.highlightTitle ?? ""
    if snapshot.mode == "laser" {
      let start = snapshot.laserStartedAt ?? now
      let minutes = max(0, Int(now.timeIntervalSince(start) / 60))
      if title.isEmpty {
        return arabic
          ? "وضع الليزر: \(minutes) دقيقة"
          : "Laser mode: \(minutes) minutes"
      }
      return arabic
        ? "وضع الليزر: \(minutes) دقيقة على \(title)"
        : "Laser mode: \(minutes) minutes on \(title)"
    }
    if let at = snapshot.nextPrayerAt, at > now {
      let minutes = max(0, Int((at.timeIntervalSince(now) / 60).rounded(.up)))
      let name = arabic
        ? (snapshot.nextPrayerNameAr ?? snapshot.nextPrayerNameEn ?? "")
        : (snapshot.nextPrayerNameEn ?? "")
      return arabic
        ? "الصلاة القادمة \(name) بعد \(minutes) دقيقة"
        : "Next prayer \(name) in \(minutes) minutes"
    }
    if !title.isEmpty {
      return arabic ? "إنجاز اليوم \(title)" : "Today's Highlight \(title)"
    }
    return "LifeOS"
  }

  /// Creates the status item and starts the per-second countdown refresh.
  override init() {
    super.init()
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.target = self
    item.button?.action = #selector(handleClick)
    item.button?.imagePosition = .imageLeading
    statusItem = item
    render()
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      self?.render()
    }
  }

  deinit {
    timer?.invalidate()
    if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
  }

  /// Replaces the displayed snapshot and re-renders immediately.
  func update(snapshot: Snapshot) {
    self.snapshot = snapshot
    render()
  }

  /// Pure transition applied by [applyLaserSync] (RunnerTests seam).
  static func snapshotAfterLaserSync(
    _ snapshot: Snapshot,
    active: Bool,
    now: Date = Date()
  ) -> Snapshot {
    var next = snapshot
    next.mode = active ? "laser" : "normal"
    if active {
      if next.laserStartedAt == nil { next.laserStartedAt = now }
    } else {
      next.laserStartedAt = nil
    }
    return next
  }

  /// Applies a server-originated `laser.sync` transition to the pill so an
  /// iPhone-initiated start/pause reflects on the Mac in <2s (TASK-107).
  func applyLaserSync(active: Bool, now: Date = Date()) {
    update(snapshot: Self.snapshotAfterLaserSync(snapshot, active: active, now: now))
  }

  @objc private func handleClick() {
    onClick?(statusItem?.button)
  }

  private func render() {
    guard let button = statusItem?.button else { return }
    let now = Date()
    let state = StatusItemController.pillText(snapshot: snapshot, now: now)
    let tokenColor = state.gold
      ? NSColor(LifeOSTokens.pillarHighlight)
      : NSColor(LifeOSTokens.pillarSpiritual)
    button.image = StatusItemController.dotImage(color: tokenColor)
    button.title = " \(state.text)"
    button.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
    button.setAccessibilityLabel(StatusItemController.accessibilityLabel(snapshot: snapshot, now: now))
  }

  private static func dotImage(color: NSColor) -> NSImage {
    let size = NSSize(width: LifeOSTokens.spaceXs, height: LifeOSTokens.spaceXs)
    let image = NSImage(size: size)
    image.lockFocus()
    color.setFill()
    NSBezierPath(ovalIn: NSRect(origin: .zero, size: size)).fill()
    image.unlockFocus()
    image.isTemplate = false
    return image
  }
}
