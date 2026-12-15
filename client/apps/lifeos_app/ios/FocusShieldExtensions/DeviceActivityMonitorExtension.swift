import DeviceActivity
import Foundation

/// DeviceActivityMonitor extension: re-applies the shield when the Emergency
/// pass interval warns it is about to end.
///
/// `DeviceActivitySchedule` has a 15-minute minimum, so the pass expiry is
/// delivered by `intervalWillEndWarning(for:)` at `intervalEnd - warningTime`
/// (see `EmergencyPassSchedule`); `intervalDidEnd(for:)` stays as the fallback
/// for passes long enough to end the interval directly (TASK-105 AC2).
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {
  private let reapplier = ShieldReapplier()
  private let center = DeviceActivityCenter()

  override func intervalWillEndWarning(for activity: DeviceActivityName) {
    super.intervalWillEndWarning(for: activity)
    guard activity == FocusShieldActivity.emergencyPass else {
      return
    }
    reapplier.reapplyOnExpiry()
    center.stopMonitoring([activity])
  }

  override func intervalDidEnd(for activity: DeviceActivityName) {
    super.intervalDidEnd(for: activity)
    guard activity == FocusShieldActivity.emergencyPass else {
      return
    }
    reapplier.reapplyOnExpiry()
  }
}
