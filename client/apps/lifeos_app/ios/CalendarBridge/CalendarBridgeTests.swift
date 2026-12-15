import Foundation
import Testing

@testable import Runner

/// TASK-205B — EventKit calendar bridge: ownership marker/mapping idempotency
/// and the delete refusal for unknown (external) event tags.
struct CalendarBridgeTests {
  private func makeDefaults() -> UserDefaults {
    let suite = "lifeos.tests.calendarBridge.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
  }

  @Test func mappingStoreUpsertIsIdempotent() {
    let defaults = makeDefaults()
    let store = CalendarMappingStore(defaults: defaults)
    #expect(store.eventIdentifier(for: "lifeos:1") == nil)

    store.setEventIdentifier("event-1", for: "lifeos:1")
    #expect(store.eventIdentifier(for: "lifeos:1") == "event-1")

    // Re-upserting the same tag overwrites the identifier instead of duplicating.
    store.setEventIdentifier("event-2", for: "lifeos:1")
    #expect(store.eventIdentifier(for: "lifeos:1") == "event-2")

    // A fresh store over the same defaults sees the persisted mapping.
    let reloaded = CalendarMappingStore(defaults: defaults)
    #expect(reloaded.eventIdentifier(for: "lifeos:1") == "event-2")

    #expect(reloaded.remove(lifeosEventId: "lifeos:1") == "event-2")
    #expect(reloaded.eventIdentifier(for: "lifeos:1") == nil)
  }

  @Test func notesMarkerRoundTripsAndPreservesOriginalNotes() {
    let withNotes = CalendarMappingStore.notes(
      withMarkerFor: "lifeos:abc",
      originalNotes: "Bring the warranty papers"
    )
    #expect(withNotes.contains("Bring the warranty papers"))
    #expect(CalendarMappingStore.extractLifeosEventId(from: withNotes) == "lifeos:abc")

    let markerOnly = CalendarMappingStore.notes(withMarkerFor: "lifeos:xyz", originalNotes: nil)
    #expect(CalendarMappingStore.extractLifeosEventId(from: markerOnly) == "lifeos:xyz")
    #expect(CalendarMappingStore.extractLifeosEventId(from: "plain external notes") == nil)
    #expect(CalendarMappingStore.extractLifeosEventId(from: nil) == nil)
  }

  @Test func deleteRefusesUnknownEvent() async throws {
    // The host never touches an event whose tag is not in its mapping store:
    // an external EventKit event can never be deleted by LifeOS.
    let defaults = makeDefaults()
    let host = CalendarWriteServiceHost(
      mappings: CalendarMappingStore(defaults: defaults)
    )
    let deleted = try await host.deleteLifeOsEvent(lifeosEventId: "external-coworker-meeting")
    #expect(deleted == false)
  }

  @Test func eventDtoCarriesOwnershipTag() {
    let dto = CalendarEventDto(
      lifeosEventId: "lifeos:1234",
      title: "Deep work",
      startIso: "2026-12-15T09:00:00Z",
      endIso: "2026-12-15T10:00:00Z",
      calendarId: "primary",
      isAllDay: false,
      notes: "protected"
    )
    #expect(dto.lifeosEventId == "lifeos:1234")
    #expect(CalendarDate.parse(dto.startIso) != nil)
    #expect(CalendarDate.parse(dto.endIso) != nil)
    #expect(CalendarDate.parse("not-a-date") == nil)
    #expect(CalendarDate.iso(CalendarDate.parse(dto.startIso)!) == "2026-12-15T09:00:00Z")
  }
}
