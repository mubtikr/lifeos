// Pigeon contract: macOS sensory audio capture + local MCP stdio bridge
// (Doc 07 §3.2-12, TASK-504A/TASK-505A).
//
// Host implementation lives in client/apps/lifeos_app/macos/McpBridge/ and
// client/apps/lifeos_app/macos/SensoryBridge/.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/mac_sensory_and_mcp_service.g.dart',
    swiftOut: '../../apps/lifeos_app/macos/McpBridge/Generated/MacSensoryAndMcpService.g.swift',
    // Distinct error class name: Runner already compiles the other generated
    // service Swift files in the same module, and Pigeon emits one top-level
    // error class per generated file.
    swiftOptions: SwiftOptions(errorClassName: 'McpBridgeError'),
  ),
)
/// macOS meeting-audio capture + MCP stdio bridge (Doc 07 §3.2-12).
@HostApi()
abstract class MacSensoryAndMcpService {
  /// Starts native ScreenCaptureKit system-audio + microphone capture and
  /// returns the JSON capture status. Raw frames stay in ephemeral memory.
  @async
  String startMeetingAudioCapture();

  /// Stops meeting capture, purges the ephemeral RAM buffer and returns JSON
  /// stats plus `raw_bytes_retained: 0`.
  @async
  String stopMeetingAudioCapture();

  /// Invokes a tool on a user-approved local stdio MCP server and returns the
  /// JSON result string (or throws `McpBridgeError`).
  @async
  String invokeLocalStdioMcp(String serverId, String toolName, String argsJson);
}
