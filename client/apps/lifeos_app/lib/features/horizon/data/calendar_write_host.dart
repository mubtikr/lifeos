/// Thin Dart seam over the Pigeon `CalendarWriteService` host (TASK-205B).
///
/// Off iOS (Android fast loop, widget tests, goldens) the Pigeon channel is
/// absent: every call degrades to a safe no-op / `false` so the feature
/// renders identically everywhere — the same graceful-degrade pattern as
/// `FocusShieldHost` (Doc 01 §5 cross-platform parity).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native_bridge/native_bridge.dart';

/// The Apple EventKit calendar capabilities the Horizon feature needs.
abstract interface class CalendarWriteHost {
  /// Requests full EventKit event access and returns whether granted.
  Future<bool> requestCalendarAccess();

  /// Lists busy intervals between [startIso] and [endIso].
  Future<List<CalendarBusyIntervalDto>> listBusyIntervals(
    String startIso,
    String endIso,
  );

  /// Idempotently upserts a LifeOS-owned event tagged with its
  /// `lifeosEventId`; returns the stored event or null on failure.
  Future<CalendarEventDto?> upsertLifeOsEvent(CalendarEventDto event);

  /// Deletes a LifeOS-owned event by tag. Returns false for unknown tags —
  /// external events are never touched (Ownership Guardrail).
  Future<bool> deleteLifeOsEvent(String lifeosEventId);
}

/// Production host backed by the generated Pigeon bindings.
class PigeonCalendarWriteHost implements CalendarWriteHost {
  /// Creates the Pigeon-backed host.
  const PigeonCalendarWriteHost();

  CalendarWriteService get _service => CalendarWriteService();

  @override
  Future<bool> requestCalendarAccess() async {
    try {
      return await _service.requestCalendarAccess();
    } on Object {
      return false;
    }
  }

  @override
  Future<List<CalendarBusyIntervalDto>> listBusyIntervals(
    String startIso,
    String endIso,
  ) async {
    try {
      return await _service.listBusyIntervals(startIso, endIso);
    } on Object {
      return const [];
    }
  }

  @override
  Future<CalendarEventDto?> upsertLifeOsEvent(CalendarEventDto event) async {
    try {
      return await _service.upsertLifeOsEvent(event);
    } on Object {
      return null;
    }
  }

  @override
  Future<bool> deleteLifeOsEvent(String lifeosEventId) async {
    try {
      return await _service.deleteLifeOsEvent(lifeosEventId);
    } on Object {
      return false;
    }
  }
}

/// The live calendar host (overridable in tests and goldens).
final calendarWriteHostProvider = Provider<CalendarWriteHost>(
  (ref) => const PigeonCalendarWriteHost(),
);
