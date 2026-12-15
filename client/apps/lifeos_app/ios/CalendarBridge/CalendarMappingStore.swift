import Foundation

/// Durable mapping from a LifeOS ownership tag (`lifeos_event_id`) to the
/// EventKit `eventIdentifier`. EventKit exposes no custom extended-attribute
/// API, so the Ownership Guardrail uses two anchors:
/// 1. this `lifeosEventId -> eventIdentifier` map (idempotent upsert + delete
///    authorization), and
/// 2. a `lifeos_event_id:<id>` marker line appended to the event notes so the
///    tag travels with the event itself.
final class CalendarMappingStore: @unchecked Sendable {
  /// Marker prefix embedded in the event notes.
  static let markerPrefix = "lifeos_event_id:"

  private let defaults: UserDefaults
  private let storageKey: String
  private let lock = NSLock()

  init(
    defaults: UserDefaults = .standard,
    storageKey: String = "lifeos.calendar.event_mapping"
  ) {
    self.defaults = defaults
    self.storageKey = storageKey
  }

  /// Builds the notes payload carrying the ownership marker.
  static func notes(withMarkerFor lifeosEventId: String, originalNotes: String?) -> String {
    let marker = "\(markerPrefix)\(lifeosEventId)"
    let body = originalNotes?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    return body.isEmpty ? marker : "\(body)\n\n\(marker)"
  }

  /// Extracts the LifeOS ownership tag from event notes, when present.
  static func extractLifeosEventId(from notes: String?) -> String? {
    guard let notes else { return nil }
    for line in notes.split(whereSeparator: \.isNewline) {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix(markerPrefix) else { continue }
      let value = trimmed
        .dropFirst(markerPrefix.count)
        .trimmingCharacters(in: .whitespaces)
      if !value.isEmpty {
        return value
      }
    }
    return nil
  }

  /// Returns the EventKit identifier previously mapped to [lifeosEventId].
  func eventIdentifier(for lifeosEventId: String) -> String? {
    lock.lock()
    defer { lock.unlock() }
    return load()[lifeosEventId]
  }

  /// Records (or updates) the EventKit identifier for [lifeosEventId].
  func setEventIdentifier(_ identifier: String, for lifeosEventId: String) {
    lock.lock()
    defer { lock.unlock() }
    var map = load()
    map[lifeosEventId] = identifier
    save(map)
  }

  /// Removes the mapping (used after deletion); returns the removed identifier.
  @discardableResult
  func remove(lifeosEventId: String) -> String? {
    lock.lock()
    defer { lock.unlock() }
    var map = load()
    let removed = map.removeValue(forKey: lifeosEventId)
    if removed != nil {
      save(map)
    }
    return removed
  }

  private func load() -> [String: String] {
    guard
      let data = defaults.data(forKey: storageKey),
      let map = try? JSONDecoder().decode([String: String].self, from: data)
    else {
      return [:]
    }
    return map
  }

  private func save(_ map: [String: String]) {
    guard let data = try? JSONEncoder().encode(map) else { return }
    defaults.set(data, forKey: storageKey)
  }
}
