import Foundation

/// Owns the spawned local stdio MCP processes (one per approved server) and
/// executes tunneled tool calls + manifest discovery.
final class McpBridgeExecutor: @unchecked Sendable {
  private let registry: McpStdioServerRegistry
  private let lock = NSLock()
  private var processes: [String: McpJsonRpcProcess] = [:]

  init(registry: McpStdioServerRegistry) {
    self.registry = registry
  }

  /// Returns (spawning if needed) the live process for an approved server.
  private func process(for serverId: String) throws -> McpJsonRpcProcess {
    lock.lock()
    defer { lock.unlock() }
    if let existing = processes[serverId] {
      return existing
    }
    guard let server = registry.server(id: serverId) else {
      throw McpBridgeFailure.unknownServer(serverId)
    }
    let spawned = try McpJsonRpcProcess(server: server)
    processes[serverId] = spawned
    return spawned
  }

  /// Invokes one tool and returns its result serialized as JSON.
  func invoke(serverId: String, toolName: String, argumentsJson: String) async throws -> String {
    let arguments: [String: Any]
    if argumentsJson.isEmpty {
      arguments = [:]
    } else if
      let data = argumentsJson.data(using: .utf8),
      let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    {
      arguments = parsed
    } else {
      throw McpBridgeFailure.malformedResponse
    }
    let worker = try process(for: serverId)
    try await worker.start()
    let result = try await worker.callTool(name: toolName, arguments: arguments)
    guard
      let data = try? JSONSerialization.data(withJSONObject: result, options: []),
      let text = String(data: data, encoding: .utf8)
    else {
      throw McpBridgeFailure.malformedResponse
    }
    return text
  }

  /// Builds the manifest for every approved server (used on WS connect).
  func manifest() -> [McpServerManifest] {
    registry.servers.compactMap { server in
      guard let worker = try? process(for: server.id) else { return nil }
      let semaphore = DispatchSemaphore(value: 0)
      var tools: [McpToolManifest] = []
      Task {
        do {
          try await worker.start()
          tools = try await worker.listTools()
        } catch {
          tools = []
        }
        semaphore.signal()
      }
      _ = semaphore.wait(timeout: .now() + 10)
      return McpServerManifest(name: server.id, tools: tools)
    }
  }

  /// Stops every spawned process (used on shutdown and by tests).
  func shutdown() {
    lock.lock()
    let all = Array(processes.values)
    processes.removeAll()
    lock.unlock()
    for worker in all {
      worker.terminate()
    }
  }
}
