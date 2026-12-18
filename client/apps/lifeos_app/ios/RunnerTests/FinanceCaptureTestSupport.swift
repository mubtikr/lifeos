import Foundation
@testable import Runner

/// Canonical SMS fixtures from Doc 07 §4.1 and isolated test doubles for the
/// finance capture AppIntents (TASK-204A).
enum FinanceFixtures {
  /// Doc 07 §4.1 #18 — InstaPay Incoming (AR).
  static let arabicInstaPaySms = "انستاباي: تم ايداع مبلغ 3,200.00 جنيه من mohamed@instapay في حسابك"
  /// Doc 07 §4.1 #13 — Banque Misr Debit (AR).
  static let banqueMisrDebitSms = "تم خصم مبلغ 450.00 ج.م من بطاقتك المنتهية بـ 4821 لدى ZAYED COFFEE الرصيد المتاح 12,350.50 ج.م"
  static let fixedDate = Date(timeIntervalSince1970: 1_797_000_000)
  static let testAuth = FinanceAuthContext(accessToken: "jwt-test-token", deviceId: "11111111-2222-3333-4444-555555555555")
  static let testBaseUrl: URL = URL(string: "https://api.lifeos.test") ?? URL(fileURLWithPath: "/")
}

func jsonDictionary(_ data: Data) throws -> [String: Any] {
  let object = try JSONSerialization.jsonObject(with: data)
  guard let dictionary = object as? [String: Any] else {
    throw FinanceTestError.notAnObject
  }
  return dictionary
}

func jsonDictionary(_ string: String) throws -> [String: Any] {
  try jsonDictionary(Data(string.utf8))
}

enum FinanceTestError: Error {
  case notAnObject
}

struct RecordedCaptureRequest: Equatable {
  var body: Data
  var idempotencyKey: String
  var auth: FinanceAuthContext
  var baseUrl: URL
}

final class RecordingCaptureTransport: FinanceCaptureTransport, @unchecked Sendable {
  private let lock = NSLock()
  private var results: [Result<FinanceCaptureResponse, FinanceCaptureClientError>]
  private var recorded: [RecordedCaptureRequest] = []

  init(results: [Result<FinanceCaptureResponse, FinanceCaptureClientError>] = []) {
    self.results = results
  }

  func enqueue(_ result: Result<FinanceCaptureResponse, FinanceCaptureClientError>) {
    lock.lock()
    results.append(result)
    lock.unlock()
  }

  var requests: [RecordedCaptureRequest] {
    lock.lock()
    defer { lock.unlock() }
    return recorded
  }

  func postCapture(
    body: Data,
    idempotencyKey: String,
    auth: FinanceAuthContext,
    baseUrl: URL
  ) async -> Result<FinanceCaptureResponse, FinanceCaptureClientError> {
    lock.lock()
    recorded.append(
      RecordedCaptureRequest(
        body: body,
        idempotencyKey: idempotencyKey,
        auth: auth,
        baseUrl: baseUrl
      )
    )
    let result: Result<FinanceCaptureResponse, FinanceCaptureClientError>
    if results.isEmpty {
      result = .failure(.offline("no stub response queued"))
    } else {
      result = results.removeFirst()
    }
    lock.unlock()
    return result
  }
}

struct StubKeychain: FinanceKeychainReading {
  var auth: FinanceAuthContext?

  init(auth: FinanceAuthContext? = FinanceFixtures.testAuth) {
    self.auth = auth
  }

  func readAuthContext() -> FinanceAuthContext? {
    auth
  }
}

final class RecordingReviewNotifier: FinanceReviewNotifying, @unchecked Sendable {
  private let lock = NSLock()
  private var registered = false
  private var authorizationAsked = false
  private var authorizationGranted = true
  private var notifications: [(transaction: FinanceCaptureResponse.Transaction, key: String)] = []

  var categoryRegistered: Bool {
    lock.lock()
    defer { lock.unlock() }
    return registered
  }

  var authorizationRequested: Bool {
    lock.lock()
    defer { lock.unlock() }
    return authorizationAsked
  }

  func setAuthorizationGranted(_ value: Bool) {
    lock.lock()
    authorizationGranted = value
    lock.unlock()
  }

  var notifiedTransactions: [FinanceCaptureResponse.Transaction] {
    lock.lock()
    defer { lock.unlock() }
    return notifications.map { $0.transaction }
  }

  var notifiedKeys: [String] {
    lock.lock()
    defer { lock.unlock() }
    return notifications.map { $0.key }
  }

  func registerReviewCategory() {
    lock.lock()
    registered = true
    lock.unlock()
  }

