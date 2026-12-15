import Foundation
import Testing
@testable import Runner

struct FinanceReviewNotifierTests {
  @Test func reviewCategoryCarriesTheOneTapConfirmAndEditActions() throws {
    let category = FinanceReviewNotifier.reviewCategory()
    #expect(category.identifier == "lifeos.finance.review")
    let actionIdentifiers = category.actions.map { $0.identifier }
    #expect(actionIdentifiers == ["lifeos.finance.confirm", "lifeos.finance.edit"])
    #expect(category.actions.allSatisfy { !$0.title.isEmpty })
  }

  @Test func confirmAndEditActionsRecordReplayableQueueEvents() throws {
    let confirm = try #require(
      FinanceReviewAction.record(
        action: FinanceReviewNotifier.confirmActionIdentifier,
        transactionId: "tx-1",
        occurredAtIso: "2026-12-15T10:00:00.000Z"
      )
    )
    let confirmJson = try jsonDictionary(confirm)
    #expect(confirmJson["type"] as? String == "review_action")
    #expect(confirmJson["action"] as? String == "confirm")
    #expect(confirmJson["transaction_id"] as? String == "tx-1")

    let edit = try #require(
      FinanceReviewAction.record(
        action: FinanceReviewNotifier.editActionIdentifier,
        transactionId: "tx-2",
        occurredAtIso: "2026-12-15T10:01:00.000Z"
      )
    )
    #expect(try jsonDictionary(edit)["action"] as? String == "edit")

    #expect(
      FinanceReviewAction.record(
        action: "some.other.action",
        transactionId: "tx-1",
        occurredAtIso: "2026-12-15T10:00:00.000Z"
      ) == nil
    )
    #expect(
      FinanceReviewAction.record(
        action: FinanceReviewNotifier.confirmActionIdentifier,
        transactionId: "",
        occurredAtIso: "2026-12-15T10:00:00.000Z"
      ) == nil
    )
  }

  @Test func mergedCategoriesAccumulateInsteadOfReplacing() {
    let first = UNNotificationCategory(identifier: "lifeos.tests.other", actions: [], intentIdentifiers: [], options: [])
    _ = FinanceReviewNotifier.mergedCategories(adding: first)
    let merged = FinanceReviewNotifier.mergedCategories(adding: FinanceReviewNotifier.reviewCategory())
    #expect(merged.contains(first))
    #expect(merged.contains(FinanceReviewNotifier.reviewCategory()))
  }

  @Test func appLaunchBootstrapRegistersCategoryAndRequestsAuthorization() async throws {
    let notifier = RecordingReviewNotifier()
    FinanceIntentsSetup.bootstrap(notifier: notifier)
    #expect(notifier.categoryRegistered)
    for _ in 0..<20 where !notifier.authorizationRequested {
      try await Task.sleep(nanoseconds: 10_000_000)
    }
    #expect(notifier.authorizationRequested)
  }

  @Test func reviewCopyIsCalmAndBilingual() {
    let transaction = makeCaptureResponse(id: "tx-1", triageStatus: "pending_review").transaction
    #expect(FinanceReviewCopy.summary(for: transaction) == "mohamed@instapay · 3200.00 EGP")
    #expect(!FinanceReviewCopy.reviewTitle.isEmpty)
    #expect(!FinanceReviewCopy.confirmActionTitle.isEmpty)
    #expect(!FinanceReviewCopy.editActionTitle.isEmpty)
    #expect(transaction.needsReview)
    let autoTransaction = makeCaptureResponse(id: "tx-2", triageStatus: "auto").transaction
    #expect(!autoTransaction.needsReview)
  }
}
