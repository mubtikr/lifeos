/// Deterministic `client_event_id` derivation for regimen dose logs
/// (TASK-304B plan D4, Doc 06 §2.3-5 idempotency mandate).
///
/// The backend stores `UNIQUE (user_id, client_event_id)` on `regimen_logs`:
/// deriving the key purely from `(regimenId, scheduledFor)` makes a repeated
/// tap or a replayed "Take All in Slot" fan-out a no-op instead of a double
/// dose (Doc 07 §6.7-59 "preventing accidental double-dosing").
library;

/// Deterministic `client_event_id` for one dose of [regimenId] scheduled at
/// [scheduledForIso].
String regimenDoseEventId({
  required String regimenId,
  required String scheduledForIso,
}) {
  final seed = 'regimen-dose:$regimenId:$scheduledForIso';
  return 'rde-${_fnv1a64(seed)}';
}

/// Stable per-UTC-day instant (`YYYY-MM-DDT00:00:00.000Z`) used as the
/// idempotency seed for anchor-less slots (`fixed_time`/unscheduled, where
/// the backend stack returns `scheduled_for: null`).
///
/// Seeding from the calendar day instead of the tap instant keeps repeated
/// taps on the same dose replaying one `client_event_id` (Doc 07 §6.7-59
/// preventing accidental double-dosing), and aligns with the UTC `date`
/// query parameter the stack/logs endpoints take.
String utcDaySeedIso(DateTime at) {
  final utc = at.toUtc();
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  return '${utc.year.toString().padLeft(4, '0')}-$month-${day}T00:00:00.000Z';
}

String _fnv1a64(String input) {
  // 64-bit FNV-1a over UTF-16 code units, rendered as fixed-width hex —
  // the same derivation the habit check-in key uses (habit_check_in.dart).
  var hash = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final unit in input.codeUnits) {
    hash = (hash ^ BigInt.from(unit)) & mask;
    hash = (hash * prime) & mask;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}