  func requestAuthorization() async -> Bool {
    lock.lock()
    authorizationAsked = true
    let granted = authorizationGranted
    lock.unlock()
    return granted
  }

  func notifyReview(
    transaction: FinanceCaptureResponse.Transaction,
    idempotencyKey: String
  ) async {
    lock.lock()
    notifications.append((transaction, idempotencyKey))
    lock.unlock()
  }
}

final class RecordingSharePresenter: @unchecked Sendable {
  private let lock = NSLock()
  private var urls: [URL] = []
  private var failure: Error?

  var sharedUrls: [URL] {
    lock.lock()
    defer { lock.unlock() }
    return urls
  }

  func setFailure(_ error: Error?) {
    lock.lock()
    failure = error
    lock.unlock()
  }

  func record(_ url: URL) throws {
    lock.lock()
    defer { lock.unlock() }
    urls.append(url)
    if let failure {
      throw failure
    }
  }
}

func makeCaptureResponse(
  id: String = "tx-1",
  triageStatus: String,
  replayed: Bool = false,
  amount: String = "3200.00",
  currency: String = "EGP",
  direction: String = "credit",
  merchant: String? = nil,
  counterparty: String? = "mohamed@instapay"
) -> FinanceCaptureResponse {
  FinanceCaptureResponse(
    transaction: FinanceCaptureResponse.Transaction(
      id: id,
      accountId: "acct-1",
      direction: direction,
      amount: amount,
      currency: currency,
      triageStatus: triageStatus,
      merchant: merchant,
      counterparty: counterparty,
      intentBucket: nil,
      createdAt: "2026-12-15T10:00:00Z"
    ),
    replayed: replayed
  )
}

func makeCaptureResponseData(
  id: String = "tx-1",
  triageStatus: String = "pending_review",
  replayed: Bool = false,
  amount: String = "3200.00",
  currency: String = "EGP"
) -> Data {
  let json: [String: Any] = [
    "transaction": [
      "id": id,
      "account_id": "acct-1",
      "direction": "credit",
      "amount": amount,
      "currency": currency,
      "triage_status": triageStatus,
      "counterparty": "mohamed@instapay",
      "created_at": "2026-12-15T10:00:00Z",
    ],
    "replayed": replayed,
  ]
  return (try? JSONSerialization.data(withJSONObject: json)) ?? Data("{}".utf8)
}

func makeTestRuntime(
  queue: FinanceCaptureQueue,
  transport: any FinanceCaptureTransport,
  keychain: any FinanceKeychainReading = StubKeychain(),
  notifier: any FinanceReviewNotifying = RecordingReviewNotifier(),
  baseUrl: URL = FinanceFixtures.testBaseUrl,
  templatesBundle: Bundle = .main
) -> FinanceCaptureRuntime {
  FinanceCaptureRuntime(
    queue: queue,
    transport: transport,
    keychain: keychain,
    notifier: notifier,
    baseUrl: baseUrl,
    templatesBundle: templatesBundle
  )
}

/// URLProtocol stub so the real URLSession transport is exercised at the HTTP
/// boundary (no networking, deterministic request capture).
final class StubURLProtocol: URLProtocol {
  struct Stub {
    var statusCode: Int
    var body: Data
  }

  nonisolated(unsafe) static var stub: Stub?
  nonisolated(unsafe) static var recordedRequests: [URLRequest] = []

  override class func canInit(with request: URLRequest) -> Bool {
    true
  }

  override class func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    var captured = request
    if captured.httpBody == nil, let stream = captured.httpBodyStream {
      captured.httpBody = Self.readAll(stream)
    }
    Self.recordedRequests.append(captured)
    let stub = Self.stub ?? Stub(statusCode: 500, body: Data())
    let response = HTTPURLResponse(
      url: request.url ?? URL(fileURLWithPath: "/"),
      statusCode: stub.statusCode,
      httpVersion: "HTTP/1.1",
      headerFields: ["Content-Type": "application/json"]
    )
    if let response {
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    }
    client?.urlProtocol(self, didLoad: stub.body)
    client?.urlProtocolDidFinishLoading(self)
  }

  override func stopLoading() {}

  private static func readAll(_ stream: InputStream) -> Data {
    stream.open()
    defer { stream.close() }
    var data = Data()
    let bufferSize = 4096
    let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
    defer { buffer.deallocate() }
    while stream.hasBytesAvailable {
      let read = stream.read(buffer, maxLength: bufferSize)
      if read <= 0 { break }
      data.append(buffer, count: read)
    }
    return data
  }
}
