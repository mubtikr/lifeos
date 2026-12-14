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

  @Test func clientEventIdsDifferAcrossDevicesInTheSameMinute() {
    let at = Date(timeIntervalSince1970: 1_797_249_600)
    let sample = ActivitySample(
      at: at,
      appBundleId: "com.apple.dt.Xcode",
      sanitizedDomain: nil,
      focusClass: "deep_work",
      windowTitle: nil
    )
    let macA = MinuteAggregator.blocks(from: [sample], deviceId: "device-a")
    let macB = MinuteAggregator.blocks(from: [sample], deviceId: "device-b")
    #expect(macA.first?.clientEventId != macB.first?.clientEventId)
    #expect(MinuteAggregator.blocks(from: [sample], deviceId: "device-a").first?.clientEventId == macA.first?.clientEventId)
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


/// URLProtocol stub so the offline -> network-restore flush path is tested
/// without a real server (TASK-106 AC1, Doc 07 §5.5).
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
  typealias Handler = (URLRequest) throws -> (HTTPURLResponse, Data)
  private static let lock = NSLock()
  private static var storedHandler: Handler?

  static func setHandler(_ handler: @escaping Handler) {
    lock.withLock { storedHandler = handler }
  }

  private static func currentHandler() -> Handler? {
    lock.withLock { storedHandler }
  }

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

  override func startLoading() {
    guard let handler = StubURLProtocol.currentHandler() else {
      client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
      return
    }
    do {
      let (response, data) = try handler(request)
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      client?.urlProtocol(self, didLoad: data)
      client?.urlProtocolDidFinishLoading(self)
    } catch {
      client?.urlProtocol(self, didFailWithError: error)
    }
  }

  override func stopLoading() {}
}

struct BatchFlusherTests {
  private static func okResponse(_ body: String) -> (HTTPURLResponse, Data) {
    let response = HTTPURLResponse(
      url: URL(string: "https://example.test/api/v1/telemetry/sessions/batch")!,
      statusCode: 200,
      httpVersion: nil,
      headerFields: ["Content-Type": "application/json"]
    )!
    return (response, Data(body.utf8))
  }

  private static func makeFlusher(_ buffer: SessionBuffer) -> BatchFlusher {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [StubURLProtocol.self]
    let flusher = BatchFlusher(
      buffer: buffer,
      configuration: .init(
        baseURL: URL(string: "https://example.test")!,
        maxBatch: 500
      ),
      sessionConfiguration: config
    )
    flusher.updateToken(token: "test-jwt", deviceId: "device-1")
    return flusher
  }

  private static func sampleBlock(_ id: String) -> TelemetryBlock {
    TelemetryBlock(
      clientEventId: id,
      startedAt: "2026-12-14T08:00:00Z",
      durationSec: 60,
      appBundleId: "com.apple.Safari",
      sanitizedDomain: "docs.rs",
      focusClass: "deep_work"
    )
  }

  @Test func offlineFlushRetainsRowsThenDeletesOnlyAfterConfirmedRestore() async throws {
    let path = NSTemporaryDirectory() + "lifeos-flusher-\(UUID().uuidString).sqlite"
    defer { try? FileManager.default.removeItem(atPath: path) }
    let buffer = try SessionBuffer(path: path)
    buffer.append([Self.sampleBlock("block-1"), Self.sampleBlock("block-2")])
    let flusher = Self.makeFlusher(buffer)

    // Offline: transport error keeps every buffered row.
    StubURLProtocol.setHandler { _ in throw URLError(.notConnectedToInternet) }
    var result = await flusher.flush()
    #expect(result["persisted"] == 0)
    #expect(result["duplicates"] == 0)
    #expect(buffer.pendingCount() == 2, "offline flush must retain the buffer")

    // Server 500 keeps every buffered row too.
    StubURLProtocol.setHandler { _ in
      let response = HTTPURLResponse(
        url: URL(string: "https://example.test/api/v1/telemetry/sessions/batch")!,
        statusCode: 500,
        httpVersion: nil,
        headerFields: nil
      )!
      return (response, Data())
    }
    result = await flusher.flush()
    #expect(result["persisted"] == 0)
    #expect(buffer.pendingCount() == 2, "a failed flush keeps rows for retry")

    // Network restores: the server confirms one persisted + one duplicate.
    StubURLProtocol.setHandler { request in
      #expect(request.httpMethod == "POST")
      #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-jwt")
      #expect(request.value(forHTTPHeaderField: "X-Device-Id") == "device-1")
      #expect(request.url?.path == "/api/v1/telemetry/sessions/batch")
      return Self.okResponse("{\"persisted\":1,\"duplicates\":1}")
    }
    result = await flusher.flush()
    #expect(result["persisted"] == 1)
    #expect(result["duplicates"] == 1)
    #expect(buffer.pendingCount() == 0, "rows are deleted only after confirmation")
  }
}
