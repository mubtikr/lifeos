import Foundation

/// Wire contract between the backend and the macOS MCP companion (TASK-504A).
///
/// Closed envelope set (Doc 07 §3.1-4): `mcp.stdio_request` /
/// `mcp.stdio_response`, payload owned by the MCP hub.
struct McpStdioRequest {
  let requestId: String
  let server: String
  let action: String
  let tool: String?
  let arguments: Any?
  let timeoutMs: Int?
}

/// One tool the companion announced for a local stdio MCP server.
struct McpToolManifest: Equatable, Codable {
  let name: String
  let description: String
  let inputSchema: [String: Any]
  let readOnlyHint: Bool

  enum CodingKeys: String, CodingKey {
    case name, description
    case inputSchema = "input_schema"
    case readOnlyHint = "read_only_hint"
  }

  init(name: String, description: String, inputSchema: [String: Any], readOnlyHint: Bool) {
    self.name = name
    self.description = description
    self.inputSchema = inputSchema
    self.readOnlyHint = readOnlyHint
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    name = try container.decode(String.self, forKey: .name)
    description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
    readOnlyHint = try container.decodeIfPresent(Bool.self, forKey: .readOnlyHint) ?? false
    let schemaValue = try container.decodeIfPresent([String: AnyCodableValue].self, forKey: .inputSchema)
    inputSchema = schemaValue?.mapValues(\.value) ?? ["type": "object"]
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(name, forKey: .name)
    try container.encode(description, forKey: .description)
    try container.encode(readOnlyHint, forKey: .readOnlyHint)
    try container.encode(inputSchema.mapValues(AnyCodableValue.init), forKey: .inputSchema)
  }

  static func == (lhs: McpToolManifest, rhs: McpToolManifest) -> Bool {
    lhs.name == rhs.name
      && lhs.description == rhs.description
      && lhs.readOnlyHint == rhs.readOnlyHint
      && NSDictionary(dictionary: lhs.inputSchema).isEqual(to: rhs.inputSchema)
  }
}

/// One local stdio MCP server announced on WS connect.
struct McpServerManifest: Equatable, Codable {
  let name: String
  let tools: [McpToolManifest]
}

/// Minimal JSON value wrapper so arbitrary JSON Schema objects round-trip
/// through Codable without untyped `Any` casts.
struct AnyCodableValue: Codable {
  let value: Any

  init(_ value: Any) {
    self.value = value
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let bool = try? container.decode(Bool.self) {
      value = bool
    } else if let int = try? container.decode(Int.self) {
      value = int
    } else if let double = try? container.decode(Double.self) {
      value = double
    } else if let string = try? container.decode(String.self) {
      value = string
    } else if let array = try? container.decode([AnyCodableValue].self) {
      value = array.map(\.value)
    } else if let object = try? container.decode([String: AnyCodableValue].self) {
      value = object.mapValues(\.value)
    } else {
      value = NSNull()
    }
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch value {
    case let bool as Bool: try container.encode(bool)
    case let int as Int: try container.encode(int)
    case let double as Double: try container.encode(double)
    case let string as String: try container.encode(string)
    case let array as [Any]: try container.encode(array.map(AnyCodableValue.init))
    case let object as [String: Any]: try container.encode(object.mapValues(AnyCodableValue.init))
    default: try container.encodeNil()
    }
  }
}

enum McpBridgeEnvelope {
  /// Parses one raw WS text frame into an `mcp.stdio_request` (nil for every
  /// other envelope type — laser.sync etc. are ignored here).
  static func parseRequest(_ text: String) -> McpStdioRequest? {
    guard
      let data = text.data(using: .utf8),
      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      object["type"] as? String == "mcp.stdio_request",
      let payload = object["payload"] as? [String: Any],
      let requestId = payload["request_id"] as? String,
      let server = payload["server"] as? String,
      let action = payload["action"] as? String
    else { return nil }
    return McpStdioRequest(
      requestId: requestId,
      server: server,
      action: action,
      tool: payload["tool"] as? String,
      arguments: payload["arguments"],
      timeoutMs: payload["timeout_ms"] as? Int
    )
  }

  /// Builds one `mcp.stdio_response` success envelope.
  static func successResponse(requestId: String, server: String, result: Any) -> String {
    let envelope: [String: Any] = [
      "type": "mcp.stdio_response",
      "payload": [
        "request_id": requestId,
        "server": server,
        "ok": true,
        "result": result,
      ],
    ]
    return serialize(envelope)
  }

  /// Builds one `mcp.stdio_response` error envelope.
  static func errorResponse(requestId: String, server: String, message: String) -> String {
    let envelope: [String: Any] = [
      "type": "mcp.stdio_response",
      "payload": [
        "request_id": requestId,
        "server": server,
        "ok": false,
        "error": ["code": "stdio_error", "message": message],
      ],
    ]
    return serialize(envelope)
  }

  /// Builds the announce manifest envelope sent on WS connect.
  static func announce(servers: [McpServerManifest]) -> String {
    let encoder = JSONEncoder()
    guard
      let data = try? encoder.encode(servers),
      let list = try? JSONSerialization.jsonObject(with: data)
    else { return "{}" }
    let envelope: [String: Any] = [
      "type": "mcp.stdio_response",
      "payload": ["action": "announce", "servers": list],
    ]
    return serialize(envelope)
  }

  private static func serialize(_ envelope: [String: Any]) -> String {
    guard
      let data = try? JSONSerialization.data(withJSONObject: envelope, options: [.sortedKeys]),
      let text = String(data: data, encoding: .utf8)
    else { return "{}" }
    return text
  }
}
