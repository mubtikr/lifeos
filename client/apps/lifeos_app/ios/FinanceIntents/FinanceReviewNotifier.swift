import Foundation
import os
import UserNotifications

/// Calm, bilingual review copy for the interactive Confirm/Edit notification
/// (Doc 01 §8-7 bilingual integrity, TASK-204A). The title matches the
/// backend notification orchestrator's transaction copy ("Review this charge").
enum FinanceReviewCopy {
  static var isArabic: Bool {
    if #available(iOS 16.0, *) {
      return Locale.current.language.languageCode?.identifier == "ar"
    }
    return Locale.preferredLanguages.first?.hasPrefix("ar") ?? false
  }

  static var reviewTitle: String {
    isArabic ? "راجع هذه العملية" : "Review this charge"
  }

  static var confirmActionTitle: String {
    isArabic ? "تأكيد" : "Confirm"
  }

  static var editActionTitle: String {
    isArabic ? "تعديل" : "Edit"
  }

  static func summary(for transaction: FinanceCaptureResponse.Transaction) -> String {
    let amount = "\(transaction.amount) \(transaction.currency)"
    let name = transaction.displayName
    return name.isEmpty ? amount : "\(name) · \(amount)"
  }
}

protocol FinanceReviewNotifying: Sendable {
  /// Registers the interactive review category and the action handler.
  func registerReviewCategory()
  /// Requests notification permission so the review notification can present.
  func requestAuthorization() async -> Bool
  /// Posts the 1-tap Confirm/Edit notification when Laya routes to review.
  func notifyReview(
    transaction: FinanceCaptureResponse.Transaction,
    idempotencyKey: String
  ) async
}

/// Builds the queued JSON record for a Confirm/Edit notification action
/// (replayed by the Flutter consumer via `fetchPendingShortcutEvents`).
enum FinanceReviewAction {
  static let queueEventType = "review_action"

  static func actionName(for identifier: String) -> String? {
    switch identifier {
    case FinanceReviewNotifier.confirmActionIdentifier: return "confirm"
    case FinanceReviewNotifier.editActionIdentifier: return "edit"
    default: return nil
    }
  }

  static func record(
    action identifier: String,
    transactionId: String,
    occurredAtIso: String
  ) -> String? {
    guard let action = actionName(for: identifier), !transactionId.isEmpty else { return nil }
    let payload: [String: String] = [
      "action": action,
      "occurred_at_iso": occurredAtIso,
      "transaction_id": transactionId,
      "type": queueEventType,
    ]
    guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    else {
      return nil
    }
    return String(data: data, encoding: .utf8)
  }
}

/// Posts the interactive review notification through
/// `UNUserNotificationCenter` (Doc 03 §4.2 Channel 1/2, TASK-204A).
final class FinanceReviewNotifier: FinanceReviewNotifying, @unchecked Sendable {
  static let categoryIdentifier = "lifeos.finance.review"
  static let confirmActionIdentifier = "lifeos.finance.confirm"
  static let editActionIdentifier = "lifeos.finance.edit"
  static let shared = FinanceReviewNotifier()

  private let center: UNUserNotificationCenter
  private let delegateBox: FinanceReviewNotificationDelegate

  init(center: UNUserNotificationCenter = .current()) {
    self.center = center
    self.delegateBox = FinanceReviewNotificationDelegate(center: center)
  }

  /// The interactive category with the 1-tap Confirm/Edit actions.
  static func reviewCategory() -> UNNotificationCategory {
    let confirm = UNNotificationAction(
      identifier: confirmActionIdentifier,
      title: FinanceReviewCopy.confirmActionTitle,
      options: []
    )
    let edit = UNNotificationAction(
      identifier: editActionIdentifier,
      title: FinanceReviewCopy.editActionTitle,
      options: []
    )
    return UNNotificationCategory(
      identifier: categoryIdentifier,
      actions: [confirm, edit],
      intentIdentifiers: [],
      options: []
    )
  }

  /// `UNUserNotificationCenter` offers no read-back of registered categories,
  /// so the notifier keeps a process-wide registry and merges into it instead
  /// of replacing the whole category set on every registration.
  private static let categoryLock = NSLock()
  private static var registeredCategories: Set<UNNotificationCategory> = []

  static func mergedCategories(adding category: UNNotificationCategory) -> Set<UNNotificationCategory> {
    categoryLock.lock()
    defer { categoryLock.unlock() }
    registeredCategories.insert(category)
    return registeredCategories
  }

  func registerReviewCategory() {
    delegateBox.install()
    center.setNotificationCategories(
      Self.mergedCategories(adding: Self.reviewCategory())
    )
  }

  func requestAuthorization() async -> Bool {
    do {
      return try await center.requestAuthorization(options: [.alert, .sound])
    } catch {
      return false
    }
  }

