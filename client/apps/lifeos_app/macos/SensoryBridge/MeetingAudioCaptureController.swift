import AVFoundation
import CoreGraphics
import CoreMedia
import Foundation
import ScreenCaptureKit

/// JSON status returned by the Pigeon `startMeetingAudioCapture` /
/// `stopMeetingAudioCapture` methods.
struct MeetingCaptureStatus: Equatable {
  let status: String
  let source: String
  let systemAudio: Bool
  let microphone: Bool
  let sampleRate: Int
  let channels: Int
  let framesCaptured: UInt64
  let bytesPurged: Int
  let rawBytesRetained: Int
  let message: String?

  func jsonString() -> String {
    var object: [String: Any] = [
      "status": status,
      "source": source,
      "system_audio": systemAudio,
      "microphone": microphone,
      "sample_rate": sampleRate,
      "channels": channels,
      "frames_captured": framesCaptured,
      "bytes_purged": bytesPurged,
      "raw_bytes_retained": rawBytesRetained,
    ]
    if let message {
      object["message"] = message
    }
    guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
      let text = String(data: data, encoding: .utf8)
    else { return "{}" }
    return text
  }
}

/// Native macOS ScreenCaptureKit system-audio + microphone meeting capture
/// (Doc 03 §5.2-17, Doc 07 §3.2-12, TASK-505A).
///
/// Frames are converted to 16 kHz mono PCM16 and appended to an ephemeral
/// RAM-only `SensoryAudioBuffer` (optional sink for local piping). Stopping
/// zeroes and clears the buffer — nothing is ever written to disk.
final class MeetingAudioCaptureController: @unchecked Sendable {
  private let lock = NSLock()
  private let buffer: SensoryAudioBuffer
  private let sink: ((Data, String) -> Void)?
  private var micEngine: AVAudioEngine?
  private var systemStream: AnyObject?
  private var systemOutput: AnyObject?
  private var capturing = false
  private var activeSource = "microphone_fallback"
  private var systemActive = false

  init(
    buffer: SensoryAudioBuffer = SensoryAudioBuffer(),
    sink: ((Data, String) -> Void)? = nil
  ) {
    self.buffer = buffer
    self.sink = sink
  }

  private func locked<T>(_ body: () -> T) -> T {
    lock.lock()
    defer { lock.unlock() }
    return body()
  }

