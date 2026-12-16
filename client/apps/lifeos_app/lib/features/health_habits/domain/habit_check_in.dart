/// One-tap habit check-in vocabulary and its idempotency key (Doc 03 §3.3,
/// Doc 06 §2.3-5 idempotency mandate).
library;

/// Habit log statuses accepted by `POST /api/v1/habits/{habit_id}/logs`.
enum HabitCheckInStatus {
  /// The tiny action happened today.
  done,

  /// Deliberately skipped (no momentum reset to zero — see the 21-day score).
  skipped,

  /// Grace/Sick mode: preserves momentum (Doc 03 §3.3).
  grace;

  /// Backend wire value.
  String get wireValue => name;
}

/// Deterministic `client_event_id` for a habit check-in.
///
/// The backend stores `UNIQUE (user_id, client_event_id)`; deriving the key
/// purely from `(habitId, date, status)` makes a repeat tap a replay rather
/// than a duplicate log (Doc 06 §2.3-5).
String habitCheckInEventId({
  required String habitId,
  required String dateIso,
  required HabitCheckInStatus status,
}) {
  final seed = 'habit-checkin:$habitId:$dateIso:${status.wireValue}';
  return 'hci-${_fnv1a64(seed)}';
}

String _fnv1a64(String input) {
  // 64-bit FNV-1a over UTF-16 code units, rendered as fixed-width hex.
  var hash = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final unit in input.codeUnits) {
    hash = (hash ^ BigInt.from(unit)) & mask;
    hash = (hash * prime) & mask;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}
