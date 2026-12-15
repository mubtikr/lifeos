import Foundation
import Testing

@testable import LifeOS

struct DriftDetectorTests {
  private func feed(
    _ detector: DriftDetector,
    minutes: Int,
    focusClass: String = "drift",
    domain: String? = "youtube.com",
    startingAt start: Date = Date(timeIntervalSince1970: 1_797_249_600)
  ) -> [DriftTrigger] {
    var triggers: [DriftTrigger] = []
    for minute in 0..<minutes {
      if let trigger = detector.record(
        focusClass: focusClass,
        domain: domain,
        durationSec: 60,
        at: start.addingTimeInterval(TimeInterval(minute * 60))
      ) {
        triggers.append(trigger)
      }
    }
    return triggers
  }

  @Test func fires_after_ten_consecutive_drift_minutes() {
    let detector = DriftDetector()
    let triggers = feed(detector, minutes: 9)
    #expect(triggers.isEmpty, "9 minutes stays below the 10-minute threshold")
    let tenth = detector.record(
      focusClass: "drift",
      domain: "youtube.com",
      durationSec: 60,
      at: Date(timeIntervalSince1970: 1_797_249_600 + 9 * 60)
    )
    #expect(tenth?.minutes == 10)
    #expect(tenth?.domain == "youtube.com")
    #expect(tenth?.strictImmediate == false)
    // Fires once per episode.
    let eleventh = detector.record(
      focusClass: "drift",
      domain: "youtube.com",
      durationSec: 60,
      at: Date(timeIntervalSince1970: 1_797_249_600 + 10 * 60)
    )
    #expect(eleventh == nil)
  }

  @Test func resets_on_non_drift_or_idle_gap() {
    let detector = DriftDetector()
    let start = Date(timeIntervalSince1970: 1_797_249_600)
    _ = feed(detector, minutes: 8, startingAt: start)
    _ = detector.record(
      focusClass: "deep_work",
      domain: nil,
      durationSec: 60,
      at: start.addingTimeInterval(8 * 60)
    )
    #expect(detector.consecutiveDriftSeconds == 0)
    // Idle gap (> 120s) also clears the accumulator.
    _ = feed(detector, minutes: 6, startingAt: start.addingTimeInterval(20 * 60))
    #expect(detector.consecutiveDriftSeconds == 360)
    _ = detector.record(
      focusClass: "drift",
      domain: "reddit.com",
      durationSec: 60,
      at: start.addingTimeInterval(40 * 60)
    )
    #expect(detector.consecutiveDriftSeconds == 60)
  }

  @Test func suppressed_while_standard_laser_active() {
    let detector = DriftDetector()
    detector.setLaser(active: true, mode: "standard")
    let triggers = feed(detector, minutes: 15)
    #expect(triggers.isEmpty, "standard Laser suppresses the drift banner")
  }

  @Test func fires_immediately_during_deep_lock() {
    let detector = DriftDetector()
    detector.setLaser(active: true, mode: "deep_lock")
    let first = detector.record(
      focusClass: "drift",
      domain: "www.x.com/home?secret=1",
      durationSec: 60,
      at: Date(timeIntervalSince1970: 1_797_249_600)
    )
    #expect(first?.strictImmediate == true)
    #expect(first?.domain == "x.com")
    #expect(first?.minutes == 1)
  }

  @Test func normalizes_display_domain_without_query() {
    #expect(DriftDetector.normalizedDomain("www.YouTube.com/watch?v=SECRET") == "youtube.com")
    #expect(DriftDetector.normalizedDomain("https://reddit.com/r/all") == "reddit.com")
    #expect(DriftDetector.normalizedDomain("   ") == nil)
  }
}

struct BrowserTabCloserTests {
  @Test func close_tab_script_targets_frontmost_browser() {
    #expect(BrowserTabCloser.script(for: "com.apple.Safari")?.contains("Safari") == true)
    #expect(
      BrowserTabCloser.script(for: "com.google.Chrome")?.contains("active tab") == true
    )
    #expect(
      BrowserTabCloser.script(for: "com.brave.Browser")?.contains("Brave Browser") == true
    )
    #expect(
      BrowserTabCloser.script(for: "company.thebrowser.Browser")?.contains("Arc") == true
    )
    #expect(BrowserTabCloser.script(for: "com.apple.dt.Xcode") == nil)
  }
}

struct LaserSyncWatcherTests {
  @Test func parses_laser_sync_envelope() {
    let raw = """
    {"type":"laser.sync","payload":{"session_id":"s-1","active":true,"mode":"deep_lock","pause_kind":null}}
    """
    let signal = LaserSyncWatcher.parse(raw)
    #expect(signal?.sessionId == "s-1")
    #expect(signal?.active == true)
    #expect(signal?.mode == "deep_lock")
    #expect(signal?.pauseKind == nil)
  }

  @Test func ignores_other_or_malformed_envelopes() {
    #expect(LaserSyncWatcher.parse(#"{"type":"device.revoked","payload":{}}"#) == nil)
    #expect(LaserSyncWatcher.parse("not json") == nil)
    #expect(LaserSyncWatcher.parse(#"{"type":"laser.sync","payload":{}}"#) == nil)
  }

  @Test func pill_snapshot_follows_remote_laser_sync() {
    let snapshot = StatusItemController.Snapshot(
      mode: "normal",
      highlightTitle: "Ship the banner",
      nextPrayerNameEn: "Asr"
    )
    let active = StatusItemController.snapshotAfterLaserSync(
      snapshot,
      active: true,
      now: Date(timeIntervalSince1970: 1_797_249_600)
    )
    #expect(active.mode == "laser")
    #expect(active.laserStartedAt != nil)
    let paused = StatusItemController.snapshotAfterLaserSync(active, active: false)
    #expect(paused.mode == "normal")
    #expect(paused.laserStartedAt == nil)
  }
}

struct DriftContextGateTests {
  @Test func allows_banner_only_while_highlight_is_incomplete() {
    let incomplete = DriftContextPayload(
      highlightTitle: "Ship the banner",
      highlightIncomplete: true,
      antiVisionExcerpt: "A doomed Tuesday"
    )
    let completed = DriftContextPayload(
      highlightTitle: "Done",
      highlightIncomplete: false,
      antiVisionExcerpt: "A doomed Tuesday"
    )
    #expect(DriftContextPayload.allowsBanner(incomplete))
    #expect(!DriftContextPayload.allowsBanner(completed))
    #expect(!DriftContextPayload.allowsBanner(nil))
  }

  @Test func parses_drift_context_json() throws {
    let json = #"{"highlight_title":"Ship the banner","highlight_incomplete":true,"anti_vision_excerpt":"A doomed Tuesday"}"#
    let payload = DriftContextPayload.from(jsonData: Data(json.utf8))
    #expect(payload?.highlightIncomplete == true)
    #expect(payload?.antiVisionExcerpt == "A doomed Tuesday")
    #expect(DriftContextPayload.from(jsonData: Data("not json".utf8)) == nil)
  }
}

struct DriftBannerWindowTests {
  @Test func banner_geometry_comes_from_tokens() {
    #expect(LifeOSTokens.driftBannerWidth == 360)
    #expect(LifeOSTokens.driftBannerHeight == 384)
    #expect(DriftBannerWindowController.panelSize.width == LifeOSTokens.driftBannerWidth)
    #expect(DriftBannerWindowController.panelSize.height == LifeOSTokens.driftBannerHeight)
    #expect(LifeOSTokens.radiusSheet == 24)
  }
}
