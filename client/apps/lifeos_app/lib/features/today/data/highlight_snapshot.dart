/// Widget snapshot JSON schema v1 (TASK-104, Doc 07 §3.2-7).
///
/// Mirrored by the Swift `HighlightSnapshot` Codable struct; both sides
/// tolerate unknown members so a newer writer never crashes an older reader.
library;

import 'dart:convert';

import 'package:api_client/api.dart';

/// One pending AppIntent flag queued by the widget extension (pause/complete).
class PendingWidgetIntent {
  /// Creates a pending intent flag.
  const PendingWidgetIntent({required this.action, required this.atIso});

  /// `pause` or `complete`.
  final String action;

  /// ISO-8601 instant the intent ran.
  final String atIso;

  /// Wire map.
  Map<String, Object?> toJson() => {'action': action, 'atIso': atIso};
}

/// The active Laser session mirrored into the snapshot.
class LaserSnapshot {
  /// Creates the mirrored laser state.
  const LaserSnapshot({
    required this.title,
    required this.startedAt,
    required this.endsAt,
    this.paused = false,
  });

  /// Today's Highlight title.
  final String title;

  /// When the session started.
  final DateTime startedAt;

  /// When the session ends (derived, see the controller).
  final DateTime endsAt;

  /// True after the Pause AppIntent froze the countdown.
  final bool paused;
}

/// Builds the shared App Group snapshot JSON (schema v1).
String buildHighlightSnapshotJson({
  required DateTime now,
  HighlightDto? highlight,
  double? dayRemainingPercent,
  ({String name, DateTime startsAt})? nextPrayer,
  LaserSnapshot? laser,
  List<PendingWidgetIntent> pendingIntents = const [],
}) {
  final payload = <String, Object?>{
    'schemaVersion': 1,
    'updatedAtIso': now.toUtc().toIso8601String(),
    if (highlight != null)
      'highlight': <String, Object?>{
        'title': highlight.title,
        'status': highlight.status,
      },
    if (dayRemainingPercent != null)
      'dayRemainingPercent': double.parse(
        dayRemainingPercent.toStringAsFixed(1),
      ),
    if (nextPrayer != null)
      'nextPrayer': <String, Object?>{
        'name': nextPrayer.name,
        'startsAtIso': nextPrayer.startsAt.toUtc().toIso8601String(),
      },
    if (laser != null)
      'laser': <String, Object?>{
        'title': laser.title,
        'startedAtIso': laser.startedAt.toUtc().toIso8601String(),
        'endsAtIso': laser.endsAt.toUtc().toIso8601String(),
        'paused': laser.paused,
      },
    if (pendingIntents.isNotEmpty)
      'pendingIntents': [for (final intent in pendingIntents) intent.toJson()],
  };
  return jsonEncode(payload);
}

/// Percentage of the waking day (Fajr → Sleep) still ahead of [now],
/// clamped to 0…100. Returns null when the horizon is incomplete.
double? computeDayRemainingPercent({
  required DateTime now,
  required Map<String, DateTime> clockTimes,
  required DateTime sleepAt,
}) {
  final fajr = clockTimes['fajr'];
  if (fajr == null) return null;
  final total = sleepAt.difference(fajr).inSeconds;
  if (total <= 0) return null;
  final remaining = sleepAt.difference(now).inSeconds;
  if (remaining <= 0) return 0;
  if (remaining >= total) return 100;
  return (remaining / total) * 100;
}

/// The next prayer anchor after [now], if any.
({String key, DateTime at})? nextPrayerEntry({
  required DateTime now,
  required Map<String, DateTime> clockTimes,
}) {
  final entries = clockTimes.entries.toList()
    ..sort((a, b) => a.value.compareTo(b.value));
  final next = entries.where((entry) => entry.value.isAfter(now)).firstOrNull;
  if (next == null) return null;
  return (key: next.key, at: next.value);
}

/// The canonical English prayer label mirrored into the widget snapshot.
String prayerDisplayName(String key) => switch (key) {
  'fajr' => 'Fajr',
  'dhuhr' => 'Dhuhr',
  'asr' => 'Asr',
  'maghrib' => 'Maghrib',
  _ => 'Isha',
};
