import Foundation
import SQLite3

/// App Group SQLite queue for offline captures and review-notification actions
/// (Doc 03 §4.2, Doc 06 §2.3-5, TASK-204A).
///
/// The database lives in the shared App Group container
/// (`group.com.lifeos.lifeosApp`) so a Personal Automation AppIntent run and
/// the foreground app drain the same ordered queue. Captures are keyed by
/// their deterministic Idempotency-Key (`INSERT OR IGNORE`) so re-running an
/// intent never duplicates a queued event.
final class FinanceCaptureQueue: @unchecked Sendable {
  enum QueueError: Error, Equatable {
    case openFailed(String)
    case sqlite(String)
  }

  struct PendingCapture: Codable, Equatable, Sendable {
    var idempotencyKey: String
    var source: String
    var eventJson: String
    var sender: String?
    var createdAtIso: String
    var attempts: Int = 0
    var lastError: String?
  }

  static let groupIdentifier = "group.com.lifeos.lifeosApp"
  static let fileName = "finance_capture_queue.sqlite"

  /// Location of the queue inside the shared App Group container.
  static func defaultURL(fileManager: FileManager = .default) -> URL? {
    fileManager
      .containerURL(forSecurityApplicationGroupIdentifier: groupIdentifier)?
      .appendingPathComponent(fileName)
  }

  private let lock = NSLock()
  private var db: OpaquePointer?

  convenience init(url: URL) throws {
    try self.init(path: url.path)
  }

  /// In-memory queue used when the App Group container is unavailable (tests,
  /// misconfigured builds) so capture never crashes.
  static func inMemory() throws -> FinanceCaptureQueue {
    try FinanceCaptureQueue(path: ":memory:")
  }

  /// App Group queue when available, else an in-memory queue, else a closed
  /// no-op queue — capture must never crash the host process.
  static func bestEffortDefault() -> FinanceCaptureQueue {
    if let url = defaultURL(), let opened = try? FinanceCaptureQueue(url: url) {
      return opened
    }
    if let memory = try? FinanceCaptureQueue(path: ":memory:") {
      return memory
    }
    return FinanceCaptureQueue()
  }

  private init() {
    db = nil
  }

  init(path: String) throws {
    var handle: OpaquePointer?
    let status = sqlite3_open_v2(
      path,
      &handle,
      SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX,
      nil
    )
    guard status == SQLITE_OK, let opened = handle else {
      let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "unable to open \(path)"
      if let handle {
        sqlite3_close(handle)
      }
      throw QueueError.openFailed(message)
    }
    db = opened
    try migrate()
  }

  deinit {
    if let db {
      sqlite3_close(db)
    }
  }

  // MARK: - Captures

  /// Inserts a pending capture idempotently on its Idempotency-Key.
  func enqueue(_ capture: PendingCapture) throws {
    try withLock {
      let sql = """
        INSERT OR IGNORE INTO pending_captures
          (idempotency_key, source, event_json, sender, created_at_iso, attempts, last_error)
        VALUES (?, ?, ?, ?, ?, ?, ?);
        """
      let statement = try prepare(sql)
      defer { sqlite3_finalize(statement) }
      bindText(statement, 1, capture.idempotencyKey)
      bindText(statement, 2, capture.source)
      bindText(statement, 3, capture.eventJson)
      bindOptionalText(statement, 4, capture.sender)
      bindText(statement, 5, capture.createdAtIso)
      sqlite3_bind_int64(statement, 6, Int64(capture.attempts))
      bindOptionalText(statement, 7, capture.lastError)
      guard sqlite3_step(statement) == SQLITE_DONE else {
        throw QueueError.sqlite(errorMessage())
      }
    }
  }

  func pendingCaptures() throws -> [PendingCapture] {
    try withLock {
      let sql = """
        SELECT idempotency_key, source, event_json, sender, created_at_iso, attempts, last_error
        FROM pending_captures
        ORDER BY id ASC;
        """
      let statement = try prepare(sql)
      defer { sqlite3_finalize(statement) }
      var rows: [PendingCapture] = []
      while sqlite3_step(statement) == SQLITE_ROW {
        rows.append(
          PendingCapture(
            idempotencyKey: columnText(statement, 0),
            source: columnText(statement, 1),
            eventJson: columnText(statement, 2),
            sender: columnOptionalText(statement, 3),
            createdAtIso: columnText(statement, 4),
            attempts: Int(sqlite3_column_int64(statement, 5)),
            lastError: columnOptionalText(statement, 6)
          )
        )
      }
      return rows
    }
  }

  func remove(idempotencyKey: String) throws {
    try withLock {
      let statement = try prepare("DELETE FROM pending_captures WHERE idempotency_key = ?;")
      defer { sqlite3_finalize(statement) }
      bindText(statement, 1, idempotencyKey)
      guard sqlite3_step(statement) == SQLITE_DONE else {
        throw QueueError.sqlite(errorMessage())
      }
    }
  }

