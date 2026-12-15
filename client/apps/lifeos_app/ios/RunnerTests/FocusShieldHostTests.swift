import Foundation
import Testing

@testable import Runner

/// TASK-105 AC1 + AC2 — the Pigeon `FocusShieldService` host lifecycle:
/// applyShield → ManagedSettingsStore token sets, Emergency 5-Min pass →
/// 300 s clear + auto-reapply schedule + bypass request drain.
struct FocusShieldHostTests {
  private func makeDefaults() -> UserDefaults {
    let suite = "lifeos.tests.focusShieldHost.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
  }

  private func makeHost(
    defaults: UserDefaults,
    applier: RecordingShieldApplier,
    scheduler: RecordingEmergencyScheduler
  ) -> FocusShieldServiceHost {
    FocusShieldServiceHost(
      stateStore: ShieldStateStore(defaults: defaults),
      applier: applier,
      scheduler: scheduler
    )
  }

  @Test func applyShieldPersistsStateAndAppliesSelectedTokenSets() async throws {
    let defaults = makeDefaults()
    let applier = RecordingShieldApplier()
    let scheduler = RecordingEmergencyScheduler()
    let host = makeHost(
      defaults: defaults,
      applier: applier,
      scheduler: scheduler
    )
    let selection = Data([9, 8, 7])
    ShieldStateStore(defaults: defaults).mutate { state in
      state.selectionData = selection
    }

    try await host.applyShield(
      bundleIds: ["com.instagram.ios", "com.tiktok.ios"],
      domains: ["instagram.com"],
      mode: "deep_lock"
    )

    #expect(applier.appliedSelectionData == [selection])
    #expect(applier.clearCalls == 0)
    let state = ShieldStateStore(defaults: defaults).read()
    #expect(state.active == true)
    #expect(state.mode == "deep_lock")
    #expect(state.bundleIds == ["com.instagram.ios", "com.tiktok.ios"])
    #expect(state.domains == ["instagram.com"])
  }

  @Test func applyShieldNormalizesUnknownModeToStandard() async throws {
    let defaults = makeDefaults()
    let host = makeHost(
      defaults: defaults,
      applier: RecordingShieldApplier(),
      scheduler: RecordingEmergencyScheduler()
    )

    try await host.applyShield(bundleIds: [], domains: [], mode: "mystery")

    #expect(ShieldStateStore(defaults: defaults).read().mode == "standard")
  }

