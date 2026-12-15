import Foundation

/// One capture event raised by an AppIntent (Apple Pay tap-to-pay or a bank /
/// InstaPay / Vodafone Cash SMS forwarded by Shortcuts) — Doc 03 §4.2,
/// TASK-204A.
struct FinanceCaptureEvent: Codable, Equatable, Sendable {
  enum Kind: String, Codable, Sendable {
    case bankSms = "bank_sms"
    case walletTransaction = "wallet_transaction"
  }

  var kind: Kind
  /// Event instant; nil for an SMS capture whose Shortcuts automation did not
  /// provide a timestamp (the deterministic key is then sender + text only).
  var occurredAtIso: String?
  /// Verbatim SMS body. Never prefixed with sender metadata.
  var rawText: String?
  /// SMS sender metadata. Kept on-device only: the wire contract
  /// (`CaptureSource::Sms` in backend/crates/interface/src/finance/dto.rs)
  /// has no sender field (Doc 07 §4.1 fixture accuracy depends on verbatim raw_text).
  var sender: String?
  /// Apple Pay merchant / amount / currency / card identifier.
  var merchant: String?
  var amount: String?
  var currency: String?
  var cardIdentifier: String?

  /// Wire `source_kind`: `sms` or `structured`.
  var sourceKind: String {
    switch kind {
    case .bankSms: return "sms"
    case .walletTransaction: return "structured"
    }
  }

  /// Canonical identity component for the deterministic Idempotency-Key.
  var keyIdentity: String {
    switch kind {
    case .bankSms: return sender ?? ""
    case .walletTransaction: return [merchant ?? "", cardIdentifier ?? ""].joined(separator: "|")
    }
  }

  /// Canonical material component for the deterministic Idempotency-Key.
  var keyMaterial: String {
    switch kind {
    case .bankSms:
      return rawText ?? ""
    case .walletTransaction:
      return [amount ?? "", currency ?? "", merchant ?? ""].joined(separator: "|")
    }
  }

  var occurredAt: Date? {
    guard let occurredAtIso else { return nil }
    return FinanceCaptureDate.parse(occurredAtIso)
  }

  /// Queue/record timestamp (falls back to the capture instant).
  var createdAtIso: String {
    occurredAtIso ?? FinanceCaptureDate.iso(Date())
  }

  /// Deterministic Idempotency-Key (Doc 06 §2.3-5).
  var idempotencyKey: String {
    FinanceIdempotencyKey.make(
      sourceKind: sourceKind,
      identity: keyIdentity,
      material: keyMaterial,
      occurredAt: occurredAt
    )
  }

  /// Encodes the `CaptureRequest` JSON body for `POST /api/v1/finance/capture`.
  func requestBody() throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    switch kind {
    case .bankSms:
      let payload = SMSRequest(
        source: SMSRequest.Source(sourceKind: "sms", rawText: rawText ?? "")
      )
      return try encoder.encode(payload)
    case .walletTransaction:
      let trimmedCurrency = (currency ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      let payload = StructuredRequest(
        source: StructuredRequest.Source(
          sourceKind: "structured",
          direction: "debit",
          amount: amount ?? "",
          currency: (trimmedCurrency.isEmpty ? "EGP" : trimmedCurrency).uppercased(),
          merchant: merchant,
          counterparty: nil,
          intentBucket: nil
        )
      )
      return try encoder.encode(payload)
    }
  }

  private struct SMSRequest: Encodable {
    struct Source: Encodable {
      let sourceKind: String
      let rawText: String

      enum CodingKeys: String, CodingKey {
        case sourceKind = "source_kind"
        case rawText = "raw_text"
      }
    }

    let source: Source
  }

  private struct StructuredRequest: Encodable {
    struct Source: Encodable {
      let sourceKind: String
      let direction: String
      let amount: String
      let currency: String
      let merchant: String?
      let counterparty: String?
      let intentBucket: String?

      enum CodingKeys: String, CodingKey {
        case sourceKind = "source_kind"
        case direction
        case amount
        case currency
        case merchant
        case counterparty
        case intentBucket = "intent_bucket"
      }
    }

    let source: Source
  }
}

