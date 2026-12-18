import Cocoa
import FlutterMacOS

/// Pigeon host for `MacSensoryAndMcpService` (Doc 07 §3.2-12,
/// TASK-504A/TASK-505A).
///
/// Exposes `startMeetingAudioCapture` / `stopMeetingAudioCapture` backed by the
/// native ScreenCaptureKit + microphone controller, and `invokeLocalStdioMcp`
/// feeding the same executor that answers tunneled `mcp.stdio_request`
/// envelopes from the backend.
final class MacSensoryAndMcpServiceHost: NSObject, MacSensoryAndMcpService, @unchecked Sendable {
  private let executor: McpBridgeExecutor
  private let meetingCapture: MeetingAudioCaptureController

  init(
    executor: McpBridgeExecutor,
    meetingCapture: MeetingAudioCaptureController = MeetingAudioCaptureController()
  ) {
    self.executor = executor
    self.meetingCapture = meetingCapture
    super.init()
  }

  func startMeetingAudioCapture() async throws -> String {
    try await meetingCapture.start()
  }

  func stopMeetingAudioCapture() async throws -> String {
    await meetingCapture.stop()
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
