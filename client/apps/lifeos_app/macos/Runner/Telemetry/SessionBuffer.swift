import Foundation
import SQLite3

/// One aggregated 1-minute activity block buffered locally (Doc 07 §2
/// `activity_sessions`). Only sanitized fields are ever stored or uploaded.
struct TelemetryBlock: Codable, Equatable {
  let clientEventId: String
  let startedAt: String
  let durationSec: Int
  let appBundleId: String?
  let sanitizedDomain: String?
  let focusClass: String
}

/// One 5-second sample produced by the native poller.
struct ActivitySample: Equatable {
  let at: Date
  let appBundleId: String?
  let sanitizedDomain: String?
  let focusClass: String
  /// Local-only, sanitized window title; never persisted or uploaded.
  let windowTitle: String?
}

/// Pure 5-second → 1-minute aggregation (tested by RunnerTests).
enum MinuteAggregator {
  private struct Key: Hashable {
    let minute: Int
    let app: String?
    let domain: String?
    let focusClass: String
  }

  /// Aggregates samples into 1-minute blocks keyed by
  /// (minute, app, domain, focus class). The `client_event_id` is a stable
  /// FNV-1a hash of the key **including [deviceId]**, so replaying a minute
  /// on the same Mac dedups (AC1) while a second Mac on the same account
  /// gets distinct ids and its blocks are never swallowed as duplicates.
  static func blocks(from samples: [ActivitySample], deviceId: String = "unknown") -> [TelemetryBlock] {
    var counts: [Key: Int] = [:]
    for sample in samples {
      let minute = Int(sample.at.timeIntervalSince1970.rounded(.down)) / 60
      let key = Key(
        minute: minute,
        app: sample.appBundleId,
        domain: sample.sanitizedDomain,
        focusClass: sample.focusClass
      )
      counts[key, default: 0] += 1
    }
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    return counts.keys
      .sorted { lhs, rhs in
        if lhs.minute != rhs.minute { return lhs.minute < rhs.minute }
        return (lhs.app ?? "") < (rhs.app ?? "")
      }
      .map { key in
        let started = Date(timeIntervalSince1970: TimeInterval(key.minute * 60))
        let duration = min((counts[key] ?? 0) * 5, 60)
        let seed = "\(deviceId)|\(key.minute)|\(key.app ?? "")|\(key.domain ?? "")|\(key.focusClass)"
        let id = "mac-\(key.minute)-\(String(fnv1a(seed), radix: 16))"
        return TelemetryBlock(
          clientEventId: id,
          startedAt: formatter.string(from: started),
          durationSec: duration,
          appBundleId: key.app,
          sanitizedDomain: key.domain,
          focusClass: key.focusClass
        )
      }
  }

  private static func fnv1a(_ text: String) -> UInt64 {
    var hash: UInt64 = 0xcbf29ce484222325
    for byte in text.utf8 {
      hash ^= UInt64(byte)
      hash = hash &* 0x00000100000001b3
    }
    return hash
  }
}

/// Local SQLite buffer for offline 1-minute blocks (TASK-106 context).
final class SessionBuffer: @unchecked Sendable {
  private let queue = DispatchQueue(label: "app.lifeos.telemetry.buffer")
  private var db: OpaquePointer?
  private let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

  /// Opens (or creates) the buffer at [path], defaulting to Application Support.
  init(path: String? = nil) throws {
    let resolved = try path ?? SessionBuffer.defaultPath()
    if sqlite3_open(resolved, &db) != SQLITE_OK {
      throw NSError(domain: "LifeOSTelemetry", code: 1, userInfo: [NSLocalizedDescriptionKey: "cannot open telemetry buffer"])
    }
    try execute(
      """
      CREATE TABLE IF NOT EXISTS buffered_blocks (
        client_event_id TEXT PRIMARY KEY,
        started_at TEXT NOT NULL,
        duration_sec INTEGER NOT NULL,
        app_bundle_id TEXT,
        sanitized_domain TEXT,
        focus_class TEXT NOT NULL
      );
      """
    )
  }

  deinit {
    if let db { sqlite3_close(db) }
  }

