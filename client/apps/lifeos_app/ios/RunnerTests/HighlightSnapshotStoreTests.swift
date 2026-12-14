import Foundation
import Testing

@testable import Runner

/// TASK-104 — App Group snapshot store: deterministic encode/decode, tolerant
/// decoding, pending-intent drain-exactly-once.
struct HighlightSnapshotStoreTests {
  private func makeDefaults() -> (UserDefaults, String) {
    let suite = "lifeos.tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return (defaults, suite)
  }

  private func sampleSnapshot() -> HighlightSnapshot {
    HighlightSnapshot(
      schemaVersion: 1,
      updatedAtIso: "2026-12-15T08:14:00.000Z",
      highlight: .init(title: "Ship Shelvo auth", status: "locked"),
      dayRemainingPercent: 62.5,
      nextPrayer: .init(name: "Asr", startsAtIso: "2026-12-15T15:05:00.000Z"),
      laser: .init(
        title: "Ship Shelvo auth",
        startedAtIso: "2026-12-15T08:14:00.000Z",
        endsAtIso: "2026-12-15T09:44:00.000Z",
        paused: false
      ),
      pendingIntents: nil
    )
  }

  @Test func jsonRoundTripIsValueEqual() throws {
    let snapshot = sampleSnapshot()
    let encoded = try #require(HighlightSnapshotStore.encode(snapshot))
    let decoded = try JSONDecoder().decode(
      HighlightSnapshot.self,
      from: Data(encoded.utf8)
    )
    #expect(decoded == snapshot)
  }

  @Test func encodingIsDeterministicForIdenticalInputs() throws {
    let first = try #require(HighlightSnapshotStore.encode(sampleSnapshot()))
    let second = try #require(HighlightSnapshotStore.encode(sampleSnapshot()))
    #expect(first == second)
  }

  @Test func decodingToleratesUnknownMembersAndMissingOptionals() throws {
    let json = """
      {
        "schemaVersion": 1,
        "updatedAtIso": "2026-12-15T08:14:00.000Z",
        "highlight": { "title": "One thing", "status": "locked" },
        "futureMember": { "nested": true }
      }
      """
    let decoded = try JSONDecoder().decode(
      HighlightSnapshot.self,
      from: Data(json.utf8)
    )
    #expect(decoded.highlight?.title == "One thing")
    #expect(decoded.dayRemainingPercent == nil)
    #expect(decoded.laser == nil)
    #expect(decoded.pendingIntents == nil)
  }

  @Test func malformedJsonIsRejectedByTheStore() {
    let (defaults, _) = makeDefaults()
    let store = HighlightSnapshotStore(defaults: defaults)
    #expect(store.writeSnapshotJson("{ not json") == false)
    #expect(
      store.writeSnapshotJson("{\"schemaVersion\": 99, \"updatedAtIso\": \"\"}")
        == false
    )
    #expect(store.readSnapshot() == nil)
  }

  @Test func storePersistsAcrossInstances() {
    let (defaults, _) = makeDefaults()
    let writer = HighlightSnapshotStore(defaults: defaults)
    let snapshot = sampleSnapshot()
    #expect(writer.writeSnapshot(snapshot) == true)
    let reader = HighlightSnapshotStore(defaults: defaults)
    #expect(reader.readSnapshot() == snapshot)
  }

  @Test func drainPendingIntentsReturnsInOrderAndClears() {
    let (defaults, _) = makeDefaults()
    let store = HighlightSnapshotStore(defaults: defaults)
    store.writeSnapshot(sampleSnapshot())
    store.mutateSnapshot { snapshot in
      snapshot.pendingIntents = [
        .init(action: "pause", atIso: "2026-12-15T08:20:00.000Z"),
        .init(action: "complete", atIso: "2026-12-15T08:40:00.000Z"),
      ]
    }
    #expect(store.drainPendingIntents() == ["pause", "complete"])
    #expect(store.drainPendingIntents().isEmpty)
    #expect(store.readSnapshot()?.highlight?.title == "Ship Shelvo auth")
  }

  @Test func snapshotWithoutHighlightYieldsEmptyEntry() {
    let entry = HighlightWidgetEntry.entry(snapshot: nil, at: Date())
    #expect(entry.isPopulated == false)
    #expect(entry.statusLabel.isEmpty)
    #expect(entry.percentText == "0%")
  }
}
