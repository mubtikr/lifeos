// Pigeon contract: macOS MCP stdio bridge (Doc 07 §3.2-12, TASK-504A).
//
// Host implementation lives in client/apps/lifeos_app/macos/McpBridge/.
// This PR ships the stdio-tunnel half of the Doc 07 §3.2-12 contract
// (`invokeLocalStdioMcp`); the two meeting-audio capture methods
// (`startMeetingAudioCapture` / `stopMeetingAudioCapture`) belong to the
// ScreenCaptureKit sensory task and are added to this same schema there —
// shipping unimplemented methods now would violate the zero-slop law.
// Only the stdio-tunnel half of Doc 07 §3.2-12 ships in TASK-504A; the
// sensory task extends the same schema with the audio methods.
// ignore_for_file: one_member_abstracts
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
/// macOS MCP stdio bridge (Doc 07 §3.2-12 — stdio-tunnel half).
@HostApi()
abstract class MacSensoryAndMcpService {
  /// Invokes a tool on a user-approved local stdio MCP server and returns the
  /// JSON result string (or throws `McpBridgeError`).
  @async
  String invokeLocalStdioMcp(String serverId, String toolName, String argsJson);
}
