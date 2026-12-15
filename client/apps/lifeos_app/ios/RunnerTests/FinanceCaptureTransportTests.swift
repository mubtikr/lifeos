import Foundation
import Testing
@testable import Runner

@Suite(.serialized)
struct FinanceCaptureTransportTests {
  private func makeSession() -> URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    return URLSession(configuration: configuration)
  }

  @Test func urlSessionTransportSendsMandatoryHeadersAndParsesCaptureResponse() async throws {
    StubURLProtocol.recordedRequests = []
    StubURLProtocol.stub = StubURLProtocol.Stub(
      statusCode: 201,
      body: makeCaptureResponseData(id: "tx-http", triageStatus: "pending_review")
    )
    let transport = URLSessionFinanceCaptureTransport(session: makeSession())
    let event = FinanceCaptureEvent(
      kind: .bankSms,
      occurredAtIso: FinanceCaptureDate.iso(FinanceFixtures.fixedDate),
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      merchant: nil,
      amount: nil,
      currency: nil,
      cardIdentifier: nil
    )

    let result = await transport.postCapture(
      body: try event.requestBody(),
      idempotencyKey: event.idempotencyKey,
      auth: FinanceFixtures.testAuth,
      baseUrl: FinanceFixtures.testBaseUrl
    )

    let response = try #require(try? result.get())
    #expect(response.transaction.id == "tx-http")
    #expect(response.transaction.needsReview)
    #expect(!response.replayed)
    #expect(response.transaction.triageStatus == "pending_review")

    let request = try #require(StubURLProtocol.recordedRequests.first)
    #expect(request.httpMethod == "POST")
    #expect(request.url?.path == "/api/v1/finance/capture")
    #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == event.idempotencyKey)
    #expect(request.value(forHTTPHeaderField: "X-Device-Id") == FinanceFixtures.testAuth.deviceId)
    #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer jwt-test-token")
    let body = try jsonDictionary(try #require(request.httpBody))
    let source = try #require(body["source"] as? [String: Any])
    #expect(source["raw_text"] as? String == FinanceFixtures.arabicInstaPaySms)
  }

  @Test func urlSessionTransportSurfacesReplayAndValidationAndServerErrors() async throws {
    StubURLProtocol.recordedRequests = []

    StubURLProtocol.stub = StubURLProtocol.Stub(
      statusCode: 200,
      body: makeCaptureResponseData(id: "tx-1", triageStatus: "pending_review", replayed: true)
    )
    let transport = URLSessionFinanceCaptureTransport(session: makeSession())
    let replayResult = await transport.postCapture(
      body: Data("{}".utf8),
      idempotencyKey: "key-1",
      auth: FinanceFixtures.testAuth,
      baseUrl: FinanceFixtures.testBaseUrl
    )
    #expect(try replayResult.get().replayed)

    StubURLProtocol.stub = StubURLProtocol.Stub(
      statusCode: 422,
      body: Data(#"{"type":"about:blank","title":"Unprocessable Entity","status":422,"code":"invalid_amount","instance":"/api/v1/finance/capture"}"#.utf8)
    )
    let validationResult = await transport.postCapture(
      body: Data("{}".utf8),
      idempotencyKey: "key-2",
      auth: FinanceFixtures.testAuth,
      baseUrl: FinanceFixtures.testBaseUrl
    )
    guard case .failure(.validation(let status, let problem)) = validationResult else {
      Issue.record("expected validation failure, got \(validationResult)")
      return
    }
    #expect(status == 422)
    #expect(problem?.code == "invalid_amount")

    StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: 503, body: Data())
    let serverResult = await transport.postCapture(
      body: Data("{}".utf8),
      idempotencyKey: "key-3",
      auth: FinanceFixtures.testAuth,
      baseUrl: FinanceFixtures.testBaseUrl
    )
    guard case .failure(.server(let serverStatus, _)) = serverResult else {
      Issue.record("expected server failure, got \(serverResult)")
      return
    }
    #expect(serverStatus == 503)

    // Expired 15-minute access JWT → retryable unauthenticated so the capture
    // queues instead of being dropped.
    for authStatus in [401, 403] {
      StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: authStatus, body: Data())
      let authResult = await transport.postCapture(
        body: Data("{}".utf8),
        idempotencyKey: "key-auth-\(authStatus)",
        auth: FinanceFixtures.testAuth,
        baseUrl: FinanceFixtures.testBaseUrl
      )
      guard case .failure(.unauthenticated) = authResult else {
        Issue.record("expected unauthenticated for \(authStatus), got \(authResult)")
        continue
      }
      #expect(FinanceCaptureClientError.unauthenticated.isRetryable)
    }

    // 408/429 are retryable throttles, not validation rejections.
    for throttleStatus in [408, 429] {
      StubURLProtocol.stub = StubURLProtocol.Stub(statusCode: throttleStatus, body: Data())
      let throttleResult = await transport.postCapture(
        body: Data("{}".utf8),
        idempotencyKey: "key-throttle-\(throttleStatus)",
        auth: FinanceFixtures.testAuth,
        baseUrl: FinanceFixtures.testBaseUrl
      )
      guard case .failure(.throttled(let status, _)) = throttleResult else {
        Issue.record("expected throttled for \(throttleStatus), got \(throttleResult)")
        continue
      }
      #expect(status == throttleStatus)
      #expect(FinanceCaptureClientError.throttled(throttleStatus, nil).isRetryable)
    }
  }

  @Test func captureArabicInstaPaySmsThroughRealURLSessionCompletesWithinOneSecond() async throws {
    guard #available(iOS 17.0, *) else {
      Issue.record("Capture intents require iOS 17")
      return
    }
    StubURLProtocol.recordedRequests = []
    StubURLProtocol.stub = StubURLProtocol.Stub(
      statusCode: 201,
      body: makeCaptureResponseData(id: "tx-http", triageStatus: "pending_review")
    )
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    let queue = try FinanceCaptureQueue.inMemory()
    let notifier = RecordingReviewNotifier()
    let runtime = makeTestRuntime(
      queue: queue,
      transport: URLSessionFinanceCaptureTransport(session: URLSession(configuration: configuration)),
      notifier: notifier
    )

    let intent = CaptureBankSmsIntent(
      rawText: FinanceFixtures.arabicInstaPaySms,
      sender: "InstaPay",
      timestamp: FinanceFixtures.fixedDate,
      runtime: runtime
    )
    let started = Date()
    let outcome = await intent.performCapture()
    let elapsed = Date().timeIntervalSince(started)

    #expect(outcome.delivery == .posted)
    #expect(outcome.response?.transaction.id == "tx-http")
    #expect(outcome.response?.transaction.triageStatus == "pending_review")
    #expect(outcome.triageSummary == "mohamed@instapay · 3200.00 EGP · pending_review")
    #expect(elapsed < 1.0)
    let request = try #require(StubURLProtocol.recordedRequests.first)
    #expect(request.url?.path == "/api/v1/finance/capture")
    #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == FinanceIdempotencyKey.make(sourceKind: "sms", identity: "InstaPay", material: FinanceFixtures.arabicInstaPaySms, occurredAt: FinanceFixtures.fixedDate))
    #expect(notifier.notifiedTransactions.map { $0.id } == ["tx-http"])
  }
}
