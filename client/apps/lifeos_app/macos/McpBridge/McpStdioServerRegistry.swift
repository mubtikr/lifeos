import Foundation

/// One user-approved local stdio MCP server (Doc 03 §4.2-10.2).
struct McpStdioServer: Equatable, Codable {
  /// Stable id (the name announced to the backend).
  let id: String
  let command: String
  let args: [String]
}

/// Reads the user-approved local stdio MCP server list from
/// `~/Library/Application Support/LifeOS/mcp_stdio_servers.json`.
///
/// Only servers the user explicitly wrote/approved in that file are ever
/// spawned (Doc 03 §4.2-10.2 "user-approved stdio MCP servers").
struct McpStdioServerRegistry {
  let servers: [McpStdioServer]

  init(servers: [McpStdioServer]) {
    self.servers = servers
  }

  init(payload: Data) {
    servers = (try? JSONDecoder().decode([McpStdioServer].self, from: payload)) ?? []
  }

  /// Loads the on-disk registry; a missing or malformed file yields an empty
  /// registry (zero servers spawned until the user approves one).
  static func loadFromDisk() -> McpStdioServerRegistry {
    let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    guard
      let url = base?.appendingPathComponent("LifeOS", isDirectory: true)
        .appendingPathComponent("mcp_stdio_servers.json"),
      let data = try? Data(contentsOf: url)
    else {
      return McpStdioServerRegistry(servers: [])
    }
    return McpStdioServerRegistry(payload: data)
  }

  func server(id: String) -> McpStdioServer? {
    servers.first { $0.id == id }
  }
}
