import AVFoundation
import XCTest

@testable import LifeOS

/// TASK-505A macOS sensory bridge tests: RAM-only buffer purge, PCM16
/// resampling, status JSON shape and safe stop when idle.
final class SensoryBridgeTests: XCTestCase {
  func test_audio_buffer_zeroes_and_reports_bytes_on_purge() {
    let buffer = SensoryAudioBuffer(maxBytes: 1024)
    buffer.append(Data([1, 2, 3, 4, 5, 6]))
    XCTAssertEqual(buffer.bufferedBytes, 6)
    XCTAssertEqual(buffer.totalFrames, 3)
    XCTAssertEqual(buffer.purge(), 6)
    XCTAssertEqual(buffer.bufferedBytes, 0)
    XCTAssertTrue(buffer.snapshot().isEmpty)
  }

  func test_audio_buffer_drops_oldest_frames_over_ceiling() {
    let buffer = SensoryAudioBuffer(maxBytes: 1024)
    let chunk = Data(repeating: 7, count: 600)
    buffer.append(chunk)
    buffer.append(chunk)
    XCTAssertEqual(buffer.bufferedBytes, 1024)
  }

  func test_pcm_converter_resamples_48k_float_to_16k_int16() throws {
    let format = try XCTUnwrap(
      AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 48_000, channels: 1, interleaved: false)
    )
    let converter = try XCTUnwrap(SensoryPcmConverter.converter(from: format))
    let frames = AVAudioFrameCount(4_800)
    let input = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
    input.frameLength = frames
    let samples = try XCTUnwrap(input.floatChannelData?[0])
    for index in 0..<Int(frames) {
      samples[index] = 0.25 * sin(2.0 * Float.pi * 440.0 * Float(index) / 48_000.0)
    }
    let data = try XCTUnwrap(SensoryPcmConverter.convert(buffer: input, using: converter))
    // 0.1s at 16 kHz mono PCM16 is ~3200 bytes (converter adds a small tail).
    XCTAssertGreaterThan(data.count, 3_000)
    XCTAssertLessThan(data.count, 4_200)
    XCTAssertEqual(data.count % 2, 0)
    let values = data.withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
    XCTAssertTrue(values.contains { $0 != 0 })
  }

  func test_capture_status_json_shape() throws {
    let status = MeetingCaptureStatus(
      status: "listening",
      source: "screen_capture_kit",
      systemAudio: true,
      microphone: true,
      sampleRate: 16_000,
      channels: 1,
      framesCaptured: 42,
      bytesPurged: 0,
      rawBytesRetained: 0,
      message: nil
    )
    let data = Data(status.jsonString().utf8)
    let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    XCTAssertEqual(object["status"] as? String, "listening")
    XCTAssertEqual(object["source"] as? String, "screen_capture_kit")
    XCTAssertEqual(object["system_audio"] as? Bool, true)
    XCTAssertEqual(object["microphone"] as? Bool, true)
    XCTAssertEqual(object["sample_rate"] as? Int, 16_000)
    XCTAssertEqual(object["raw_bytes_retained"] as? Int, 0)
  }

  func test_stop_when_idle_returns_paused_with_zero_retained() async throws {
    let controller = MeetingAudioCaptureController()
    let json = await controller.stop()
    let object = try XCTUnwrap(
      JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
    )
    XCTAssertEqual(object["status"] as? String, "paused")
    XCTAssertEqual(object["raw_bytes_retained"] as? Int, 0)
    XCTAssertEqual(object["microphone"] as? Bool, false)
  }
}
