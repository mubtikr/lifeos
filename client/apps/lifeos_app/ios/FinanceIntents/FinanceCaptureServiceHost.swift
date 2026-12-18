import Foundation
import UIKit

/// Resolves the bundled downloadable shortcut template configurations
/// (Banque Misr, CIB, NBE, QNB, InstaPay, Vodafone Cash — TASK-204A,
/// T-P5-07).
enum FinanceCaptureTemplateCatalog {
  static let templateTypes = [
    "banque_misr", "cib", "nbe", "qnb", "instapay", "vodafone_cash",
  ]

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
  /// Presents the native iOS share sheet for a bundled template URL.
  typealias SharePresenter = @MainActor (URL) throws -> Void

  private let runtimeProvider: () -> FinanceCaptureRuntime
  private let sharePresenter: SharePresenter

  init(
    runtimeProvider: @escaping () -> FinanceCaptureRuntime = { FinanceCaptureRuntime.current },
    sharePresenter: @escaping SharePresenter = FinanceCaptureServiceHost.presentSystemShareSheet
  ) {
    self.runtimeProvider = runtimeProvider
    self.sharePresenter = sharePresenter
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
  /// `banque_misr`, `cib`, `nbe`, `qnb`, `instapay` or `vodafone_cash`.
  func exportShortcutTemplateUrl(type: String) async throws -> String {
    try resolveTemplateUrl(type: type).absoluteString
  }

  /// Resolves the bundled template configuration for [type] and presents the
  /// native share sheet; returns the shared file's name.
  func shareShortcutTemplate(type: String) async throws -> String {
    let url = try resolveTemplateUrl(type: type)
    try await sharePresenter(url)
    return url.lastPathComponent
  }

  private func resolveTemplateUrl(type: String) throws -> URL {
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
    return url
  }

  /// Presents a `UIActivityViewController` from the top-most view controller
  /// (iPad popover anchored at the window centre).
  @MainActor
  static func presentSystemShareSheet(for url: URL) throws {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
    guard
      let root = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
        ?? scene?.windows.first?.rootViewController
    else {
      throw FinanceCaptureError(
        code: "share_unavailable",
        message: "No active window is available to present the share sheet",
        details: nil
      )
    }
    var top = root
    while let presented = top.presentedViewController {
      top = presented
    }
    let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
    if let popover = controller.popoverPresentationController {
      popover.sourceView = top.view
      popover.sourceRect = CGRect(
        x: top.view.bounds.midX,
        y: top.view.bounds.midY,
        width: 0,
        height: 0
      )
      popover.permittedArrowDirections = []
    }
    top.present(controller, animated: true)
  }
}
