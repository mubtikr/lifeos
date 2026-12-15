import Foundation
import ManagedSettings

/// ShieldAction extension: handles the two buttons on the Obsidian Shield
/// (Doc 01 §5-19.2, Doc 02 §2.2-11, TASK-105).
///
/// The shield screen itself cannot collect the mandatory Emergency pass
/// reason category (Doc 02 §2.3 channel C), so the muted
/// "Emergency 5-Min Unlock" button queues a pending bypass request in the App
/// Group and closes the blocked app. The Flutter app drains the request and
/// presents the bypass channels, where the reason is chosen before
/// `grantEmergencyPass` clears the shield (AC2).
final class ShieldActionExtension: ShieldActionDelegate {
  private let store = ShieldStateStore()

  override func handle(
    action: ShieldAction,
    for application: ApplicationToken,
    completionHandler: @escaping (ShieldActionResponse) -> Void
  ) {
    respond(to: action, completionHandler: completionHandler)
  }

  override func handle(
    action: ShieldAction,
    for webDomain: WebDomainToken,
    completionHandler: @escaping (ShieldActionResponse) -> Void
  ) {
    respond(to: action, completionHandler: completionHandler)
  }

  override func handle(
    action: ShieldAction,
    for category: ActivityCategoryToken,
    completionHandler: @escaping (ShieldActionResponse) -> Void
  ) {
    respond(to: action, completionHandler: completionHandler)
  }

  private func respond(
    to action: ShieldAction,
    completionHandler: @escaping (ShieldActionResponse) -> Void
  ) {
    switch action {
    case .primaryButtonPressed:
      // "Return to Highlight": close the blocked app, back to the Home screen.
      completionHandler(.close)
    case .secondaryButtonPressed:
      store.recordPendingBypassRequest()
      completionHandler(.close)
    @unknown default:
      completionHandler(.close)
    }
  }
}
