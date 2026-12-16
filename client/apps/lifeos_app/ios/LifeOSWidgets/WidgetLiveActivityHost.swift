import ActivityKit
import Foundation
import WidgetKit

/// Swift host behind the Pigeon `WidgetLiveActivityService` contract
/// (Doc 07 §3.2-7, Doc 01 §5-14, TASK-104). Compiled into the Runner target.
///
/// Every mutation writes the App Group snapshot first and then asks
/// WidgetKit to reload timelines, so the widgets and the Live Activity always
/// observe the same state even when ActivityKit itself is unavailable.
final class WidgetLiveActivityHost: WidgetLiveActivityService {
  private let store: HighlightSnapshotStore
  /// Expiry task that ends the Fasted Buffer Live Activity exactly at safeAt.
  private var regimenBufferExpiryTask: Task<Void, Never>?

  init(store: HighlightSnapshotStore = HighlightSnapshotStore()) {
    self.store = store
  }

  func updateHighlightSnapshot(snapshotJson: String) async throws {
    guard store.writeSnapshotJson(snapshotJson) else {
      throw WidgetLiveActivityError(
        code: "bad_snapshot",
        message: "snapshotJson is not a schema v1 widget snapshot",
        details: nil
      )
    }
    WidgetCenter.shared.reloadAllTimelines()
  }

  func startLaserLiveActivity(title: String, endsAtIso: String) async throws {
    guard let endsAt = LifeOSWidgetDate.parse(endsAtIso) else {
      throw WidgetLiveActivityError(
        code: "bad_timestamp",
        message: "endsAtIso must be an ISO-8601 instant",
        details: nil
      )
    }
    let now = Date()
    store.mutateSnapshot { snapshot in
      snapshot.updatedAtIso = LifeOSWidgetDate.iso(now)
      snapshot.laser = .init(
        title: title,
        startedAtIso: LifeOSWidgetDate.iso(now),
        endsAtIso: LifeOSWidgetDate.iso(endsAt),
        paused: false
      )
    }
    WidgetCenter.shared.reloadAllTimelines()
    if #available(iOS 17.0, *) {
      // One Laser session at a time: replace any stale activity first.
      for activity in Activity<LaserActivityAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
      let attributes = LaserActivityAttributes(title: title)
      let state = LaserActivityAttributes.ContentState(
        startedAt: now,
        endsAt: endsAt,
        paused: false,
        pausedRemainingSeconds: nil
      )
      do {
        let content = ActivityContent(state: state, staleDate: endsAt)
        _ = try Activity.request(
          attributes: attributes,
          content: content,
          pushType: nil
        )
      } catch {
        // Live Activities disabled by the user or unsupported on the host;
        // the App Group snapshot (already written) keeps widgets correct.
      }
    }
  }

  func endLaserLiveActivity() async throws {
    store.mutateSnapshot { snapshot in
      snapshot.updatedAtIso = LifeOSWidgetDate.iso(Date())
      snapshot.laser = nil
    }
    WidgetCenter.shared.reloadAllTimelines()
    if #available(iOS 17.0, *) {
      for activity in Activity<LaserActivityAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
    }
  }

  func startRegimenBufferLiveActivity(
    regimenName: String,
    safeAtIso: String
  ) async throws {
    guard let safeAt = LifeOSWidgetDate.parse(safeAtIso) else {
      throw WidgetLiveActivityError(
        code: "bad_timestamp",
        message: "safeAtIso must be an ISO-8601 instant",
        details: nil
      )
    }
    if #available(iOS 17.0, *) {
      // Cancel any previous expiry and end stale activities first (also
      // clears a lapsed activity left from an earlier launch when safeAt is
      // already past).
      regimenBufferExpiryTask?.cancel()
      regimenBufferExpiryTask = nil
      for activity in Activity<RegimenBufferActivityAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
      let now = Date()
      // A lapsed buffer is never shown: nothing to count down.
      guard safeAt > now else {
        return
      }
      let attributes = RegimenBufferActivityAttributes(
        regimenName: regimenName
      )
      let state = RegimenBufferActivityAttributes.ContentState(
        takenAt: now,
        safeAt: safeAt
      )
      do {
        let content = ActivityContent(state: state, staleDate: safeAt)
        let activity = try Activity.request(
          attributes: attributes,
          content: content,
          pushType: nil
        )
        // `staleDate` only marks the activity stale; schedule an explicit end
        // at the safe minute so the Lock Screen / Dynamic Island stops at
        // safeAt instead of showing a stale 0:00 card.
        let remaining = max(0, safeAt.timeIntervalSinceNow)
        regimenBufferExpiryTask = Task {
          try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
          guard !Task.isCancelled else {
            return
          }
          await activity.end(nil, dismissalPolicy: .immediate)
        }
      } catch {
        // Live Activities disabled by the user or unsupported on the host;
        // the in-app Temporal Horizon pill remains the source of truth.
      }
    }
  }

  func endRegimenBufferLiveActivity() async throws {
    regimenBufferExpiryTask?.cancel()
    regimenBufferExpiryTask = nil
    if #available(iOS 17.0, *) {
      for activity in Activity<RegimenBufferActivityAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
    }
  }

  func drainPendingIntents() async throws -> [String] {
    store.drainPendingIntents()
  }
}
