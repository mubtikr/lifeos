import Foundation
import WidgetKit

/// App Group coordinates shared by the app host and the widget extension
/// (Doc 07 §3.2-7, TASK-104).
enum LifeOSWidgetGroup {
  static let identifier = "group.com.lifeos.lifeosApp"
  static let snapshotKey = "lifeos.widget.snapshot.v1"
}

/// ISO-8601 helpers kept local so Dart `toIso8601String()` values (which carry
/// fractional seconds) and second-precision instants both round-trip.
enum LifeOSWidgetDate {
  static func iso(_ date: Date) -> String {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    return formatter.string(from: date)
  }

  static func parse(_ value: String) -> Date? {
    let fractional = ISO8601DateFormatter()
    fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let parsed = fractional.date(from: value) {
      return parsed
    }
    let plain = ISO8601DateFormatter()
    plain.formatOptions = [.withInternetDateTime]
    return plain.date(from: value)
  }
}

/// The snapshot schema v1 shared with Flutter `highlight_snapshot.dart`.
///
/// Decoding is tolerant: unknown members are ignored and every optional
/// member defaults to `nil` so a newer Dart writer never crashes a widget
/// (Doc 01 §8-3 error state → calm empty entry, never a raw failure).
struct HighlightSnapshot: Codable, Equatable, Sendable {
  struct Highlight: Codable, Equatable, Sendable {
    var title: String
    var status: String

    var isCompleted: Bool { status == "completed" }
  }

  struct NextPrayer: Codable, Equatable, Sendable {
    var name: String
    var startsAtIso: String
  }

  struct Laser: Codable, Equatable, Sendable {
    var title: String
    var startedAtIso: String
    var endsAtIso: String
    var paused: Bool?
  }

  struct PendingIntent: Codable, Equatable, Sendable {
    var action: String
    var atIso: String
  }

  static let currentSchemaVersion = 1

  var schemaVersion: Int
  var updatedAtIso: String
  var highlight: Highlight?
  var dayRemainingPercent: Double?
  var nextPrayer: NextPrayer?
  var laser: Laser?
  var pendingIntents: [PendingIntent]?

  static let empty = HighlightSnapshot(
    schemaVersion: currentSchemaVersion,
    updatedAtIso: "",
    highlight: nil,
    dayRemainingPercent: nil,
    nextPrayer: nil,
    laser: nil,
    pendingIntents: nil
  )

  private enum CodingKeys: String, CodingKey {
    case schemaVersion
    case updatedAtIso
    case highlight
    case dayRemainingPercent
    case nextPrayer
    case laser
    case pendingIntents
  }

  init(
    schemaVersion: Int,
    updatedAtIso: String,
    highlight: Highlight?,
    dayRemainingPercent: Double?,
    nextPrayer: NextPrayer?,
    laser: Laser?,
    pendingIntents: [PendingIntent]?
  ) {
    self.schemaVersion = schemaVersion
    self.updatedAtIso = updatedAtIso
    self.highlight = highlight
    self.dayRemainingPercent = dayRemainingPercent
    self.nextPrayer = nextPrayer
    self.laser = laser
    self.pendingIntents = pendingIntents
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    schemaVersion =
      try container.decodeIfPresent(Int.self, forKey: .schemaVersion)
      ?? HighlightSnapshot.currentSchemaVersion
    updatedAtIso =
      try container.decodeIfPresent(String.self, forKey: .updatedAtIso) ?? ""
    highlight = try container.decodeIfPresent(Highlight.self, forKey: .highlight)
    dayRemainingPercent = try container.decodeIfPresent(
      Double.self,
      forKey: .dayRemainingPercent
    )
    nextPrayer = try container.decodeIfPresent(NextPrayer.self, forKey: .nextPrayer)
    laser = try container.decodeIfPresent(Laser.self, forKey: .laser)
    pendingIntents = try container.decodeIfPresent(
      [PendingIntent].self,
      forKey: .pendingIntents
    )
  }
}

/// Widget-facing copy shared by the widgets and the Swift test suite.
enum LifeOSWidgetCopy {
  static let emptyHighlight = "Plan today's Highlight"
  static let statusCompleted = "Completed"
  static let statusLocked = "In progress"
  static let protectingFocusTitle = "Protecting Focus"
  static let pauseButton = "Pause"
  static let completeButton = "Complete"
  static let laserTitle = "Laser Mode"
  static let fastedWindowTitle = "Fasted window"
  static let fastedWindowBody = "Coffee/meal safe in"

  static func protectingFocus(minutes: Int) -> String {
    "Protecting Focus (\(max(0, minutes))m left)"
  }
}

