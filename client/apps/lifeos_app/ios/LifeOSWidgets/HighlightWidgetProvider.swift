import Foundation
import WidgetKit

/// Timeline provider shared by both Lock Screen widgets (Doc 01 §5-14).
struct HighlightWidgetProvider: TimelineProvider {
  private let store = HighlightSnapshotStore()

  func placeholder(in context: Context) -> HighlightWidgetEntry {
    HighlightWidgetEntry.entry(snapshot: Self.sampleSnapshot(), at: Date())
  }

  func getSnapshot(
    in context: Context,
    completion: @escaping (HighlightWidgetEntry) -> Void
  ) {
    let now = Date()
    let snapshot = context.isPreview
      ? Self.sampleSnapshot()
      : store.readSnapshot()
    completion(HighlightWidgetEntry.entry(snapshot: snapshot, at: now))
  }

  func getTimeline(
    in context: Context,
    completion: @escaping (Timeline<HighlightWidgetEntry>) -> Void
  ) {
    let now = Date()
    let snapshot = store.readSnapshot()
    let dates = HighlightWidgetEntry.timelineDates(snapshot: snapshot, from: now)
    let entries = dates.map {
      HighlightWidgetEntry.entry(snapshot: snapshot, at: $0)
    }
    completion(
      Timeline(entries: entries, policy: .after(dates.last ?? now))
    )
  }

  private static func sampleSnapshot() -> HighlightSnapshot {
    let now = Date()
    return HighlightSnapshot(
      schemaVersion: HighlightSnapshot.currentSchemaVersion,
      updatedAtIso: LifeOSWidgetDate.iso(now),
      highlight: .init(title: "Ship Shelvo auth", status: "locked"),
      dayRemainingPercent: 62.5,
      nextPrayer: .init(
        name: "Asr",
        startsAtIso: LifeOSWidgetDate.iso(now.addingTimeInterval(45 * 60))
      ),
      laser: nil,
      pendingIntents: nil
    )
  }
}
