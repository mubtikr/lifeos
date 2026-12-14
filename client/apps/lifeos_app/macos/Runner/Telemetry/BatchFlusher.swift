import Foundation

/// Flushes buffered 1-minute blocks to `POST /api/v1/telemetry/sessions/batch`
/// idempotently (TASK-106 AC1). Blocks are only deleted after the server
/// confirms them (persisted + duplicates).
final class BatchFlusher: @unchecked Sendable {
  struct Configuration {
    let baseURL: URL
    let maxBatch: Int

    static let `default` = Configuration(
      baseURL: BatchFlusher.defaultBaseURL(),
      maxBatch: 500
    )
  }

  private let buffer: SessionBuffer
  private let session: URLSession
  private let configuration: Configuration
  private let lock = NSLock()
  private var token: String?
  private var deviceId: String?

  init(
    buffer: SessionBuffer,
    configuration: Configuration = .default,
    sessionConfiguration: URLSessionConfiguration? = nil
  ) {
    self.buffer = buffer
    self.configuration = configuration
    let config = sessionConfiguration ?? URLSessionConfiguration.default
    config.timeoutIntervalForRequest = 15
    config.timeoutIntervalForResource = 30
    self.session = URLSession(configuration: config)
  }

  /// Default backend base URL: env override → stored preference → local dev.
  static func defaultBaseURL() -> URL {
    let env = ProcessInfo.processInfo.environment["LIFEOS_API_BASE_URL"]
    let stored = UserDefaults.standard.string(forKey: "lifeos.apiBaseUrl")
    let raw = env ?? stored ?? "http://127.0.0.1:8080"
    return URL(string: raw) ?? URL(string: "http://127.0.0.1:8080")!
  }

  /// Stores the JWT + device id pushed from Dart (TASK-106 D9).
  func updateToken(token: String, deviceId: String) {
    lock.lock()
    defer { lock.unlock() }
    self.token = token
    self.deviceId = deviceId
  }

  /// Flushes every buffered block in batches; returns totals.
  func flush() async -> [String: Int] {
    var persisted = 0
    var duplicates = 0
    let endpoint = configuration.baseURL.appendingPathComponent("api/v1/telemetry/sessions/batch")
    while true {
      let blocks = buffer.allBlocks(limit: configuration.maxBatch)
      if blocks.isEmpty { break }
      let pushed = lock.withLock { (token, deviceId) }
      // Fall back to the Keychain on every flush so the daemon works from app
      // launch even before the popover engine has pushed a token, and picks
      // up refreshed access tokens without Dart involvement.
      guard let currentToken = pushed.0 ?? KeychainSessionReader.accessToken,
            !currentToken.isEmpty
      else { break }
      let currentDevice = pushed.1 ?? KeychainSessionReader.deviceId

      var request = URLRequest(url: endpoint)
      request.httpMethod = "POST"
      request.setValue("application/json", forHTTPHeaderField: "Content-Type")
      request.setValue("Bearer \(currentToken)", forHTTPHeaderField: "Authorization")
      if let currentDevice, !currentDevice.isEmpty {
        request.setValue(currentDevice, forHTTPHeaderField: "X-Device-Id")
      }
      let sessions: [[String: Any]] = blocks.map { block in
        var row: [String: Any] = [
          "client_event_id": block.clientEventId,
          "started_at": block.startedAt,
          "duration_sec": block.durationSec,
          "focus_class": block.focusClass,
        ]
        if let app = block.appBundleId { row["app_bundle_id"] = app }
        if let domain = block.sanitizedDomain { row["sanitized_domain"] = domain }
        return row
      }
      guard let body = try? JSONSerialization.data(withJSONObject: ["sessions": sessions]) else { break }
      request.httpBody = body

      do {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { break }
        guard
          let decoded = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let batchPersisted = decoded["persisted"] as? Int,
          let batchDuplicates = decoded["duplicates"] as? Int
        else { break }
        persisted += batchPersisted
        duplicates += batchDuplicates
        buffer.remove(ids: blocks.map(\.clientEventId))
        if blocks.count < configuration.maxBatch { break }
      } catch {
        // Offline: keep the rows buffered and retry on the next flush.
        break
      }
    }
    return ["persisted": persisted, "duplicates": duplicates]
  }
}
