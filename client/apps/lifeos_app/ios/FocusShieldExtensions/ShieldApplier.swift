import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

/// The single seam that writes `ManagedSettingsStore.shield` so unit tests can
/// verify which token sets are applied without constructing opaque tokens
/// (TASK-105 AC1).
protocol ShieldApplying {
  /// Shields the persisted selection's `ApplicationToken` /
  /// `WebDomainToken` / `ActivityCategoryToken` sets. Returns false when no
  /// selection is stored (nothing to shield yet).
  @discardableResult
  func apply(selectionData: Data?) -> Bool

  /// Removes every setting this shield wrote.
  func clear()
}

/// The three `ManagedSettingsStore.shield` properties the Focus Shield
/// writes. A seam over `ManagedSettingsStore` so the Swift tests can observe
/// exactly which token sets `ShieldApplier` passes (TASK-105 AC1).
protocol ShieldSettingsWriting: AnyObject {
  var applications: Set<ApplicationToken>? { get set }
  var webDomains: Set<WebDomainToken>? { get set }
  var applicationCategories: ShieldSettings.ActivityCategoryPolicy<Application>? {
    get set
  }
}

/// Production adapter over `ManagedSettingsStore().shield`.
final class ManagedSettingsShieldStore: ShieldSettingsWriting {
  private let store: ManagedSettingsStore

  init(store: ManagedSettingsStore = ManagedSettingsStore()) {
    self.store = store
  }

  var applications: Set<ApplicationToken>? {
    get { store.shield.applications }
    set { store.shield.applications = newValue }
  }

  var webDomains: Set<WebDomainToken>? {
    get { store.shield.webDomains }
    set { store.shield.webDomains = newValue }
  }

  var applicationCategories:
    ShieldSettings.ActivityCategoryPolicy<Application>?
  {
    get { store.shield.applicationCategories }
    set { store.shield.applicationCategories = newValue }
  }
}

/// Applies and clears the managed shield for the persisted selection
/// (Doc 02 §2.2-11, TASK-105 AC1).
struct ShieldApplier: ShieldApplying {
  private let settings: any ShieldSettingsWriting

  init(settings: any ShieldSettingsWriting = ManagedSettingsShieldStore()) {
    self.settings = settings
  }

  @discardableResult
  func apply(selectionData: Data?) -> Bool {
    guard
      let data = selectionData,
      let selection = try? JSONDecoder().decode(
        FamilyActivitySelection.self,
        from: data
      )
    else {
      return false
    }
    apply(selection: selection)
    return true
  }

  /// Shields the exact `ApplicationToken` and `WebDomainToken` sets the user
  /// selected in `FamilyActivityPicker` (plus any selected category tokens).
  func apply(selection: FamilyActivitySelection) {
    settings.applications = selection.applicationTokens
    settings.webDomains = selection.webDomainTokens
    if selection.categoryTokens.isEmpty {
      settings.applicationCategories = nil
    } else {
      settings.applicationCategories = .specific(
        selection.categoryTokens,
        except: []
      )
    }
  }

  /// Removes every shield setting this app wrote (iOS 15-safe: the targeted
  /// `clearAllSettings()` reset is iOS 16+).
  func clear() {
    settings.applications = nil
    settings.webDomains = nil
    settings.applicationCategories = nil
  }
}

/// The DeviceActivity name used for the Emergency pass auto-reapply interval
/// (Doc 02 §2.3 channel C, TASK-105 AC2).
enum FocusShieldActivity {
  // Computed: `DeviceActivityName` is not `Sendable`, so a static stored
  // instance would trip strict-concurrency checking.
  static var emergencyPass: DeviceActivityName {
    DeviceActivityName("lifeos.focusShield.emergencyPass")
  }
}

/// Schedules the shield auto-reapply after the emergency pass expires.
protocol EmergencyPassScheduling {
  /// Starts a one-shot DeviceActivity interval that ends `seconds` after
  /// `start`; the DeviceActivityMonitor extension re-applies the shield when
  /// the interval ends.
  func scheduleReapply(after seconds: TimeInterval, startingAt start: Date) throws

  /// Stops any pending reapply interval (Laser session ended).
  func stop()
}

/// Production scheduler over `DeviceActivityCenter`.
struct DeviceActivityEmergencyScheduler: EmergencyPassScheduling {
  private let center = DeviceActivityCenter()

  func scheduleReapply(after seconds: TimeInterval, startingAt start: Date) throws {
    let end = start.addingTimeInterval(seconds)
    let calendar = Calendar.current
    let schedule = DeviceActivitySchedule(
      intervalStart: calendar.dateComponents([.hour, .minute, .second], from: start),
      intervalEnd: calendar.dateComponents([.hour, .minute, .second], from: end),
      repeats: false
    )
    center.stopMonitoring([FocusShieldActivity.emergencyPass])
    try center.startMonitoring(FocusShieldActivity.emergencyPass, during: schedule)
  }

  func stop() {
    center.stopMonitoring([FocusShieldActivity.emergencyPass])
  }
}

/// Re-applies the shield when the emergency-pass interval ends. Shared by the
/// DeviceActivityMonitor extension and the Swift test target (TASK-105 AC2).
struct ShieldReapplier {
  private let stateStore: ShieldStateStore
  private let applier: any ShieldApplying

  init(
    stateStore: ShieldStateStore = ShieldStateStore(),
    applier: any ShieldApplying = ShieldApplier()
  ) {
    self.stateStore = stateStore
    self.applier = applier
  }

  /// Clears the emergency marker and re-applies the persisted token sets when
  /// the Laser session is still active; otherwise keeps the shield clear.
  @discardableResult
  func reapplyOnExpiry(now: Date = Date()) -> Bool {
    let state = stateStore.mutate { state in
      state.emergencyUntilIso = nil
      state.updatedAtIso = FocusShieldDate.iso(now)
    }
    guard state.active else {
      applier.clear()
      return false
    }
    return applier.apply(selectionData: state.selectionData)
  }
}
