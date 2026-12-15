import Foundation

/// App Group coordinates shared by the app host and the Focus Shield
/// extensions (Doc 02 §2.2-11, TASK-105).
enum FocusShieldGroup {
  static let identifier = "group.com.lifeos.lifeosApp"
  static let stateKey = "lifeos.focusShield.state.v1"
  static let pendingBypassKey = "lifeos.focusShield.pendingBypass.v1"
}

/// ISO-8601 helpers kept local so Dart `toIso8601String()` values (which carry
/// fractional seconds) and second-precision instants both round-trip — the
/// same convention as `LifeOSWidgetDate`.
enum FocusShieldDate {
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

/// The Laser session modes mirrored from `laser_sessions.mode`
/// (Doc 07 §2, Module 2).
enum FocusShieldMode: String, Sendable {
  case standard
  case deepLock = "deep_lock"
  case research

  static func normalized(_ raw: String) -> String {
    FocusShieldMode(rawValue: raw)?.rawValue ?? FocusShieldMode.standard.rawValue
  }
}

/// One bypass request recorded by the ShieldAction extension when the muted
/// "Emergency 5-Min Unlock" button is pressed. The app drains these and
/// presents the bypass flow so the mandatory reason category is chosen
/// (Doc 01 §5-19, Doc 02 §2.3 channel C).
struct PendingBypassRequest: Codable, Equatable, Sendable {
  var requestedAtIso: String
}

/// The persisted Focus Shield state (App Group JSON).
///
/// Decoding is tolerant: every member defaults so a newer writer never crashes
/// an older extension (Doc 01 §8-3 calm failure, never a raw exception).
struct ShieldState: Codable, Equatable, Sendable {
  static let currentSchemaVersion = 1

  var schemaVersion: Int
  var active: Bool
  var mode: String
  var bundleIds: [String]
  var domains: [String]
  /// Encoded `FamilyActivitySelection` (opaque `ApplicationToken` /
  /// `WebDomainToken` / `ActivityCategoryToken` sets selected via
  /// `FamilyActivityPicker`).
  var selectionData: Data?
  var emergencyUntilIso: String?
  var updatedAtIso: String

  static let idle = ShieldState(
    schemaVersion: currentSchemaVersion,
    active: false,
    mode: FocusShieldMode.standard.rawValue,
    bundleIds: [],
    domains: [],
    selectionData: nil,
    emergencyUntilIso: nil,
    updatedAtIso: ""
  )

  private enum CodingKeys: String, CodingKey {
    case schemaVersion
    case active
    case mode
    case bundleIds
    case domains
    case selectionData
    case emergencyUntilIso
    case updatedAtIso
  }

  init(
    schemaVersion: Int,
    active: Bool,
    mode: String,
    bundleIds: [String],
    domains: [String],
    selectionData: Data?,
    emergencyUntilIso: String?,
    updatedAtIso: String
  ) {
    self.schemaVersion = schemaVersion
    self.active = active
    self.mode = mode
    self.bundleIds = bundleIds
    self.domains = domains
    self.selectionData = selectionData
    self.emergencyUntilIso = emergencyUntilIso
    self.updatedAtIso = updatedAtIso
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    schemaVersion =
      try container.decodeIfPresent(Int.self, forKey: .schemaVersion)
      ?? ShieldState.currentSchemaVersion
    active = try container.decodeIfPresent(Bool.self, forKey: .active) ?? false
    mode =
      try container.decodeIfPresent(String.self, forKey: .mode)
      ?? FocusShieldMode.standard.rawValue
    bundleIds = try container.decodeIfPresent([String].self, forKey: .bundleIds) ?? []
    domains = try container.decodeIfPresent([String].self, forKey: .domains) ?? []
    selectionData = try container.decodeIfPresent(Data.self, forKey: .selectionData)
    emergencyUntilIso = try container.decodeIfPresent(String.self, forKey: .emergencyUntilIso)
    updatedAtIso = try container.decodeIfPresent(String.self, forKey: .updatedAtIso) ?? ""
  }

  /// True while an Emergency pass is still unexpired (shield stays clear).
  func isEmergencyActive(at date: Date) -> Bool {
    guard
      let raw = emergencyUntilIso,
      let until = FocusShieldDate.parse(raw)
    else {
      return false
    }
    return date < until
  }
}

/// App Group-backed storage for the shield state and the pending bypass queue.
///
/// `UserDefaults` is thread-safe but not annotated `Sendable`, so the store
/// stays non-`Sendable` and is created per call site (same convention as
/// `HighlightSnapshotStore`).
struct ShieldStateStore {
  private let defaults: UserDefaults?

  init(suiteName: String = FocusShieldGroup.identifier) {
    defaults = UserDefaults(suiteName: suiteName)
  }

  init(defaults: UserDefaults) {
    self.defaults = defaults
  }

  func read() -> ShieldState {
    guard
      let raw = defaults?.string(forKey: FocusShieldGroup.stateKey),
      let data = raw.data(using: .utf8),
      let decoded = try? JSONDecoder().decode(ShieldState.self, from: data)
    else {
      return .idle
    }
    return decoded
  }

  @discardableResult
  func write(_ state: ShieldState) -> Bool {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard
      let data = try? encoder.encode(state),
      let encoded = String(data: data, encoding: .utf8)
    else {
      return false
    }
    defaults?.set(encoded, forKey: FocusShieldGroup.stateKey)
    return true
  }

  @discardableResult
  func mutate(_ transform: (inout ShieldState) -> Void) -> ShieldState {
    var state = read()
    transform(&state)
    write(state)
    return state
  }

  /// Appends a pending bypass request (recorded by the ShieldAction
  /// extension) without losing earlier queued requests.
  func recordPendingBypassRequest(at date: Date = Date()) {
    var requests = readPendingBypassRequests()
    requests.append(PendingBypassRequest(requestedAtIso: FocusShieldDate.iso(date)))
    writePendingBypassRequests(requests)
  }

  /// Returns the queued bypass requests in order and clears them so the
  /// bypass flow opens exactly once per request.
  func drainPendingBypassRequests() -> [String] {
    let requests = readPendingBypassRequests()
    guard !requests.isEmpty else {
      return []
    }
    writePendingBypassRequests([])
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return requests.compactMap { request in
      guard
        let data = try? encoder.encode(request),
        let json = String(data: data, encoding: .utf8)
      else {
        return nil
      }
      return json
    }
  }

  private func readPendingBypassRequests() -> [PendingBypassRequest] {
    guard
      let raw = defaults?.string(forKey: FocusShieldGroup.pendingBypassKey),
      let data = raw.data(using: .utf8),
      let decoded = try? JSONDecoder().decode([PendingBypassRequest].self, from: data)
    else {
      return []
    }
    return decoded
  }

  private func writePendingBypassRequests(_ requests: [PendingBypassRequest]) {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard
      let data = try? encoder.encode(requests),
      let encoded = String(data: data, encoding: .utf8)
    else {
      return
    }
    defaults?.set(encoded, forKey: FocusShieldGroup.pendingBypassKey)
  }
}