  func start() async throws -> String {
    let alreadyRunning = locked { capturing }
    if alreadyRunning {
      return currentStatus(status: "listening", bytesPurged: 0).jsonString()
    }
    guard await requestMicrophoneAccess() else {
      throw McpBridgeError(
        code: "sensory_permission_denied",
        message: "Microphone access is required for meeting capture",
        details: nil
      )
    }
    var systemStarted = false
    if screenCaptureAuthorized() {
      if #available(macOS 13.0, *) {
        do {
          try await startSystemAudio()
          systemStarted = true
        } catch {
          systemStarted = false
        }
      }
    }
    do {
      try startMicrophone()
    } catch {
      if #available(macOS 13.0, *), systemStarted, let stream = systemStream as? SCStream {
        try? await stream.stopCapture()
      }
      systemStream = nil
      systemOutput = nil
      systemActive = false
      throw McpBridgeError(
        code: "sensory_capture_unavailable",
        message: "No microphone input device is available",
        details: nil
      )
    }
    locked {
      capturing = true
      systemActive = systemStarted
      activeSource = systemStarted ? "screen_capture_kit" : "microphone_fallback"
    }
    let status = currentStatus(status: "listening", bytesPurged: 0)
    return status.jsonString()
  }

  func stop() async -> String {
    let snapshot = locked { () -> (AVAudioEngine?, AnyObject?, Bool) in
      let engine = micEngine
      let stream = systemStream
      let wasCapturing = capturing
      micEngine = nil
      systemStream = nil
      systemOutput = nil
      capturing = false
      systemActive = false
      return (engine, stream, wasCapturing)
    }
    let engine = snapshot.0
    let stream = snapshot.1
    let wasCapturing = snapshot.2

    if let engine {
      engine.inputNode.removeTap(onBus: 0)
      engine.stop()
    }
    if #available(macOS 13.0, *), let stream = stream as? SCStream {
      do {
        try await stream.stopCapture()
      } catch {
        // Capture may already be stopped during app teardown.
      }
    }
    let purged = buffer.purge()
    let source = activeSource
    var status = currentStatus(status: "paused", bytesPurged: purged)
    if !wasCapturing {
      status = MeetingCaptureStatus(
        status: "paused",
        source: source,
        systemAudio: false,
        microphone: false,
        sampleRate: 16_000,
        channels: 1,
        framesCaptured: status.framesCaptured,
        bytesPurged: purged,
        rawBytesRetained: buffer.bufferedBytes,
        message: "capture was not running"
      )
    }
    return status.jsonString()
  }

  private func currentStatus(status: String, bytesPurged: Int) -> MeetingCaptureStatus {
    let snapshot = locked { () -> (String, Bool, Bool) in
      (activeSource, systemActive, capturing)
    }
    let source = snapshot.0
    let hasSystem = snapshot.1
    let running = snapshot.2
    return MeetingCaptureStatus(
      status: status,
      source: source,
      systemAudio: running && hasSystem,
      microphone: running,
      sampleRate: 16_000,
      channels: 1,
      framesCaptured: buffer.totalFrames,
      bytesPurged: bytesPurged,
      rawBytesRetained: buffer.bufferedBytes,
      message: nil
    )
  }

  private func requestMicrophoneAccess() async -> Bool {
    switch AVCaptureDevice.authorizationStatus(for: .audio) {
    case .authorized:
      return true
    case .notDetermined:
      return await withCheckedContinuation { continuation in
        AVCaptureDevice.requestAccess(for: .audio) { granted in
          continuation.resume(returning: granted)
        }
      }
    default:
      return false
    }
  }

  private func screenCaptureAuthorized() -> Bool {
    if CGPreflightScreenCaptureAccess() {
      return true
    }
    return CGRequestScreenCaptureAccess()
  }

  private func startMicrophone() throws {
    let engine = AVAudioEngine()
    let input = engine.inputNode
    let format = input.outputFormat(forBus: 0)
    guard format.sampleRate > 0, format.channelCount > 0,
      let converter = SensoryPcmConverter.converter(from: format)
    else {
      throw McpBridgeError(
        code: "sensory_capture_unavailable",
        message: "Microphone format is unavailable",
        details: nil
      )
    }
    input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
      guard let self else { return }
      self.deliver(buffer: buffer, converter: converter, source: "microphone")
    }
    engine.prepare()
    try engine.start()
    locked { micEngine = engine }
  }

  @available(macOS 13.0, *)
  private func startSystemAudio() async throws {
    let content = try await SCShareableContent.excludingDesktopWindows(
      false,
      onScreenWindowsOnly: true
    )
    guard let display = content.displays.first else {
      throw McpBridgeError(
        code: "sensory_capture_unavailable",
        message: "No display is available for ScreenCaptureKit audio",
        details: nil
      )
    }
    let filter = SCContentFilter(display: display, excludingWindows: [])
    let configuration = SCStreamConfiguration()
    configuration.width = 2
    configuration.height = 2
    configuration.minimumFrameInterval = CMTime(value: 1, timescale: 1)
    configuration.queueDepth = 1
    configuration.capturesAudio = true
    configuration.excludesCurrentProcessAudio = true
    configuration.sampleRate = 48_000
    configuration.channelCount = 2
    configuration.showsCursor = false
    let stream = SCStream(filter: filter, configuration: configuration, delegate: nil)
    let output = SystemAudioStreamOutput(controller: self)
    try stream.addStreamOutput(
      output,
      type: .audio,
      sampleHandlerQueue: DispatchQueue(label: "com.lifeos.sensory.system-audio")
    )
    try await stream.startCapture()
    locked {
      systemStream = stream
      systemOutput = output
    }
  }

  fileprivate func handleSystemSampleBuffer(_ sampleBuffer: CMSampleBuffer) {
    guard let pcm = SensoryPcmConverter.pcmBuffer(from: sampleBuffer) else { return }
    guard let converter = systemConverter(for: pcm.format) else { return }
    deliver(buffer: pcm, converter: converter, source: "system")
  }

  private var cachedSystemConverter: (format: AVAudioFormat, converter: AVAudioConverter)?
  private let systemConverterLock = NSLock()

  private func systemConverter(for format: AVAudioFormat) -> AVAudioConverter? {
    systemConverterLock.lock()
    defer { systemConverterLock.unlock() }
    if let cached = cachedSystemConverter, cached.format == format {
      return cached.converter
    }
    guard let converter = SensoryPcmConverter.converter(from: format) else { return nil }
    cachedSystemConverter = (format, converter)
    return converter
  }

  private func deliver(buffer: AVAudioPCMBuffer, converter: AVAudioConverter, source: String) {
    guard let data = SensoryPcmConverter.convert(buffer: buffer, using: converter),
      !data.isEmpty
    else { return }
    self.buffer.append(data)
    sink?(data, source)
  }
}

@available(macOS 13.0, *)
private final class SystemAudioStreamOutput: NSObject, SCStreamOutput {
  weak var controller: MeetingAudioCaptureController?

  init(controller: MeetingAudioCaptureController) {
    self.controller = controller
  }

  func stream(
    _ stream: SCStream,
    didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
    of outputType: SCStreamOutputType
  ) {
    guard outputType == .audio else { return }
    controller?.handleSystemSampleBuffer(sampleBuffer)
  }
}
