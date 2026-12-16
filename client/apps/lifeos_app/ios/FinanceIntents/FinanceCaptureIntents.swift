import AppIntents
import Foundation

/// Dialog copy for the AppIntent result card.
enum FinanceTriageDialogue {
  static func text(for outcome: FinanceCaptureOutcome) -> String {
    switch outcome.delivery {
    case .posted:
      return outcome.triageSummary
    case .queued:
      return FinanceReviewCopy.isArabic
        ? "تم الحفظ دون اتصال — ستتم المزامنة عند عودة الشبكة"
        : "Saved offline — will sync when online"
    case .rejected:
      return FinanceReviewCopy.isArabic
        ? "تعذر حفظ هذه العملية"
        : "Could not capture this transaction"
    }
  }
}

/// Apple Pay NFC tap-to-pay capture AppIntent (Doc 03 §4.2 Channel 1,
/// TASK-204A). Personal Automations invoke it with Merchant, Amount, Card and
/// Timestamp; it posts to `POST /api/v1/finance/capture` with a deterministic
/// Idempotency-Key, queues offline in App Group SQLite, and posts the 1-tap
/// Confirm/Edit notification when Laya routes the capture to review.
@available(iOS 17.0, *)
struct CaptureWalletTransactionIntent: AppIntent {
  static let title: LocalizedStringResource = "Capture Wallet Transaction"
  static let description = IntentDescription(
    "Captures a tap-to-pay wallet transaction and sends it to LifeOS finance triage."
  )
  static let openAppWhenRun: Bool = false

  @Parameter(title: "Merchant")
  var merchant: String?

  @Parameter(title: "Amount", description: "Exact decimal amount, e.g. 185.00")
  var amount: String

  @Parameter(title: "Currency", description: "ISO-4217 code, e.g. EGP")
  var currency: String?

  @Parameter(title: "Card Identifier")
  var cardIdentifier: String?

  @Parameter(title: "Timestamp")
  var timestamp: Date?

  /// Optional injected runtime for tests; production resolves
  /// `FinanceCaptureRuntime.current`.
  var runtimeOverride: FinanceCaptureRuntime?

  init() {}

  init(
    merchant: String?,
    amount: String,
    currency: String? = "EGP",
    cardIdentifier: String? = nil,
    timestamp: Date? = nil,
    runtime: FinanceCaptureRuntime? = nil
  ) {
    self.merchant = merchant
    self.amount = amount
    self.currency = currency
    self.cardIdentifier = cardIdentifier
    self.timestamp = timestamp
    self.runtimeOverride = runtime
  }

  /// Runs the capture and returns the structured outcome (shared by
  /// `perform()` and the acceptance tests).
  func performCapture() async -> FinanceCaptureOutcome {
    guard let normalizedAmount = FinanceAmountNormalizer.normalize(amount) else {
      return FinanceCaptureOutcome(
        delivery: .rejected,
        idempotencyKey: "",
        response: nil,
        error: "invalid_amount"
      )
    }
    let cleanMerchant = merchant?.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanCard = cardIdentifier?.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanCurrency = currency?.trimmingCharacters(in: .whitespacesAndNewlines)
    let event = FinanceCaptureEvent(
      kind: .walletTransaction,
      occurredAtIso: FinanceCaptureDate.iso(timestamp ?? Date()),
      rawText: nil,
      sender: nil,
      merchant: (cleanMerchant?.isEmpty ?? true) ? nil : cleanMerchant,
      amount: normalizedAmount,
      currency: (cleanCurrency?.isEmpty ?? true) ? "EGP" : cleanCurrency,
      cardIdentifier: (cleanCard?.isEmpty ?? true) ? nil : cleanCard
    )
    return await (runtimeOverride ?? FinanceCaptureRuntime.current).coordinator.capture(event)
  }

  func perform() async throws -> some IntentResult & ProvidesDialog {
    let outcome = await performCapture()
    if outcome.error == "invalid_amount" {
      return .result(
        dialog: IntentDialog(
          FinanceReviewCopy.isArabic
            ? "أدخل مبلغاً صحيحاً مثل 185.00"
            : "Enter a positive decimal amount like 185.00"
        )
      )
    }
    let dialog = FinanceTriageDialogue.text(for: outcome)
    return .result(dialog: "\(dialog)")
  }
}

/// Incoming Bank / InstaPay / Vodafone Cash SMS capture AppIntent
/// (Doc 03 §4.2 Channel 2, TASK-204A). The SMS body travels verbatim as
/// `raw_text`; the sender stays on-device metadata (the wire contract has no
/// sender field and Doc 07 §4.1 fixture accuracy depends on verbatim text).
///
/// The deterministic Idempotency-Key covers sender + verbatim text, and adds
/// the timestamp only when Shortcuts supplies one — so re-invoking the same
/// SMS automation stays idempotent when the message date is unavailable.
@available(iOS 17.0, *)
struct CaptureBankSmsIntent: AppIntent {
  static let title: LocalizedStringResource = "Capture Bank SMS"
  static let description = IntentDescription(
    "Captures a bank, InstaPay or mobile-wallet SMS and sends it to LifeOS finance triage."
  )
  static let openAppWhenRun: Bool = false

  @Parameter(title: "Message Text")
  var rawText: String

  @Parameter(title: "Sender")
  var sender: String?

  @Parameter(title: "Timestamp")
  var timestamp: Date?

  /// Optional injected runtime for tests; production resolves
  /// `FinanceCaptureRuntime.current`.
  var runtimeOverride: FinanceCaptureRuntime?

  init() {}

  init(
    rawText: String,
    sender: String? = nil,
    timestamp: Date? = nil,
    runtime: FinanceCaptureRuntime? = nil
  ) {
    self.rawText = rawText
    self.sender = sender
    self.timestamp = timestamp
    self.runtimeOverride = runtime
  }

  /// Runs the capture and returns the structured outcome (shared by
  /// `perform()` and the acceptance tests).
  func performCapture() async -> FinanceCaptureOutcome {
    let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
      return FinanceCaptureOutcome(
        delivery: .rejected,
        idempotencyKey: "",
        response: nil,
        error: "empty_message"
      )
    }
    let cleanSender = sender?.trimmingCharacters(in: .whitespacesAndNewlines)
    let event = FinanceCaptureEvent(
      kind: .bankSms,
      occurredAtIso: timestamp.map { FinanceCaptureDate.iso($0) },
      rawText: rawText,
      sender: (cleanSender?.isEmpty ?? true) ? nil : cleanSender,
      merchant: nil,
      amount: nil,
      currency: nil,
      cardIdentifier: nil
    )
    return await (runtimeOverride ?? FinanceCaptureRuntime.current).coordinator.capture(event)
  }

  func perform() async throws -> some IntentResult & ProvidesDialog {
    let outcome = await performCapture()
    if outcome.error == "empty_message" {
      return .result(
        dialog: IntentDialog(
          FinanceReviewCopy.isArabic ? "نص الرسالة فارغ" : "Message text is empty"
        )
      )
    }
    let dialog = FinanceTriageDialogue.text(for: outcome)
    return .result(dialog: "\(dialog)")
  }
}
