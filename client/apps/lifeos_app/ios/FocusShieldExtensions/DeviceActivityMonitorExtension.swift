import DeviceActivity
import Foundation

/// DeviceActivityMonitor extension: re-applies the shield when the Emergency
/// pass interval ends (Doc 02 §2.3 channel C, TASK-105 AC2).
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {
  private let reapplier = ShieldReapplier()

  override func intervalDidEnd(for activity: DeviceActivityName) {
    super.intervalDidEnd(for: activity)
    guard activity == FocusShieldActivity.emergencyPass else {
      return
    }
    reapplier.reapplyOnExpiry()
  }
}
