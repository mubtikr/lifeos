import AppIntents
import Foundation

/// Pause button inside the Laser Mode Live Activity (Doc 01 §5-14, TASK-104).
///
/// Runs in the app's process (`LiveActivityIntent`), freezes the countdown
/// immediately, and records a `pause` flag the Flutter controller replays
/// against `POST /api/v1/laser/sessions/toggle` on next foreground.
@available(iOS 17.0, *)
struct PauseLaserIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Pause Laser Session"
  static let description = IntentDescription(
    "Freezes the Laser Mode countdown and queues a pause sync."
  )
  static let openAppWhenRun: Bool = false

  func perform() async throws -> some IntentResult {
    await LaserActivityActions.pause()
    return .result()
  }
}

/// Complete button inside the Laser Mode Live Activity (Doc 01 §5-14,
/// TASK-104). Dismisses the activity immediately and queues the Highlight
/// completion sync.
@available(iOS 17.0, *)
struct CompleteLaserIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Complete Laser Session"
  static let description = IntentDescription(
    "Ends Laser Mode and queues the Highlight completion sync."
  )
  static let openAppWhenRun: Bool = false

  func perform() async throws -> some IntentResult {
    await LaserActivityActions.complete()
    return .result()
  }
}
