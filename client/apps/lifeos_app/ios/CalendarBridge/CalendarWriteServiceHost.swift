import EventKit
import Foundation

/// RFC3339 helpers shared by the EventKit host and its tests.
enum CalendarDate {
  static func parse(_ raw: String) -> Date? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    let fractional = ISO8601DateFormatter()
    fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = fractional.date(from: trimmed) {
      return date
    }
    let plain = ISO8601DateFormatter()
    plain.formatOptions = [.withInternetDateTime]
    return plain.date(from: trimmed)
  }

  static func iso(_ date: Date) -> String {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter.string(from: date)
  }
}

/// Swift host behind the Pigeon `CalendarWriteService` contract
/// (Doc 07 §3.2-6, Doc 02 §2.4 Calendar Write & Safety Architecture,
/// TASK-205B). Compiled into the Runner target like HealthBridge.
///
/// Ownership Guardrail: every LifeOS-written event carries its idempotent
/// `lifeosEventId` tag (mapping store + notes marker). `deleteLifeOsEvent`
/// refuses tags it did not create — external events are never mutated.
final class CalendarWriteServiceHost: CalendarWriteService {
  private let store: EKEventStore
  private let mappings: CalendarMappingStore

  init(
    store: EKEventStore = EKEventStore(),
    mappings: CalendarMappingStore = CalendarMappingStore()
  ) {
    self.store = store
    self.mappings = mappings
  }

  func requestCalendarAccess() async throws -> Bool {
    // Full event access arrived in iOS 17; earlier versions fall back to a
    // calm denial so the Dart layer can show the recovery banner.
    guard #available(iOS 17.0, *) else {
      return false
    }
    do {
      return try await store.requestFullAccessToEvents()
    } catch {
      return false
    }
  }

  func listBusyIntervals(
    startIso: String,
    endIso: String
  ) async throws -> [CalendarBusyIntervalDto] {
    guard let start = CalendarDate.parse(startIso), let end = CalendarDate.parse(endIso) else {
      throw CalendarWriteServiceError(
        code: "bad_timestamp",
        message: "startIso and endIso must be RFC3339 instants",
        details: nil
      )
    }
    guard end > start else {
      throw CalendarWriteServiceError(
        code: "bad_range",
        message: "endIso must be after startIso",
        details: nil
      )
    }
    let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
    let events = store.events(matching: predicate)
    return events
      .sorted { $0.startDate < $1.startDate }
      .map { event in
        CalendarBusyIntervalDto(
          startIso: CalendarDate.iso(event.startDate),
          endIso: CalendarDate.iso(event.endDate),
          calendarId: event.calendar?.calendarIdentifier,
          sourceTitle: event.title
        )
      }
  }

  func upsertLifeOsEvent(eventDto: CalendarEventDto) async throws -> CalendarEventDto {
    let lifeosEventId = eventDto.lifeosEventId.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !lifeosEventId.isEmpty else {
      throw CalendarWriteServiceError(
        code: "missing_lifeos_event_id",
        message: "lifeosEventId is required for LifeOS-owned events",
        details: nil
      )
    }
    guard
      let start = CalendarDate.parse(eventDto.startIso),
      let end = CalendarDate.parse(eventDto.endIso)
    else {
      throw CalendarWriteServiceError(
        code: "bad_timestamp",
        message: "startIso and endIso must be RFC3339 instants",
        details: nil
      )
    }
    guard end >= start else {
      throw CalendarWriteServiceError(
        code: "bad_range",
        message: "endIso must not precede startIso",
        details: nil
      )
    }
    let event: EKEvent
    if let identifier = mappings.eventIdentifier(for: lifeosEventId),
      let existing = store.event(withIdentifier: identifier)
    {
      event = existing
    } else {
      event = EKEvent(eventStore: store)
      guard let calendar = resolveCalendar(eventDto.calendarId) else {
        throw CalendarWriteServiceError(
          code: "no_calendar",
          message: "no writable EventKit calendar is available",
          details: nil
        )
      }
      event.calendar = calendar
    }
    event.title = eventDto.title
    event.startDate = start
    event.endDate = end
    event.isAllDay = eventDto.isAllDay
    event.notes = CalendarMappingStore.notes(
      withMarkerFor: lifeosEventId,
      originalNotes: eventDto.notes
    )
    // Second, human-visible tag: EKEvent.url carries the LifeOS event id.
    event.url = URL(string: "lifeos://event/\(lifeosEventId)")
    do {
      try store.save(event, span: .thisEvent, commit: true)
    } catch {
      throw CalendarWriteServiceError(
        code: "eventkit_save_failed",
        message: error.localizedDescription,
        details: nil
      )
    }
    if let identifier = event.eventIdentifier {
      mappings.setEventIdentifier(identifier, for: lifeosEventId)
    }
    return CalendarEventDto(
      lifeosEventId: lifeosEventId,
      title: event.title ?? eventDto.title,
      startIso: CalendarDate.iso(event.startDate),
      endIso: CalendarDate.iso(event.endDate),
      calendarId: event.calendar?.calendarIdentifier,
      isAllDay: event.isAllDay,
      notes: event.notes
    )
  }

  func deleteLifeOsEvent(lifeosEventId: String) async throws -> Bool {
    let normalized = lifeosEventId.trimmingCharacters(in: .whitespacesAndNewlines)
    // Ownership Guardrail: only events recorded as LifeOS-created can be
    // deleted. Unknown tags (external events) are refused with false.
    guard let identifier = mappings.eventIdentifier(for: normalized) else {
      return false
    }
    guard let event = store.event(withIdentifier: identifier) else {
      mappings.remove(lifeosEventId: normalized)
      return false
    }
    if let embedded = CalendarMappingStore.extractLifeosEventId(from: event.notes),
      embedded != normalized
    {
      return false
    }
    do {
      try store.remove(event, span: .thisEvent, commit: true)
    } catch {
      throw CalendarWriteServiceError(
        code: "eventkit_delete_failed",
        message: error.localizedDescription,
        details: nil
      )
    }
    mappings.remove(lifeosEventId: normalized)
    return true
  }

  private func resolveCalendar(_ calendarId: String?) -> EKCalendar? {
    if let calendarId, let calendar = store.calendar(withIdentifier: calendarId) {
      return calendar
    }
    return store.defaultCalendarForNewEvents
  }
}
