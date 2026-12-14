import Foundation
import Testing

@testable import LifeOS

struct TelemetrySanitizerTests {
  @Test func stripsQueryParamsAndFragments() {
    #expect(TelemetrySanitizer.stripQueryParams("youtube.com/watch?v=SECRET&token=x") == "youtube.com/watch")
    #expect(TelemetrySanitizer.stripQueryParams("example.com/page#section") == "example.com/page")
    #expect(TelemetrySanitizer.stripQueryParams("example.com") == "example.com")
  }

  @Test func normalizesDomainsWithoutSecrets() {
    #expect(TelemetrySanitizer.normalizeDomain("https://www.YouTube.com/watch?v=SECRET&token=x") == "www.youtube.com/watch")
    #expect(TelemetrySanitizer.normalizeDomain("http://Example.com/") == "example.com")
    #expect(TelemetrySanitizer.normalizeDomain("   ") == nil)
    #expect(TelemetrySanitizer.normalizeDomain("?token=secret") == nil)
  }

  @Test func sanitizeTitleCapsLength() {
    let long = String(repeating: "a", count: 500)
    #expect(TelemetrySanitizer.sanitizeTitle("  \(long)  ").count == 200)
  }
}

struct MinuteAggregatorTests {
  @Test func aggregatesTenStableMinutesIntoTenOneMinuteBlocks() {
    let start = Date(timeIntervalSince1970: 1_797_249_600) // 2026-12-14 08:00 UTC
    var samples: [ActivitySample] = []
    for minute in 0..<10 {
      for slot in 0..<12 {
        samples.append(
          ActivitySample(
            at: start.addingTimeInterval(TimeInterval(minute * 60 + slot * 5)),
            appBundleId: "com.apple.dt.Xcode",
            sanitizedDomain: nil,
            focusClass: "deep_work",
            windowTitle: nil
          )
        )
      }
    }
    let blocks = MinuteAggregator.blocks(from: samples)
    #expect(blocks.count == 10, "10 offline minutes aggregate into 10 blocks")
    #expect(blocks.allSatisfy { $0.durationSec == 60 })
    #expect(blocks.allSatisfy { $0.focusClass == "deep_work" })
    #expect(Set(blocks.map(\.clientEventId)).count == blocks.count, "ids are unique per minute")
  }

  @Test func clientEventIdIsStableForReplay() {
    let at = Date(timeIntervalSince1970: 1_797_249_600)
    let sample = ActivitySample(
      at: at,
      appBundleId: "com.google.Chrome",
      sanitizedDomain: "youtube.com",
      focusClass: "drift",
      windowTitle: nil
    )
    let first = MinuteAggregator.blocks(from: [sample])
    let second = MinuteAggregator.blocks(from: [sample])
    #expect(first.first?.clientEventId == second.first?.clientEventId)
    #expect(first.first?.sanitizedDomain == "youtube.com")
  }
}

struct SessionBufferTests {
  @Test func buffersAndRemovesConfirmedBlocks() throws {
    let path = NSTemporaryDirectory() + "lifeos-telemetry-\(UUID().uuidString).sqlite"
    defer { try? FileManager.default.removeItem(atPath: path) }
    let buffer = try SessionBuffer(path: path)
    let block = TelemetryBlock(
      clientEventId: "block-1",
      startedAt: "2026-12-14T08:00:00Z",
      durationSec: 60,
      appBundleId: "com.apple.dt.Xcode",
      sanitizedDomain: nil,
      focusClass: "deep_work"
    )
    buffer.append([block])
    buffer.append([block])
    #expect(buffer.pendingCount() == 1, "duplicate client_event_id is ignored")
    let pending = buffer.allBlocks()
    #expect(pending == [block])
    buffer.remove(ids: ["block-1"])
    #expect(buffer.pendingCount() == 0)
  }
}

struct PillStateTests {
  @Test func goldDotShowsElapsedMinutesAndHighlightDuringLaser() {
    let now = Date(timeIntervalSince1970: 1_797_249_600 + 42 * 60)
    let snapshot = StatusItemController.Snapshot(
      mode: "laser",
      highlightTitle: "Ship Shelvo Auth",
      laserStartedAt: Date(timeIntervalSince1970: 1_797_249_600),
      nextPrayerNameEn: "Asr",
      nextPrayerNameAr: "العصر",
      nextPrayerAt: nil
    )
    let pill = StatusItemController.pillText(snapshot: snapshot, now: now)
    #expect(pill.text == "42m · Ship Shelvo Auth")
    #expect(pill.gold)
    #expect(StatusItemController.accessibilityLabel(snapshot: snapshot, now: now).contains("42 minutes"))
  }

  @Test func tealDotShowsNextPrayerCountdownInNormalFlow() {
    let now = Date(timeIntervalSince1970: 1_797_249_600)
    let snapshot = StatusItemController.Snapshot(
      mode: "normal",
      highlightTitle: "Ship Shelvo Auth",
      laserStartedAt: nil,
      nextPrayerNameEn: "Asr",
      nextPrayerNameAr: "العصر",
      nextPrayerAt: now.addingTimeInterval(28 * 60)
    )
    let pill = StatusItemController.pillText(snapshot: snapshot, now: now)
    #expect(pill.text == "Asr in 28m")
    #expect(!pill.gold)
  }

  @Test func parsesSnapshotJsonFromDart() {
    let json = """
      {"mode":"laser","highlightTitle":"Ship Shelvo Auth","laserActive":true,
       "laserStartedAt":"2026-12-14T08:00:00.000Z","nextPrayerNameEn":null,
       "nextPrayerNameAr":null,"nextPrayerAt":null}
      """
    let snapshot = StatusItemController.parseSnapshot(json)
    #expect(snapshot.mode == "laser")
    #expect(snapshot.highlightTitle == "Ship Shelvo Auth")
    #expect(snapshot.laserStartedAt != nil)
  }
}

struct FocusClassTests {
  @Test func classifiesDriftForWwwAndPaths() {
    #expect(ActivityPoller.focusClass(bundleId: "com.apple.Safari", domain: "www.youtube.com/watch") == "drift")
    #expect(ActivityPoller.focusClass(bundleId: "com.google.Chrome", domain: "x.com/home") == "drift")
    #expect(ActivityPoller.focusClass(bundleId: "com.apple.dt.Xcode", domain: nil) == "deep_work")
    #expect(ActivityPoller.focusClass(bundleId: "com.apple.mail", domain: "mail.google.com/mail") == "work_maintenance")
  }
}
