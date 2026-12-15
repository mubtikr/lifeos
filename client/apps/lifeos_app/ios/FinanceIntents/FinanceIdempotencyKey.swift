import CryptoKit
import Foundation

/// Deterministic Idempotency-Key derivation for finance capture retries
/// (Doc 06 §2.3-5, Doc 07 §3.1-3, TASK-204A).
///
/// The key is a UUID-formatted SHA-256 digest of the canonical event tuple so
/// a retried or offline-replayed capture always presents the same key and the
/// Rust ledger adjusts the balance exactly once.
enum FinanceIdempotencyKey {
  /// Builds the canonical UUID string for one capture event.
  ///
  /// - Parameters:
  ///   - sourceKind: `sms` or `structured` (the wire `source_kind`).
  ///   - identity: sender (SMS) or merchant + card identifier (Apple Pay).
  ///   - material: verbatim SMS body or the structured amount/currency tuple.
  ///   - occurredAt: the event instant; truncated to whole seconds so
  ///     sub-second jitter never changes the key. Nil for an untimed event
  ///     (an SMS capture without a timestamp) so re-invoking the same
  ///     sender + verbatim text stays idempotent.
  static func make(
    sourceKind: String,
    identity: String?,
    material: String,
    occurredAt: Date?
  ) -> String {
    let timeComponent = occurredAt.map(isoSeconds) ?? "untimed"
    let canonical = [
      normalize(sourceKind).lowercased(),
      normalize(identity),
      normalize(material),
      timeComponent,
    ].joined(separator: "\u{1F}")
    let digest = SHA256.hash(data: Data(canonical.utf8))
    var bytes = Array(digest.prefix(16))
    bytes[6] = (bytes[6] & 0x0F) | 0x50
    bytes[8] = (bytes[8] & 0x3F) | 0x80
    let hex = bytes.map { String(format: "%02x", $0) }.joined()
    let part1 = hex.prefix(8)
    let part2 = hex.dropFirst(8).prefix(4)
    let part3 = hex.dropFirst(12).prefix(4)
    let part4 = hex.dropFirst(16).prefix(4)
    let part5 = hex.dropFirst(20).prefix(12)
    return "\(part1)-\(part2)-\(part3)-\(part4)-\(part5)"
  }

  /// ISO-8601 UTC timestamp truncated to whole seconds.
  static func isoSeconds(_ date: Date) -> String {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    let truncated = Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down))
    return formatter.string(from: truncated)
  }

  private static func normalize(_ value: String?) -> String {
    (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
  }
}

/// Date helpers for the wire and queue records (UTC ISO-8601).
enum FinanceCaptureDate {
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
