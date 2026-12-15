import Cocoa
import Foundation

/// One server-originated `laser.sync` envelope (TASK-107).
struct LaserSyncSignal: Equatable {
  let sessionId: String
  let active: Bool
  let mode: String
  let pauseKind: String?
}

/// Consumes `/api/v1/ws` `laser.sync` envelopes on the Mac so actions taken
/// on the iPhone reflect in the pill + drift detector in <2s (TASK-107
/// "and vice versa"; Doc 02 §2.2).
final class LaserSyncWatcher: @unchecked Sendable {
  private let baseURL: URL
  private let session: URLSession
  private var task: URLSessionWebSocketTask?
  private var stopped = false
  private var token: String?
  private let queue = DispatchQueue(label: "app.lifeos.laser.sync")
  private var reconnectWork: DispatchWorkItem?
  var onSignal: ((LaserSyncSignal) -> Void)?

  init(baseURL: URL = BatchFlusher.defaultBaseURL()) {
    self.baseURL = baseURL
    self.session = URLSession(configuration: .default)
  }

  /// Starts (or restarts with a fresh token) the socket loop.
  func start(token: String) {
    queue.async {
      self.token = token
      self.stopped = false
      self.connect()
    }
  }

  /// Stops the socket and cancels any pending reconnect.
  func stop() {
    queue.async {
      self.stopped = true
      self.reconnectWork?.cancel()
      self.reconnectWork = nil
      self.task?.cancel(with: .goingAway, reason: nil)
      self.task = nil
    }
  }

  /// Parses one raw WS text frame; exposed for RunnerTests.
  static func parse(_ text: String) -> LaserSyncSignal? {
    guard
      let data = text.data(using: .utf8),
      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      object["type"] as? String == "laser.sync",
      let payload = object["payload"] as? [String: Any],
      let active = payload["active"] as? Bool
    else { return nil }
    return LaserSyncSignal(
      sessionId: payload["session_id"] as? String ?? "",
      active: active,
      mode: payload["mode"] as? String ?? "standard",
      pauseKind: payload["pause_kind"] as? String
    )
  }

  private func connect() {
    guard !stopped, let token, !token.isEmpty else { return }
    var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
    components?.scheme = baseURL.scheme == "https" ? "wss" : "ws"
    components?.path = "/api/v1/ws"
    guard let url = components?.url else { return }
    var request = URLRequest(url: url)
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    let socket = session.webSocketTask(with: request)
    task = socket
    socket.resume()
    listen(on: socket)
  }

  private func listen(on socket: URLSessionWebSocketTask) {
    socket.receive { [weak self] result in
      guard let self else { return }
      switch result {
      case let .success(message):
        if case let .string(text) = message, let signal = Self.parse(text) {
          self.onSignal?(signal)
        }
        self.listen(on: socket)
      case .failure:
        self.scheduleReconnect()
      }
    }
  }

  private func scheduleReconnect() {
    queue.async {
      guard !self.stopped else { return }
      self.reconnectWork?.cancel()
      let work = DispatchWorkItem { [weak self] in self?.connect() }
      self.reconnectWork = work
      self.queue.asyncAfter(deadline: .now() + 3, execute: work)
    }
  }
}
