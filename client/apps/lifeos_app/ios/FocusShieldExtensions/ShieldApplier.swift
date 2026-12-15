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

/// Pure plan for the DeviceActivity schedule that wakes the shield back up
/// when an Emergency pass expires.
///
/// Apple enforces a 15-minute minimum `DeviceActivitySchedule` interval
/// (`DeviceActivityCenter.MonitoringError.intervalTooShort`), so a 5-minute
/// pass cannot be scheduled directly. The plan therefore uses a 15-minute
/// one-shot interval whose `warningTime` is `interval - passDuration`: the
/// system delivers `intervalWillEndWarning(for:)` exactly when the pass
/// expires (10 minutes before the 15-minute interval ends), and the monitor
/// extension re-applies the shield there.
struct EmergencyPassSchedule: Equatable, Sendable {
  /// The shortest interval `DeviceActivityCenter` accepts.
  static let minimumInterval: TimeInterval = 15 * 60

  /// The actual one-shot DeviceActivity interval (>= 15 minutes).
  let interval: TimeInterval

  /// How long before `intervalEnd` the warning callback fires. Zero means
  /// the pass is long enough to rely on `intervalDidEnd` instead.
  let warningLead: TimeInterval

  init(passDuration seconds: TimeInterval) {
    let clamped = max(seconds, 1)
    interval = max(clamped, Self.minimumInterval)
    warningLead = max(0, interval - clamped)
  }

  /// Builds the `DeviceActivitySchedule` starting at `start`.
  func schedule(
    startingAt start: Date,
    calendar: Calendar = .current
  ) -> DeviceActivitySchedule {
    let end = start.addingTimeInterval(interval)
    var warning: DateComponents?
    if warningLead > 0 {
      let wholeSeconds = Int(warningLead.rounded())
      warning = DateComponents(
        minute: wholeSeconds / 60,
        second: wholeSeconds % 60
      )
    }
    return DeviceActivitySchedule(
      intervalStart: calendar.dateComponents(
        [.hour, .minute, .second],
        from: start
      ),
      intervalEnd: calendar.dateComponents(
        [.hour, .minute, .second],
        from: end
      ),
      repeats: false,
      warningTime: warning
    )
  }
}

/// Schedules the shield auto-reapply after the emergency pass expires.
protocol EmergencyPassScheduling {
  /// Starts the one-shot DeviceActivity interval whose `intervalDidEnd` /
  /// `intervalWillEndWarning` re-applies the shield at the pass expiry.
  func scheduleReapply(after seconds: TimeInterval, startingAt start: Date) throws

  /// Stops any pending reapply interval (Laser session ended).
  func stop()
}

/// Production scheduler over `DeviceActivityCenter`.
struct DeviceActivityEmergencyScheduler: EmergencyPassScheduling {
  private let center = DeviceActivityCenter()

  func scheduleReapply(after seconds: TimeInterval, startingAt start: Date) throws {
    let schedule = EmergencyPassSchedule(passDuration: seconds)
      .schedule(startingAt: start)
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