/// `CaptureResponse` from `POST /api/v1/finance/capture` (dto.rs).
struct FinanceCaptureResponse: Codable, Equatable, Sendable {
  struct Transaction: Codable, Equatable, Sendable {
    var id: String
    var accountId: String?
    var direction: String
    var amount: String
    var currency: String
    var triageStatus: String
    var merchant: String?
    var counterparty: String?
    var intentBucket: String?
    var createdAt: String?

    enum CodingKeys: String, CodingKey {
      case id
      case accountId = "account_id"
      case direction
      case amount
      case currency
      case triageStatus = "triage_status"
      case merchant
      case counterparty
      case intentBucket = "intent_bucket"
      case createdAt = "created_at"
    }

    /// Laya `route = review` surfaces as `triage_status: pending_review`
    /// (backend/crates/application/src/finance/service.rs).
    var needsReview: Bool { triageStatus == "pending_review" }

    var displayName: String {
      let merchantValue = merchant?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      if !merchantValue.isEmpty { return merchantValue }
      let counterpartyValue = counterparty?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      return counterpartyValue
    }
  }

  var transaction: Transaction
  var replayed: Bool
}

/// RFC 7807 Problem Details envelope (Doc 07 §3.1-2).
struct FinanceProblemDetails: Decodable, Equatable, Sendable {
  var type: String?
  var title: String?
  var status: Int?
  var detail: String?
  var instance: String?
  var code: String?
}

enum FinanceCaptureClientError: Error, Equatable, Sendable {
  case unauthenticated
  case offline(String)
  case throttled(Int, FinanceProblemDetails?)
  case validation(Int, FinanceProblemDetails?)
  case server(Int, FinanceProblemDetails?)
  case malformedResponse

  /// Retryable failures are queued offline; validation/malformed responses are
  /// not retried so a poison payload never loops (Doc 06 §2.3-5). An expired
  /// 15-minute access JWT (401/403) is retryable so the capture queues until
  /// the Dart layer refreshes the token.
  var isRetryable: Bool {
    switch self {
    case .unauthenticated, .offline, .throttled, .server: return true
    case .validation, .malformedResponse: return false
    }
  }

  var summary: String {
    switch self {
    case .unauthenticated:
      return "unauthenticated"
    case .offline(let reason):
      return "offline: \(reason)"
    case .throttled(let status, let problem):
      return "throttled \(status): \(problem?.code ?? problem?.title ?? "rate_limited")"
    case .validation(let status, let problem):
      return "validation \(status): \(problem?.code ?? problem?.title ?? "rejected")"
    case .server(let status, let problem):
      return "server \(status): \(problem?.code ?? problem?.title ?? "unavailable")"
    case .malformedResponse:
      return "malformed_response"
    }
  }
}

/// Transport seam so intent tests can assert the real HTTP boundary with a
/// deterministic URLProtocol stub.
protocol FinanceCaptureTransport: Sendable {
  func postCapture(
    body: Data,
    idempotencyKey: String,
    auth: FinanceAuthContext,
    baseUrl: URL
  ) async -> Result<FinanceCaptureResponse, FinanceCaptureClientError>
}

/// URLSession implementation of `POST /api/v1/finance/capture` with the
/// mandatory `Idempotency-Key` + `X-Device-Id` headers (Doc 07 §3.1-3).
struct URLSessionFinanceCaptureTransport: FinanceCaptureTransport {
  let session: URLSession

  init(session: URLSession = .shared) {
    self.session = session
  }

