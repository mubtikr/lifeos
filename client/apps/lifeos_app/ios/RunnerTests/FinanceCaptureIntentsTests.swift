import Foundation
import SQLite3
import Testing
@testable import Runner

@Suite(.serialized)
struct FinanceCaptureIntentsTests {
  private func expectedInstaPayKey(timestamp: Date?) -> String {
    FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "InstaPay",
      material: FinanceFixtures.arabicInstaPaySms,
      occurredAt: timestamp
    )
  }

  @Test func captureArabicInstaPaySmsOnlinePostsOnceAndSurfacesReviewTriageCard() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let response = makeCaptureResponse(id: "tx-1", triageStatus: "pending_review")
    let transport = RecordingCaptureTransport(results: [.success(response), .success(response)])
    let notifier = RecordingReviewNotifier()
    let runtime = makeTestRuntime(
        queue: queue,
        transport: transport,
        notifier: notifier
    )

    let intent = CaptureBankSmsIntent(
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let outcome = await intent.performCapture()

    #expect(outcome.delivery == .posted)
    #expect(outcome.idempotencyKey == expectedInstaPayKey(timestamp: FinanceFixtures.fixedDate))
    #expect(outcome.response?.transaction.triageStatus == "pending_review")
    let triageCard = "mohamed@instapay · 3200.00 EGP · pending_review"
    #expect(outcome.triageSummary == triageCard)
    #expect(FinanceTriageDialogue.text(for: outcome) == triageCard)

    let requests = transport.requests
    #expect(requests.count == 1)
    let request = try #require(requests.first)
    let body = try jsonDictionary(request.body)
    let source = try #require(body["source"] as? [String: Any])
    #expect(source["source_kind"] as? String == "sms")
    #expect(source["raw_text"] as? String == FinanceFixtures.arabicInstaPaySms)
    #expect(source["sender"] == nil)
    #expect(request.idempotencyKey == expectedInstaPayKey(timestamp: FinanceFixtures.fixedDate))
    #expect(request.auth == FinanceFixtures.testAuth)
    #expect(request.baseUrl == FinanceFixtures.testBaseUrl)

    // Laya route=review surfaces as pending_review → the interactive 1-tap
    // Confirm/Edit notification is posted with the parsed triage card data.
    #expect(notifier.notifiedTransactions.map { $0.id } == ["tx-1"])
    #expect(notifier.notifiedTransactions.first?.triageStatus == "pending_review")
    #expect(notifier.notifiedKeys == [expectedInstaPayKey(timestamp: FinanceFixtures.fixedDate)])
    #expect(try queue.pendingCaptures().isEmpty)

    // The AppIntent entry point itself succeeds and preserves the deterministic
    // key on a repeated invocation of the same SMS tuple.
    let started = Date()
    _ = try await intent.perform()
    #expect(Date().timeIntervalSince(started) < 1.0)
    #expect(transport.requests.count == 2)
    #expect(transport.requests.last?.idempotencyKey == expectedInstaPayKey(timestamp: FinanceFixtures.fixedDate))
  }

  @Test func captureArabicInstaPaySmsOfflineQueuesThenReplaysWithSameKeyAndBody() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let transport = RecordingCaptureTransport(results: [.failure(.offline("not connected"))])
    let notifier = RecordingReviewNotifier()
    let runtime = makeTestRuntime(
        queue: queue,
        transport: transport,
        notifier: notifier
    )

    let expectedKey = expectedInstaPayKey(timestamp: FinanceFixtures.fixedDate)
    let intent = CaptureBankSmsIntent(
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let offlineOutcome = await intent.performCapture()
    #expect(offlineOutcome.delivery == .queued)
    #expect(offlineOutcome.idempotencyKey == expectedKey)
    #expect(FinanceTriageDialogue.text(for: offlineOutcome) == "Saved offline — will sync when online")

    let queued = try queue.pendingCaptures()
    #expect(queued.count == 1)
    #expect(queued.first?.idempotencyKey == expectedKey)
    #expect(queued.first?.sender == "InstaPay")
    #expect(notifier.notifiedTransactions.isEmpty)
    let offlineBody = try #require(transport.requests.first?.body)
    let offlineKey = try #require(transport.requests.first?.idempotencyKey)

    // Connectivity returns; the drained replay must present the byte-identical
    // body and Idempotency-Key so the ledger adjusts exactly once on replay.
    let replayResponse = makeCaptureResponse(id: "tx-1", triageStatus: "pending_review", replayed: true)
    transport.enqueue(.success(replayResponse))
    let host = FinanceCaptureServiceHost(runtimeProvider: { runtime })
    let records = try await host.fetchPendingShortcutEvents()

    #expect(transport.requests.count == 2)
    let replay = try #require(transport.requests.last)
    #expect(replay.body == offlineBody)
    #expect(replay.idempotencyKey == offlineKey)
    #expect(replay.idempotencyKey == expectedKey)
    #expect(try queue.pendingCaptures().isEmpty)
    #expect(records.count == 1)
    let record = try jsonDictionary(try #require(records.first))
    #expect(record["status"] as? String == "posted")
    #expect(record["replayed"] as? Bool == true)
    #expect(record["idempotency_key"] as? String == expectedKey)
    let transaction = try #require(record["transaction"] as? [String: Any])
    #expect(transaction["triage_status"] as? String == "pending_review")
    #expect(transaction["amount"] as? String == "3200.00")
    #expect(transaction["currency"] as? String == "EGP")
    #expect(transaction["counterparty"] as? String == "mohamed@instapay")
    #expect(notifier.notifiedTransactions.map { $0.id } == ["tx-1"])
    #expect(notifier.notifiedTransactions.first?.triageStatus == "pending_review")
  }

  @Test func untimedSmsReinvocationKeepsTheSameDeterministicKey() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let response = makeCaptureResponse(id: "tx-1", triageStatus: "auto")
    let transport = RecordingCaptureTransport(results: [.success(response), .success(response)])
    let runtime = makeTestRuntime(queue: queue, transport: transport)

    let expectedKey = expectedInstaPayKey(timestamp: nil)
    let first = CaptureBankSmsIntent(rawText: FinanceFixtures.arabicInstaPaySms, sender: "InstaPay", runtime: runtime)
    let second = CaptureBankSmsIntent(rawText: FinanceFixtures.arabicInstaPaySms, sender: "InstaPay", runtime: runtime)
    let firstOutcome = await first.performCapture()
    let secondOutcome = await second.performCapture()

    #expect(firstOutcome.idempotencyKey == expectedKey)
    #expect(secondOutcome.idempotencyKey == expectedKey)
    #expect(transport.requests.map { $0.idempotencyKey } == [expectedKey, expectedKey])
  }

  @Test func captureWithoutAuthTokenQueuesLocallyWithoutPosting() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let transport = RecordingCaptureTransport()
    let runtime = makeTestRuntime(
        queue: queue,
        transport: transport,
        keychain: StubKeychain(auth: nil)
    )

    let intent = CaptureBankSmsIntent(
      rawText: FinanceFixtures.banqueMisrDebitSms,
      sender: "BanqueMisr",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let outcome = await intent.performCapture()

    #expect(outcome.delivery == .queued)
    #expect(transport.requests.isEmpty)
    let queued = try queue.pendingCaptures()
    #expect(queued.count == 1)
    #expect(queued.first?.sender == "BanqueMisr")
  }

  @Test func queueWriteFailureSurfacesRejectedNeverQueued() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("finance-queue-\(UUID().uuidString).sqlite")
    defer { try? FileManager.default.removeItem(at: url) }
    let queue = try FinanceCaptureQueue(url: url)
    // Simulate a broken queue schema so the SQLite write fails.
    var raw: OpaquePointer?
    #expect(sqlite3_open(url.path, &raw) == SQLITE_OK)
    sqlite3_exec(raw, "DROP TABLE pending_captures;", nil, nil, nil)
    sqlite3_close(raw)

    let transport = RecordingCaptureTransport(results: [.failure(.offline("not connected"))])
    let runtime = makeTestRuntime(queue: queue, transport: transport)

    let intent = CaptureBankSmsIntent(
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let outcome = await intent.performCapture()

    #expect(outcome.delivery == .rejected)
    #expect(outcome.error?.contains("queue_write_failed") == true)
    #expect(FinanceTriageDialogue.text(for: outcome) == "Could not capture this transaction")
  }

  @Test func expiredJwtIsRetryableSoTheCaptureQueuesInsteadOfDropping() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let transport = RecordingCaptureTransport(results: [.failure(.unauthenticated)])
    let runtime = makeTestRuntime(queue: queue, transport: transport)

    let intent = CaptureBankSmsIntent(
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let outcome = await intent.performCapture()

    #expect(outcome.delivery == .queued)
    #expect(try queue.pendingCaptures().count == 1)
  }

  @Test func validationFailureIsRejectedAndNotQueued() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let problem = FinanceProblemDetails(
      type: "about:blank",
      title: "Unprocessable Entity",
      status: 422,
      detail: "amount must be a decimal",
      instance: "/api/v1/finance/capture",
      code: "invalid_amount"
    )
    let transport = RecordingCaptureTransport(results: [.failure(.validation(422, problem))])
    let runtime = makeTestRuntime(queue: queue, transport: transport)

    let intent = CaptureWalletTransactionIntent(
      merchant: "Zayed Coffee",
      amount: "185.00",
      cardIdentifier: "4821",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let outcome = await intent.performCapture()

    #expect(outcome.delivery == .rejected)
    #expect(transport.requests.count == 1)
    #expect(try queue.pendingCaptures().isEmpty)
  }

  @Test func captureWalletTransactionIntentPostsStructuredDebit() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let response = makeCaptureResponse(
      id: "tx-wallet",
      triageStatus: "auto",
      amount: "185.00",
      direction: "debit",
      merchant: "Zayed Coffee",
      counterparty: nil
    )
    let transport = RecordingCaptureTransport(results: [.success(response)])
    let notifier = RecordingReviewNotifier()
    let runtime = makeTestRuntime(
        queue: queue,
        transport: transport,
        notifier: notifier
    )

    let intent = CaptureWalletTransactionIntent(
      merchant: "Zayed Coffee",
      amount: "185.00",
      currency: "EGP",
      cardIdentifier: "4821",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let outcome = await intent.performCapture()
    #expect(outcome.delivery == .posted)
    #expect(outcome.triageSummary == "Zayed Coffee · 185.00 EGP · auto")

    let request = try #require(transport.requests.first)
    let body = try jsonDictionary(request.body)
    let source = try #require(body["source"] as? [String: Any])
    #expect(source["source_kind"] as? String == "structured")
    #expect(source["direction"] as? String == "debit")
    #expect(source["amount"] as? String == "185.00")
    #expect(source["currency"] as? String == "EGP")
    #expect(source["merchant"] as? String == "Zayed Coffee")

    let expectedKey = FinanceIdempotencyKey.make(
      sourceKind: "structured",
      identity: "Zayed Coffee|4821",
      material: "185.00|EGP|Zayed Coffee",
      occurredAt: FinanceFixtures.fixedDate
    )
    #expect(request.idempotencyKey == expectedKey)
    // route=auto → no review notification.
    #expect(notifier.notifiedTransactions.isEmpty)
  }

  @Test func invalidAmountNeverReachesTheTransportOrQueue() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let transport = RecordingCaptureTransport()
    let runtime = makeTestRuntime(queue: queue, transport: transport)

    let intent = CaptureWalletTransactionIntent(merchant: "Zayed Coffee", amount: "abc", runtime: runtime)
    let outcome = await intent.performCapture()

    #expect(outcome.delivery == .rejected)
    #expect(outcome.error == "invalid_amount")
    #expect(transport.requests.isEmpty)
    #expect(try queue.pendingCaptures().isEmpty)
  }

  @Test func emptySmsNeverReachesTheTransportOrQueue() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    let queue = try FinanceCaptureQueue.inMemory()
    let transport = RecordingCaptureTransport()
    let runtime = makeTestRuntime(queue: queue, transport: transport)

    let intent = CaptureBankSmsIntent(rawText: "   ", sender: "InstaPay", runtime: runtime)
    let outcome = await intent.performCapture()

    #expect(outcome.delivery == .rejected)
    #expect(outcome.error == "empty_message")
    #expect(transport.requests.isEmpty)
    #expect(try queue.pendingCaptures().isEmpty)
  }
}
