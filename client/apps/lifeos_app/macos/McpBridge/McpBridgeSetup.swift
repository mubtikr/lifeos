import FlutterMacOS

/// Registers the TASK-504A Pigeon `MacSensoryAndMcpService` host and starts
/// the `/api/v1/ws` stdio tunnel link (mirrors `MacTelemetrySetup`).
enum McpBridgeSetup {
  private static var host: MacSensoryAndMcpServiceHost?
  private static var link: McpBridgeSocketLink?
  private static var executor: McpBridgeExecutor?

  /// Hangs the MCP bridge host off the main engine's messenger and connects
  /// the WS tunnel when a session token is already in the Keychain.
  static func register(messenger: FlutterBinaryMessenger) {
    let executor = McpBridgeExecutor(registry: McpStdioServerRegistry.loadFromDisk())
    let host = MacSensoryAndMcpServiceHost(executor: executor)
    MacSensoryAndMcpServiceSetup.setUp(binaryMessenger: messenger, api: host)
    self.host = host
    self.executor = executor
    let link = McpBridgeSocketLink(executor: executor)
    self.link = link
    if let token = KeychainSessionReader.accessToken, !token.isEmpty {
      link.start(token: token)
    }
  }
}
