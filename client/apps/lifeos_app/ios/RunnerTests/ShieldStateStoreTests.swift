import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import Testing

@testable import Runner

/// TASK-105 — Focus Shield App Group state, shield copy mapping and the
/// emergency-pass expiry re-apply policy.
struct ShieldStateStoreTests {
  private func makeDefaults() -> (UserDefaults, String) {
    let suite = "lifeos.tests.focusShield.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return (defaults, suite)
  }

  private func sampleSnapshot() -> HighlightSnapshot {
    HighlightSnapshot(
      schemaVersion: 1,
      updatedAtIso: "2026-12-15T08:14:00.000Z",
      highlight: .init(title: "Ship the Focus Shield", status: "locked"),
      dayRemainingPercent: 62.5,
      nextPrayer: nil,
      laser: .init(
        title: "Ship the Focus Shield",
        startedAtIso: "2026-12-15T08:14:00.000Z",
        endsAtIso: "2026-12-15T09:44:00.000Z",
        paused: false
      ),
      pendingIntents: nil
    )
  }

  @Test func stateRoundTripsAndPersistsAcrossInstances() throws {
    let (defaults, _) = makeDefaults()
    let selection = try JSONEncoder().encode(FamilyActivitySelection())
    let state = ShieldState(
      schemaVersion: 1,
      active: true,
      mode: FocusShieldMode.deepLock.rawValue,
      bundleIds: ["com.instagram.ios"],
      domains: ["instagram.com"],
      selectionData: selection,
      emergencyUntilIso: nil,
      updatedAtIso: "2026-12-15T08:14:00.000Z"
    )
    #expect(ShieldStateStore(defaults: defaults).write(state))
    let read = ShieldStateStore(defaults: defaults).read()
    #expect(read == state)
  }

  @Test func decodingToleratesMissingMembersAndMalformedJson() throws {
    let (defaults, _) = makeDefaults()
    defaults.set("{}", forKey: FocusShieldGroup.stateKey)
    let tolerant = ShieldStateStore(defaults: defaults).read()
    #expect(tolerant.active == false)
    #expect(tolerant.mode == FocusShieldMode.standard.rawValue)
    #expect(tolerant.bundleIds.isEmpty)

    defaults.set("{ not json", forKey: FocusShieldGroup.stateKey)
    #expect(ShieldStateStore(defaults: defaults).read() == ShieldState.idle)
  }