  func postCapture(
    body: Data,
    idempotencyKey: String,
    auth: FinanceAuthContext,
    baseUrl: URL
  ) async -> Result<FinanceCaptureResponse, FinanceCaptureClientError> {
    var request = URLRequest(
      url: baseUrl.appendingPathComponent("api").appendingPathComponent("v1")
        .appendingPathComponent("finance").appendingPathComponent("capture")
    )
    request.httpMethod = "POST"
    request.timeoutInterval = 8
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue("Bearer \(auth.accessToken)", forHTTPHeaderField: "Authorization")
    request.setValue(idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
    request.setValue(auth.deviceId, forHTTPHeaderField: "X-Device-Id")
    request.httpBody = body

    do {
      let (data, response) = try await session.data(for: request)
      guard let http = response as? HTTPURLResponse else {
        return .failure(.malformedResponse)
      }
      let decoder = JSONDecoder()
      switch http.statusCode {
      case 200, 201:
        do {
          return .success(try decoder.decode(FinanceCaptureResponse.self, from: data))
        } catch {
          return .failure(.malformedResponse)
        }
      case 401, 403:
        return .failure(.unauthenticated)
      case 408, 429:
        return .failure(.throttled(http.statusCode, try? decoder.decode(FinanceProblemDetails.self, from: data)))
      case 400...499:
        return .failure(.validation(http.statusCode, try? decoder.decode(FinanceProblemDetails.self, from: data)))
      default:
        return .failure(.server(http.statusCode, try? decoder.decode(FinanceProblemDetails.self, from: data)))
      }
    } catch {
      return .failure(.offline(error.localizedDescription))
    }
  }
}

/// Validates and normalises a decimal amount string without ever converting
/// through binary floating point (Doc 06 §2.3-4 exact precision law).
enum FinanceAmountNormalizer {
  static func normalize(_ raw: String) -> String? {
    let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
      .replacingOccurrences(of: ",", with: "")
    guard !cleaned.isEmpty else { return nil }
    guard cleaned.range(of: #"^\d+(\.\d{1,4})?$"#, options: .regularExpression) != nil else {
      return nil
    }
    guard let decimal = Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX")),
      decimal > 0
    else {
      return nil
    }
    return cleaned
  }
}

/// Outcome of one capture attempt from an AppIntent.
struct FinanceCaptureOutcome: Equatable, Sendable {
  enum Delivery: String, Equatable, Sendable {
    case posted
    case queued
    case rejected
  }

  var delivery: Delivery
  var idempotencyKey: String
  var response: FinanceCaptureResponse?
  var error: String?

  /// Short triage card summary surfaced in the intent dialog and notification.
  var triageSummary: String {
    guard let transaction = response?.transaction else {
      switch delivery {
      case .queued:
        return "Saved offline — will sync when online"
      case .rejected:
        return "Could not capture this transaction"
      case .posted:
        return "Captured"
      }
    }
    let amount = "\(transaction.amount) \(transaction.currency)"
    let name = transaction.displayName
    let label = name.isEmpty ? amount : "\(name) · \(amount)"
    return "\(label) · \(transaction.triageStatus)"
  }
}

/// Orchestrates capture posting, offline queueing and the review notification
/// (Doc 03 §4.2, Doc 06 §2.3-5, TASK-204A).
struct FinanceCaptureCoordinator: Sendable {
  let queue: FinanceCaptureQueue
  let transport: any FinanceCaptureTransport
  let keychain: any FinanceKeychainReading
  let notifier: any FinanceReviewNotifying
  let baseUrl: URL

  /// Posts immediately and queues the event offline when the network, auth or
  /// server is unavailable. The <1s capture budget is never spent draining an
  /// older backlog synchronously; a successful post kicks off a detached
  /// best-effort drain instead.
  func capture(_ event: FinanceCaptureEvent) async -> FinanceCaptureOutcome {
    let key = event.idempotencyKey
    let body: Data
    do {
      body = try event.requestBody()
    } catch {
      return FinanceCaptureOutcome(
        delivery: .rejected,
        idempotencyKey: key,
        response: nil,
        error: "encode_failed"
      )
    }
    let pendingCapture = FinanceCaptureQueue.PendingCapture(
      idempotencyKey: key,
      source: event.kind.rawValue,
      eventJson: String(data: body, encoding: .utf8) ?? "{}",
      sender: event.sender,
      createdAtIso: event.createdAtIso
    )

    guard let auth = keychain.readAuthContext() else {
      return enqueue(pendingCapture, because: FinanceCaptureClientError.unauthenticated)
    }

    let result = await transport.postCapture(
      body: body,
      idempotencyKey: key,
      auth: auth,
      baseUrl: baseUrl
    )
    switch result {
    case .success(let response):
      await notifyIfNeeded(response: response, idempotencyKey: key)
      scheduleBackgroundDrain()
      return FinanceCaptureOutcome(
        delivery: .posted,
        idempotencyKey: key,
        response: response,
        error: nil
      )
    case .failure(let error):
      if error.isRetryable {
        return enqueue(pendingCapture, because: error)
      }
      return FinanceCaptureOutcome(
        delivery: .rejected,
        idempotencyKey: key,
        response: nil,
        error: error.summary
      )
    }
  }

