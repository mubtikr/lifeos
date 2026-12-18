import Foundation
import Testing
@testable import Runner

@Suite(.serialized)
struct FinanceCaptureServiceHostTests {
  @Test func registerAppIntentsRegistersTheReviewCategoryAndRequestsAuthorization() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let notifier = RecordingReviewNotifier()
    notifier.setAuthorizationGranted(true)
    let runtime = makeTestRuntime(
      queue: queue,
      transport: RecordingCaptureTransport(),
      notifier: notifier
    )
    let host = FinanceCaptureServiceHost(runtimeProvider: { runtime })

    let status = try await host.registerAppIntents()
    let statusJson = try jsonDictionary(status)
    #expect(statusJson["registered"] as? Bool == true)
    #expect(statusJson["category"] as? String == FinanceReviewNotifier.categoryIdentifier)
    #expect(statusJson["authorization_granted"] as? Bool == true)
    #expect(notifier.categoryRegistered)
    #expect(notifier.authorizationRequested)

    notifier.setAuthorizationGranted(false)
    let deniedStatus = try await host.registerAppIntents()
    #expect(try jsonDictionary(deniedStatus)["authorization_granted"] as? Bool == false)
  }

  @Test func exportShortcutTemplateUrlResolvesAllSixBundledConfigurations() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let runtime = makeTestRuntime(
      queue: queue,
      transport: RecordingCaptureTransport(),
      templatesBundle: .main
    )
    let host = FinanceCaptureServiceHost(runtimeProvider: { runtime })

    for type in ["banque_misr", "cib", "nbe", "qnb", "instapay", "vodafone_cash"] {
      let urlString = try await host.exportShortcutTemplateUrl(type: type)
      let url = try #require(URL(string: urlString))
      #expect(url.isFileURL)
      #expect(FileManager.default.fileExists(atPath: url.path), "missing bundled template for \(type)")
      let data = try Data(contentsOf: url)
      let config = try jsonDictionary(data)
      #expect(config["type"] as? String == type)
      #expect((config["sender_ids"] as? [String])?.isEmpty == false)
    }
  }

  @Test func shareShortcutTemplatePresentsTheBundledFileThroughTheShareSheet() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let runtime = makeTestRuntime(
      queue: queue,
      transport: RecordingCaptureTransport(),
      templatesBundle: .main
    )
    let presenter = RecordingSharePresenter()
    let host = FinanceCaptureServiceHost(
      runtimeProvider: { runtime },
      sharePresenter: { url in try presenter.record(url) }
    )

    let name = try await host.shareShortcutTemplate(type: "qnb")
    #expect(name == "qnb.json")
    let shared = try #require(presenter.sharedUrls.last)
    #expect(shared.lastPathComponent == "qnb.json")
    #expect(shared.pathExtension == "json")
  }

  @Test func shareShortcutTemplateSurfacesPresenterFailure() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let runtime = makeTestRuntime(
      queue: queue,
      transport: RecordingCaptureTransport(),
      templatesBundle: .main
    )
    let presenter = RecordingSharePresenter()
    presenter.setFailure(
      FinanceCaptureError(
        code: "share_unavailable",
        message: "No active window",
        details: nil
      )
    )
    let host = FinanceCaptureServiceHost(
      runtimeProvider: { runtime },
      sharePresenter: { url in try presenter.record(url) }
    )

    await #expect {
      _ = try await host.shareShortcutTemplate(type: "vodafone_cash")
    } throws: { error in
      (error as? FinanceCaptureError)?.code == "share_unavailable"
    }
  }

  @Test func shareShortcutTemplateRejectsUnknownTypeWithoutPresenting() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let runtime = makeTestRuntime(
      queue: queue,
      transport: RecordingCaptureTransport(),
      templatesBundle: .main
    )
    let presenter = RecordingSharePresenter()
    let host = FinanceCaptureServiceHost(
      runtimeProvider: { runtime },
      sharePresenter: { url in try presenter.record(url) }
    )

    await #expect {
      _ = try await host.shareShortcutTemplate(type: "unknown_bank")
    } throws: { error in
      (error as? FinanceCaptureError)?.code == "unknown_template_type"
    }
    #expect(presenter.sharedUrls.isEmpty)
  }

  @Test func exportShortcutTemplateUrlRejectsUnknownType() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let runtime = makeTestRuntime(queue: queue, transport: RecordingCaptureTransport())
    let host = FinanceCaptureServiceHost(runtimeProvider: { runtime })

    await #expect {
      _ = try await host.exportShortcutTemplateUrl(type: "unknown_bank")
    } throws: { error in
      if let captureError = error as? FinanceCaptureError {
        return captureError.code == "unknown_template_type"
      }
      return false
    }
  }

  @Test func fetchPendingShortcutEventsDrainsCapturesAndReviewActions() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let key = FinanceIdempotencyKey.make(
      sourceKind: "sms",
      identity: "CIB",
      material: FinanceFixtures.banqueMisrDebitSms,
      occurredAt: FinanceFixtures.fixedDate
    )
    let eventBody = """
      {"source":{"raw_text":"\(FinanceFixtures.banqueMisrDebitSms)","source_kind":"sms"}}
      """
    try queue.enqueue(
      FinanceCaptureQueue.PendingCapture(
        idempotencyKey: key,
        source: "bank_sms",
        eventJson: eventBody,
        sender: "CIB",
        createdAtIso: FinanceCaptureDate.iso(FinanceFixtures.fixedDate)
      )
    )
    try queue.appendEvent(
      #"{"action":"confirm","occurred_at_iso":"2026-12-15T10:00:00.000Z","transaction_id":"tx-9","type":"review_action"}"#
    )
    let transport = RecordingCaptureTransport(results: [
      .success(makeCaptureResponse(id: "tx-9", triageStatus: "pending_review"))
    ])
    let notifier = RecordingReviewNotifier()
    let runtime = makeTestRuntime(queue: queue, transport: transport, notifier: notifier)
    let host = FinanceCaptureServiceHost(runtimeProvider: { runtime })

    let records = try await host.fetchPendingShortcutEvents()
    #expect(records.count == 2)
    let captureRecord = try jsonDictionary(records[0])
    #expect(captureRecord["type"] as? String == "capture")
    #expect(captureRecord["status"] as? String == "posted")
    #expect(captureRecord["idempotency_key"] as? String == key)
    let actionRecord = try jsonDictionary(records[1])
    #expect(actionRecord["type"] as? String == "review_action")
    #expect(actionRecord["action"] as? String == "confirm")
    #expect(actionRecord["transaction_id"] as? String == "tx-9")
    #expect(try queue.pendingCaptures().isEmpty)
    #expect(try queue.drainEvents().isEmpty)
    #expect(notifier.notifiedTransactions.map { $0.id } == ["tx-9"])
  }

  @Test func fetchPendingShortcutEventsKeepsQueuedCaptureWhenStillOffline() async throws {
    let queue = try FinanceCaptureQueue.inMemory()
    let key = FinanceIdempotencyKey.make(
      sourceKind: "structured",
      identity: "Zayed Coffee|4821",
      material: "185.00|EGP|Zayed Coffee",
      occurredAt: FinanceFixtures.fixedDate
    )
    try queue.enqueue(
      FinanceCaptureQueue.PendingCapture(
        idempotencyKey: key,
        source: "wallet_transaction",
        eventJson: #"{"source":{"amount":"185.00","currency":"EGP","direction":"debit","merchant":"Zayed Coffee","source_kind":"structured"}}"#,
        sender: nil,
        createdAtIso: FinanceCaptureDate.iso(FinanceFixtures.fixedDate)
      )
    )
    let transport = RecordingCaptureTransport(results: [.failure(.server(503, nil))])
    let runtime = makeTestRuntime(queue: queue, transport: transport)
    let host = FinanceCaptureServiceHost(runtimeProvider: { runtime })

    let records = try await host.fetchPendingShortcutEvents()
    #expect(records.count == 1)
    let record = try jsonDictionary(records[0])
    #expect(record["status"] as? String == "queued")
    let remaining = try queue.pendingCaptures()
    #expect(remaining.count == 1)
    #expect(remaining.first?.attempts == 1)
    #expect(remaining.first?.lastError?.contains("503") == true)
  }
}

