import Foundation

/// Ephemeral RAM-only ring buffer for 16 kHz mono PCM16 meeting audio.
///
/// TASK-505A zero-raw-audio law: frames are never written to disk, and
/// `purge()` overwrites the backing bytes before dropping the storage.
final class SensoryAudioBuffer: @unchecked Sendable {
  private let lock = NSLock()
  private let maxBytes: Int
  private var storage = Data()
  private var framesCaptured: UInt64 = 0

  init(maxBytes: Int = 8 * 1024 * 1024) {
    self.maxBytes = max(1024, maxBytes)
  }

  /// Appends a PCM16 chunk, dropping the oldest bytes when over the ceiling.
  func append(_ chunk: Data) {
    guard !chunk.isEmpty else { return }
    lock.lock()
    defer { lock.unlock() }
    storage.append(chunk)
    framesCaptured += UInt64(chunk.count / 2)
    let overflow = storage.count - maxBytes
    if overflow > 0 {
      let range = 0..<(overflow & ~1)
      storage.resetBytes(in: range)
      storage.removeSubrange(range)
    }
  }

  var bufferedBytes: Int {
    lock.lock()
    defer { lock.unlock() }
    return storage.count
  }

  var totalFrames: UInt64 {
    lock.lock()
    defer { lock.unlock() }
    return framesCaptured
  }

  /// Zeroes and clears the buffer, returning how many bytes were wiped.
  @discardableResult
  func purge() -> Int {
    lock.lock()
    defer { lock.unlock() }
    let wiped = storage.count
    if wiped > 0 {
      storage.resetBytes(in: 0..<wiped)
    }
    storage.removeAll(keepingCapacity: false)
    return wiped
  }

  // Unit-test seam: returns a copy without exposing mutable storage.
  func snapshot() -> Data {
    lock.lock()
    defer { lock.unlock() }
    return storage
  }
}
