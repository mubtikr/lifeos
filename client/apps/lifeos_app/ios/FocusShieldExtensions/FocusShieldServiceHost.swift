import FamilyControls
import Foundation
import SwiftUI
import UIKit

/// Swift host behind the Pigeon `FocusShieldService` contract
/// (Doc 07 §3.2-6, Doc 02 §2.2–2.3, Doc 01 §5-19, TASK-105). Compiled into
/// the Runner target like HealthBridge and LifeOSWidgets.
///
/// On iOS `ApplicationToken` / `WebDomainToken` values can only originate
/// from `FamilyActivityPicker`; `applyShield(bundleIds:domains:mode:)` records
/// the Android-ready identifiers for parity and shields the persisted
/// selection's token sets through `ManagedSettingsStore`.
final class FocusShieldServiceHost: FocusShieldService {
  private let stateStore: ShieldStateStore
  private let applier: any ShieldApplying
  private let scheduler: any EmergencyPassScheduling

  init(
    stateStore: ShieldStateStore = ShieldStateStore(),
    applier: any ShieldApplying = ShieldApplier(),
    scheduler: any EmergencyPassScheduling = DeviceActivityEmergencyScheduler()
  ) {
    self.stateStore = stateStore
    self.applier = applier
    self.scheduler = scheduler
  }

  func requestAuthorization() async throws -> Bool {
    // `requestAuthorization(for:)` is iOS 16+; the host's deployment floor is
    // iOS 15, where FamilyControls authorization is unavailable (calm false).
    guard #available(iOS 16.0, *) else {
      return false
    }
    do {
      try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    } catch {
      return false
    }
    return AuthorizationCenter.shared.authorizationStatus == .approved
  }

  /// Persists the Laser session shield state and shields the selected
  /// `ApplicationToken` / `WebDomainToken` sets via `ManagedSettingsStore`
  /// (AC1). While an Emergency pass is still running the shield stays clear
  /// (AC2).
  func applyShield(
    bundleIds: [String],
    domains: [String],
    mode: String
  ) async throws {
    let now = Date()
    let state = stateStore.mutate { state in
      state.active = true
      state.mode = FocusShieldMode.normalized(mode)
      state.bundleIds = bundleIds
      state.domains = domains
      state.updatedAtIso = FocusShieldDate.iso(now)
    }
    guard !state.isEmergencyActive(at: now) else {
      return
    }
    applier.apply(selectionData: state.selectionData)
  }

  /// Removes the shield and stops any pending auto-reapply (Laser ended).
  func clearShield() async throws {
    scheduler.stop()
    applier.clear()
    stateStore.mutate { state in
      state.active = false
      state.emergencyUntilIso = nil
      state.updatedAtIso = FocusShieldDate.iso(Date())
    }
  }

  /// Clears the shield immediately and schedules the DeviceActivity interval
  /// that re-applies it when the pass expires (AC2).
  func grantEmergencyPass(minutes: Int64, reason: String) async throws {
    let clampedMinutes = max(1, min(Int(minutes), 24 * 60))
    let seconds = TimeInterval(clampedMinutes * 60)
    let now = Date()
    let until = now.addingTimeInterval(seconds)
    do {
      try scheduler.scheduleReapply(after: seconds, startingAt: now)
    } catch {
      throw FocusShieldError(
        code: "schedule_failed",
        message: "Could not schedule the shield auto-reapply.",
        details: nil
      )
    }
    applier.clear()
    stateStore.mutate { state in
      state.emergencyUntilIso = FocusShieldDate.iso(until)
      state.updatedAtIso = FocusShieldDate.iso(now)
    }
  }

  func drainPendingBypassRequests() async throws -> [String] {
    stateStore.drainPendingBypassRequests()
  }

  func presentShieldSelectionPicker() async throws -> Bool {
    await presentPicker()
  }

  @MainActor
  private func presentPicker() async -> Bool {
    guard let root = Self.topViewController() else {
      return false
    }
    let selected: FamilyActivitySelection? = await withCheckedContinuation {
      (continuation: CheckedContinuation<FamilyActivitySelection?, Never>) in
      let draft = ShieldSelectionDraft(
        initialData: stateStore.read().selectionData
      )
      let view = ShieldSelectionPickerView(draft: draft) { [weak self] chosen in
        if let self {
          let data = try? JSONEncoder().encode(chosen)
          self.stateStore.mutate { state in
            state.selectionData = data
            state.updatedAtIso = FocusShieldDate.iso(Date())
          }
        }
        root.dismiss(animated: true) {
          continuation.resume(returning: chosen)
        }
      }
      let controller = UIHostingController(rootView: view)
      controller.modalPresentationStyle = .fullScreen
      root.present(controller, animated: true)
    }
    guard let selected else {
      return false
    }
    return !selected.applicationTokens.isEmpty
      || !selected.webDomainTokens.isEmpty
      || !selected.categoryTokens.isEmpty
  }

  @MainActor
  private static func topViewController(
    base: UIViewController? = nil
  ) -> UIViewController? {
    let root =
      base
      ?? UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first { $0.isKeyWindow }?
        .rootViewController
    if let nav = root as? UINavigationController {
      return topViewController(base: nav.visibleViewController)
    }
    if let tab = root as? UITabBarController {
      return topViewController(base: tab.selectedViewController)
    }
    if let presented = root?.presentedViewController {
      return topViewController(base: presented)
    }
    return root
  }
}
