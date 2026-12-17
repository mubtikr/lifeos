import Foundation

/// Authenticated `/api/v1/ws` link that tunnels local stdio MCP calls between
/// the backend and this Mac (TASK-504A; Doc 03 §4.2-10.2).
///
/// Mirrors `LaserSyncWatcher`: JWT Bearer from `KeychainSessionReader`,
/// reconnect with bounded backoff. On connect it announces the approved local
/// servers' tool manifests; it answers every `mcp.stdio_request` with one
/// `mcp.stdio_response`.
final class McpBridgeSocketLink: @unchecked Sendable {
  private let baseURL: URL
  private let executor: McpBridgeExecutor
  private let session: URLSession
  private let queue = DispatchQueue(label: "app.lifeos.mcp.bridge")
  private var task: URLSessionWebSocketTask?
  private var token: String?
  private let tokenProvider: () -> String?
  private var stopped = true
  private var reconnectAttempts = 0
  private let maxReconnects = 5
  private var reconnectWork: DispatchWorkItem?

  init(
    executor: McpBridgeExecutor,
    baseURL: URL = BatchFlusher.defaultBaseURL(),
    tokenProvider: @escaping () -> String? = { KeychainSessionReader.accessToken }
  ) {
    self.executor = executor
    self.baseURL = baseURL
    self.session = URLSession(configuration: .default)
    self.tokenProvider = tokenProvider
  }

  /// Starts (or restarts with a fresh token) the socket loop. The loop also
  /// re-reads the Keychain token before every connect, so sign-in after launch
  /// and the 15-minute JWT refresh pick up automatically without a restart.
  func start(token: String = "") {
    queue.async {
      if !token.isEmpty { self.token = token }
      self.stopped = false
      self.reconnectAttempts = 0
      self.connect()
    }
  }

  /// Pushes a freshly issued session token (mirrors `MacTelemetryService.updateSessionToken`).
  func updateToken(_ token: String) {
    start(token: token)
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

  /// Pure handler for one inbound WS frame: executes the request and returns
  /// the response envelope to send (nil when the frame is not for the bridge).
  static func handleInbound(
    _ text: String,
    executor: McpBridgeExecutor,
    completion: @escaping (String?) -> Void
  ) {
    guard let request = McpBridgeEnvelope.parseRequest(text) else {
      completion(nil)
      return
    }
    Task {
      do {
        switch request.action {
        case "invoke":
          let tool = request.tool ?? ""
          let arguments = request.arguments as? [String: Any] ?? [:]
          guard
            let data = try? JSONSerialization.data(withJSONObject: arguments, options: []),
            let argumentsJson = String(data: data, encoding: .utf8)
          else {
            completion(McpBridgeEnvelope.errorResponse(
              requestId: request.requestId,
              server: request.server,
              message: "malformed tool arguments"
            ))
            return
          }
          let resultText = try await executor.invoke(
            serverId: request.server,
            toolName: tool,
            argumentsJson: argumentsJson
          )
          let result = (try? JSONSerialization.jsonObject(with: Data(resultText.utf8))) ?? NSNull()
          completion(McpBridgeEnvelope.successResponse(
            requestId: request.requestId,
            server: request.server,
            result: result
          ))
        case "manifest":
          let manifest = executor.manifest().filter { $0.name == request.server }
          let tools = manifest.first?.tools ?? []
          let encoded = (try? JSONEncoder().encode(tools))
          let decoded = encoded.flatMap { try? JSONSerialization.jsonObject(with: $0) } ?? []
          completion(McpBridgeEnvelope.successResponse(
            requestId: request.requestId,
            server: request.server,
            result: ["tools": decoded]
          ))
        default:
          completion(McpBridgeEnvelope.errorResponse(
            requestId: request.requestId,
            server: request.server,
            message: "unknown action '\(request.action)'"
          ))
        }
      } catch let failure as McpBridgeFailure {
        completion(McpBridgeEnvelope.errorResponse(
          requestId: request.requestId,
          server: request.server,
          message: failure.errorDescription ?? "stdio failure"
        ))
      } catch {
        completion(McpBridgeEnvelope.errorResponse(
          requestId: request.requestId,
          server: request.server,
          message: error.localizedDescription
        ))
      }
    }
  }

  private func connect() {
    guard !stopped else { return }
    // Prefer the current Keychain token (refreshed JWTs are written there by
    // Dart); fall back to the token supplied at start.
    let fresh = tokenProvider()
    let resolved = (fresh?.isEmpty == false ? fresh : nil) ?? token
    guard let token = resolved, !token.isEmpty else {
      scheduleTokenRetry()
      return
    }
    self.token = token
    var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
    components?.scheme = baseURL.scheme == "https" ? "wss" : "ws"
    components?.path = "/api/v1/ws"
    guard let url = components?.url else { return }
    var request = URLRequest(url: url)
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    let socket = session.webSocketTask(with: request)
    task = socket
    socket.resume()
    let manifest = executor.manifest()
    if !manifest.isEmpty {
      socket.send(.string(McpBridgeEnvelope.announce(servers: manifest))) { _ in }
    }
    listen(on: socket)
  }

  private func listen(on socket: URLSessionWebSocketTask) {
    socket.receive { [weak self] result in
      guard let self else { return }
      switch result {
      case let .success(message):
        self.reconnectAttempts = 0
        if case let .string(text) = message {
          Self.handleInbound(text, executor: self.executor) { response in
            guard let response else { return }
            socket.send(.string(response)) { _ in }
          }
        }
        self.listen(on: socket)
      case .failure:
        self.scheduleReconnect()
      }
    }
  }

  /// While the user is signed out there is no token yet: poll the Keychain
  /// again shortly without spending the bounded reconnect budget.
  private func scheduleTokenRetry() {
    queue.async {
      guard !self.stopped else { return }
      self.reconnectWork?.cancel()
      let work = DispatchWorkItem { [weak self] in self?.connect() }
      self.reconnectWork = work
      self.queue.asyncAfter(deadline: .now() + 10, execute: work)
    }
  }

  private func scheduleReconnect() {
    queue.async {
      guard !self.stopped else { return }
      guard self.reconnectAttempts < self.maxReconnects else {
        // Bounded reconnects: give up until the next token update / app launch.
        return
      }
      let delay = min(30.0, pow(2.0, Double(self.reconnectAttempts)))
      self.reconnectAttempts += 1
      self.reconnectWork?.cancel()
      let work = DispatchWorkItem { [weak self] in self?.connect() }
      self.reconnectWork = work
      self.queue.asyncAfter(deadline: .now() + delay, execute: work)
    }
  }
}
