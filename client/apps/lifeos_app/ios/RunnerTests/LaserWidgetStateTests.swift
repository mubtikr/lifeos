import Foundation
import Testing

@testable import Runner

/// TASK-104 — widget entry mapping and Laser Live Activity state math.
struct LaserWidgetStateTests {
  private func snapshot(
    status: String = "locked",
    percent: Double? = 62.5,
    prayerAt: String? = "2026-12-15T15:05:00.000Z"
  ) -> HighlightSnapshot {
    HighlightSnapshot(
      schemaVersion: 1,
      updatedAtIso: "2026-12-15T08:14:00.000Z",
      highlight: .init(title: "Ship Shelvo auth", status: status),
      dayRemainingPercent: percent,
      nextPrayer: prayerAt.map {
        .init(name: "Asr", startsAtIso: $0)
      },
      laser: nil,
      pendingIntents: nil
    )
  }

  @Test func entryCarriesRingFractionAndPrayer() {
    let now = LifeOSWidgetDate.parse("2026-12-15T08:14:00.000Z")!
    let entry = HighlightWidgetEntry.entry(snapshot: snapshot(), at: now)
    #expect(entry.isPopulated)
    #expect(entry.percentText == "63%")
    #expect(entry.ringFraction == 0.625)
    #expect(entry.nextPrayerName == "Asr")
    #expect(entry.statusLabel == "In progress")
    #expect(entry.nextPrayerDate == LifeOSWidgetDate.parse("2026-12-15T15:05:00.000Z"))
  }

  @Test func completedHighlightReportsCompletedStatus() {
    let entry = HighlightWidgetEntry.entry(
      snapshot: snapshot(status: "completed"),
      at: Date()
    )
    #expect(entry.statusLabel == "Completed")
  }

  @Test func dayRemainingPercentIsClamped() {
    let over = HighlightWidgetEntry.entry(
      snapshot: snapshot(percent: 140),
      at: Date()
    )
    let under = HighlightWidgetEntry.entry(
      snapshot: snapshot(percent: -12),
      at: Date()
    )
    #expect(over.ringFraction == 1)
    #expect(under.ringFraction == 0)
  }

  @Test func timelineAddsNextPrayerBoundaryWhenAhead() {
    let now = LifeOSWidgetDate.parse("2026-12-15T08:14:00.000Z")!
    let dates = HighlightWidgetEntry.timelineDates(
      snapshot: snapshot(),
      from: now
    )
    #expect(dates.count == 2)
    #expect(dates[0] == now)
    #expect(dates[1] == LifeOSWidgetDate.parse("2026-12-15T15:05:00.000Z"))
  }

  @Test func absentSnapshotTimelineIsNowOnly() {
    let now = Date()
    #expect(HighlightWidgetEntry.timelineDates(snapshot: nil, from: now) == [now])
  }

  @Test(arguments: [0, 42, 90])
  func protectingFocusCopyCarriesMinutes(minutes: Int) {
    #expect(
      LifeOSWidgetCopy.protectingFocus(minutes: minutes)
        == "Protecting Focus (\(minutes)m left)"
    )
  }

  @available(iOS 17.0, *)
  @Test func pausedStateFreezesTheCountdownDeterministically() {
    let start = LifeOSWidgetDate.parse("2026-12-15T08:00:00.000Z")!
    let endsAt = LifeOSWidgetDate.parse("2026-12-15T09:00:00.000Z")!
    let state = LaserActivityAttributes.ContentState(
      startedAt: start,
      endsAt: endsAt,
      paused: false,
      pausedRemainingSeconds: nil
    )
    let pauseAt = LifeOSWidgetDate.parse("2026-12-15T08:18:00.000Z")!
    let frozen = state.paused(at: pauseAt)
    #expect(frozen.paused)
    #expect(frozen.pausedRemainingSeconds == 42 * 60)
    #expect(frozen.remainingMinutes(at: pauseAt) == 42)
    #expect(frozen.remainingMinutes(at: pauseAt.addingTimeInterval(600)) == 42)
    #expect(frozen.elapsedFraction(at: pauseAt.addingTimeInterval(600)) == 0.3)
    // Identical inputs yield identical frozen state (AC-2 determinism).
    #expect(state.paused(at: pauseAt) == frozen)
  }

  @available(iOS 17.0, *)
  @Test func remainingMinutesMeasuresRunningSession() {
    let start = LifeOSWidgetDate.parse("2026-12-15T08:00:00.000Z")!
    let endsAt = LifeOSWidgetDate.parse("2026-12-15T09:00:00.000Z")!
    let state = LaserActivityAttributes.ContentState(
      startedAt: start,
      endsAt: endsAt,
      paused: false,
      pausedRemainingSeconds: nil
    )
    #expect(
      state.remainingMinutes(
        at: LifeOSWidgetDate.parse("2026-12-15T08:18:00.000Z")!
      ) == 42
    )
    #expect(
      state.remainingMinutes(
        at: LifeOSWidgetDate.parse("2026-12-15T10:00:00.000Z")!
      ) == 0
    )
  }
}
