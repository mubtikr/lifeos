/// The 60–90 minute Highlight windows between prayer anchors (TASK-103B, D6;
/// Doc 02 §2.2 — the day is sliced by the five solar prayer intervals).
library;

import 'package:meta/meta.dart';

/// One selectable Highlight window.
@immutable
class RitualSlot {
  /// Creates a window.
  const RitualSlot({required this.start, required this.end});

  /// Window start (wall clock on the day).
  final DateTime start;

  /// Window end (wall clock on the day).
  final DateTime end;

  /// Window length; the ritual offers 60–90 minute slots only.
  Duration get duration => end.difference(start);

  @override
  bool operator ==(Object other) =>
      other is RitualSlot && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// The day's Highlight windows, oldest first.
///
/// Each window between consecutive prayer anchors (Fajr → Dhuhr → Asr →
/// Maghrib → Isha → sleep, Doc 01 §5-17.1) yields a 90-minute slot when it is
/// long enough, or the whole window when it only clears the 60-minute floor
/// (Doc 02 §2.2: one non-negotiable 60–90 minute Highlight). Shorter windows
/// are skipped — a Highlight that cannot reach 60 focused minutes is not a
/// Highlight.
List<RitualSlot> ritualSlotsFor({
  required Map<String, DateTime> anchors,
  required DateTime sleepAt,
}) {
  final ordered = anchors.values.toList()..sort();
  final boundaries = [...ordered, sleepAt];
  final slots = <RitualSlot>[];
  for (var i = 0; i + 1 < boundaries.length; i += 1) {
    final start = boundaries[i];
    final end = boundaries[i + 1];
    final window = end.difference(start);
    if (window < minimumHighlightDuration) continue;
    final slotEnd = window >= maximumHighlightDuration
        ? start.add(maximumHighlightDuration)
        : end;
    slots.add(RitualSlot(start: start, end: slotEnd));
  }
  return slots;
}

/// The floor a Highlight must clear (Doc 02 §2.2).
const minimumHighlightDuration = Duration(minutes: 60);

/// The ceiling the ritual caps a slot at (Doc 02 §2.2).
const maximumHighlightDuration = Duration(minutes: 90);
