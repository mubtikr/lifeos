// Pigeon contract: Apple EventKit calendar read/write bridge
// (Doc 07 §3.2-6, Doc 02 §2.4 Calendar Write & Safety Architecture, TASK-205B).
//
// The four Doc 07 §3.2 methods are implemented verbatim:
//   requestCalendarAccess(), listBusyIntervals(startIso, endIso),
//   upsertLifeOsEvent(eventDto), deleteLifeOsEvent(lifeosEventId).
//
// The Swift host (EKEventStore) lives in
// client/apps/lifeos_app/ios/CalendarBridge/ and is compiled into the Runner
// target like HealthBridge and FocusShieldExtensions. Every LifeOS-created
// event carries its idempotent `lifeos_event_id` tag; the host only deletes
// events it created (Ownership Guardrail, TASK-205B AC-1).
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/calendar_write_service.g.dart',
    swiftOut: '../../apps/lifeos_app/ios/CalendarBridge/Generated/CalendarWriteService.g.swift',
    // Distinct error class name: Runner already compiles the other generated
    // Swift files in the same module, and Pigeon emits one top-level error
    // class per generated file.
    swiftOptions: SwiftOptions(errorClassName: 'CalendarWriteServiceError'),
  ),
)
/// One calendar event written to or read from EventKit.
class CalendarEventDto {
  CalendarEventDto({
    required this.lifeosEventId,
    required this.title,
    required this.startIso,
    required this.endIso,
    this.calendarId,
    this.isAllDay = false,
    this.notes,
  });

  /// Idempotent LifeOS ownership tag (`lifeos:<uuid>`).
  String lifeosEventId;

  /// Event title.
  String title;

  /// Start instant (RFC3339).
  String startIso;

  /// End instant (RFC3339).
  String endIso;

  /// Target calendar identifier; defaults to the default calendar.
  String? calendarId;

  /// All-day flag.
  bool isAllDay;

  /// Optional notes (the host appends the ownership marker here).
  String? notes;
}

/// One busy block returned from EventKit calendars.
class CalendarBusyIntervalDto {
  CalendarBusyIntervalDto({
    required this.startIso,
    required this.endIso,
    this.calendarId,
    this.sourceTitle,
  });

  /// Block start (RFC3339).
  String startIso;

  /// Block end (RFC3339).
  String endIso;

  /// Calendar identifier that owns the block.
  String? calendarId;

  /// Event title summary (never notes — privacy-preserving).
  String? sourceTitle;
}

/// Apple EventKit calendar bridge (Doc 07 §3.2-6).
@HostApi()
abstract class CalendarWriteService {
  /// Requests full EventKit event access and returns whether it was granted.
  @async
  bool requestCalendarAccess();

  /// Lists busy intervals between [startIso] and [endIso] across calendars.
  @async
  List<CalendarBusyIntervalDto> listBusyIntervals(
    String startIso,
    String endIso,
  );

  /// Idempotently upserts a LifeOS-owned event tagged with its
  /// `lifeosEventId`; calling twice with the same id updates the same event.
  @async
  CalendarEventDto upsertLifeOsEvent(CalendarEventDto eventDto);

  /// Deletes a LifeOS-owned event by tag. Returns false (refusal, Ownership
  /// Guardrail) when the tag is unknown — external events are never touched.
  @async
  bool deleteLifeOsEvent(String lifeosEventId);
}
