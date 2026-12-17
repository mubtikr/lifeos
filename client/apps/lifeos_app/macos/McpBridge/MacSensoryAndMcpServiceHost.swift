import Cocoa
import FlutterMacOS

/// Pigeon host for `MacSensoryAndMcpService` (Doc 07 §3.2-12, TASK-504A).
///
/// Exposes `invokeLocalStdioMcp` to Dart and feeds the same executor that
/// answers tunneled `mcp.stdio_request` envelopes from the backend.
final class MacSensoryAndMcpServiceHost: NSObject, MacSensoryAndMcpService, @unchecked Sendable {
  private let executor: McpBridgeExecutor

  init(executor: McpBridgeExecutor) {
    self.executor = executor
    super.init()
  }

  func invokeLocalStdioMcp(serverId: String, toolName: String, argsJson: String) async throws -> String {
    do {
      return try await executor.invoke(serverId: serverId, toolName: toolName, argumentsJson: argsJson)
    } catch let failure as McpBridgeFailure {
      throw McpBridgeError(code: failure.code, message: failure.errorDescription, details: nil)
    } catch {
      throw McpBridgeError(code: "mcp_bridge_error", message: error.localizedDescription, details: nil)
    }
  }
}
