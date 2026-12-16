import ActivityKit
import Foundation

/// Attributes of the Fasted Coffee/Meal Buffer Live Activity (Doc 03 §3.4-2,
/// Doc 07 §6.7-60, TASK-304B plan D8).
///
/// Started when a fasted medication (e.g. Levothyroxine) is logged; the
/// countdown runs to the exact minute coffee/meal becomes safe (30–60m
/// window). `staleDate` marks the content stale, and the host's scheduled
/// expiry task explicitly ends the activity at `safeAt`.
@available(iOS 16.1, *)
struct RegimenBufferActivityAttributes: ActivityAttributes {
  /// Live state of the running fasted buffer.
  struct ContentState: Codable, Hashable {
    /// When the fasted dose was taken.
    var takenAt: Date

    /// The exact minute coffee/meal becomes safe.
    var safeAt: Date

    /// Whole minutes remaining at [now] (rounded up, never negative).
    func remainingMinutes(at now: Date) -> Int {
      let remaining = max(0, safeAt.timeIntervalSince(now))
      return Int((remaining / 60).rounded(.up))
    }

    /// True while the buffer has not yet elapsed at [now].
    func isActive(at now: Date) -> Bool {
      safeAt > now
    }

    /// Elapsed fraction 0…1 of the buffer window.
    func elapsedFraction(at now: Date) -> Double {
      let total = safeAt.timeIntervalSince(takenAt)
      guard total > 0 else {
        return 0
      }
      let elapsed = now.timeIntervalSince(takenAt)
      return min(max(elapsed / total, 0), 1)
    }
  }

  /// Name of the logged fasted medication shown in the activity.
  var regimenName: String
}
