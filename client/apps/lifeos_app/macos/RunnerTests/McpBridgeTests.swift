import XCTest

@testable import LifeOS

/// TASK-504A macOS bridge tests: envelope codec, stdio JSON-RPC round-trip
/// against a mock MCP server, and announce-manifest shape.
final class McpBridgeTests: XCTestCase {
  func test_envelope_codec_roundtrip() throws {
    let request = #"{"type":"mcp.stdio_request","payload":{"request_id":"req-1","server":"chess","action":"invoke","tool":"analyze","arguments":{"game_id":"g-1"},"timeout_ms":15000}}"#
    let parsed = try XCTUnwrap(McpBridgeEnvelope.parseRequest(request))
    XCTAssertEqual(parsed.requestId, "req-1")
    XCTAssertEqual(parsed.server, "chess")
    XCTAssertEqual(parsed.action, "invoke")
    XCTAssertEqual(parsed.tool, "analyze")
    XCTAssertEqual((parsed.arguments as? [String: Any])?["game_id"] as? String, "g-1")
    XCTAssertEqual(parsed.timeoutMs, 15000)

    // Other envelope types are ignored by the bridge.
    XCTAssertNil(McpBridgeEnvelope.parseRequest(#"{"type":"laser.sync","payload":{"active":true}}"#))
    XCTAssertNil(McpBridgeEnvelope.parseRequest("not json"))

    let ok = McpBridgeEnvelope.successResponse(
      requestId: "req-1",
      server: "chess",
      result: ["score": 0.42]
    )
    let okObject = try XCTUnwrap(
      try JSONSerialization.jsonObject(with: Data(ok.utf8)) as? [String: Any]
    )
    XCTAssertEqual(okObject["type"] as? String, "mcp.stdio_response")
    let okPayload = try XCTUnwrap(okObject["payload"] as? [String: Any])
    XCTAssertEqual(okPayload["request_id"] as? String, "req-1")
    XCTAssertEqual(okPayload["ok"] as? Bool, true)
    XCTAssertEqual((okPayload["result"] as? [String: Any])?["score"] as? Double, 0.42)

    let error = McpBridgeEnvelope.errorResponse(
      requestId: "req-2",
      server: "chess",
      message: "boom"
    )
    let errorObject = try XCTUnwrap(
      try JSONSerialization.jsonObject(with: Data(error.utf8)) as? [String: Any]
    )
    let errorPayload = try XCTUnwrap(errorObject["payload"] as? [String: Any])
    XCTAssertEqual(errorPayload["ok"] as? Bool, false)
    XCTAssertEqual((errorPayload["error"] as? [String: Any])?["message"] as? String, "boom")
  }

  func test_announce_manifest_matches_discovered_tools() throws {
    let manifest = [
      McpServerManifest(
        name: "stockfish",
        tools: [
          McpToolManifest(
            name: "analyze",
            description: "Analyze the last game",
            inputSchema: ["type": "object"],
            readOnlyHint: true
          ),
          McpToolManifest(
            name: "set_rating",
            description: "Update rating",
            inputSchema: ["type": "object"],
            readOnlyHint: false
          ),
        ]
      )
    ]
    let text = McpBridgeEnvelope.announce(servers: manifest)
    let object = try XCTUnwrap(
      try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]
    )
    XCTAssertEqual(object["type"] as? String, "mcp.stdio_response")
    let payload = try XCTUnwrap(object["payload"] as? [String: Any])
    XCTAssertEqual(payload["action"] as? String, "announce")
    let servers = try XCTUnwrap(payload["servers"] as? [[String: Any]])
    XCTAssertEqual(servers.count, 1)
    XCTAssertEqual(servers[0]["name"] as? String, "stockfish")
    let tools = try XCTUnwrap(servers[0]["tools"] as? [[String: Any]])
    XCTAssertEqual(tools.map { $0["name"] as? String }, ["analyze", "set_rating"])
    XCTAssertEqual(tools.map { $0["read_only_hint"] as? Bool }, [true, false])

    // The backend's serde contract decodes `input_schema` / `read_only_hint`.
    let serversData = try JSONSerialization.data(withJSONObject: servers, options: .sortedKeys)
    let decoded = try JSONDecoder().decode([McpServerManifest].self, from: serversData)
    XCTAssertEqual(decoded, manifest)
  }

  func test_jsonrpc_stdio_roundtrip_against_mock_server() async throws {
    let script = """
    import json, sys
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        message = json.loads(line)
        method = message.get("method")
        if method == "initialize":
            print(json.dumps({"jsonrpc": "2.0", "id": message["id"], "result": {"protocolVersion": "2025-11-25", "capabilities": {"tools": {}}, "serverInfo": {"name": "mock", "version": "1.0"}}}), flush=True)
        elif method == "tools/list":
            print(json.dumps({"jsonrpc": "2.0", "id": message["id"], "result": {"tools": [
                {"name": "analyze", "description": "Stockfish analyzer", "inputSchema": {"type": "object"}, "annotations": {"readOnlyHint": True}},
                {"name": "reset_board", "description": "Destructive reset", "inputSchema": {"type": "object"}, "annotations": {"readOnlyHint": True, "destructiveHint": True}}
            ]}}), flush=True)
        elif method == "tools/call":
            print(json.dumps({"jsonrpc": "2.0", "id": message["id"], "result": {"content": [], "structuredContent": {"score": 0.42}}}), flush=True)
    """
    let registry = McpStdioServerRegistry(servers: [
      McpStdioServer(id: "stockfish", command: "python3", args: ["-u", "-c", script])
    ])
    let executor = McpBridgeExecutor(registry: registry)
    defer { executor.shutdown() }

    let tools = executor.manifest()
    XCTAssertEqual(tools.count, 1)
    XCTAssertEqual(tools[0].name, "stockfish")
    XCTAssertEqual(tools[0].tools.map(\.name), ["analyze", "reset_board"])
    XCTAssertEqual(tools[0].tools.map(\.readOnlyHint), [true, false])

    let resultJson = try await executor.invoke(
      serverId: "stockfish",
      toolName: "analyze",
      argumentsJson: #"{"game_id":"g-1"}"#
    )
    let result = try XCTUnwrap(
      try JSONSerialization.jsonObject(with: Data(resultJson.utf8)) as? [String: Any]
    )
    XCTAssertEqual(result["score"] as? Double, 0.42)
  }

  func test_unknown_server_is_rejected_without_spawning() async {
    let executor = McpBridgeExecutor(registry: McpStdioServerRegistry(servers: []))
    do {
      _ = try await executor.invoke(serverId: "missing", toolName: "x", argumentsJson: "{}")
      XCTFail("unknown server must fail")
    } catch let failure as McpBridgeFailure {
      XCTAssertEqual(failure.code, "mcp_unknown_server")
    } catch {
      XCTFail("unexpected error: \(error)")
    }
  }
}
