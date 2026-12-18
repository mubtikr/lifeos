import AVFoundation
import CoreMedia
import Foundation

/// Converts microphone/system audio buffers into 16 kHz mono PCM16 chunks.
enum SensoryPcmConverter {
  static let targetFormat = AVAudioFormat(
    commonFormat: .pcmFormatInt16,
    sampleRate: 16_000,
    channels: 1,
    interleaved: true
  )!

  static func converter(from format: AVAudioFormat) -> AVAudioConverter? {
    guard format.sampleRate > 0, format.channelCount > 0 else { return nil }
    guard let converter = AVAudioConverter(from: format, to: targetFormat) else {
      return nil
    }
    converter.primeMethod = .none
    return converter
  }

  /// Converts one PCM buffer into 16 kHz mono little-endian Int16 bytes.
  static func convert(
    buffer: AVAudioPCMBuffer,
    using converter: AVAudioConverter
  ) -> Data? {
    guard buffer.frameLength > 0 else { return nil }
    let ratio = targetFormat.sampleRate / buffer.format.sampleRate
    let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 64
    var provided = false
    var output = Data()
    defer { converter.reset() }
    while true {
      guard let chunk = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: capacity)
      else { return output.isEmpty ? nil : output }
      var conversionError: NSError?
      let status = converter.convert(to: chunk, error: &conversionError) { _, outStatus in
        if provided {
          outStatus.pointee = .endOfStream
          return nil
        }
        provided = true
        outStatus.pointee = .haveData
        return buffer
      }
      if status == .error { return nil }
      if chunk.frameLength > 0, let samples = chunk.int16ChannelData?[0] {
        output.append(Data(bytes: samples, count: Int(chunk.frameLength) * MemoryLayout<Int16>.size))
      }
      if status == .endOfStream || chunk.frameLength == 0 { break }
    }
    return output.isEmpty ? nil : output
  }

  /// Wraps a ScreenCaptureKit audio `CMSampleBuffer` as an `AVAudioPCMBuffer`.
  static func pcmBuffer(from sampleBuffer: CMSampleBuffer) -> AVAudioPCMBuffer? {
    let frameCount = CMSampleBufferGetNumSamples(sampleBuffer)
    guard frameCount > 0,
      let description = CMSampleBufferGetFormatDescription(sampleBuffer)
    else { return nil }
    let format = AVAudioFormat(cmAudioFormatDescription: description)
    guard let pcm = AVAudioPCMBuffer(
        pcmFormat: format,
        frameCapacity: AVAudioFrameCount(frameCount)
      )
    else { return nil }
    let bufferListSize =
      MemoryLayout<AudioBufferList>.size
      + max(0, Int(format.channelCount) - 1) * MemoryLayout<AudioBuffer>.size
    var blockBuffer: CMBlockBuffer?
    let status = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
      sampleBuffer,
      bufferListSizeNeededOut: nil,
      bufferListOut: pcm.mutableAudioBufferList,
      bufferListSize: bufferListSize,
      blockBufferAllocator: nil,
      blockBufferMemoryAllocator: nil,
      flags: kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment,
      blockBufferOut: &blockBuffer
    )
    guard status == noErr else { return nil }
    pcm.frameLength = AVAudioFrameCount(frameCount)
    return pcm
  }
}
