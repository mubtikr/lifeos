import Foundation
import Testing
@testable import Runner

struct FinanceCaptureQueueTests {
  private func tempURL() -> URL {
    FileManager.default.temporaryDirectory
      .appendingPathComponent("finance-queue-\(UUID().uuidString).sqlite")
  }

  @Test func enqueueIsIdempotentOnTheDeterministicKey() throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let capture = FinanceCaptureQueue.PendingCapture(
      idempotencyKey: "key-1",
      source: "bank_sms",
      eventJson: #"{"source":{"source_kind":"sms","raw_text":"x"}}"#,
      sender: "InstaPay",
      createdAtIso: "2026-12-15T10:00:00.000Z"
    )
    try queue.enqueue(capture)
    try queue.enqueue(capture)
    let pending = try queue.pendingCaptures()
    #expect(pending.count == 1)
    #expect(pending.first == capture)
  }

  @Test func pendingCapturesPreserveFifoOrder() throws {
    let queue = try FinanceCaptureQueue.inMemory()
    for index in 1...3 {
      try queue.enqueue(
        FinanceCaptureQueue.PendingCapture(
          idempotencyKey: "key-\(index)",
          source: "bank_sms",
          eventJson: "{\"n\":\(index)}",
          sender: nil,
          createdAtIso: "2026-12-15T10:00:0\(index).000Z"
        )
      )
    }
    let keys = try queue.pendingCaptures().map { $0.idempotencyKey }
    #expect(keys == ["key-1", "key-2", "key-3"])
  }

  @Test func recordFailureTracksAttemptsAndRemoveClearsTheRow() throws {
    let queue = try FinanceCaptureQueue.inMemory()
    try queue.enqueue(
      FinanceCaptureQueue.PendingCapture(
        idempotencyKey: "key-1",
        source: "wallet_transaction",
        eventJson: "{}",
        sender: nil,
        createdAtIso: "2026-12-15T10:00:00.000Z"
      )
    )
    try queue.recordFailure(idempotencyKey: "key-1", error: "offline: timeout")
    let afterFailure = try #require(try queue.pendingCaptures().first)
    #expect(afterFailure.attempts == 1)
    #expect(afterFailure.lastError == "offline: timeout")

    try queue.remove(idempotencyKey: "key-1")
    #expect(try queue.pendingCaptures().isEmpty)
  }

  @Test func eventsDrainOnceAndClear() throws {
    let queue = try FinanceCaptureQueue.inMemory()
    try queue.appendEvent(#"{"type":"review_action","action":"confirm","transaction_id":"tx-1","occurred_at_iso":"2026-12-15T10:00:00.000Z"}"#)
    try queue.appendEvent(#"{"type":"review_action","action":"edit","transaction_id":"tx-2","occurred_at_iso":"2026-12-15T10:01:00.000Z"}"#)
    let firstDrain = try queue.drainEvents()
    #expect(firstDrain.count == 2)
    #expect(try queue.drainEvents().isEmpty)
  }

  @Test func fileBackedQueuePersistsAcrossInstances() throws {
    let url = tempURL()
    defer { try? FileManager.default.removeItem(at: url) }
    let capture = FinanceCaptureQueue.PendingCapture(
      idempotencyKey: "key-persisted",
      source: "bank_sms",
      eventJson: "{\"source\":{}}",
      sender: "CIB",
      createdAtIso: "2026-12-15T10:00:00.000Z"
    )
    do {
      let queue = try FinanceCaptureQueue(url: url)
      try queue.enqueue(capture)
    }
    let reopened = try FinanceCaptureQueue(url: url)
    #expect(try reopened.pendingCaptures().first?.idempotencyKey == "key-persisted")
  }

  @Test func bestEffortDefaultNeverCrashes() throws {
    let queue = FinanceCaptureQueue.bestEffortDefault()
    _ = try queue.pendingCaptures()
  }
}
