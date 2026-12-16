/// Fasted coffee/meal buffer countdown math (TASK-304B plan D6, Doc 03
/// §3.4-2, Doc 07 §4.5 #33).
///
/// Mirrors the backend's `safe_coffee_meal_at` clamp exactly
/// (`pharmacokinetics.rs:171–179`: missing value → 45 minutes, configured
/// value clamped to 30–60) so the Temporal Horizon pill and the iOS Live
/// Activity can recompute the safe minute from stack data even after a cold
/// start, without a server round-trip.
library;

import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';

/// Server default fasted buffer in minutes (Doc 03 §3.4-9).
const int defaultFastedBufferMinutes = 45;

/// Lower bound of the configurable fasted buffer.
const int minFastedBufferMinutes = 30;

/// Upper bound of the configurable fasted buffer.
const int maxFastedBufferMinutes = 60;

/// The effective buffer minutes for [configured] — mirrors the backend:
/// a missing value uses the 45-minute default, any supplied value is clamped
/// to the 30–60 window.
int effectiveFastedBufferMinutes(int? configured) {
  if (configured == null) return defaultFastedBufferMinutes;
  if (configured < minFastedBufferMinutes) return minFastedBufferMinutes;
  if (configured > maxFastedBufferMinutes) return maxFastedBufferMinutes;
  return configured;
}

/// The exact minute coffee/meal becomes safe after a fasted dose logged at
/// [takenAt] (fixture #33: 07:00 + 45m = 07:45).
DateTime fastedSafeAt({required DateTime takenAt, int? fastedBufferMin}) =>
    takenAt.add(
      Duration(minutes: effectiveFastedBufferMinutes(fastedBufferMin)),
    );

/// From an authoritative ISO instant returned by the backend
/// (`LogDoseResponse.safe_coffee_meal_at`), falling back to local math when
/// absent.
DateTime resolveFastedSafeAt({
  required DateTime takenAt,
  int? fastedBufferMin,
  DateTime? authoritativeSafeAt,
}) =>
    authoritativeSafeAt ??
    fastedSafeAt(takenAt: takenAt, fastedBufferMin: fastedBufferMin);

/// A currently active fasted buffer for the horizon pill and Live Activity.
class RegimenBufferView {
  /// Creates an active buffer view.
  const RegimenBufferView({
    required this.regimenId,
    required this.regimenName,
    required this.takenAt,
    required this.safeAt,
  });

  /// The fasted regimen's id.
  final String regimenId;

  /// The fasted regimen's display name.
  final String regimenName;

  /// When the fasted dose was taken.
  final DateTime takenAt;

  /// The minute coffee/meal becomes safe.
  final DateTime safeAt;

  /// Remaining time until [safeAt] at [now] (never negative).
  Duration remaining(DateTime now) {
    final left = safeAt.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Whole minutes remaining at [now], rounded up so the final partial minute
  /// still reads "1m" instead of flashing 0m.
  int remainingMinutes(DateTime now) {
    final left = remaining(now);
    if (left <= Duration.zero) return 0;
    return (left.inSeconds / Duration.secondsPerMinute).ceil();
  }

  /// True while the buffer has not yet elapsed at [now].
  bool isActive(DateTime now) => safeAt.isAfter(now);

  /// Copy helper replacing [safeAt].
  RegimenBufferView withSafeAt(DateTime safeAt) => RegimenBufferView(
    regimenId: regimenId,
    regimenName: regimenName,
    takenAt: takenAt,
    safeAt: safeAt,
  );
}

/// Derives the currently active fasted buffer from a day stack (plan D6).
///
/// A taken fasted slot whose `takenAt` is known yields
/// `safeAt = takenAt + clamp(fasted_buffer_min, 30–60)`; an authoritative
/// instant in [authoritativeSafeAt] (from a fresh `LogDoseResponse`)
/// overrides the local math. When several fasted doses are active, the latest
/// [RegimenBufferView.safeAt] wins.
RegimenBufferView? activeRegimenBuffer(
  DayStackView stack, {
  required DateTime now,
  Map<String, DateTime> authoritativeSafeAt = const {},
}) {
  RegimenBufferView? best;
  for (final slot in stack.slots) {
    if (!slot.status.isTaken || !slot.isFasted) continue;
    final takenAt = slot.takenAt;
    if (takenAt == null) continue;
    final safeAt = resolveFastedSafeAt(
      takenAt: takenAt,
      fastedBufferMin: slot.fastedBufferMin,
      authoritativeSafeAt: authoritativeSafeAt[slot.regimenId],
    );
    final candidate = RegimenBufferView(
      regimenId: slot.regimenId,
      regimenName: slot.name,
      takenAt: takenAt,
      safeAt: safeAt,
    );
    if (!candidate.isActive(now)) continue;
    if (best == null || candidate.safeAt.isAfter(best.safeAt)) {
      best = candidate;
    }
  }
  return best;
}