  func recordFailure(idempotencyKey: String, error: String) throws {
    try withLock {
      let sql = """
        UPDATE pending_captures
        SET attempts = attempts + 1, last_error = ?
        WHERE idempotency_key = ?;
        """
      let statement = try prepare(sql)
      defer { sqlite3_finalize(statement) }
      bindText(statement, 1, error)
      bindText(statement, 2, idempotencyKey)
      guard sqlite3_step(statement) == SQLITE_DONE else {
        throw QueueError.sqlite(errorMessage())
      }
    }
  }

  // MARK: - Review actions

  /// Records a Confirm/Edit notification action for the Flutter consumer.
  func appendEvent(_ json: String, createdAtIso: String = FinanceCaptureDate.iso(Date())) throws {
    try withLock {
      let statement = try prepare(
        "INSERT INTO pending_events (event_json, created_at_iso) VALUES (?, ?);"
      )
      defer { sqlite3_finalize(statement) }
      bindText(statement, 1, json)
      bindText(statement, 2, createdAtIso)
      guard sqlite3_step(statement) == SQLITE_DONE else {
        throw QueueError.sqlite(errorMessage())
      }
    }
  }

  /// Returns every queued review action and clears the table atomically.
  func drainEvents() throws -> [String] {
    try withLock {
      try executeLocked("BEGIN IMMEDIATE;")
      do {
        let select = try prepare("SELECT event_json FROM pending_events ORDER BY id ASC;")
        var events: [String] = []
        while sqlite3_step(select) == SQLITE_ROW {
          events.append(columnText(select, 0))
        }
        sqlite3_finalize(select)
        if !events.isEmpty {
          try executeLocked("DELETE FROM pending_events;")
        }
        try executeLocked("COMMIT;")
        return events
      } catch {
        try? executeLocked("ROLLBACK;")
        throw error
      }
    }
  }

  // MARK: - SQLite plumbing

  private func migrate() throws {
    try withLock {
      try executeLocked("PRAGMA busy_timeout=5000;")
      try executeLocked("PRAGMA journal_mode=WAL;")
      try executeLocked("""
        CREATE TABLE IF NOT EXISTS pending_captures (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          idempotency_key TEXT NOT NULL UNIQUE,
          source TEXT NOT NULL,
          event_json TEXT NOT NULL,
          sender TEXT,
          created_at_iso TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          last_error TEXT
        );
        """)
      try executeLocked("""
        CREATE TABLE IF NOT EXISTS pending_events (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_json TEXT NOT NULL,
          created_at_iso TEXT NOT NULL
        );
        """)
    }
  }

  private func withLock<T>(_ body: () throws -> T) rethrows -> T {
    lock.lock()
    defer { lock.unlock() }
    return try body()
  }

  private func executeLocked(_ sql: String) throws {
    guard let db else { throw QueueError.sqlite("database closed") }
    var errorPointer: UnsafeMutablePointer<CChar>?
    let status = sqlite3_exec(db, sql, nil, nil, &errorPointer)
    guard status == SQLITE_OK else {
      let message = errorPointer.map { String(cString: $0) } ?? errorMessage()
      sqlite3_free(errorPointer)
      throw QueueError.sqlite(message)
    }
  }

  private func prepare(_ sql: String) throws -> OpaquePointer {
    guard let db else { throw QueueError.sqlite("database closed") }
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
      throw QueueError.sqlite(errorMessage())
    }
    return statement
  }

  private func errorMessage() -> String {
    guard let db else { return "database closed" }
    return String(cString: sqlite3_errmsg(db))
  }

  private func bindText(_ statement: OpaquePointer, _ index: Int32, _ value: String) {
    sqlite3_bind_text(statement, index, value, -1, Self.transientDestructor)
  }

  private func bindOptionalText(_ statement: OpaquePointer, _ index: Int32, _ value: String?) {
    if let value {
      bindText(statement, index, value)
    } else {
      sqlite3_bind_null(statement, index)
    }
  }

  private func columnText(_ statement: OpaquePointer, _ index: Int32) -> String {
    guard let pointer = sqlite3_column_text(statement, index) else { return "" }
    return String(cString: pointer)
  }

  private func columnOptionalText(_ statement: OpaquePointer, _ index: Int32) -> String? {
    guard sqlite3_column_type(statement, index) != SQLITE_NULL,
      let pointer = sqlite3_column_text(statement, index)
    else {
      return nil
    }
    return String(cString: pointer)
  }

  private static let transientDestructor = unsafeBitCast(
    -1,
    to: sqlite3_destructor_type.self
  )
}
