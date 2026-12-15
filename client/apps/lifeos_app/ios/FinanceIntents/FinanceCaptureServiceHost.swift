import Foundation

/// Resolves the bundled downloadable shortcut template configurations
/// (Banque Misr, CIB, NBE, InstaPay, Vodafone Cash — TASK-204A).
enum FinanceCaptureTemplateCatalog {
  static let templateTypes = ["banque_misr", "cib", "nbe", "instapay", "vodafone_cash"]

  static func normalizedType(_ type: String) -> String {
    type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
  }

  static func resolve(type: String, bundle: Bundle) -> URL? {
    let normalized = normalizedType(type)
    guard templateTypes.contains(normalized) else { return nil }
    return bundle.url(forResource: normalized, withExtension: "json")
  }
}

/// Swift host behind the Pigeon `FinanceCaptureService` contract
/// (Doc 07 §3.2-9, Doc 03 §4.2, TASK-204A).
final class FinanceCaptureServiceHost: FinanceCaptureService {
  private let runtimeProvider: () -> FinanceCaptureRuntime

  init(runtimeProvider: @escaping () -> FinanceCaptureRuntime = { FinanceCaptureRuntime.current }) {
    self.runtimeProvider = runtimeProvider
  }

  /// Registers the review notification category, requests notification
  /// authorization so the 1-tap Confirm/Edit notification can present, and
  /// returns a JSON status for the Flutter layer.
  func registerAppIntents() async throws -> String {
    let runtime = runtimeProvider()
    runtime.notifier.registerReviewCategory()
    let authorized = await runtime.notifier.requestAuthorization()
    let status: [String: Any] = [
      "authorization_granted": authorized,
      "category": FinanceReviewNotifier.categoryIdentifier,
      "registered": true,
    ]
    guard
      let data = try? JSONSerialization.data(withJSONObject: status, options: [.sortedKeys]),
      let json = String(data: data, encoding: .utf8)
    else {
      return "{\"category\":\"\(FinanceReviewNotifier.categoryIdentifier)\",\"registered\":true}"
    }
    return json
  }

  /// Drains the App Group queue: posts pending captures idempotently and
  /// returns each JSON event record, including queued review actions.
  func fetchPendingShortcutEvents() async throws -> [String] {
    let runtime = runtimeProvider()
    return await runtime.coordinator.drainQueue()
  }

  /// Returns the file URL string of the bundled template configuration for
  /// `banque_misr`, `cib`, `nbe`, `instapay` or `vodafone_cash`.
  func exportShortcutTemplateUrl(type: String) async throws -> String {
    let runtime = runtimeProvider()
    guard
      let url = FinanceCaptureTemplateCatalog.resolve(
        type: type,
        bundle: runtime.templatesBundle
      )
    else {
      throw FinanceCaptureError(
        code: "unknown_template_type",
        message: "Unknown shortcut template type: \(type)",
        details: nil
      )
    }
    return url.absoluteString
  }
}