/// App Group-backed snapshot storage (shared by the host and the widgets).
/// `UserDefaults` is thread-safe but not annotated `Sendable`, so the store
/// stays non-`Sendable` and is created per call site.
struct HighlightSnapshotStore {
  private let defaults: UserDefaults?

  init(suiteName: String = LifeOSWidgetGroup.identifier) {
    self.defaults = UserDefaults(suiteName: suiteName)
  }

  init(defaults: UserDefaults) {
    self.defaults = defaults
  }

  func readRawSnapshotJson() -> String? {
    defaults?.string(forKey: LifeOSWidgetGroup.snapshotKey)
  }

  func readSnapshot() -> HighlightSnapshot? {
    guard
      let raw = readRawSnapshotJson(),
      let data = raw.data(using: .utf8)
    else {
      return nil
    }
    return try? JSONDecoder().decode(HighlightSnapshot.self, from: data)
  }

  /// Canonically encodes [snapshot] so identical inputs produce identical
  /// stored bytes (deterministic snapshot updates, AC-2).
  static func encode(_ snapshot: HighlightSnapshot) -> String? {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard let data = try? encoder.encode(snapshot) else {
      return nil
    }
    return String(data: data, encoding: .utf8)
  }

  @discardableResult
  func writeSnapshot(_ snapshot: HighlightSnapshot) -> Bool {
    guard let encoded = HighlightSnapshotStore.encode(snapshot) else {
      return false
    }
    defaults?.set(encoded, forKey: LifeOSWidgetGroup.snapshotKey)
    return true
  }

  /// Validates, canonicalises and stores a Dart-produced snapshot JSON.
  @discardableResult
  func writeSnapshotJson(_ json: String) -> Bool {
    guard
      let data = json.data(using: .utf8),
      let decoded = try? JSONDecoder().decode(HighlightSnapshot.self, from: data),
      decoded.schemaVersion == HighlightSnapshot.currentSchemaVersion
    else {
      return false
    }
    return writeSnapshot(decoded)
  }

  @discardableResult
  func mutateSnapshot(_ transform: (inout HighlightSnapshot) -> Void) -> HighlightSnapshot {
    var snapshot = readSnapshot() ?? .empty
    transform(&snapshot)
    writeSnapshot(snapshot)
    return snapshot
  }

  /// Returns the queued widget-intent actions in order and clears them so a
  /// replay happens exactly once.
  func drainPendingIntents() -> [String] {
    guard
      let snapshot = readSnapshot(),
      let intents = snapshot.pendingIntents,
      !intents.isEmpty
    else {
      return []
    }
    var cleared = snapshot
    cleared.pendingIntents = nil
    writeSnapshot(cleared)
    return intents.map { $0.action }
  }
}

/// Pure widget entry + timeline mapping (WidgetKit + tests share this).
struct HighlightWidgetEntry: TimelineEntry, Equatable, Sendable {
  let date: Date
  let snapshot: HighlightSnapshot?

  var highlight: HighlightSnapshot.Highlight? { snapshot?.highlight }

  var isPopulated: Bool { highlight != nil }

  /// Day remaining percentage clamped to 0…100.
  var clampedPercent: Double {
    guard let value = snapshot?.dayRemainingPercent else {
      return 0
    }
    return min(max(value, 0), 100)
  }

  /// Ring fraction 0…1 for the circular gauge.
  var ringFraction: Double { clampedPercent / 100 }

  var percentText: String { "\(Int(clampedPercent.rounded()))%" }

  var nextPrayerName: String? { snapshot?.nextPrayer?.name }

  var nextPrayerDate: Date? {
    snapshot?.nextPrayer.flatMap { LifeOSWidgetDate.parse($0.startsAtIso) }
  }

  var statusLabel: String {
    guard let highlight else {
      return ""
    }
    return highlight.isCompleted
      ? LifeOSWidgetCopy.statusCompleted
      : LifeOSWidgetCopy.statusLocked
  }

  /// The designed entry for a snapshot at [date]; an absent or unreadable
  /// snapshot yields the calm empty entry.
  static func entry(
    snapshot: HighlightSnapshot?,
    at date: Date
  ) -> HighlightWidgetEntry {
    HighlightWidgetEntry(date: date, snapshot: snapshot)
  }

  /// Timeline dates: now, plus the next prayer start so the countdown rolls
  /// over without waiting for another reload.
  static func timelineDates(
    snapshot: HighlightSnapshot?,
    from date: Date
  ) -> [Date] {
    var dates = [date]
    if
      let prayerDate = snapshot?.nextPrayer.flatMap({
        LifeOSWidgetDate.parse($0.startsAtIso)
      }),
      prayerDate > date
    {
      dates.append(prayerDate)
    }
    return dates
  }
}