  private static func defaultPath() throws -> String {
    let base = try FileManager.default.url(
      for: .applicationSupportDirectory,
      in: .userDomainMask,
      appropriateFor: nil,
      create: true
    )
    let dir = base.appendingPathComponent("LifeOS", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir.appendingPathComponent("telemetry-buffer.sqlite").path
  }

  private func execute(_ sql: String) throws {
    var errorPointer: UnsafeMutablePointer<CChar>?
    if sqlite3_exec(db, sql, nil, nil, &errorPointer) != SQLITE_OK {
      let message = errorPointer.map { String(cString: $0) } ?? "sqlite error"
      sqlite3_free(errorPointer)
      throw NSError(domain: "LifeOSTelemetry", code: 2, userInfo: [NSLocalizedDescriptionKey: message])
    }
  }

  /// Buffers blocks idempotently (a duplicate `client_event_id` is ignored).
  func append(_ blocks: [TelemetryBlock]) {
    guard !blocks.isEmpty else { return }
    queue.sync {
      let sql = """
        INSERT OR IGNORE INTO buffered_blocks
        (client_event_id, started_at, duration_sec, app_bundle_id, sanitized_domain, focus_class)
        VALUES (?, ?, ?, ?, ?, ?);
        """
      var statement: OpaquePointer?
      guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return }
      defer { sqlite3_finalize(statement) }
      for block in blocks {
        sqlite3_reset(statement)
        sqlite3_bind_text(statement, 1, block.clientEventId, -1, sqliteTransient)
        sqlite3_bind_text(statement, 2, block.startedAt, -1, sqliteTransient)
        sqlite3_bind_int(statement, 3, Int32(block.durationSec))
        bindOptional(statement, 4, block.appBundleId)
        bindOptional(statement, 5, block.sanitizedDomain)
        sqlite3_bind_text(statement, 6, block.focusClass, -1, sqliteTransient)
        sqlite3_step(statement)
      }
    }
  }

  private func bindOptional(_ statement: OpaquePointer?, _ index: Int32, _ value: String?) {
    if let value {
      sqlite3_bind_text(statement, index, value, -1, sqliteTransient)
    } else {
      sqlite3_bind_null(statement, index)
    }
  }

  /// Number of buffered blocks.
  func pendingCount() -> Int {
    queue.sync {
      var statement: OpaquePointer?
      guard sqlite3_prepare_v2(db, "SELECT COUNT(*) FROM buffered_blocks;", -1, &statement, nil) == SQLITE_OK else { return 0 }
      defer { sqlite3_finalize(statement) }
      return sqlite3_step(statement) == SQLITE_ROW ? Int(sqlite3_column_int(statement, 0)) : 0
    }
  }

  /// Oldest buffered blocks first, capped at [limit].
  func allBlocks(limit: Int = 500) -> [TelemetryBlock] {
    queue.sync {
      var result: [TelemetryBlock] = []
      let sql = """
        SELECT client_event_id, started_at, duration_sec, app_bundle_id, sanitized_domain, focus_class
        FROM buffered_blocks ORDER BY started_at ASC, client_event_id ASC LIMIT ?;
        """
      var statement: OpaquePointer?
      guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
      defer { sqlite3_finalize(statement) }
      sqlite3_bind_int(statement, 1, Int32(limit))
      while sqlite3_step(statement) == SQLITE_ROW {
        func text(_ column: Int32) -> String? {
          guard let raw = sqlite3_column_text(statement, column) else { return nil }
          return String(cString: raw)
        }
        result.append(
          TelemetryBlock(
            clientEventId: text(0) ?? "",
            startedAt: text(1) ?? "",
            durationSec: Int(sqlite3_column_int(statement, 2)),
            appBundleId: text(3),
            sanitizedDomain: text(4),
            focusClass: text(5) ?? "other"
          )
        )
      }
      return result
    }
  }

  /// Deletes blocks the server confirmed (persisted or duplicate).
  func remove(ids: [String]) {
    guard !ids.isEmpty else { return }
    queue.sync {
      var statement: OpaquePointer?
      guard sqlite3_prepare_v2(db, "DELETE FROM buffered_blocks WHERE client_event_id = ?;", -1, &statement, nil) == SQLITE_OK else { return }
      defer { sqlite3_finalize(statement) }
      for id in ids {
        sqlite3_reset(statement)
        sqlite3_bind_text(statement, 1, id, -1, sqliteTransient)
        sqlite3_step(statement)
      }
    }
  }
}