  @Test func grantEmergencyPassClearsFor300sSchedulesReapplyAndIsLoggedByCaller() async throws {
    let defaults = makeDefaults()
    let applier = RecordingShieldApplier()
    let scheduler = RecordingEmergencyScheduler()
    let host = makeHost(
      defaults: defaults,
      applier: applier,
      scheduler: scheduler
    )

    let before = Date()
    try await host.grantEmergencyPass(minutes: 5, reason: "family")
    let after = Date()

    // Shield cleared immediately and the 300 s auto-reapply was scheduled.
    #expect(applier.clearCalls == 1)
    #expect(scheduler.scheduledIntervals.count == 1)
    #expect(scheduler.scheduledIntervals.first == 300)
    let state = ShieldStateStore(defaults: defaults).read()
    let until = try #require(
      state.emergencyUntilIso.flatMap(FocusShieldDate.parse)
    )
    #expect(until.timeIntervalSince(before) >= 299)
    #expect(until.timeIntervalSince(after) <= 301)
  }

  @Test func applyShieldWhileEmergencyIsActiveKeepsShieldClear() async throws {
    let defaults = makeDefaults()
    let applier = RecordingShieldApplier()
    let scheduler = RecordingEmergencyScheduler()
    let host = makeHost(
      defaults: defaults,
      applier: applier,
      scheduler: scheduler
    )
    let store = ShieldStateStore(defaults: defaults)
    store.write(
      ShieldState(
        schemaVersion: 1,
        active: true,
        mode: "standard",
        bundleIds: [],
        domains: [],
        selectionData: Data([1]),
        emergencyUntilIso: FocusShieldDate.iso(
          Date().addingTimeInterval(240)
        ),
        updatedAtIso: ""
      )
    )

    try await host.applyShield(bundleIds: [], domains: [], mode: "standard")

    #expect(applier.appliedSelectionData.isEmpty)
    #expect(applier.clearCalls == 0)
  }

  @Test func applyShieldAfterEmergencyExpiryReappliesTheShield() async throws {
    let defaults = makeDefaults()
    let applier = RecordingShieldApplier()
    let scheduler = RecordingEmergencyScheduler()
    let host = makeHost(
      defaults: defaults,
      applier: applier,
      scheduler: scheduler
    )
    let selection = Data([4, 5, 6])
    ShieldStateStore(defaults: defaults).write(
      ShieldState(
        schemaVersion: 1,
        active: true,
        mode: "standard",
        bundleIds: [],
        domains: [],
        selectionData: selection,
        emergencyUntilIso: FocusShieldDate.iso(
          Date().addingTimeInterval(-1)
        ),
        updatedAtIso: ""
      )
    )

    try await host.applyShield(bundleIds: [], domains: [], mode: "standard")

    #expect(applier.appliedSelectionData == [selection])
  }

  @Test func scheduleFailureSurfacesScheduleFailedAndNeverClearsTheShield() async throws {
    let defaults = makeDefaults()
    let applier = RecordingShieldApplier()
    let scheduler = RecordingEmergencyScheduler()
    scheduler.failure = NSError(domain: "test", code: 1)
    let host = makeHost(
      defaults: defaults,
      applier: applier,
      scheduler: scheduler
    )

    await #expect(throws: FocusShieldError.self) {
      try await host.grantEmergencyPass(minutes: 5, reason: "family")
    }
    #expect(applier.clearCalls == 0)
    #expect(ShieldStateStore(defaults: defaults).read().emergencyUntilIso == nil)
  }

  @Test func clearShieldClearsStoreStopsSchedulerAndMarksInactive() async throws {
    let defaults = makeDefaults()
    let applier = RecordingShieldApplier()
    let scheduler = RecordingEmergencyScheduler()
    let host = makeHost(
      defaults: defaults,
      applier: applier,
      scheduler: scheduler
    )
    try await host.applyShield(bundleIds: [], domains: [], mode: "standard")

    try await host.clearShield()

    #expect(applier.clearCalls == 1)
    #expect(scheduler.stopCalls == 1)
    let state = ShieldStateStore(defaults: defaults).read()
    #expect(state.active == false)
    #expect(state.emergencyUntilIso == nil)
  }

  @Test func drainPendingBypassRequestsReturnsQueuedRequestsOnce() async throws {
    let defaults = makeDefaults()
    let host = makeHost(
      defaults: defaults,
      applier: RecordingShieldApplier(),
      scheduler: RecordingEmergencyScheduler()
    )
    let store = ShieldStateStore(defaults: defaults)
    store.recordPendingBypassRequest(
      at: Date(timeIntervalSince1970: 1_800_000_000)
    )

    let drained = try await host.drainPendingBypassRequests()
    #expect(drained.count == 1)
    #expect(drained.first?.contains("requestedAtIso") == true)
    #expect(try await host.drainPendingBypassRequests().isEmpty)
  }
}

/// Records scheduled reapply intervals without touching DeviceActivity.
final class RecordingEmergencyScheduler: EmergencyPassScheduling {
  var scheduledIntervals: [TimeInterval] = []
  var stopCalls = 0
  var failure: Error?

  func scheduleReapply(after seconds: TimeInterval, startingAt start: Date) throws {
    if let failure {
      throw failure
    }
    scheduledIntervals.append(seconds)
  }

  func stop() {
    stopCalls += 1
  }
}