  @Test func emergencyMarkerRespectsItsExpiryInstant() {
    let until = Date(timeIntervalSince1970: 1_800_000_300)
    let state = ShieldState.idle
    var emergency = state
    emergency.emergencyUntilIso = FocusShieldDate.iso(until)
    #expect(
      emergency.isEmergencyActive(at: until.addingTimeInterval(-1)) == true
    )
    #expect(emergency.isEmergencyActive(at: until) == false)
  }

  @Test func modeNormalizationFallsBackToStandard() {
    #expect(FocusShieldMode.normalized("deep_lock") == "deep_lock")
    #expect(FocusShieldMode.normalized("research") == "research")
    #expect(FocusShieldMode.normalized("unknown-mode") == "standard")
  }

  @Test func pendingBypassRequestsDrainInOrderExactlyOnce() {
    let (defaults, _) = makeDefaults()
    let store = ShieldStateStore(defaults: defaults)
    let first = Date(timeIntervalSince1970: 1_800_000_000)
    store.recordPendingBypassRequest(at: first)
    store.recordPendingBypassRequest(at: first.addingTimeInterval(60))

    let drained = store.drainPendingBypassRequests()
    #expect(drained.count == 2)
    #expect(drained[0].contains("2027-01-15T08:00:00.000Z"))
    #expect(drained[1].contains("2027-01-15T08:01:00.000Z"))
    #expect(store.drainPendingBypassRequests().isEmpty)
  }

  @Test func shieldCopyQuotesHighlightRemainingTimeAndQuestion() {
    let now = LifeOSWidgetDate.parse("2026-12-15T09:02:00.000Z")!
    let copy = ShieldConfigurationBuilder.copy(
      snapshot: sampleSnapshot(),
      now: now
    )
    #expect(copy.title == "Ship the Focus Shield")
    #expect(copy.remainingText == "42m left")
    #expect(
      copy.subtitle
        == "42m left · Does opening this move you toward your 3-Year Vision?"
    )
    #expect(copy.question == "Does opening this move you toward your 3-Year Vision?")
    #expect(copy.primaryLabel == "Return to Highlight")
    #expect(copy.secondaryLabel == "Emergency 5-Min Unlock")
  }

  @Test func shieldCopyFormatsHourlyAndCompletedRemainingTime() {
    var snapshot = sampleSnapshot()
    let now = LifeOSWidgetDate.parse("2026-12-15T08:39:00.000Z")!
    #expect(
      ShieldConfigurationBuilder.remainingFocusText(
        snapshot: snapshot,
        now: now
      ) == "1h 05m left"
    )
    let afterEnd = LifeOSWidgetDate.parse("2026-12-15T09:50:00.000Z")!
    #expect(
      ShieldConfigurationBuilder.remainingFocusText(
        snapshot: snapshot,
        now: afterEnd
      ) == "Focus time complete"
    )
    snapshot.laser = nil
    #expect(
      ShieldConfigurationBuilder.remainingFocusText(
        snapshot: snapshot,
        now: now
      ) == nil
    )
  }

  @Test func shieldCopyFallsBackCalmlyWithoutSnapshot() {
    let copy = ShieldConfigurationBuilder.copy(
      snapshot: nil,
      now: Date(timeIntervalSince1970: 1_800_000_000)
    )
    #expect(copy.title == "Stay with your Highlight")
    #expect(copy.remainingText == nil)
    #expect(copy.subtitle == "Does opening this move you toward your 3-Year Vision?")
  }

  @Test func emergencyPassScheduleMeetsTheFifteenMinuteMinimumAndWarnsAtExpiry()
  {
    let plan = EmergencyPassSchedule(passDuration: 300)
    #expect(plan.interval == 900)
    #expect(plan.warningLead == 600)

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let start = LifeOSWidgetDate.parse("2026-12-15T08:14:00.000Z")!
    let schedule = plan.schedule(startingAt: start, calendar: calendar)
    #expect(schedule.repeats == false)
    #expect(schedule.intervalStart.hour == 8)
    #expect(schedule.intervalStart.minute == 14)
    #expect(schedule.intervalStart.second == 0)
    #expect(schedule.intervalEnd.hour == 8)
    #expect(schedule.intervalEnd.minute == 29)
    #expect(schedule.intervalEnd.second == 0)
    // Warning 10 minutes before the 15-minute end == 5 minutes after start.
    #expect(schedule.warningTime?.minute == 10)
    #expect(schedule.warningTime?.second == 0)
  }

  @Test func longEmergencyPassReliesOnIntervalEndWithoutWarning() {
    let plan = EmergencyPassSchedule(passDuration: 20 * 60)
    #expect(plan.interval == 20 * 60)
    #expect(plan.warningLead == 0)
    let schedule = plan.schedule(
      startingAt: LifeOSWidgetDate.parse("2026-12-15T08:14:00.000Z")!
    )
    #expect(schedule.warningTime == nil)
  }

  @Test func productionSchedulerNeverAsksForAnIntervallessThanFifteenMinutes() {
    let scheduler = DeviceActivityEmergencyScheduler()
    do {
      try scheduler.scheduleReapply(
        after: 300,
        startingAt: Date(timeIntervalSince1970: 1_800_000_000)
      )
    } catch let error as DeviceActivityCenter.MonitoringError {
      // Hosts without Screen Time authorization reject with `.unauthorized`;
      // the 15-minute schedule floor must never surface `.intervalTooShort`.
      #expect(error != .intervalTooShort)
    } catch {
      // Any other host-side refusal is outside the scheduler's control.
    }
    scheduler.stop()
  }

  @Test func reapplyOnExpiryShieldsAgainWhenLaserStillActive() {
    let (defaults, _) = makeDefaults()
    let store = ShieldStateStore(defaults: defaults)
    let applier = RecordingShieldApplier()
    let selection = Data([1, 2, 3])
    store.write(
      ShieldState(
        schemaVersion: 1,
        active: true,
        mode: "standard",
        bundleIds: [],
        domains: [],
        selectionData: selection,
        emergencyUntilIso: FocusShieldDate.iso(Date()),
        updatedAtIso: ""
      )
    )
    let reapplier = ShieldReapplier(stateStore: store, applier: applier)

    let shielded = reapplier.reapplyOnExpiry(
      now: Date(timeIntervalSince1970: 1_800_000_300)
    )

    #expect(shielded == true)
    #expect(applier.appliedSelectionData.count == 1)
    #expect(applier.appliedSelectionData.first == selection)
    #expect(applier.clearCalls == 0)
    #expect(store.read().emergencyUntilIso == nil)
  }

  @Test func applierWiresSelectedTokenSetsIntoShieldSettings() throws {
    let selection = FamilyActivitySelection()
    let data = try JSONEncoder().encode(selection)
    let settings = RecordingShieldSettings()
    let applier = ShieldApplier(settings: settings)

    let applied = applier.apply(selectionData: data)

    #expect(applied == true)
    #expect(settings.applications == selection.applicationTokens)
    #expect(settings.webDomains == selection.webDomainTokens)
    #expect(settings.applicationCategories == nil)
    #expect(settings.applicationWrites == 1)
    #expect(settings.webDomainWrites == 1)
  }

  @Test func applierWithoutStoredSelectionDoesNotTouchSettings() {
    let settings = RecordingShieldSettings()
    let applier = ShieldApplier(settings: settings)

    let applied = applier.apply(selectionData: nil)

    #expect(applied == false)
    #expect(settings.applicationWrites == 0)
    #expect(settings.webDomainWrites == 0)
  }

  @Test func applierClearRemovesEveryShieldSetting() {
    let settings = RecordingShieldSettings()
    settings.applications = []
    settings.webDomains = []
    let applier = ShieldApplier(settings: settings)

    applier.clear()

    #expect(settings.applications == nil)
    #expect(settings.webDomains == nil)
    #expect(settings.applicationCategories == nil)
  }

  @Test func reapplyOnExpiryClearsWhenLaserEnded() {
    let (defaults, _) = makeDefaults()
    let store = ShieldStateStore(defaults: defaults)
    let applier = RecordingShieldApplier()
    store.write(
      ShieldState(
        schemaVersion: 1,
        active: false,
        mode: "standard",
        bundleIds: [],
        domains: [],
        selectionData: Data([1, 2, 3]),
        emergencyUntilIso: FocusShieldDate.iso(Date()),
        updatedAtIso: ""
      )
    )
    let reapplier = ShieldReapplier(stateStore: store, applier: applier)

    let shielded = reapplier.reapplyOnExpiry()

    #expect(shielded == false)
    #expect(applier.appliedSelectionData.isEmpty)
    #expect(applier.clearCalls == 1)
  }
}

/// Records every shield apply/clear call for the Swift tests.
final class RecordingShieldApplier: ShieldApplying {
  var appliedSelectionData: [Data?] = []
  var clearCalls = 0
  var applyResult = true

  @discardableResult
  func apply(selectionData: Data?) -> Bool {
    appliedSelectionData.append(selectionData)
    return applyResult
  }

  func clear() {
    clearCalls += 1
  }
}

/// Records every `shield` settings write for the applier tests.
final class RecordingShieldSettings: ShieldSettingsWriting {
  var applications: Set<ApplicationToken>? {
    didSet { applicationWrites += 1 }
  }

  var webDomains: Set<WebDomainToken>? {
    didSet { webDomainWrites += 1 }
  }

  var applicationCategories:
    ShieldSettings.ActivityCategoryPolicy<Application>?
  var applicationWrites = 0
  var webDomainWrites = 0
}