@Suite(.serialized)
struct FinanceCaptureRuntimeTests {
  @Test func baseUrlResolutionPrefersAppGroupThenPlistThenEnvironmentThenDefault() {
    let suite = "lifeos.tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)
    defaults?.removePersistentDomain(forName: suite)
    defer { defaults?.removePersistentDomain(forName: suite) }

    let environment = ["LIFEOS_API_BASE_URL": "https://env.lifeos.test"]
    let fromEnv = FinanceCaptureRuntime.resolvedBaseUrl(
      environment: environment,
      appGroupDefaults: defaults,
      bundle: .main
    )
    #expect(fromEnv.absoluteString == "https://env.lifeos.test")

    defaults?.set("https://appgroup.lifeos.test", forKey: FinanceCaptureRuntime.appGroupBaseUrlKey)
    let fromAppGroup = FinanceCaptureRuntime.resolvedBaseUrl(
      environment: environment,
      appGroupDefaults: defaults,
      bundle: .main
    )
    #expect(fromAppGroup.absoluteString == "https://appgroup.lifeos.test")

    let fallback = FinanceCaptureRuntime.resolvedBaseUrl(
      environment: [:],
      appGroupDefaults: nil,
      bundle: .main
    )
    #expect(fallback.absoluteString == "http://localhost:8080")

    let invalidScheme = FinanceCaptureRuntime.resolvedBaseUrl(
      environment: ["LIFEOS_API_BASE_URL": "file:///etc/passwd"],
      appGroupDefaults: nil,
      bundle: .main
    )
    #expect(invalidScheme.absoluteString == "http://localhost:8080")
  }
}
