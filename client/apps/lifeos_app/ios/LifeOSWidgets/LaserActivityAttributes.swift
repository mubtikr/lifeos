import ActivityKit
import Foundation
import WidgetKit

/// Attributes of the active Laser Mode Live Activity (Doc 01 §5-14,
/// Doc 07 §3.2-7, TASK-104).
@available(iOS 16.1, *)
struct LaserActivityAttributes: ActivityAttributes {
  /// Live state of the running Laser session.
  struct ContentState: Codable, Hashable {
    var startedAt: Date
    var endsAt: Date
    var paused: Bool
    /// Whole seconds remaining when [paused]; `nil` while running.
    var pausedRemainingSeconds: Int?

    /// Deterministically freezes the countdown at [now] (Pause AppIntent).
    func paused(at now: Date) -> ContentState {
      let remaining = max(0, endsAt.timeIntervalSince(now))
      return ContentState(
        startedAt: startedAt,
        endsAt: now.addingTimeInterval(remaining),
        paused: true,
        pausedRemainingSeconds: Int(remaining.rounded(.down))
      )
    }

    /// Whole minutes remaining at [now], used by the
    /// "Protecting Focus (42m left)" copy.
    func remainingMinutes(at now: Date) -> Int {
      if paused, let seconds = pausedRemainingSeconds {
        return max(0, seconds / 60)
      }
      let remaining = max(0, endsAt.timeIntervalSince(now))
      return Int(remaining / 60)
    }

    /// Elapsed fraction 0…1 of the focus block, frozen while paused.
    func elapsedFraction(at now: Date) -> Double {
      let total = endsAt.timeIntervalSince(startedAt)
      guard total > 0 else {
        return 0
      }
      let elapsed = paused ? total - Double(pausedRemainingSeconds ?? 0) : now.timeIntervalSince(startedAt)
      return min(max(elapsed / total, 0), 1)
    }
  }

  /// Today's Highlight title shown in the Live Activity.
  var title: String
}

/// Local state mutations the Pause/Complete AppIntents perform. Shared by the
/// app target and the widget extension.
@available(iOS 17.0, *)
enum LaserActivityActions {
  static let pauseAction = "pause"
  static let completeAction = "complete"

  /// Freezes the countdown, records a `pause` flag for the Flutter controller
  /// to replay against the backend, and refreshes widgets.
  static func pause(
    store: HighlightSnapshotStore = HighlightSnapshotStore(),
    at now: Date = Date()
  ) async {
    for activity in Activity<LaserActivityAttributes>.activities {
      let nextState = activity.content.state.paused(at: now)
      await activity.update(ActivityContent(state: nextState, staleDate: nil))
    }
    store.mutateSnapshot { snapshot in
      if var laser = snapshot.laser {
        laser.paused = true
        snapshot.laser = laser
      }
      snapshot.updatedAtIso = LifeOSWidgetDate.iso(now)
      var intents = snapshot.pendingIntents ?? []
      intents.append(
        .init(action: pauseAction, atIso: LifeOSWidgetDate.iso(now))
      )
      snapshot.pendingIntents = intents
    }
    WidgetCenter.shared.reloadAllTimelines()
  }

  /// Dismisses the Live Activity, marks the snapshot Highlight completed, and
  /// records a `complete` flag for the Flutter controller to replay.
  static func complete(
    store: HighlightSnapshotStore = HighlightSnapshotStore(),
    at now: Date = Date()
  ) async {
    for activity in Activity<LaserActivityAttributes>.activities {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
    store.mutateSnapshot { snapshot in
      if let highlight = snapshot.highlight {
        snapshot.highlight = .init(title: highlight.title, status: "completed")
      }
      snapshot.laser = nil
      snapshot.updatedAtIso = LifeOSWidgetDate.iso(now)
      var intents = snapshot.pendingIntents ?? []
      intents.append(
        .init(action: completeAction, atIso: LifeOSWidgetDate.iso(now))
      )
      snapshot.pendingIntents = intents
    }
    WidgetCenter.shared.reloadAllTimelines()
  }
}
