import Foundation

/// Typed failures surfaced to Dart through Pigeon `McpBridgeError`.
enum McpBridgeFailure: LocalizedError {
  case unknownServer(String)
  case spawnFailed(String)
  case rpcError(String)
  case timeout
  case malformedResponse

  var code: String {
    switch self {
    case .unknownServer: return "mcp_unknown_server"
    case .spawnFailed: return "mcp_spawn_failed"
    case .rpcError: return "mcp_rpc_error"
    case .timeout: return "mcp_timeout"
    case .malformedResponse: return "mcp_malformed_response"
    }
  }

  var errorDescription: String? {
    switch self {
    case let .unknownServer(server): return "unknown local MCP server '\(server)'"
    case let .spawnFailed(detail): return "failed to spawn MCP server: \(detail)"
    case let .rpcError(message): return "MCP server error: \(message)"
    case .timeout: return "MCP server did not answer in time"
    case .malformedResponse: return "MCP server returned a malformed response"
    }
  }
}

/// Swift equivalent of `rmcp::TokioChildProcess`: spawns a user-approved local
/// stdio MCP server and speaks MCP JSON-RPC 2.0 over stdin/stdout lines
/// (Doc 03 §4.2-10.2, TASK-504A).
final class McpJsonRpcProcess: @unchecked Sendable {
  private let process = Process()
  private let stdinPipe = Pipe()
  private let stdoutPipe = Pipe()
  private let queue = DispatchQueue(label: "app.lifeos.mcp.stdio")
  private var buffer = Data()
  private var nextId = 1
  private var pending: [Int: (Result<Any, McpBridgeFailure>) -> Void] = [:]
  private var started = false

  init(server: McpStdioServer) throws {
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = [server.command] + server.args
    process.standardInput = stdinPipe
    process.standardOutput = stdoutPipe
    process.standardError = FileHandle.nullDevice
  }

  deinit {
    terminate()
  }

  func terminate() {
    queue.sync {
      if process.isRunning {
        process.terminate()
      }
      for (_, callback) in pending {
        callback(.failure(.spawnFailed("process terminated")))
      }
      pending.removeAll()
      started = false
    }
  }

  /// Starts the process and completes the MCP `initialize` handshake.
  func start(timeout: TimeInterval = 10) async throws {
    try debounceStart()
    _ = try await request(
      method: "initialize",
      params: [
        "protocolVersion": "2025-11-25",
        "capabilities": [String: Any](),
        "clientInfo": ["name": "lifeos-mcp-bridge", "version": "1.0.0"],
      ],
      timeout: timeout
    )
    sendNotification(method: "notifications/initialized", params: [:])
  }

  private func debounceStart() throws {
    var launchFailure: Error?
    queue.sync {
      if !started {
        do {
          try process.run()
          started = true
        } catch {
          launchFailure = error
        }
      }
    }
    if let launchFailure {
      throw McpBridgeFailure.spawnFailed(launchFailure.localizedDescription)
    }
    // Attach the line reader once.
    queue.sync {
      if stdoutPipe.fileHandleForReading.readabilityHandler == nil {
        stdoutPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
          let data = handle.availableData
          guard !data.isEmpty else { return }
          self?.consume(data)
        }
      }
    }
  }

  private func consume(_ data: Data) {
    queue.async {
      self.buffer.append(data)
      while let newline = self.buffer.firstIndex(of: 0x0A) {
        let line = self.buffer.subdata(in: self.buffer.startIndex..<newline)
        self.buffer.removeSubrange(self.buffer.startIndex...newline)
        self.handle(line: line)
      }
    }
  }

  private func handle(line: Data) {
    guard
      let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
      let id = object["id"] as? Int
    else { return }
    guard let callback = pending.removeValue(forKey: id) else { return }
    if let error = object["error"] as? [String: Any] {
      callback(.failure(.rpcError(error["message"] as? String ?? "unknown error")))
    } else {
      callback(.success(object["result"] ?? NSNull()))
    }
  }

  private func sendNotification(method: String, params: [String: Any]) {
    let message: [String: Any] = ["jsonrpc": "2.0", "method": method, "params": params]
    write(message)
  }

  private func write(_ message: [String: Any]) {
    guard
      let data = try? JSONSerialization.data(withJSONObject: message, options: []),
      var line = String(data: data, encoding: .utf8)
    else { return }
    line.append("\n")
    guard let payload = line.data(using: .utf8) else { return }
    queue.async {
      self.stdinPipe.fileHandleForWriting.write(payload)
    }
  }

  /// Sends one JSON-RPC request and awaits its correlated result.
  func request(method: String, params: [String: Any], timeout: TimeInterval = 15) async throws -> Any {
    let id: Int = queue.sync {
      let current = nextId
      nextId += 1
      return current
    }
    return try await withCheckedThrowingContinuation { continuation in
      queue.sync {
        pending[id] = { result in
          continuation.resume(with: result.mapError { $0 as Error })
        }
      }
      write(["jsonrpc": "2.0", "id": id, "method": method, "params": params])
      queue.asyncAfter(deadline: .now() + timeout) { [weak self] in
        guard let self else { return }
        self.queue.async {
          if let callback = self.pending.removeValue(forKey: id) {
            callback(.failure(.timeout))
          }
        }
      }
    }
  }

  /// Lists the server's tools (`tools/list`).
  func listTools(timeout: TimeInterval = 15) async throws -> [McpToolManifest] {
    let result = try await request(method: "tools/list", params: [:], timeout: timeout)
    guard
      let object = result as? [String: Any],
      let tools = object["tools"] as? [[String: Any]]
    else { return [] }
    return tools.map { tool in
      let annotations = tool["annotations"] as? [String: Any]
      let schema = tool["inputSchema"] as? [String: Any] ?? ["type": "object"]
      // Doc 03 §4.3-3: a tool is auto-executable only when readOnlyHint is
      // true and destructiveHint is not true; a missing annotation is a write.
      let readOnly = (annotations?["readOnlyHint"] as? Bool ?? false)
        && (annotations?["destructiveHint"] as? Bool != true)
      return McpToolManifest(
        name: tool["name"] as? String ?? "",
        description: tool["description"] as? String ?? "",
        inputSchema: schema,
        readOnlyHint: readOnly
      )
    }
  }

  /// Calls one tool (`tools/call`) and returns its structured result.
  func callTool(name: String, arguments: [String: Any], timeout: TimeInterval = 15) async throws -> Any {
    let result = try await request(
      method: "tools/call",
      params: ["name": name, "arguments": arguments],
      timeout: timeout
    )
    guard let object = result as? [String: Any] else { return NSNull() }
    if object["isError"] as? Bool == true {
      throw McpBridgeFailure.rpcError("tool '\(name)' returned an error result")
    }
    if let structured = object["structuredContent"] {
      return structured
    }
    if let content = object["content"] as? [[String: Any]],
       let text = content.first?["text"] as? String,
       let data = text.data(using: .utf8),
       let parsed = try? JSONSerialization.jsonObject(with: data)
    {
      return parsed
    }
    return object
  }
}