  /// Persists the offline capture and reports `.queued` only when the SQLite
  /// write actually succeeded; a failed write surfaces `.rejected` so the
  /// intent never claims the transaction was saved when it was not.
  private func enqueue(
    _ capture: FinanceCaptureQueue.PendingCapture,
    because error: FinanceCaptureClientError
  ) -> FinanceCaptureOutcome {
    do {
      try queue.enqueue(capture)
      return FinanceCaptureOutcome(
        delivery: .queued,
        idempotencyKey: capture.idempotencyKey,
        response: nil,
        error: error.summary
      )
    } catch let writeError {
      return FinanceCaptureOutcome(
        delivery: .rejected,
        idempotencyKey: capture.idempotencyKey,
        response: nil,
        error: "\(error.summary); queue_write_failed: \(writeError)"
      )
    }
  }

  /// Best-effort drain of an older backlog after a successful live capture;
  /// never blocks the intent's own response.
  private func scheduleBackgroundDrain() {
    guard !((try? queue.pendingCaptures()) ?? []).isEmpty else { return }
    let coordinator = self
    Task.detached(priority: .utility) {
      _ = await coordinator.drainQueuedCaptures()
    }
  }

  /// Drains queued captures and pending review-notification actions
  /// (`fetchPendingShortcutEvents`).
  func drainQueue() async -> [String] {
    var records = await drainQueuedCaptures()
    let actions = (try? queue.drainEvents()) ?? []
    records.append(contentsOf: actions)
    return records
  }

  private func drainQueuedCaptures() async -> [String] {
    let pending = (try? queue.pendingCaptures()) ?? []
    guard !pending.isEmpty else { return [] }
    var records: [String] = []
    for capture in pending {
      guard let auth = keychain.readAuthContext() else {
        records.append(record(capture, status: "queued", error: FinanceCaptureClientError.unauthenticated.summary))
        continue
      }
      let result = await transport.postCapture(
        body: Data(capture.eventJson.utf8),
        idempotencyKey: capture.idempotencyKey,
        auth: auth,
        baseUrl: baseUrl
      )
      switch result {
      case .success(let response):
        await notifyIfNeeded(response: response, idempotencyKey: capture.idempotencyKey)
        try? queue.remove(idempotencyKey: capture.idempotencyKey)
        records.append(record(capture, status: "posted", response: response, error: nil))
      case .failure(let error):
        if error.isRetryable {
          try? queue.recordFailure(idempotencyKey: capture.idempotencyKey, error: error.summary)
          records.append(record(capture, status: "queued", error: error.summary))
        } else {
          try? queue.remove(idempotencyKey: capture.idempotencyKey)
          records.append(record(capture, status: "rejected", error: error.summary))
        }
      }
    }
    return records
  }

  private func notifyIfNeeded(response: FinanceCaptureResponse, idempotencyKey: String) async {
    guard response.transaction.needsReview else { return }
    await notifier.notifyReview(transaction: response.transaction, idempotencyKey: idempotencyKey)
  }

  private func record(
    _ capture: FinanceCaptureQueue.PendingCapture,
    status: String,
    response: FinanceCaptureResponse? = nil,
    error: String?
  ) -> String {
    let entry = CaptureRecord(
      type: "capture",
      idempotencyKey: capture.idempotencyKey,
      source: capture.source,
      status: status,
      eventJson: capture.eventJson,
      transaction: response?.transaction,
      replayed: response?.replayed,
      error: error
    )
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard let data = try? encoder.encode(entry), let json = String(data: data, encoding: .utf8)
    else {
      return "{\"type\":\"capture\",\"status\":\"\(status)\",\"error\":\"encode_failed\"}"
    }
    return json
  }

  private struct CaptureRecord: Encodable {
    let type: String
    let idempotencyKey: String
    let source: String
    let status: String
    let eventJson: String
    let transaction: FinanceCaptureResponse.Transaction?
    let replayed: Bool?
    let error: String?

    enum CodingKeys: String, CodingKey {
      case type
      case idempotencyKey = "idempotency_key"
      case source
      case status
      case eventJson = "event_json"
      case transaction
      case replayed
      case error
    }
  }
}
