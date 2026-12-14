/// Value objects for the Temporal Horizon Strip (Doc 01 §5-17.1).
///
/// App-agnostic by design: every label, anchor and "now" arrives from the
/// caller, so the widget carries no localization or feature knowledge
/// (Doc 06 §3.2). The strip renders a chronological axis sliced by prayer
/// anchors — Fajr → Dhuhr → Asr → Maghrib → Isha → Sleep (Doc 02 §2.2).
library;

import 'package:flutter/foundation.dart';

/// One anchor on the waking-day axis (a prayer, or the sleep boundary).
@immutable
class TemporalHorizonAnchor {
  /// Creates an anchor.
  const TemporalHorizonAnchor({required this.label, required this.at});

  /// Localized short label ("Fajr", "Fajr", … "Sleep").
  final String label;

  /// The localized clock time of this anchor.
  final DateTime at;
}

/// Everything the strip needs to render one waking day.
@immutable
class TemporalHorizonData {
  /// Creates the strip data.
  const TemporalHorizonData({
    required this.anchors,
    required this.now,
    required this.youAreHereLabel,
    this.badgeLabel,
  }) : assert(anchors.length >= 2, 'an axis needs at least two anchors');

  /// Ordered anchors from Fajr to Sleep (at least two).
  final List<TemporalHorizonAnchor> anchors;

  /// The moment the "You are here" dot marks.
  final DateTime now;

  /// Localized accessibility label for the "You are here" marker.
  final String youAreHereLabel;

  /// Optional liturgical badge (for example "Ramadan schedule").
  final String? badgeLabel;

  /// The sleep boundary — the last anchor.
  DateTime get sleepAt => anchors.last.at;

  /// Remaining awake time from [now] to [sleepAt], never negative.
  Duration get awakeRemaining {
    final remaining = sleepAt.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }
}

/// Formats a duration as `Xh YYm` (Doc 01 §5-17.1 countdown format).
String formatAwakeRemaining(Duration remaining) {
  final safe = remaining.isNegative ? Duration.zero : remaining;
  final hours = safe.inHours;
  final minutes = safe.inMinutes.remainder(60);
  return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
}