  /// Requests authorization only when the user has not been asked yet; an
  /// already-decided permission returns immediately without a prompt.
  func ensureAuthorization() async {
    let settings = await center.notificationSettings()
    guard settings.authorizationStatus == .notDetermined else { return }
    _ = await requestAuthorization()
  }

  func notifyReview(
    transaction: FinanceCaptureResponse.Transaction,
    idempotencyKey: String
  ) async {
    // A Personal Automation AppIntent runs without a Dart consumer, so the
    // notifier is self-sufficient: it registers the Confirm/Edit category and
    // requests authorization when still undetermined before posting.
    registerReviewCategory()
    await ensureAuthorization()
    let content = UNMutableNotificationContent()
    content.title = FinanceReviewCopy.reviewTitle
    content.body = FinanceReviewCopy.summary(for: transaction)
    content.sound = .default
    content.categoryIdentifier = Self.categoryIdentifier
    content.userInfo = [
      "transaction_id": transaction.id,
      "idempotency_key": idempotencyKey,
      "route": "review",
    ]
    let request = UNNotificationRequest(
      identifier: "finance.review.\(transaction.id)",
      content: content,
      trigger: nil
    )
    do {
      try await center.add(request)
    } catch {
      // A notification failure must never drop the captured transaction.
      FinanceLog.notification.error("review notification failed: \(error.localizedDescription, privacy: .public)")
    }
  }
}

enum FinanceLog {
  static let notification = Logger(subsystem: "com.lifeos.lifeosApp", category: "finance.notification")
  static let capture = Logger(subsystem: "com.lifeos.lifeosApp", category: "finance.capture")
}

/// Handles Confirm/Edit taps: records the action into the App Group queue for
/// the TASK-204B consumer; presents banners while the app is foreground.
final class FinanceReviewNotificationDelegate: NSObject, UNUserNotificationCenterDelegate,
  @unchecked Sendable
{
  private let center: UNUserNotificationCenter
  private let queueProvider: () -> FinanceCaptureQueue?
  private weak var forwardedDelegate: (any UNUserNotificationCenterDelegate)?

  init(
    center: UNUserNotificationCenter,
    queueProvider: @escaping () -> FinanceCaptureQueue? = {
      FinanceCaptureRuntime.current.queue
    }
  ) {
    self.center = center
    self.queueProvider = queueProvider
    super.init()
  }

  /// Installs the delegate while preserving any previous delegate so unrelated
  /// notification handling keeps working.
  func install() {
    let current = center.delegate as AnyObject?
    guard current !== self else { return }
    forwardedDelegate = center.delegate
    center.delegate = self
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    let defaultOptions: UNNotificationPresentationOptions = [.banner, .sound, .list]
    guard let forwarded = forwardedDelegate else { return defaultOptions }
    let selector = #selector(
      UNUserNotificationCenterDelegate.userNotificationCenter(_:willPresent:withCompletionHandler:)
    )
    guard forwarded.responds(to: selector) else { return defaultOptions }
    return await withCheckedContinuation { continuation in
      forwarded.userNotificationCenter?(center, willPresent: notification) { options in
        continuation.resume(returning: options)
      }
    }
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse
  ) async {
    guard
      response.notification.request.content.categoryIdentifier
        == FinanceReviewNotifier.categoryIdentifier
    else {
      await forwardDidReceive(center, response: response)
      return
    }
    handleReviewAction(response)
  }

  private func forwardDidReceive(
    _ center: UNUserNotificationCenter,
    response: UNNotificationResponse
  ) async {
    guard let forwarded = forwardedDelegate else { return }
    let selector = #selector(
      UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:withCompletionHandler:)
    )
    guard forwarded.responds(to: selector) else { return }
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      forwarded.userNotificationCenter?(center, didReceive: response) {
        continuation.resume()
      }
    }
  }

  private func handleReviewAction(_ response: UNNotificationResponse) {
    let userInfo = response.notification.request.content.userInfo
    guard let transactionId = userInfo["transaction_id"] as? String else { return }
    guard
      let json = FinanceReviewAction.record(
        action: response.actionIdentifier,
        transactionId: transactionId,
        occurredAtIso: FinanceCaptureDate.iso(Date())
      )
    else {
      return
    }
    guard let queue = queueProvider() else {
      FinanceLog.notification.error("review action dropped: App Group queue unavailable")
      return
    }
    do {
      try queue.appendEvent(json)
    } catch {
      // One retry (busy_timeout already absorbs short concurrent writes);
      // never fail silently if the action still cannot be persisted.
      do {
        try queue.appendEvent(json)
      } catch let retryError {
        FinanceLog.notification.error(
          "review action not persisted: \(retryError.localizedDescription, privacy: .public)"
        )
      }
    }
  }
}
