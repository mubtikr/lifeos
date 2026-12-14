import Foundation

/// Pure privacy helpers (TASK-106): strip URL query params/fragments and
/// normalise domains before anything is buffered or uploaded. Mirrors the
/// Rust `telemetry::strip_query_params` rule (Doc 02 §2.2-9).
enum TelemetrySanitizer {
  /// Everything from the first `?` or `#` onward is removed.
  static func stripQueryParams(_ raw: String) -> String {
    if let index = raw.firstIndex(where: { $0 == "?" || $0 == "#" }) {
      return String(raw[..<index])
    }
    return raw
  }

  /// Normalises a browser URL/domain into the stored `sanitized_domain`.
  static func normalizeDomain(_ raw: String) -> String? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    var value = stripQueryParams(trimmed)
    for prefix in ["https://", "http://"] where value.lowercased().hasPrefix(prefix) {
      value.removeFirst(prefix.count)
    }
    value = value
      .trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
      .lowercased()
    return value.isEmpty ? nil : value
  }

  /// Window titles stay local and bounded; they are never uploaded.
  static func sanitizeTitle(_ raw: String) -> String {
    String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
  }
}
